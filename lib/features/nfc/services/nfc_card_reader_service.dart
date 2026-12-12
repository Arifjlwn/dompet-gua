import 'package:flutter/foundation.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/platform_tags.dart';
import '../models/nfc_card_models.dart';

class NfcCardReaderService {
  Future<bool> isHardwareAvailable() async {
    if (kIsWeb) return false;
    try {
      return await NfcManager.instance.isAvailable();
    } catch (_) {
      return false;
    }
  }

  Future<void> startScan({
    required void Function(NfcCardInfo card) onCardRead,
    required void Function(String message) onError,
  }) async {
    if (kIsWeb) {
      onError(
        'NFC hardware hanya aktif di HP Android. Gunakan ikon + kartu di kanan atas untuk simulasi.',
      );
      return;
    }

    final available = await isHardwareAvailable();
    if (!available) {
      onError('Sensor NFC belum aktif. Nyalakan NFC di pengaturan HP kamu terlebih dulu.');
      return;
    }

    await NfcManager.instance.startSession(
      onDiscovered: (NfcTag tag) async {
        try {
          final parsed = await _parseTag(tag);
          await NfcManager.instance.stopSession();
          if (parsed != null) {
            onCardRead(parsed);
          } else {
            onError(
              'Kartu terdeteksi, tetapi jenis kartu belum dikenali. Tempelkan ulang.',
            );
          }
        } catch (_) {
          await NfcManager.instance.stopSession();
          onError(
            'Kartu bergeser saat dibaca. Tahan kartu 2 detik di belakang HP.',
          );
        }
      },
    );
  }

  Future<void> stopScan() async {
    if (kIsWeb) return;
    try {
      await NfcManager.instance.stopSession();
    } catch (_) {}
  }

  Future<NfcCardInfo?> _parseTag(NfcTag tag) async {
    final techs = tag.data.keys.join(',');
    final isoDep = IsoDep.from(tag);
    if (isoDep != null) {
      final emoney = await _tryMandiriEmoney(isoDep, techs);
      if (emoney != null) return emoney;

      final flazz = await _tryBcaFlazz(isoDep);
      if (flazz != null) return flazz;

      final tapCash = await _tryBniTapCash(isoDep);
      if (tapCash != null) return tapCash;

      final brizzi = await _tryBriBrizzi(isoDep);
      if (brizzi != null) return brizzi;
    }

    final nfcF = NfcF.from(tag);
    if (nfcF != null) {
      final kmt = await _tryKmtFelica(nfcF);
      if (kmt != null) return kmt;
    }

    return null;
  }

  // 1. MANDIRI E-MONEY
  Future<NfcCardInfo?> _tryMandiriEmoney(IsoDep isoDep, String techs) async {
    final aid8 = [
      0x00, 0xA4, 0x04, 0x00, 0x08,
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x01,
    ];
    final aid11 = [
      0x00, 0xA4, 0x04, 0x00, 0x0B,
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x01,
    ];

    var sel = await _sendAuto(isoDep, aid8);
    if (!_isOk(sel)) {
      sel = await _sendAuto(isoDep, aid11);
      if (!_isOk(sel)) return null;
    }

    final infoRes = await _sendAuto(isoDep, [0x00, 0xB3, 0x00, 0x00, 0x3F]);
    final balRes = await _sendAuto(isoDep, [0x00, 0xB5, 0x00, 0x00, 0x0A]);
    if (!_isOk(balRes) || balRes.length < 6) return null;

    final balance = _leInt(balRes, 0);
    final cardNumber = _isOk(infoRes) && infoRes.length >= 10
        ? _bcdToCardNumber(infoRes.sublist(0, 8))
        : _bytesToUid(isoDep.identifier);

    final logResult = await _discoverMandiriLogs(
      isoDep: isoDep,
      currentBalance: balance,
      techs: techs,
      infoRes: infoRes,
      balRes: balRes,
    );

    return NfcCardInfo(
      cardNumber: cardNumber,
      provider: EWalletCardProvider.mandiriEmoney,
      balance: balance,
      lastScannedAt: DateTime.now(),
      chipTransactions: logResult.items,
      debugLog: logResult.debugLog,
    );
  }

