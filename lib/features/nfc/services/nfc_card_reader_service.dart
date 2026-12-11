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
        'NFC hardware hanya aktif di HP Android. Gunakan tombol Simulasi di kanan atas untuk preview.',
      );
      return;
    }

    final available = await isHardwareAvailable();
    if (!available) {
      onError('Sensor NFC tidak tersedia atau belum diaktifkan di pengaturan HP.');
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
              'Kartu terdeteksi, tetapi jenis kartu belum dikenali. Coba tempelkan ulang.',
            );
          }
        } catch (_) {
          await NfcManager.instance.stopSession();
          onError(
            'Gagal membaca kartu. Pastikan kartu tidak bergeser saat dipindai.',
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
    // Cek beberapa SFI standar Mandiri e-Money (SFI 2=0x14, SFI 1=0x0C, SFI 3=0x1C, SFI 4=0x24)
    const candidateSfis = [0x14, 0x0C, 0x1C, 0x24];
    int? activeP2;

    for (final p2 in candidateSfis) {
      final probe = await _readRecordAutoLe(isoDep, 1, p2);
      if (_isOk(probe) && probe.length >= 14) {
        final body = probe.sublist(0, probe.length - 2);
        if (!body.every((b) => b == 0x00 || b == 0xFF)) {
          activeP2 = p2;
          break;
        }
      }
    }

    if (activeP2 == null) return [];

    final items = <NfcTransactionItem>[];
    final now = DateTime.now();
    int runningBalance = currentBalance;

    for (int rec = 1; rec <= 20; rec++) {
      final res = await _readRecordAutoLe(isoDep, rec, activeP2);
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

  Future<Uint8List> _readRecordAutoLe(IsoDep isoDep, int rec, int p2) async {
    var res = await _send(isoDep, [0x00, 0xB2, rec, p2, 0x00]);
    // Jika kartu membalas SW1=0x6C, SW2 berisi panjang exact byte yang diminta chip
    if (res.length >= 2 && res[res.length - 2] == 0x6C) {
      final exactLen = res[res.length - 1];
      res = await _send(isoDep, [0x00, 0xB2, rec, p2, exactLen]);
    }
    return res;
  }

  NfcTransactionItem? _decodeMandiriRecord({
    required Uint8List data,
    required int index,
    required DateTime fallbackTime,
    required int fallbackBalance,
  }) {
    // Layout A: [0]=type, [1..4]=LE amount, [5..8]=LE balanceAfter, [9..14]=timestamp, [15..]=terminal
    final typeA = data[0];
    final amtA = _leInt(data, 1);
    final balA = data.length >= 9 ? _leInt(data, 5) : 0;

    if (amtA >= 100 && amtA <= 20000000 && balA <= 20000000) {
      final isTopUp = typeA == 0x01 || typeA == 0x04;
      final signed = isTopUp ? amtA : -amtA;
      final parsedTime = _tryParseTimestamp(data, 9) ?? fallbackTime;
      final terminal = _extractTerminalLabel(data, 15);

      return NfcTransactionItem(
        id: 'chip_$index',
        title: isTopUp ? 'Top Up Saldo' : 'Pembayaran',
        amount: signed,
        balanceAfter: balA > 0 ? balA : fallbackBalance,
        timestamp: parsedTime,
        fromChip: true,
        location: terminal,
      );
    }

    // Layout B: [0..3]=timestamp, [4]=type, [5..8]=LE amount, [9..12]=LE balanceAfter, [13..]=terminal
    if (data.length >= 13) {
      final typeB = data[4];
      final amtB = _leInt(data, 5);
      final balB = _leInt(data, 9);

      if (amtB >= 100 && amtB <= 20000000 && balB <= 20000000) {
        final isTopUp = typeB == 0x01 || typeB == 0x04;
        final signed = isTopUp ? amtB : -amtB;
        final parsedTime = _tryParseTimestamp(data, 0) ?? fallbackTime;
        final terminal = _extractTerminalLabel(data, 13);

        return NfcTransactionItem(
          id: 'chip_$index',
          title: isTopUp ? 'Top Up Saldo' : 'Pembayaran',
          amount: signed,
          balanceAfter: balB > 0 ? balB : fallbackBalance,
          timestamp: parsedTime,
          fromChip: true,
          location: terminal,
        );
      }
    }

    return null;
  }

  DateTime? _tryParseTimestamp(Uint8List data, int offset) {
    // 1. Cek Unix timestamp 4-byte (LE atau BE) rentang 2015 - 2035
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

    // 2. Cek format BCD YY MM DD HH MM SS (6 byte)
    if (offset + 6 <= data.length) {
      final yy = _bcdByte(data[offset]);
      final mm = _bcdByte(data[offset + 1]);
      final dd = _bcdByte(data[offset + 2]);
      final hh = _bcdByte(data[offset + 3]);
      final mi = _bcdByte(data[offset + 4]);
      final ss = _bcdByte(data[offset + 5]);

      if (yy >= 15 &&
          yy <= 40 &&
          mm >= 1 &&
          mm <= 12 &&
          dd >= 1 &&
          dd <= 31 &&
          hh >= 0 &&
          hh <= 23 &&
          mi >= 0 &&
          mi <= 59 &&
          ss >= 0 &&
          ss <= 59) {
        return DateTime(2000 + yy, mm, dd, hh, mi, ss);
      }
    }

    return null;
  }

  String? _extractTerminalLabel(Uint8List data, int startOffset) {
    if (startOffset >= data.length) return null;
    final tail = data.sublist(startOffset);
    if (tail.every((b) => b == 0x00 || b == 0xFF)) return null;

    final ascii = String.fromCharCodes(
      tail.where((b) => b >= 0x20 && b <= 0x7E),
    ).trim();
    if (ascii.length >= 4) return ascii;

    final hex = tail
        .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
        .join();
    return 'Terminal #$hex';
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