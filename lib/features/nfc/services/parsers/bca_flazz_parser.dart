import 'dart:typed_data';

import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/platform_tags.dart';

import '../../models/nfc_card_models.dart';
import '../nfc_apdu_helper.dart';
import 'nfc_card_parser.dart';

class BcaFlazzParser implements NfcCardParser {
  @override
  String get parserName => 'BCA Flazz';

  static const List<int> _flazzAid = [
    0x00,
    0xA4,
    0x04,
    0x00,
    0x0B,
    0xA0,
    0x00,
    0x00,
    0x00,
    0x18,
    0x0F,
    0x00,
    0x00,
    0x01,
    0x80,
    0x01,
  ];

  static DateTime _fromFlazzSeconds(int sec) =>
      DateTime.utc(1980, 1, 1).add(Duration(seconds: sec)).toLocal();

  @override
  Future<NfcCardInfo?> tryParse(NfcTag tag, List<String> trace) async {
    final isoDep = IsoDep.from(tag);
    if (isoDep == null) return null;

    // 1. Select Applet BCA Flazz
    final sel = await NfcApduHelper.sendAuto(
      isoDep,
      _flazzAid,
      trace: trace,
      label: 'Flazz-AID',
    );
    if (!NfcApduHelper.isAnyOk(sel)) return null;

    // 2. Select DF 0200 (pembuka 42 slot circular log Flazz Gen 2)
    final dfRes = await NfcApduHelper.sendAuto(
      isoDep,
      [0x00, 0xA4, 0x01, 0x00, 0x02, 0x02, 0x00],
      trace: trace,
      label: 'Flazz-DF0200',
    );
    final hasDf0200 = NfcApduHelper.isAnyOk(dfRes);

    // 3. Baca Nomor Kartu 16 Digit dari EF 01 (Track 2 ;<PAN>=)
    String cardNumber = NfcApduHelper.bytesToHex(isoDep.identifier);
    final ef01Res = await NfcApduHelper.sendAuto(
      isoDep,
      [0x00, 0xB0, 0x81, 0x00, 0x00],
      trace: trace,
      label: 'Flazz-EF01',
    );
    if (NfcApduHelper.isAnyOk(ef01Res) && ef01Res.length > 2) {
      final raw = ef01Res.sublist(0, ef01Res.length - 2);
      final semi = raw.indexOf(0x3B); // ';'
      final eq = semi != -1 ? raw.indexOf(0x3D, semi) : -1; // '='
      if (semi != -1 && eq > semi + 1) {
        final pan = String.fromCharCodes(raw.sublist(semi + 1, eq)).trim();
        if (pan.length >= 15 && pan.length <= 19) {
          cardNumber = pan;
        }
      }
    }

    // 4. Baca Saldo Aktif (80 32)
    final balRes = await NfcApduHelper.sendAuto(
      isoDep,
      [0x80, 0x32, 0x00, 0x03, 0x04, 0x00, 0x00, 0x00, 0x00],
      trace: trace,
      label: 'Flazz-Purse8032',
    );
    if (!NfcApduHelper.isAnyOk(balRes) || balRes.length < 6) return null;

    final balance = NfcApduHelper.beInt4(balRes, 0);
    if (balance < 0 || balance > NfcApduHelper.maxCardBalance) {
      trace.add(
        '[Flazz-Purse8032] REJECTED abnormal balance=$balance (raw=${NfcApduHelper.bytesToHex(balRes)})',
      );
      return null;
    }

    // 5. Baca 42 Slot Mutasi Gen 2 (atau fallback Gen 1)
    final logs = hasDf0200
        ? await _readGen2CircularLogs(isoDep, trace)
        : <NfcTransactionItem>[];

    if (logs.isEmpty) {
      logs.addAll(await _readGen1FallbackLogs(isoDep, trace));
    }

    return NfcCardInfo(
      cardNumber: cardNumber,
      provider: EWalletCardProvider.bcaFlazz,
      balance: balance,
      lastScannedAt: DateTime.now(),
      chipTransactions: logs,
    );
  }