  Future<({List<NfcTransactionItem> items, String debugLog})> _discoverMandiriLogs({
    required IsoDep isoDep,
    required int currentBalance,
    required String techs,
    required Uint8List infoRes,
    required Uint8List balRes,
  }) async {
    final diag = StringBuffer();
    diag.writeln('TECHS:$techs BAL:$currentBalance');

    final rawRecords = <Uint8List>[];
    String? matchedSource;
    final infoHex = _hex(infoRes);
    final balHex = _hex(balRes);

    // 1. Cek apakah B3 / B5 / B8 berubah saat P1 atau P2 diganti
    final b3p1 = await _sendAuto(isoDep, [0x00, 0xB3, 0x01, 0x00, 0x3F]);
    final b3p2 = await _sendAuto(isoDep, [0x00, 0xB3, 0x00, 0x01, 0x3F]);
    final b5p1 = await _sendAuto(isoDep, [0x00, 0xB5, 0x01, 0x00, 0x0A]);
    final b8p0 = await _sendAuto(isoDep, [0x00, 0xB8, 0x00, 0x00, 0x3F]);
    final b8p1 = await _sendAuto(isoDep, [0x00, 0xB8, 0x01, 0x00, 0x3F]);

    diag.writeln(
      'DIFF B3p1:${_hex(b3p1) != infoHex} B3p2:${_hex(b3p2) != infoHex} '
      'B5p1:${_sw(b5p1)}(${_hex(b5p1) != balHex}) '
      'B8p0:${_sw(b8p0)}(L=${b8p0.length}) B8p1:${_sw(b8p1)}(L=${b8p1.length})',
    );
    if (_hex(b3p1) != infoHex && _isOk(b3p1)) {
      diag.writeln('B3P1_HEX:${_hex(b3p1)}');
    }
    if (_hex(b3p2) != infoHex && _isOk(b3p2)) {
      diag.writeln('B3P2_HEX:${_hex(b3p2)}');
    }
    if (_isNonZeroOkData(b8p0, minPayload: 4)) {
      diag.writeln('B8P0_HEX:${_hex(b8p0)}');
    }
    if (_isNonZeroOkData(b8p1, minPayload: 4)) {
      diag.writeln('B8P1_HEX:${_hex(b8p1)}');
    }

    // 2. Uji variasi B2 (P1=00 dan Case 3/4 dengan Lc=01)
    final b2Notes = <String>[];
    const b2Probes = <List<int>>[
      [0x00, 0xB2, 0x00, 0x00, 0x00],
      [0x00, 0xB2, 0x00, 0x04, 0x00],
      [0x00, 0xB2, 0x00, 0x00, 0x1D],
      [0x00, 0xB2, 0x00, 0x00, 0x01, 0x00],
      [0x00, 0xB2, 0x00, 0x00, 0x01, 0x01],
    ];
    for (int i = 0; i < b2Probes.length; i++) {
      final r = await _sendAuto(isoDep, b2Probes[i]);
      b2Notes.add('v$i:${_sw(r)}(L=${r.length})');
      if (_isNonZeroOkData(r, minPayload: 10)) {
        matchedSource = 'B2_v$i';
        rawRecords.add(r.sublist(0, r.length - 2));
        break;
      }
    }
    diag.writeln('B2:${b2Notes.join(",")}');

    // 3. Peta lengkap semua INS aman pada CLA=0x00 (1 APDU cepat per INS)
    if (rawRecords.isEmpty) {
      const skipIns = {
        0x04, 0x20, 0x24, 0x2C, 0x44,
        0x82, 0x84, 0x88, 0xA4, 0xB3, 0xB5,
        0xD0, 0xD2, 0xD6, 0xDA, 0xDB, 0xDC, 0xDE,
        0xE4, 0xE6, 0xE8,
      };
      final hits = <String>[];
      int scanned = 0;
      int consecutiveEmpty = 0;

      for (int ins = 0x00; ins <= 0xFF; ins++) {
        if (skipIns.contains(ins)) continue;
        final res = await _send(isoDep, [0x00, ins, 0x00, 0x00, 0x00]);
        if (res.isEmpty) {
          consecutiveEmpty++;
          if (consecutiveEmpty >= 3) break;
          continue;
        }
        consecutiveEmpty = 0;
        scanned++;

        final sw = _sw(res);
        if (sw == '6D00' || sw == '6E00') continue;

        hits.add('${_bHex(ins)}:$sw(L=${res.length})');

        if (_isNonZeroOkData(res, minPayload: 10)) {
          final firstBody = res.sublist(0, res.length - 2);
          matchedSource = 'INS_${_bHex(ins)}';
          rawRecords.add(firstBody);
          for (int rec = 1; rec <= 20; rec++) {
            final rn = await _sendAuto(isoDep, [0x00, ins, rec, 0x00, 0x00]);
            if (!_isNonZeroOkData(rn, minPayload: 10)) break;
            final body = rn.sublist(0, rn.length - 2);
            if (_hex(body) == _hex(firstBody)) break;
            rawRecords.add(body);
          }
          break;
        }
      }

      diag.writeln('SCAN:$scanned HITS:${hits.isEmpty ? "NONE" : hits.join(",")}');
    }

    // 4. Cek CLA 0x80 dan 0x90 cepat
    if (rawRecords.isEmpty) {
      final claHits = <String>[];
      for (final cla in [0x80, 0x90, 0xA0, 0xB0]) {
        for (final ins in [0xB2, 0xB3, 0xB5, 0xB6, 0xB8, 0xCA, 0xF0, 0xF2, 0x32, 0x5C]) {
          final res = await _send(isoDep, [cla, ins, 0x00, 0x00, 0x00]);
          if (res.isEmpty) break;
          final sw = _sw(res);
          if (sw != '6D00' && sw != '6E00') {
            claHits.add('${_bHex(cla)}_${_bHex(ins)}:$sw');
          }
        }
      }
      if (claHits.isNotEmpty) {
        diag.writeln('CLA_HITS:${claHits.join(",")}');
      }
    }

    if (matchedSource != null) {
      diag.writeln('MATCH: $matchedSource (${rawRecords.length} recs)');
      for (int i = 0; i < rawRecords.length && i < 3; i++) {
        diag.writeln('R${i + 1}(${rawRecords[i].length}): ${_hex(rawRecords[i])}');
      }
    } else {
      diag.writeln('MATCH: NONE');
    }

    final decodedItems = _decodeAllRecords(rawRecords, currentBalance);
    diag.writeln('DECODED: ${decodedItems.length}');

    return (items: decodedItems, debugLog: diag.toString().trim());
  }

