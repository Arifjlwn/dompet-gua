import 'dart:typed_data';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/platform_tags.dart';
import '../../models/nfc_card_models.dart';
import '../nfc_apdu_helper.dart';
import 'nfc_card_parser.dart';

class BcaFlazzParser implements NfcCardParser {
  @override
  String get parserName => 'BCA Flazz';

  @override
  Future<NfcCardInfo?> tryParse(NfcTag tag, List<String> trace) async {
    final isoDep = IsoDep.from(tag);
    if (isoDep == null) return null;

    // 1. Flazz Gen 2 Standard ISO-DEP AID (A0 00 00 06 14 04 46 6C 61 7A 7A)
    final selGen2 = await NfcApduHelper.sendAuto(
      isoDep,
      [
        0x00, 0xA4, 0x04, 0x00, 0x0B,
        0xA0, 0x00, 0x00, 0x06, 0x14, 0x04, 0x46, 0x6C, 0x61, 0x7A, 0x7A,
      ],
      trace: trace,
      label: 'Flazz-AID-Gen2',
    );
    if (NfcApduHelper.isAnyOk(selGen2)) {
      final res = await _probeFlazzBalance(isoDep, trace, 'Gen2');
      if (res != null) return res;
    }

    // 2. Flazz Gen 1 / Legacy AID (A0 00 00 00 18 43 4D 00 01 00 01)
    final selGen1 = await NfcApduHelper.sendAuto(
      isoDep,
      [
        0x00, 0xA4, 0x04, 0x00, 0x0B,
        0xA0, 0x00, 0x00, 0x00, 0x18, 0x43, 0x4D, 0x00, 0x01, 0x00, 0x01,
      ],
      trace: trace,
      label: 'Flazz-AID-Gen1',
    );
    if (NfcApduHelper.isAnyOk(selGen1)) {
      final res = await _probeFlazzBalance(isoDep, trace, 'Gen1');
      if (res != null) return res;
    }

    // 3. Flazz DESFire Native Application IDs (010000 / 000001 / 464C5A)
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
                cardNumber: await _readFlazzCardNumber(isoDep, trace),
                provider: EWalletCardProvider.bcaFlazz,
                balance: bal,
                lastScannedAt: DateTime.now(),
              );
            }
          }
        }
      }
    }

    // 4. Direct Proprietary Flazz APDU tanpa SELECT AID
    final direct32 = await NfcApduHelper.sendAuto(
      isoDep,
      [0x80, 0x32, 0x00, 0x00, 0x04],
      trace: trace,
      label: 'Flazz-Direct-32',
    );
    final balDirect32 = _extractFlazzBalance(direct32);
    if (balDirect32 != null) {
      return NfcCardInfo(
        cardNumber: await _readFlazzCardNumber(isoDep, trace),
        provider: EWalletCardProvider.bcaFlazz,
        balance: balDirect32,
        lastScannedAt: DateTime.now(),
      );
    }

    return null;
  }

  Future<NfcCardInfo?> _probeFlazzBalance(
    IsoDep isoDep,
    List<String> trace,
    String tag,
  ) async {
    final bal5C = await NfcApduHelper.sendAuto(
      isoDep,
      [0x80, 0x5C, 0x00, 0x02, 0x04],
      trace: trace,
      label: 'Flazz-$tag-5C',
    );
    final parsed5C = _extractFlazzBalance(bal5C);
    if (parsed5C != null) {
      return NfcCardInfo(
        cardNumber: await _readFlazzCardNumber(isoDep, trace),
        provider: EWalletCardProvider.bcaFlazz,
        balance: parsed5C,
        lastScannedAt: DateTime.now(),
      );
    }

    final bal32 = await NfcApduHelper.sendAuto(
      isoDep,
      [0x80, 0x32, 0x00, 0x00, 0x04],
      trace: trace,
      label: 'Flazz-$tag-32',
    );
    final parsed32 = _extractFlazzBalance(bal32);
    if (parsed32 != null) {
      return NfcCardInfo(
        cardNumber: await _readFlazzCardNumber(isoDep, trace),
        provider: EWalletCardProvider.bcaFlazz,
        balance: parsed32,
        lastScannedAt: DateTime.now(),
      );
    }

    return null;
  }

  int? _extractFlazzBalance(Uint8List res) {
    if (!NfcApduHelper.isAnyOk(res) || res.length < 5) return null;
    final payloadLen = res.length - 2;
    if (payloadLen >= 4) {
      final be4 = NfcApduHelper.beInt4(res, 0);
      if (be4 >= 0 && be4 <= 20000000) return be4;
    }
    if (payloadLen >= 3) {
      final be3 = NfcApduHelper.beInt3(res, 0);
      if (be3 >= 0 && be3 <= 16777215) return be3;
    }
    return null;
  }

  Future<String> _readFlazzCardNumber(
    IsoDep isoDep,
    List<String> trace,
  ) async {
    final num80B0 = await NfcApduHelper.sendAuto(
      isoDep,
      [0x80, 0xB0, 0x00, 0x00, 0x10],
      trace: trace,
      label: 'Flazz-Num-80B0',
    );
    if (NfcApduHelper.isAnyOk(num80B0) && num80B0.length >= 10) {
      return NfcApduHelper.bcdToCardNumber(num80B0.sublist(0, 8));
    }

    final num00B0 = await NfcApduHelper.sendAuto(
      isoDep,
      [0x00, 0xB0, 0x81, 0x00, 0x10],
      trace: trace,
      label: 'Flazz-Num-00B0',
    );
    if (NfcApduHelper.isAnyOk(num00B0) && num00B0.length >= 10) {
      return NfcApduHelper.bcdToCardNumber(num00B0.sublist(0, 8));
    }

    return NfcApduHelper.bytesToHex(isoDep.identifier);
  }
}