  Future<List<NfcTransactionItem>> _readGen2CircularLogs(
    IsoDep isoDep,
    List<String> trace,
  ) async {
    final parsed = <NfcTransactionItem>[];
    final seenKeys = <String>{};

    await NfcApduHelper.sendRaw(isoDep, [0x90, 0x32, 0x03, 0x00, 0x00]);

    int consecutiveFailures = 0;
    for (int rec = 0; rec < 45; rec++) {
      final res = await NfcApduHelper.sendRaw(isoDep, [
        0x90,
        0x32,
        0x03,
        0x00,
        0x01,
        rec,
        0x20,
      ]);

      // Respons valid slot Gen 2 = 31 byte payload + 2 byte status (90 00) = 33 byte
      if (res.length < 33 || !NfcApduHelper.isAnyOk(res)) {
        if (++consecutiveFailures >= 3) break;
        continue;
      }
      consecutiveFailures = 0;

      final p = Uint8List.fromList(res.sublist(0, res.length - 2));
      if (p.every((b) => b == 0x00 || b == 0xFF)) continue;

      final isPayment = p[0] == 0x04;
      final amtRaw = NfcApduHelper.beInt3(p, 1);
      final amount = (isPayment && amtRaw > 0) ? (16777216 - amtRaw) : amtRaw;

      final sec = NfcApduHelper.beInt4(p, 4);
      if (sec <= 0 || amount <= 0 || amount > NfcApduHelper.maxCardBalance) {
        continue;
      }

      final timestamp = _fromFlazzSeconds(sec);
      final terminalId = String.fromCharCodes(
        p.sublist(13, 21).where((b) => b >= 32 && b <= 126),
      ).trim();

      final balBefore = NfcApduHelper.beInt3(p, 21);
      final rawAfter = isPayment ? (balBefore - amount) : (balBefore + amount);
      final balanceAfter = rawAfter.clamp(0, NfcApduHelper.maxCardBalance);

      final dedupKey =
          '${timestamp.millisecondsSinceEpoch}_${amount}_${isPayment}_$terminalId';
      if (!seenKeys.add(dedupKey)) continue;

      final meta = _classifyTerminal(
        terminalId: terminalId,
        isPayment: isPayment,
      );

      parsed.add(
        NfcTransactionItem(
          id: 'flazz_${timestamp.millisecondsSinceEpoch}_$rec',
          title: meta.title,
          amount: isPayment ? -amount : amount,
          balanceAfter: balanceAfter,
          timestamp: timestamp,
          fromChip: true,
          location: meta.location,
          terminalId: terminalId.isNotEmpty ? terminalId : null,
        ),
      );
    }

    trace.add('[Flazz-Gen2-Log] Parsed ${parsed.length} records');
    parsed.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return parsed;
  }

  Future<List<NfcTransactionItem>> _readGen1FallbackLogs(
    IsoDep isoDep,
    List<String> trace,
  ) async {
    final parsed = <NfcTransactionItem>[];
    final ef09 = await NfcApduHelper.sendAuto(
      isoDep,
      [0x00, 0xB0, 0x89, 0x00, 0x00],
      trace: trace,
      label: 'Flazz-EF09',
    );
    if (!NfcApduHelper.isAnyOk(ef09) || ef09.length <= 2) return parsed;

    final d = Uint8List.fromList(ef09.sublist(0, ef09.length - 2));
    for (int i = 14; i <= d.length - 8; i++) {
      if (d[i] == 0x45 && d[i + 1] == 0x4D) {
        final amt = NfcApduHelper.beInt3(d, i - 13);
        final sec = NfcApduHelper.beInt4(d, i - 10);
        final tid = String.fromCharCodes(d.sublist(i, i + 8)).trim();
        if (amt > 0 && sec > 0 && amt <= NfcApduHelper.maxCardBalance) {
          final ts = _fromFlazzSeconds(sec);
          final meta = _classifyTerminal(terminalId: tid, isPayment: false);
          parsed.add(
            NfcTransactionItem(
              id: 'flazz_ef09_${ts.millisecondsSinceEpoch}_$i',
              title: meta.title,
              amount: amt,
              balanceAfter: 0,
              timestamp: ts,
              fromChip: true,
              location: meta.location,
              terminalId: tid,
            ),
          );
        }
      }
    }

    parsed.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return parsed;
  }

  ({String title, String? location}) _classifyTerminal({
    required String terminalId,
    required bool isPayment,
  }) {
    if (terminalId.startsWith('ETJ')) {
      return (title: 'TransJakarta', location: 'TransJakarta ($terminalId)');
    }
    if (!isPayment) {
      if (terminalId.startsWith('EMO')) {
        return (title: 'Top Up Saldo', location: 'myBCA / m-BCA ($terminalId)');
      }
      return (
        title: 'Top Up Saldo',
        location: terminalId.isNotEmpty ? terminalId : null,
      );
    }
    return (
      title: 'Pembayaran Flazz',
      location: terminalId.isNotEmpty ? terminalId : null,
    );
  }
}