  Future<Uint8List> _sendAuto(IsoDep isoDep, List<int> apdu) async {
    var res = await _send(isoDep, apdu);
    if (res.length >= 2 && res[res.length - 2] == 0x6C && apdu.length >= 5) {
      final retry = List<int>.from(apdu);
      retry[retry.length - 1] = res[res.length - 1];
      res = await _send(isoDep, retry);
    }
    if (res.length >= 2 && res[res.length - 2] == 0x61) {
      final len = res[res.length - 1];
      res = await _send(isoDep, [0x00, 0xC0, 0x00, 0x00, len]);
    }
    return res;
  }

  List<NfcTransactionItem> _decodeAllRecords(
    List<Uint8List> rawRecords,
    int currentBalance,
  ) {
    if (rawRecords.isEmpty) return [];

    final normalized = <Uint8List>[];
    if (rawRecords.length == 1 && rawRecords.first.length >= 46) {
      final blob = rawRecords.first;
      final chunkLen = blob.length % 29 == 0
          ? 29
          : (blob.length % 23 == 0
              ? 23
              : (blob.length % 32 == 0
                  ? 32
                  : (blob.length % 16 == 0 ? 16 : 0)));
      if (chunkLen > 0) {
        for (int off = 0; off + chunkLen <= blob.length; off += chunkLen) {
          final slice = blob.sublist(off, off + chunkLen);
          if (!slice.every((b) => b == 0x00 || b == 0xFF)) {
            normalized.add(slice);
          }
        }
      }
    }
    final records = normalized.isNotEmpty ? normalized : rawRecords;

    final items = <NfcTransactionItem>[];
    final now = DateTime.now();
    int runningBalance = currentBalance;

    for (int i = 0; i < records.length; i++) {
      final data = records[i];
      final decoded = _decodeMandiriRecord(
        data: data,
        index: i + 1,
        fallbackTime: now.subtract(Duration(hours: (i + 1) * 12)),
        fallbackBalance: runningBalance,
      );
      if (decoded != null) {
        items.add(decoded);
        runningBalance = (decoded.balanceAfter - decoded.amount).clamp(0, 100000000);
      }
    }

    return items;
  }

