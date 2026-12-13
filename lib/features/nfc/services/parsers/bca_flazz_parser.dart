import 'dart:typed_data';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/platform_tags.dart';
import '../../models/nfc_card_models.dart';
import '../nfc_apdu_helper.dart';
import 'nfc_card_parser.dart';

class BcaFlazzParser implements NfcCardParser {
  @override
  String get parserName => 'BCA Flazz';

  static const Map<String, List<int>> _flazzAids = {
    'Gemplus-12': [
      0xA0, 0x00, 0x00, 0x00, 0x18, 0x0F, 0x00, 0x00, 0x01, 0x63, 0x42, 0x00,
    ],
    'Gemplus-11': [
      0xA0, 0x00, 0x00, 0x00, 0x18, 0x0F, 0x00, 0x00, 0x01, 0x63, 0x42,
    ],
    'Gemplus-8001': [
      0xA0, 0x00, 0x00, 0x00, 0x18, 0x0F, 0x00, 0x00, 0x01, 0x80, 0x01,
    ],
    'Gen2-ASCII': [
      0xA0, 0x00, 0x00, 0x06, 0x14, 0x04, 0x46, 0x6C, 0x61, 0x7A, 0x7A,
    ],
    'NSICCS': [
      0xA0, 0x00, 0x00, 0x06, 0x02, 0x10, 0x10,
    ],
    'Slot3-8': [
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x03,
    ],
    'Slot3-11': [
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x03,
    ],
    'BCA-RID1': [
      0xA0, 0x00, 0x00, 0x06, 0x14, 0x01, 0x01,
    ],
    'BCA-RID2': [
      0xA0, 0x00, 0x00, 0x06, 0x14, 0x04, 0x01,
    ],
  };

  @override
  Future<NfcCardInfo?> tryParse(NfcTag tag, List<String> trace) async {
    final isoDep = IsoDep.from(tag);
    if (isoDep == null) return null;

    for (final entry in _flazzAids.entries) {
      final aid = entry.value;
      final sel = await NfcApduHelper.sendAuto(
        isoDep,
        [0x00, 0xA4, 0x04, 0x00, aid.length, ...aid],
        trace: trace,
        label: 'Flazz-${entry.key}',
      );
      if (NfcApduHelper.isAnyOk(sel)) {
        final parsed = await _probeSelectedApplet(isoDep, trace, entry.key);
        if (parsed != null) return parsed;
      }
    }

    // Fallback DESFire Native Application IDs
    const desfireApps = [
      [0x01, 0x00, 0x00],
      [0x00, 0x00, 0x01],
      [0x46, 0x4C, 0x5A],
    ];
    for (final appId in desfireApps) {
      final selDf = await NfcApduHelper.sendAuto(
        isoDep,
        [0x90, 0x5A, 0x00, 0x00, 0x03, ...appId, 0x00],
        trace: trace,
        label: 'Flazz-DF-${NfcApduHelper.listToHex(appId)}',
      );
      if (NfcApduHelper.isDesfire9100(selDf)) {
        for (int fileNo = 0; fileNo <= 2; fileNo++) {
          final valRes = await NfcApduHelper.sendAuto(
            isoDep,
            [0x90, 0x6C, 0x00, 0x00, 0x01, fileNo, 0x00],
            trace: trace,
            label: 'Flazz-DF-Val-$fileNo',
          );
          if (NfcApduHelper.isDesfire9100(valRes) && valRes.length >= 6) {
            final bal = NfcApduHelper.leInt4(valRes, 0);
            if (bal >= 0 && bal <= 20000000) {
              return NfcCardInfo(
                cardNumber: NfcApduHelper.bytesToHex(isoDep.identifier),
                provider: EWalletCardProvider.bcaFlazz,
                balance: bal,
                lastScannedAt: DateTime.now(),
              );
            }
          }
        }
      }
    }

    return null;
  }

