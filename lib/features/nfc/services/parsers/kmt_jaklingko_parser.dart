import 'dart:typed_data';

import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/platform_tags.dart';

import '../../models/nfc_card_models.dart';
import '../nfc_apdu_helper.dart';
import 'nfc_card_parser.dart';

class KmtJaklingkoParser implements NfcCardParser {
  @override
  String get parserName => 'KMT KRL / JakLingko';

  @override
  Future<NfcCardInfo?> tryParse(NfcTag tag, List<String> trace) async {
    final nfcF = NfcF.from(tag);
    if (nfcF != null) {
      final idm = nfcF.identifier;
      if (idm.length >= 8) {
        final cmd = Uint8List.fromList([
          16,
          0x06,
          ...idm.sublist(0, 8),
          1,
          0x0F,
          0x09,
          1,
          0x80,
          0x00,
        ]);
        try {
          final res = await nfcF.transceive(data: cmd);
          trace.add(
            '[KMT-FeliCa] TX: ${NfcApduHelper.bytesToHex(cmd)} -> RX: ${NfcApduHelper.bytesToHex(res)}',
          );
          if (res.length >= 17 && res[10] == 0x00 && res[11] == 0x00) {
            final balance = NfcApduHelper.leInt4(res, 13);
            if (balance >= 0 && balance <= NfcApduHelper.maxCardBalance) {
              return NfcCardInfo(
                cardNumber: NfcApduHelper.bytesToHex(idm),
                provider: EWalletCardProvider.kmtKrl,
                balance: balance,
                lastScannedAt: DateTime.now(),
              );
            }
          }
        } catch (e) {
          trace.add('[KMT-FeliCa] Error: $e');
        }
      }
    }

    final isoDep = IsoDep.from(tag);
    if (isoDep != null) {
      final kmtResp = await NfcApduHelper.sendAuto(
        isoDep,
        [0x00, 0xB0, 0x81, 0x00, 0x10],
        trace: trace,
        label: 'JakLingko-Read',
      );
      if (NfcApduHelper.isAnyOk(kmtResp) && kmtResp.length >= 6) {
        // Lewati jika header diawali "BCA" (42 43 41)
        final isBca =
            kmtResp[0] == 0x42 && kmtResp[1] == 0x43 && kmtResp[2] == 0x41;
        if (isBca) return null;

        final bal = NfcApduHelper.leInt4(kmtResp, 0);
        if (bal >= 0 && bal <= NfcApduHelper.maxCardBalance) {
          return NfcCardInfo(
            cardNumber: NfcApduHelper.bytesToHex(isoDep.identifier),
            provider: EWalletCardProvider.jakLingko,
            balance: bal,
            lastScannedAt: DateTime.now(),
          );
        }
      }
    }

    return null;
  }
}