  NfcTransactionItem? _decodeMandiriRecord({
    required Uint8List data,
    required int index,
    required DateTime fallbackTime,
    required int fallbackBalance,
  }) {
    if (data.length < 10) return null;

    final type1 = data[0];
    final amt1 = _leInt(data, 1);
    final bal1 = data.length >= 9 ? _leInt(data, 5) : 0;

    if (amt1 >= 100 && amt1 <= 20000000 && bal1 <= 20000000) {
      final isTopUp = type1 == 0x01 || type1 == 0x04;
      final signed = isTopUp ? amt1 : -amt1;
      final parsedTime = _tryParseTimestamp(data, 9) ?? fallbackTime;
      final terminal = _extractTerminalLabel(data, 15);

      return NfcTransactionItem(
        id: 'chip_$index',
        title: isTopUp ? 'Top Up Saldo' : 'Pembayaran',
        amount: signed,
        balanceAfter: bal1 > 0 ? bal1 : fallbackBalance,
        timestamp: parsedTime,
        fromChip: true,
        location: terminal,
        terminalId: terminal,
      );
    }

    if (data.length >= 13) {
      final type2 = data[4];
      final amt2 = _leInt(data, 5);
      final bal2 = _leInt(data, 9);

      if (amt2 >= 100 && amt2 <= 20000000 && bal2 <= 20000000) {
        final isTopUp = type2 == 0x01 || type2 == 0x04;
        final signed = isTopUp ? amt2 : -amt2;
        final parsedTime = _tryParseTimestamp(data, 0) ?? fallbackTime;
        final terminal = _extractTerminalLabel(data, 13);

        return NfcTransactionItem(
          id: 'chip_$index',
          title: isTopUp ? 'Top Up Saldo' : 'Pembayaran',
          amount: signed,
          balanceAfter: bal2 > 0 ? bal2 : fallbackBalance,
          timestamp: parsedTime,
          fromChip: true,
          location: terminal,
          terminalId: terminal,
        );
      }
    }

    return null;
  }

  DateTime? _tryParseTimestamp(Uint8List data, int offset) {
    if (offset + 6 <= data.length) {
      final yy = _bcdByte(data[offset]);
      final mm = _bcdByte(data[offset + 1]);
      final dd = _bcdByte(data[offset + 2]);
      final hh = _bcdByte(data[offset + 3]);
      final mi = _bcdByte(data[offset + 4]);
      final ss = _bcdByte(data[offset + 5]);

      if (_validDate(2000 + yy, mm, dd, hh, mi, ss)) {
        return DateTime(2000 + yy, mm, dd, hh, mi, ss);
      }

      if (_validDate(
        2000 + data[offset],
        data[offset + 1],
        data[offset + 2],
        data[offset + 3],
        data[offset + 4],
        data[offset + 5],
      )) {
        return DateTime(
          2000 + data[offset],
          data[offset + 1],
          data[offset + 2],
          data[offset + 3],
          data[offset + 4],
          data[offset + 5],
        );
      }
    }

    if (offset + 4 <= data.length) {
      final leSec = _leInt(data, offset);
      if (leSec >= 1420070400 && leSec <= 2051222400) {
        return DateTime.fromMillisecondsSinceEpoch(leSec * 1000);
      }
      final beSec = _beInt(data, offset);
      if (beSec >= 1420070400 && beSec <= 2051222400) {
        return DateTime.fromMillisecondsSinceEpoch(beSec * 1000);
      }
    }

    return null;
  }

  bool _validDate(int year, int month, int day, int hour, int min, int sec) {
    return year >= 2015 &&
        year <= 2040 &&
        month >= 1 &&
        month <= 12 &&
        day >= 1 &&
        day <= 31 &&
        hour >= 0 &&
        hour <= 23 &&
        min >= 0 &&
        min <= 59 &&
        sec >= 0 &&
        sec <= 59;
  }

