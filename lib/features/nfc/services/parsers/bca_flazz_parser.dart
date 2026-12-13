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
    'Gemplus-8001': [
      0xA0, 0x00, 0x00, 0x00, 0x18, 0x0F, 0x00, 0x00, 0x01, 0x80, 0x01,
    ],
    'Gemplus-6342-12': [
      0xA0, 0x00, 0x00, 0x00, 0x18, 0x0F, 0x00, 0x00, 0x01, 0x63, 0x42, 0x00,
    ],
    'Gemplus-6342-11': [
      0xA0, 0x00, 0x00, 0x00, 0x18, 0x0F, 0x00, 0x00, 0x01, 0x63, 0x42,
    ],
    'Gen2-ASCII': [
      0xA0, 0x00, 0x00, 0x06, 0x14, 0x04, 0x46, 0x6C, 0x61, 0x7A, 0x7A,
    ],
    'NSICCS': [
      0xA0, 0x00, 0x00, 0x06, 0x02, 0x10, 0x10,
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

    return null;
  }

  Future<NfcCardInfo?> _probeSelectedApplet(
    IsoDep isoDep,
    List<String> trace,
    String tag,
  ) async {
    // 1. Baca EF 01 untuk header "BCA" + 16 digit nomor kartu dari Track 2
    final ef01 = await NfcApduHelper.sendAuto(
      isoDep,
      [0x00, 0xB0, 0x81, 0x00, 0x00],
      trace: trace,
      label: 'Flazz-$tag-EF01',
    );
    final isBcaHeader = ef01.length >= 5 &&
        ef01[0] == 0x42 &&
        ef01[1] == 0x43 &&
        ef01[2] == 0x41;

    int? balance;

    // 2. Primary Balance: Gemplus Purse Inquiry (80 32 00 03) -> 4-byte BE balance + 2-byte counter
    final purseRes = await NfcApduHelper.sendAuto(
      isoDep,
      [0x80, 0x32, 0x00, 0x03, 0x04, 0x00, 0x00, 0x00, 0x00],
      trace: trace,
      label: 'Flazz-$tag-Purse8032',
    );
    if (NfcApduHelper.isAnyOk(purseRes) && purseRes.length >= 6) {
      final liveBal = NfcApduHelper.beInt4(purseRes, 0);
      if (liveBal >= 0 && liveBal <= 20000000) {
        balance = liveBal;
      }
    }

    // 3. Fallback Gen 2 / NSICCS: GET BALANCE (80 5C)
    if (balance == null) {
      for (final p2 in [0x02, 0x01, 0x00]) {
        final res5C = await NfcApduHelper.sendAuto(
          isoDep,
          [0x80, 0x5C, 0x00, p2, 0x04],
          trace: trace,
          label: 'Flazz-$tag-5C-0$p2',
        );
        if (NfcApduHelper.isAnyOk(res5C) && res5C.length >= 6) {
          final be4 = NfcApduHelper.beInt4(res5C, 0);
          if (be4 >= 0 && be4 <= 20000000) {
            balance = be4;
            break;
          }
        }
      }
    }

    // 4. Fallback Legacy Gen 1: EF 04 / EF 05 Cyclic Purse Slots
    if (balance == null) {
      final ef04 = await NfcApduHelper.sendAuto(
        isoDep,
        [0x00, 0xB0, 0x84, 0x00, 0x00],
        trace: trace,
        label: 'Flazz-$tag-EF04',
      );
      balance = _parseLegacyCyclicPurse(ef04);
    }

    if (balance == null) {
      final ef05 = await NfcApduHelper.sendAuto(
        isoDep,
        [0x00, 0xB0, 0x85, 0x00, 0x00],
        trace: trace,
        label: 'Flazz-$tag-EF05',
      );
      balance = _parseLegacyCyclicPurse(ef05);
    }

    if (balance == null && !isBcaHeader) return null;

    final cardNumber = _extractCardNumberFromEf01(ef01) ??
        NfcApduHelper.bytesToHex(isoDep.identifier);

    return NfcCardInfo(
      cardNumber: cardNumber,
      provider: EWalletCardProvider.bcaFlazz,
      balance: balance ?? 0,
      lastScannedAt: DateTime.now(),
    );
  }

  int? _parseLegacyCyclicPurse(Uint8List res) {
    if (!NfcApduHelper.isAnyOk(res) || res.length < 26) return null;
    final body = res.sublist(0, res.length - 2);

    int bestSeq = -1;
    int? bestBalance;

    for (int offset = 0; offset + 24 <= body.length; offset += 60) {
      final hasIdrCurrency =
          body[offset + 9] == 0x03 && body[offset + 10] == 0x60;
      if (!hasIdrCurrency) continue;

      final bal = NfcApduHelper.beInt3(body, offset + 6);
      final seq = NfcApduHelper.beInt3(body, offset + 20);
      if (bal >= 0 && bal <= 20000000 && seq >= bestSeq) {
        bestSeq = seq;
        bestBalance = bal;
      }
    }

    return bestBalance;
  }

  String? _extractCardNumberFromEf01(Uint8List ef01) {
    if (!NfcApduHelper.isAnyOk(ef01) || ef01.length < 16) return null;
    final body = ef01.sublist(0, ef01.length - 2);

    final ascii = String.fromCharCodes(
      body.map((b) => (b >= 32 && b <= 126) ? b : 32),
    );
    final track2 = RegExp(r';(\d{16})=').firstMatch(ascii);
    if (track2 != null) {
      final s = track2.group(1)!;
      return '${s.substring(0, 4)} ${s.substring(4, 8)} ${s.substring(8, 12)} ${s.substring(12, 16)}';
    }

    final any16Ascii = RegExp(r'(\d{16})').firstMatch(ascii);
    if (any16Ascii != null) {
      final s = any16Ascii.group(1)!;
      return '${s.substring(0, 4)} ${s.substring(4, 8)} ${s.substring(8, 12)} ${s.substring(12, 16)}';
    }

    return null;
  }
}