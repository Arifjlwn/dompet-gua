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
    // 1. Baca EF 01 (00 B0 81 00 00) yang berisi header "BCA" + Track 2 nomor kartu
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

    // 2. Probe READ PURSE (80 32) dengan variasi Le spesifik (0x04, 0x03, 0x08, 0x10, 0x20)
    for (final le in [0x04, 0x03, 0x08, 0x10, 0x20]) {
      final res32 = await NfcApduHelper.sendAuto(
        isoDep,
        [0x80, 0x32, 0x00, 0x00, le],
        trace: trace,
        label: 'Flazz-$tag-32-Le${NfcApduHelper.bHex(le)}',
      );
      balance = _extractFlazzBalance(res32);
      if (balance != null) break;
    }

    // 3. Fallback GET BALANCE (80 5C) untuk Flazz Gen 2
    if (balance == null) {
      for (final p2 in [0x02, 0x01, 0x00]) {
        final res5C = await NfcApduHelper.sendAuto(
          isoDep,
          [0x80, 0x5C, 0x00, p2, 0x04],
          trace: trace,
          label: 'Flazz-$tag-5C-0$p2',
        );
        balance = _extractFlazzBalance(res5C);
        if (balance != null) break;
      }
    }

    // 4. Fallback baca SFI 3..6 atau record purse jika 80 32 belum mengembalikan saldo
    if (balance == null) {
      for (final sfi in [0x83, 0x84, 0x85, 0x86]) {
        final bin = await NfcApduHelper.sendAuto(
          isoDep,
          [0x00, 0xB0, sfi, 0x00, 0x00],
          trace: trace,
          label: 'Flazz-$tag-B0-${NfcApduHelper.bHex(sfi)}',
        );
        balance = _extractFlazzBalance(bin);
        if (balance != null) break;
      }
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

  int? _extractFlazzBalance(Uint8List res) {
    if (!NfcApduHelper.isAnyOk(res) || res.length < 5) return null;
    final payloadLen = res.length - 2;
    if (payloadLen >= 4) {
      final be4 = NfcApduHelper.beInt4(res, 0);
      if (be4 >= 0 && be4 <= 20000000) return be4;
      final be3 = NfcApduHelper.beInt3(res, 0);
      if (be3 >= 0 && be3 <= 16777215) return be3;
    }
    if (payloadLen == 3) {
      final be3 = NfcApduHelper.beInt3(res, 0);
      if (be3 >= 0 && be3 <= 16777215) return be3;
    }
    return null;
  }

  String? _extractCardNumberFromEf01(Uint8List ef01) {
    if (!NfcApduHelper.isAnyOk(ef01) || ef01.length < 16) return null;
    final body = ef01.sublist(0, ef01.length - 2);

    // Cari Track 2 ASCII ";0145201702913617=..."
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