  String? _extractTerminalLabel(Uint8List data, int startOffset) {
    if (startOffset >= data.length) return null;
    final tail = data.sublist(startOffset);
    if (tail.every((b) => b == 0x00 || b == 0xFF)) return null;

    final ascii = String.fromCharCodes(
      tail.where((b) => b >= 0x20 && b <= 0x7E),
    ).trim();
    if (ascii.length >= 4) return ascii;

    final samHex = tail
        .take(8)
        .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
        .join();
    if (samHex.replaceAll('0', '').isEmpty) return null;
    return 'Terminal • $samHex';
  }

  int _bcdByte(int b) {
    final hi = (b >> 4) & 0x0F;
    final lo = b & 0x0F;
    if (hi > 9 || lo > 9) return -1;
    return hi * 10 + lo;
  }

  // 2. BCA FLAZZ
  Future<NfcCardInfo?> _tryBcaFlazz(IsoDep isoDep) async {
    final sel = await _sendAuto(isoDep, [
      0x00, 0xA4, 0x04, 0x00, 0x0B,
      0xA0, 0x00, 0x00, 0x06, 0x14, 0x04, 0x46, 0x6C, 0x61, 0x7A, 0x7A,
    ]);
    if (!_isOk(sel)) return null;

    final balRes = await _sendAuto(isoDep, [0x80, 0x5C, 0x00, 0x02, 0x04]);
    if (!_isOk(balRes) || balRes.length < 6) return null;

    final numRes = await _sendAuto(isoDep, [0x80, 0xB0, 0x00, 0x00, 0x10]);
    final cardNumber = _isOk(numRes) && numRes.length >= 10
        ? _bcdToCardNumber(numRes.sublist(0, 8))
        : _bytesToUid(isoDep.identifier);

    return NfcCardInfo(
      cardNumber: cardNumber,
      provider: EWalletCardProvider.bcaFlazz,
      balance: _beInt(balRes, 0),
      lastScannedAt: DateTime.now(),
    );
  }

  // 3. BNI TAPCASH
  Future<NfcCardInfo?> _tryBniTapCash(IsoDep isoDep) async {
    final sel = await _sendAuto(isoDep, [
      0x00, 0xA4, 0x04, 0x00, 0x08,
      0xA0, 0x00, 0x42, 0x4E, 0x49, 0x10, 0x00, 0x01,
    ]);
    if (!_isOk(sel)) return null;

    final purse = await _sendAuto(isoDep, [0x90, 0x32, 0x03, 0x00, 0x00]);
    if (!_isOk(purse) || purse.length < 18) return null;

    return NfcCardInfo(
      cardNumber: _bcdToCardNumber(purse.sublist(8, 16)),
      provider: EWalletCardProvider.bniTapCash,
      balance: _beInt(purse, 2),
      lastScannedAt: DateTime.now(),
    );
  }

  // 4. BRI BRIZZI
  Future<NfcCardInfo?> _tryBriBrizzi(IsoDep isoDep) async {
    final sel = await _sendAuto(isoDep, [
      0x00, 0xA4, 0x04, 0x00, 0x0B,
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x02,
    ]);
    if (!_isOk(sel)) return null;

    final numRes = await _sendAuto(isoDep, [0x00, 0xB2, 0x01, 0x0C, 0x00]);
    final balRes = await _sendAuto(isoDep, [0x00, 0xB2, 0x02, 0x0C, 0x00]);
    if (!_isOk(balRes) || balRes.length < 6) return null;

    final cardNumber = _isOk(numRes) && numRes.length >= 13
        ? _bcdToCardNumber(numRes.sublist(3, 11))
        : _bytesToUid(isoDep.identifier);

    return NfcCardInfo(
      cardNumber: cardNumber,
      provider: EWalletCardProvider.briBrizzi,
      balance: _leInt(balRes, 0),
      lastScannedAt: DateTime.now(),
    );
  }