  Future<NfcCardInfo?> _probeSelectedApplet(
    IsoDep isoDep,
    List<String> trace,
    String tag,
  ) async {
    final responses = <Uint8List>[];
    int? balance;

    // 1. Cek GET BALANCE (80 5C dengan P2 = 02, 01, 00)
    for (final p2 in [0x02, 0x01, 0x00]) {
      final res = await NfcApduHelper.sendAuto(
        isoDep,
        [0x80, 0x5C, 0x00, p2, 0x04],
        trace: trace,
        label: 'Flazz-$tag-5C-0$p2',
      );
      responses.add(res);
      balance ??= _extractFlazzBalance(res);
    }

    // 2. Cek READ PURSE (80 32 00 00 00) — standar BCA Flazz Gen 1
    final purse = await NfcApduHelper.sendAuto(
      isoDep,
      [0x80, 0x32, 0x00, 0x00, 0x00],
      trace: trace,
      label: 'Flazz-$tag-32',
    );
    responses.add(purse);
    balance ??= _extractFlazzBalance(purse);

    // 3. Baca file binary / record untuk nomor kartu (5264 xxxx xxxx xxxx)
    for (final p1 in [0x00, 0x81, 0x82]) {
      final bin = await NfcApduHelper.sendAuto(
        isoDep,
        [0x00, 0xB0, p1, 0x00, 0x00],
        trace: trace,
        label: 'Flazz-$tag-B0-${NfcApduHelper.bHex(p1)}',
      );
      responses.add(bin);
    }

    for (final p2 in [0x0C, 0x14]) {
      final rec = await NfcApduHelper.sendAuto(
        isoDep,
        [0x00, 0xB2, 0x01, p2, 0x00],
        trace: trace,
        label: 'Flazz-$tag-B2-${NfcApduHelper.bHex(p2)}',
      );
      responses.add(rec);
    }

    final numProp = await NfcApduHelper.sendAuto(
      isoDep,
      [0x80, 0xB0, 0x00, 0x00, 0x10],
      trace: trace,
      label: 'Flazz-$tag-80B0',
    );
    responses.add(numProp);

    if (balance == null) return null;

    final cardNumber = _find16DigitCardNumber(responses) ??
        NfcApduHelper.bytesToHex(isoDep.identifier);

    return NfcCardInfo(
      cardNumber: cardNumber,
      provider: EWalletCardProvider.bcaFlazz,
      balance: balance,
      lastScannedAt: DateTime.now(),
    );
  }

  int? _extractFlazzBalance(Uint8List res) {
    if (!NfcApduHelper.isAnyOk(res) || res.length < 5) return null;
    final payloadLen = res.length - 2;
    if (payloadLen >= 4) {
      final be4 = NfcApduHelper.beInt4(res, 0);
      if (be4 >= 0 && be4 <= 20000000) return be4;
      final le4 = NfcApduHelper.leInt4(res, 0);
      if (le4 >= 0 && le4 <= 20000000) return le4;
    }
    if (payloadLen >= 3) {
      final be3 = NfcApduHelper.beInt3(res, 0);
      if (be3 >= 0 && be3 <= 16777215) return be3;
    }
    return null;
  }

  String? _find16DigitCardNumber(List<Uint8List> responses) {
    for (final res in responses) {
      if (!NfcApduHelper.isAnyOk(res) || res.length < 10) continue;
      final body = res.sublist(0, res.length - 2);
      final hex = body.map(NfcApduHelper.bHex).join();

      // BIN standar kartu BCA Flazz diawali 5264
      final bcaMatch = RegExp(r'(5264\d{12})').firstMatch(hex);
      if (bcaMatch != null) {
        final s = bcaMatch.group(1)!;
        return '${s.substring(0, 4)} ${s.substring(4, 8)} ${s.substring(8, 12)} ${s.substring(12, 16)}';
      }

      final any16 = RegExp(r'(\d{16})').firstMatch(hex);
      if (any16 != null) {
        final s = any16.group(1)!;
        return '${s.substring(0, 4)} ${s.substring(4, 8)} ${s.substring(8, 12)} ${s.substring(12, 16)}';
      }
    }
    return null;
  }
}