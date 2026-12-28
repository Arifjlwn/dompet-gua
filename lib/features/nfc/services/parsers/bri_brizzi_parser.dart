import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/platform_tags.dart';

import '../../models/nfc_card_models.dart';
import '../nfc_apdu_helper.dart';
import 'nfc_card_parser.dart';

class BriBrizziParser implements NfcCardParser {
  @override
  String get parserName => 'BRI Brizzi';

  @override
  Future<NfcCardInfo?> tryParse(NfcTag tag, List<String> trace) async {
    final isoDep = IsoDep.from(tag);
    if (isoDep == null) return null;

    var sel = await NfcApduHelper.sendAuto(
      isoDep,
      [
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
        0x02,
      ],
      trace: trace,
      label: 'Brizzi-AID11',
    );

    if (!NfcApduHelper.isAnyOk(sel)) {
      sel = await NfcApduHelper.sendAuto(
        isoDep,
        [
          0x00,
          0xA4,
          0x04,
          0x00,
          0x07,
          0xA0,
          0x00,
          0x00,
          0x00,
          0x01,
          0x00,
          0x01,
        ],
        trace: trace,
        label: 'Brizzi-AID7',
      );
      if (!NfcApduHelper.isAnyOk(sel)) return null;
    }

    final numRes = await NfcApduHelper.sendAuto(
      isoDep,
      [0x00, 0xB2, 0x01, 0x0C, 0x00],
      trace: trace,
      label: 'Brizzi-Rec1',
    );
    final balRes = await NfcApduHelper.sendAuto(
      isoDep,
      [0x00, 0xB2, 0x02, 0x0C, 0x00],
      trace: trace,
      label: 'Brizzi-Rec2',
    );
    if (!NfcApduHelper.isAnyOk(balRes) || balRes.length < 6) return null;

    final balance = NfcApduHelper.leInt4(balRes, 0);
    if (balance < 0 || balance > NfcApduHelper.maxCardBalance) return null;

    final cardNumber = NfcApduHelper.isAnyOk(numRes) && numRes.length >= 13
        ? NfcApduHelper.bcdToCardNumber(numRes.sublist(3, 11))
        : NfcApduHelper.bytesToHex(isoDep.identifier);

    return NfcCardInfo(
      cardNumber: cardNumber,
      provider: EWalletCardProvider.briBrizzi,
      balance: balance,
      lastScannedAt: DateTime.now(),
    );
  }
}