  // 5. KMT KRL (FeliCa / NfcF)
  Future<NfcCardInfo?> _tryKmtFelica(NfcF nfcF) async {
    final idm = nfcF.identifier;
    if (idm.length < 8) return null;

    final cmd = Uint8List.fromList([
      16, 0x06,
      ...idm.sublist(0, 8),
      1, 0x0F, 0x09,
      1, 0x80, 0x00,
    ]);
    final res = await nfcF.transceive(data: cmd);
    if (res.length < 17 || res[10] != 0x00 || res[11] != 0x00) return null;

    return NfcCardInfo(
      cardNumber: _bytesToUid(idm),
      provider: EWalletCardProvider.kmtKrl,
      balance: _leInt(res, 13),
      lastScannedAt: DateTime.now(),
    );
  }

  // Simulasi untuk preview di Web / tanpa kartu fisik
  NfcCardInfo createSimulatedCard(EWalletCardProvider provider) {
    final now = DateTime.now();
    if (provider == EWalletCardProvider.bcaFlazz) {
      return NfcCardInfo(
        cardNumber: '5264 1900 8421 7730',
        provider: EWalletCardProvider.bcaFlazz,
        balance: 48500,
        lastScannedAt: now,
      );
    }
    return NfcCardInfo(
      cardNumber: '6032 9825 4965 0636',
      provider: EWalletCardProvider.mandiriEmoney,
      balance: 7500,
      lastScannedAt: now,
      chipTransactions: [
        NfcTransactionItem(
          id: 'sim_1',
          title: 'Pembayaran',
          amount: -5000,
          balanceAfter: 7500,
          timestamp: now.subtract(const Duration(hours: 3)),
          fromChip: true,
          location: 'Street Foos',
          terminalId: 'SAM-3545E51C',
        ),
        NfcTransactionItem(
          id: 'sim_2',
          title: 'Pembayaran',
          amount: -13000,
          balanceAfter: 12500,
          timestamp: now.subtract(const Duration(days: 4, hours: 2)),
          fromChip: true,
          location: 'Gerbang Tol Dalam Kota',
          terminalId: 'SAM-7812A09B',
        ),
        NfcTransactionItem(
          id: 'sim_3',
          title: 'Top Up Saldo',
          amount: 20000,
          balanceAfter: 25500,
          timestamp: now.subtract(const Duration(days: 6)),
          fromChip: true,
          location: 'Livin by Mandiri',
          terminalId: 'SAM-00112233',
        ),
      ],
    );
  }

  Future<Uint8List> _send(IsoDep isoDep, List<int> apdu) async {
    try {
      return await isoDep.transceive(data: Uint8List.fromList(apdu));
    } catch (_) {
      return Uint8List(0);
    }
  }

  bool _isOk(Uint8List res) =>
      res.length >= 2 &&
      res[res.length - 2] == 0x90 &&
      res[res.length - 1] == 0x00;

  bool _isNonZeroOkData(Uint8List res, {int minPayload = 4}) {
    if (!_isOk(res) || res.length < minPayload + 2) return false;
    final body = res.sublist(0, res.length - 2);
    return !body.every((b) => b == 0x00 || b == 0xFF);
  }

  String _sw(Uint8List res) {
    if (res.length < 2) return 'EMPTY';
    return '${_bHex(res[res.length - 2])}${_bHex(res[res.length - 1])}';
  }

  String _bHex(int v) => v.toRadixString(16).padLeft(2, '0').toUpperCase();

  String _hex(Uint8List bytes) => bytes.map(_bHex).join();

  int _leInt(Uint8List b, int offset) =>
      b[offset] |
      (b[offset + 1] << 8) |
      (b[offset + 2] << 16) |
      (b[offset + 3] << 24);

  int _beInt(Uint8List b, int offset) =>
      (b[offset] << 24) |
      (b[offset + 1] << 16) |
      (b[offset + 2] << 8) |
      b[offset + 3];

  String _bcdToCardNumber(Uint8List bytes) {
    final hex = bytes
        .map((e) => e.toRadixString(16).padLeft(2, '0'))
        .join()
        .toUpperCase();
    final digits = hex.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 16) return hex;
    final s = digits.substring(0, 16);
    return '${s.substring(0, 4)} ${s.substring(4, 8)} ${s.substring(8, 12)} ${s.substring(12, 16)}';
  }

  String _bytesToUid(Uint8List bytes) => bytes.map(_bHex).join(' ');
}