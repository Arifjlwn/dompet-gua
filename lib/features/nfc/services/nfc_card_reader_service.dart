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
            'Kartu bergeser saat dibaca. Tahan kartu 1-2 detik di belakang HP.',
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
    final isoDep = IsoDep.from(tag);
    if (isoDep != null) {
      final emoney = await _tryMandiriEmoney(isoDep);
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
  Future<NfcCardInfo?> _tryMandiriEmoney(IsoDep isoDep) async {
    final aid8 = [
      0x00, 0xA4, 0x04, 0x00, 0x08,
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x01,
    ];
    final aid11 = [
      0x00, 0xA4, 0x04, 0x00, 0x0B,
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x01,
    ];

    var sel = await _send(isoDep, aid8);
    if (!_isOk(sel)) {
      sel = await _send(isoDep, aid11);
      if (!_isOk(sel)) return null;
    }

    final infoRes = await _send(isoDep, [0x00, 0xB3, 0x00, 0x00, 0x3F]);
    final balRes = await _send(isoDep, [0x00, 0xB5, 0x00, 0x00, 0x0A]);
    if (!_isOk(balRes) || balRes.length < 6) return null;

    final balance = _leInt(balRes, 0);
    final cardNumber = _isOk(infoRes) && infoRes.length >= 10
        ? _bcdToCardNumber(infoRes.sublist(0, 8))
        : _bytesToUid(isoDep.identifier);

    final logs = await _readMandiriLogs(isoDep, balance);

    return NfcCardInfo(
      cardNumber: cardNumber,
      provider: EWalletCardProvider.mandiriEmoney,
      balance: balance,
      lastScannedAt: DateTime.now(),
      chipTransactions: logs,
    );
  }

  Future<List<NfcTransactionItem>> _readMandiriLogs(
    IsoDep isoDep,
    int currentBalance,
  ) async {
    // Kandidat perintah baca log Mandiri e-Money (P2=0x04 current EF adalah standar utama)
    const probes = <({int cla, int ins, int p2, int le})>[
      (cla: 0x00, ins: 0xB2, p2: 0x04, le: 0x1D),
      (cla: 0x00, ins: 0xB2, p2: 0x04, le: 0x00),
      (cla: 0x00, ins: 0xB6, p2: 0x00, le: 0x1D),
      (cla: 0x00, ins: 0xB6, p2: 0x00, le: 0x00),
      (cla: 0x00, ins: 0xB4, p2: 0x00, le: 0x1D),
      (cla: 0x00, ins: 0xB8, p2: 0x00, le: 0x1D),
      (cla: 0x80, ins: 0xB2, p2: 0x04, le: 0x00),
      (cla: 0x00, ins: 0xB2, p2: 0x0C, le: 0x00),
      (cla: 0x00, ins: 0xB2, p2: 0x14, le: 0x00),
    ];

    ({int cla, int ins, int p2, int le})? activeCmd;

    for (final cmd in probes) {
      final res = await _sendLogCmd(isoDep, cmd.cla, cmd.ins, 1, cmd.p2, cmd.le);
      if (_isOk(res) && res.length >= 14) {
        final body = res.sublist(0, res.length - 2);
        if (!body.every((b) => b == 0x00 || b == 0xFF)) {
          activeCmd = cmd;
          break;
        }
      }
    }

    if (activeCmd == null) return [];

    final items = <NfcTransactionItem>[];
    final now = DateTime.now();
    int runningBalance = currentBalance;

    for (int rec = 1; rec <= 25; rec++) {
      final res = await _sendLogCmd(
        isoDep,
        activeCmd.cla,
        activeCmd.ins,
        rec,
        activeCmd.p2,
        activeCmd.le,
      );
      if (!_isOk(res) || res.length < 14) break;

      final data = res.sublist(0, res.length - 2);
      if (data.every((b) => b == 0x00 || b == 0xFF)) continue;

      final decoded = _decodeMandiriRecord(
        data: data,
        index: rec,
        fallbackTime: now.subtract(Duration(hours: rec * 12)),
        fallbackBalance: runningBalance,
      );

      if (decoded != null) {
        items.add(decoded);
        runningBalance = (decoded.balanceAfter - decoded.amount).clamp(0, 100000000);
      }
    }

    return items;
  }

  Future<Uint8List> _sendLogCmd(
    IsoDep isoDep,
    int cla,
    int ins,
    int rec,
    int p2,
    int le,
  ) async {
    var res = await _send(isoDep, [cla, ins, rec, p2, le]);
    if (res.length >= 2 && res[res.length - 2] == 0x6C) {
      final exactLen = res[res.length - 1];
      res = await _send(isoDep, [cla, ins, rec, p2, exactLen]);
    }
    return res;
  }

  NfcTransactionItem? _decodeMandiriRecord({
    required Uint8List data,
    required int index,
    required DateTime fallbackTime,
    required int fallbackBalance,
  }) {
    // Layout 1 (Standar 29-byte e-Money):
    // [0]=type, [1..4]=LE amount, [5..8]=LE balanceAfter, [9..14]=timestamp, [15..28]=SAM/terminal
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
      );
    }

    // Layout 2 (Timestamp di depan):
    // [0..3]=timestamp, [4]=type, [5..8]=LE amount, [9..12]=LE balanceAfter, [13..]=terminal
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
        );
      }
    }

    return null;
  }

  DateTime? _tryParseTimestamp(Uint8List data, int offset) {
    // 1. Format BCD YY MM DD HH MM SS (6 byte)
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

      // 2. Format Raw Hex Byte YY MM DD HH MM SS
      final rYy = data[offset];
      final rMm = data[offset + 1];
      final rDd = data[offset + 2];
      final rHh = data[offset + 3];
      final rMi = data[offset + 4];
      final rSs = data[offset + 5];

      if (_validDate(2000 + rYy, rMm, rDd, rHh, rMi, rSs)) {
        return DateTime(2000 + rYy, rMm, rDd, rHh, rMi, rSs);
      }
    }

    // 3. Unix timestamp 4-byte (LE / BE)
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
    final sel = await _send(isoDep, [
      0x00, 0xA4, 0x04, 0x00, 0x0B,
      0xA0, 0x00, 0x00, 0x06, 0x14, 0x04, 0x46, 0x6C, 0x61, 0x7A, 0x7A,
    ]);
    if (!_isOk(sel)) return null;

    final balRes = await _send(isoDep, [0x80, 0x5C, 0x00, 0x02, 0x04]);
    if (!_isOk(balRes) || balRes.length < 6) return null;

    final numRes = await _send(isoDep, [0x80, 0xB0, 0x00, 0x00, 0x10]);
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
    final sel = await _send(isoDep, [
      0x00, 0xA4, 0x04, 0x00, 0x08,
      0xA0, 0x00, 0x42, 0x4E, 0x49, 0x10, 0x00, 0x01,
    ]);
    if (!_isOk(sel)) return null;

    final purse = await _send(isoDep, [0x90, 0x32, 0x03, 0x00, 0x00]);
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
    final sel = await _send(isoDep, [
      0x00, 0xA4, 0x04, 0x00, 0x0B,
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x02,
    ]);
    if (!_isOk(sel)) return null;

    final numRes = await _send(isoDep, [0x00, 0xB2, 0x01, 0x0C, 0x00]);
    final balRes = await _send(isoDep, [0x00, 0xB2, 0x02, 0x0C, 0x00]);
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
      balance: 57500,
      lastScannedAt: now,
      chipTransactions: [
        NfcTransactionItem(
          id: 'sim_1',
          title: 'Pembayaran',
          amount: -5000,
          balanceAfter: 57500,
          timestamp: now.subtract(const Duration(hours: 3)),
          fromChip: true,
          location: 'Halte TransJakarta',
        ),
        NfcTransactionItem(
          id: 'sim_2',
          title: 'Pembayaran',
          amount: -13000,
          balanceAfter: 62500,
          timestamp: now.subtract(const Duration(days: 1, hours: 5)),
          fromChip: true,
          location: 'Gerbang Tol Dalam Kota',
        ),
        NfcTransactionItem(
          id: 'sim_3',
          title: 'Top Up Saldo',
          amount: 50000,
          balanceAfter: 75500,
          timestamp: now.subtract(const Duration(days: 3)),
          fromChip: true,
          location: 'Livin by Mandiri',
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

  String _bytesToUid(Uint8List bytes) => bytes
      .map((e) => e.toRadixString(16).padLeft(2, '0').toUpperCase())
      .join(' ');
}