import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/platform_tags.dart';

import '../../models/nfc_card_models.dart';
import '../nfc_apdu_helper.dart';
import 'nfc_card_parser.dart';

class BniTapCashParser implements NfcCardParser {
  @override
  String get parserName => 'BNI TapCash';

  @override
  Future<NfcCardInfo?> tryParse(NfcTag tag, List<String> trace) async {
    final isoDep = IsoDep.from(tag);
    if (isoDep == null) return null;

    final sel = await NfcApduHelper.sendAuto(
      isoDep,
      [
        0x00,
        0xA4,
        0x04,
        0x00,
        0x08,
        0xA0,
        0x00,
        0x42,
        0x4E,
        0x49,
        0x10,
        0x00,
        0x01,
      ],
      trace: trace,
      label: 'TapCash-AID',
    );
    if (!NfcApduHelper.isAnyOk(sel)) return null;

    final purse = await NfcApduHelper.sendAuto(
      isoDep,
      [0x90, 0x32, 0x03, 0x00, 0x00],
      trace: trace,
      label: 'TapCash-Purse',
    );
    if (!NfcApduHelper.isAnyOk(purse) || purse.length < 18) return null;

    final balance = NfcApduHelper.beInt4(purse, 2);
    if (balance < 0 || balance > NfcApduHelper.maxCardBalance) return null;

    return NfcCardInfo(
      cardNumber: NfcApduHelper.bcdToCardNumber(purse.sublist(8, 16)),
      provider: EWalletCardProvider.bniTapCash,
      balance: balance,
      lastScannedAt: DateTime.now(),
    );
  }
}
