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

    final logs = await _readMandiriLogsD1(isoDep);

    return NfcCardInfo(
      cardNumber: cardNumber,
      provider: EWalletCardProvider.mandiriEmoney,
      balance: balance,
      lastScannedAt: DateTime.now(),
      chipTransactions: logs,
    );
  }

  Future<List<NfcTransactionItem>> _readMandiriLogsD1(IsoDep isoDep) async {
    final rawChunks = <Uint8List>[];

    for (int p1 = 0x00; p1 <= 0x06; p1++) {
      final res = await _sendAuto(isoDep, [0x00, 0xD1, p1, 0x00, 0x00]);
      if (!_isNonZeroOkData(res, minPayload: 24)) break;

      final payload = res.sublist(0, res.length - 2);
      for (int off = 0; off + 24 <= payload.length; off += 24) {
        final slice = Uint8List.fromList(payload.sublist(off, off + 24));
        if (slice.every((b) => b == 0x00 || b == 0xFF)) continue;
        rawChunks.add(slice);
      }
    }

    final parsed = <NfcTransactionItem>[];
    final seenKeys = <String>{};

    for (int i = 0; i < rawChunks.length; i++) {
      final item = _parseMandiri24ByteRecord(rawChunks[i], i + 1);
      if (item == null) continue;

      final dedupKey =
          '${item.timestamp.millisecondsSinceEpoch}_${item.amount}_${item.balanceAfter}';
      if (seenKeys.add(dedupKey)) {
        parsed.add(item);
      }
    }

    parsed.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return parsed;
  }

  NfcTransactionItem? _parseMandiri24ByteRecord(Uint8List data, int index) {
    if (data.length < 24) return null;

    // Byte 0..5: DD MM YY HH MM SS (BCD)
    final dd = _bcdByte(data[0]);
    final mm = _bcdByte(data[1]);
    final yy = _bcdByte(data[2]);
    final hh = _bcdByte(data[3]);
    final mi = _bcdByte(data[4]);
    final ss = _bcdByte(data[5]);

    if (dd < 1 ||
        dd > 31 ||
        mm < 1 ||
        mm > 12 ||
        yy < 15 ||
        yy > 50 ||
        hh < 0 ||
        hh > 23 ||
        mi < 0 ||
        mi > 59 ||
        ss < 0 ||
        ss > 59) {
      return null;
    }

    final timestamp = DateTime(2000 + yy, mm, dd, hh, mi, ss);

    // Byte 6..9: Kode Institusi/Acquirer (4 byte), Byte 10..13: SAM ID (4 byte)
    final instHex = data.sublist(6, 10).map(_bHex).join();
    final samHex = data.sublist(10, 14).map(_bHex).join();
    final fullTerminalId = '$instHex-$samHex';
    final shortCode = '${instHex.substring(0, 6)}-${samHex.substring(0, 4)}';

    // Byte 14..15: Tipe transaksi (01 00 = Top Up, 01 20 = Pembayaran)
    final isTopUp = data[14] == 0x01 && data[15] == 0x00;

    // Byte 16..19: Nominal (LE uint32), Byte 20..23: Saldo akhir (LE uint32)
    final amount = _leInt(data, 16);
    final balanceAfter = _leInt(data, 20);

    if (amount <= 0 || amount > 2000000 || balanceAfter < 0 || balanceAfter > 2000000) {
      return null;
    }

    final meta = _classifyMandiriTerminal(
      instHex: instHex,
      shortCode: shortCode,
      isTopUp: isTopUp,
    );

    return NfcTransactionItem(
      id: 'chip_${timestamp.millisecondsSinceEpoch}_$index',
      title: meta.title,
      amount: isTopUp ? amount : -amount,
      balanceAfter: balanceAfter,
      timestamp: timestamp,
      fromChip: true,
      location: meta.defaultLocation,
      terminalId: fullTerminalId,
    );
  }

  ({String title, String defaultLocation}) _classifyMandiriTerminal({
    required String instHex,
    required String shortCode,
    required bool isTopUp,
  }) {
    final prefix4 = instHex.substring(0, 4);

    if (isTopUp) {
      if (prefix4 == '2901') {
        return (
          title: 'Top Up Saldo',
          defaultLocation: "Livin' by Mandiri ($shortCode)",
        );
      }
      if (prefix4 == '0008' || prefix4 == '0009') {
        return (
          title: 'Top Up Saldo',
          defaultLocation: 'ATM Mandiri ($shortCode)',
        );
      }
      if (prefix4 == '1401' || prefix4 == '1402') {
        return (
          title: 'Top Up Saldo',
          defaultLocation: 'Indomaret ($shortCode)',
        );
      }
      if (prefix4 == '1501' || prefix4 == '1502') {
        return (
          title: 'Top Up Saldo',
          defaultLocation: 'Alfamart ($shortCode)',
        );
      }
      return (
        title: 'Top Up Saldo',
        defaultLocation: 'Channel Top Up ($shortCode)',
      );
    }

    // Awalan standar operator jalan tol pada protokol e-Money
    if (instHex.startsWith('01') || prefix4 == '1147' || prefix4 == '1201') {
      return (
        title: 'Jalan tol',
        defaultLocation: 'Gerbang Tol ($shortCode)',
      );
    }

    // Awalan standar transportasi publik (TransJakarta / KRL / MRT)
    if (instHex.startsWith('02') || instHex.startsWith('03')) {
      return (
        title: 'Transportasi',
        defaultLocation: 'Halte / Stasiun ($shortCode)',
      );
    }

    return (
      title: 'Pembayaran',
      defaultLocation: 'Merchant EDC ($shortCode)',
    );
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
          location: 'Merchant EDC (183009-FC75)',
          terminalId: '18300900-FC750000',
        ),
        NfcTransactionItem(
          id: 'sim_2',
          title: 'Jalan tol',
          amount: -11000,
          balanceAfter: 46500,
          timestamp: now.subtract(const Duration(days: 4, hours: 2)),
          fromChip: true,
          location: 'Gerbang Tol (010404-387B)',
          terminalId: '01040400-387B0600',
        ),
        NfcTransactionItem(
          id: 'sim_3',
          title: 'Top Up Saldo',
          amount: 50000,
          balanceAfter: 112000,
          timestamp: now.subtract(const Duration(days: 6)),
          fromChip: true,
          location: "Livin' by Mandiri (290101-277B)",
          terminalId: '29010100-277B1F00',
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

  String _bHex(int v) => v.toRadixString(16).padLeft(2, '0').toUpperCase();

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