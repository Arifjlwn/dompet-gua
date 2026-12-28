import 'dart:typed_data';

import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/platform_tags.dart';

import '../../models/nfc_card_models.dart';
import '../nfc_apdu_helper.dart';
import 'nfc_card_parser.dart';

class MandiriEmoneyParser implements NfcCardParser {
  @override
  String get parserName => 'Mandiri e-Money';

  @override
  Future<NfcCardInfo?> tryParse(NfcTag tag, List<String> trace) async {
    final isoDep = IsoDep.from(tag);
    if (isoDep == null) return null;

    final aid8 = [
      0x00,
      0xA4,
      0x04,
      0x00,
      0x08,
      0x00,
      0x00,
      0x00,
      0x00,
      0x00,
      0x00,
      0x00,
      0x01,
    ];
    final aid11 = [
      0x00,
      0xA4,
      0x04,
      0x00,
      0x0B,
      0x00,
      0x00,
      0x00,
      0x00,
      0x00,
      0x00,
      0x00,
      0x00,
      0x00,
      0x00,
      0x01,
    ];

    var sel = await NfcApduHelper.sendAuto(
      isoDep,
      aid8,
      trace: trace,
      label: 'EMoney-AID8',
    );
    if (!NfcApduHelper.isOk9000(sel)) {
      sel = await NfcApduHelper.sendAuto(
        isoDep,
        aid11,
        trace: trace,
        label: 'EMoney-AID11',
      );
    }

    final infoRes = await NfcApduHelper.sendAuto(
      isoDep,
      [0x00, 0xB3, 0x00, 0x00, 0x3F],
      trace: trace,
      label: 'EMoney-Info',
    );
    final balRes = await NfcApduHelper.sendAuto(
      isoDep,
      [0x00, 0xB5, 0x00, 0x00, 0x0A],
      trace: trace,
      label: 'EMoney-Bal',
    );
    if (!NfcApduHelper.isOk9000(balRes) || balRes.length < 6) return null;

    final balance = NfcApduHelper.leInt4(balRes, 0);
    if (balance < 0 || balance > NfcApduHelper.maxCardBalance) return null;

    final cardNumber = NfcApduHelper.isOk9000(infoRes) && infoRes.length >= 10
        ? NfcApduHelper.bcdToCardNumber(infoRes.sublist(0, 8))
        : NfcApduHelper.bytesToHex(isoDep.identifier);

    final logResult = await _readLogsD1(isoDep, trace);

    return NfcCardInfo(
      cardNumber: cardNumber,
      provider: EWalletCardProvider.mandiriEmoney,
      balance: balance,
      lastScannedAt: DateTime.now(),
      chipTransactions: logResult.logs,
      isChipLogUnsupported: logResult.isUnsupported,
    );
  }

  Future<({List<NfcTransactionItem> logs, bool isUnsupported})> _readLogsD1(
    IsoDep isoDep,
    List<String> trace,
  ) async {
    final rawChunks = <Uint8List>[];
    bool isUnsupported = false;

    for (int p1 = 0x00; p1 <= 0x06; p1++) {
      final res = await NfcApduHelper.sendAuto(
        isoDep,
        [0x00, 0xD1, p1, 0x00, 0x00],
        trace: trace,
        label: 'EMoney-Log-$p1',
      );
      if (p1 == 0x00 && NfcApduHelper.isInsNotSupported6D00(res)) {
        isUnsupported = true;
        break;
      }
      if (!NfcApduHelper.isNonZeroOkData(res, minPayload: 24)) break;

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
      final item = _parse24ByteRecord(rawChunks[i], i + 1);
      if (item == null) continue;
      final dedupKey =
          '${item.timestamp.millisecondsSinceEpoch}_${item.amount}_${item.balanceAfter}';
      if (seenKeys.add(dedupKey)) {
        parsed.add(item);
      }
    }

    parsed.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return (logs: parsed, isUnsupported: isUnsupported);
  }

  NfcTransactionItem? _parse24ByteRecord(Uint8List data, int index) {
    if (data.length < 24) return null;

    final dd = NfcApduHelper.bcdByte(data[0]);
    final mm = NfcApduHelper.bcdByte(data[1]);
    final yy = NfcApduHelper.bcdByte(data[2]);
    final hh = NfcApduHelper.bcdByte(data[3]);
    final mi = NfcApduHelper.bcdByte(data[4]);
    final ss = NfcApduHelper.bcdByte(data[5]);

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
    final instHex = data.sublist(6, 10).map(NfcApduHelper.bHex).join();
    final samHex = data.sublist(10, 14).map(NfcApduHelper.bHex).join();
    final fullTerminalId = '$instHex-$samHex';
    final shortCode = '${instHex.substring(0, 6)}-${samHex.substring(0, 4)}';
    final isTopUp = data[14] == 0x01 && data[15] == 0x00;

    final amount = NfcApduHelper.leInt4(data, 16);
    final balanceAfter = NfcApduHelper.leInt4(data, 20);

    if (amount <= 0 ||
        amount > 2000000 ||
        balanceAfter < 0 ||
        balanceAfter > 2000000) {
      return null;
    }

    final meta = _classifyTerminal(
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

  ({String title, String defaultLocation}) _classifyTerminal({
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

    if (instHex.startsWith('01') || prefix4 == '1147' || prefix4 == '1201') {
      return (title: 'Jalan tol', defaultLocation: 'Gerbang Tol ($shortCode)');
    }

    if (instHex.startsWith('02') || instHex.startsWith('03')) {
      return (
        title: 'Transportasi',
        defaultLocation: 'Halte / Stasiun ($shortCode)',
      );
    }

    return (title: 'Pembayaran', defaultLocation: 'Merchant EDC ($shortCode)');
  }
}
