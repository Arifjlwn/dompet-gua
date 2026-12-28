import 'dart:typed_data';

import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/platform_tags.dart';

class NfcApduHelper {
  static const int maxCardBalance = 2000000;

  static String bHex(int v) =>
      (v & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase();

  static String bytesToHex(Uint8List bytes) => bytes.map(bHex).join(' ');

  static String listToHex(List<int> bytes) => bytes.map(bHex).join(' ');

  static bool isOk9000(Uint8List res) =>
      res.length >= 2 &&
      res[res.length - 2] == 0x90 &&
      res[res.length - 1] == 0x00;

  static bool isDesfire9100(Uint8List res) =>
      res.length >= 2 &&
      res[res.length - 2] == 0x91 &&
      res[res.length - 1] == 0x00;

  static bool isAnyOk(Uint8List res) => isOk9000(res) || isDesfire9100(res);

  static bool isInsNotSupported6D00(Uint8List res) =>
      res.length >= 2 &&
      res[res.length - 2] == 0x6D &&
      res[res.length - 1] == 0x00;

  static bool isNonZeroOkData(Uint8List res, {int minPayload = 4}) {
    if (!isAnyOk(res) || res.length < minPayload + 2) return false;
    final body = res.sublist(0, res.length - 2);
    return !body.every((b) => b == 0x00 || b == 0xFF);
  }

  static Future<Uint8List> sendRaw(IsoDep isoDep, List<int> apdu) async {
    try {
      return await isoDep.transceive(data: Uint8List.fromList(apdu));
    } catch (e) {
      return Uint8List(0);
    }
  }

  static Future<Uint8List> sendAuto(
    IsoDep isoDep,
    List<int> apdu, {
    List<String>? trace,
    String? label,
  }) async {
    var res = await sendRaw(isoDep, apdu);
    // Hanya ubah Le untuk APDU Case 2 (len=5) atau Case 4 pendek (len=6+Lc).
    final hasLeByte =
        apdu.length == 5 ||
        (apdu.length > 5 && apdu[4] > 0 && apdu.length == 6 + apdu[4]);
    if (res.length >= 2 && res[res.length - 2] == 0x6C && hasLeByte) {
      final retry = List<int>.from(apdu);
      retry[retry.length - 1] = res[res.length - 1];
      res = await sendRaw(isoDep, retry);
    }
    if (res.length >= 2 && res[res.length - 2] == 0x61) {
      final len = res[res.length - 1];
      res = await sendRaw(isoDep, [0x00, 0xC0, 0x00, 0x00, len]);
    }
    if (trace != null) {
      final tag = label ?? 'APDU';
      final rx = res.isEmpty ? 'ERR/EMPTY' : bytesToHex(res);
      trace.add('[$tag] TX: ${listToHex(apdu)} -> RX: $rx');
    }
    return res;
  }

  static int leInt4(Uint8List b, int offset) =>
      (b[offset] & 0xFF) |
      ((b[offset + 1] & 0xFF) << 8) |
      ((b[offset + 2] & 0xFF) << 16) |
      ((b[offset + 3] & 0xFF) << 24);

  static int beInt4(Uint8List b, int offset) =>
      ((b[offset] & 0xFF) << 24) |
      ((b[offset + 1] & 0xFF) << 16) |
      ((b[offset + 2] & 0xFF) << 8) |
      (b[offset + 3] & 0xFF);

  static int beInt3(Uint8List b, int offset) =>
      ((b[offset] & 0xFF) << 16) |
      ((b[offset + 1] & 0xFF) << 8) |
      (b[offset + 2] & 0xFF);

  static int bcdByte(int b) {
    final hi = (b >> 4) & 0x0F;
    final lo = b & 0x0F;
    if (hi > 9 || lo > 9) return -1;
    return hi * 10 + lo;
  }

  static String bcdToCardNumber(Uint8List bytes) {
    final hex = bytes.map(bHex).join();
    final digits = hex.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 16) return hex;
    final s = digits.substring(0, 16);
    return '${s.substring(0, 4)} ${s.substring(4, 8)} ${s.substring(8, 12)} ${s.substring(12, 16)}';
  }

  static String buildTagHeader(NfcTag tag) {
    final lines = <String>[
      '=== DOMPETGUA NFC DIAGNOSTIC ===',
      'Time: ${DateTime.now().toIso8601String()}',
    ];

    final nfcA = NfcA.from(tag);
    if (nfcA != null) {
      lines.add('NfcA UID: ${bytesToHex(nfcA.identifier)}');
      lines.add('ATQA: ${bytesToHex(nfcA.atqa)} | SAK: 0x${bHex(nfcA.sak)}');
    }

    final nfcB = NfcB.from(tag);
    if (nfcB != null) {
      lines.add('NfcB UID: ${bytesToHex(nfcB.identifier)}');
      lines.add('AppData: ${bytesToHex(nfcB.applicationData)}');
    }

    final isoDep = IsoDep.from(tag);
    if (isoDep != null) {
      lines.add('IsoDep UID: ${bytesToHex(isoDep.identifier)}');
      if (isoDep.historicalBytes != null &&
          isoDep.historicalBytes!.isNotEmpty) {
        lines.add('HistoricalBytes: ${bytesToHex(isoDep.historicalBytes!)}');
      }
      if (isoDep.hiLayerResponse != null &&
          isoDep.hiLayerResponse!.isNotEmpty) {
        lines.add('HiLayerResp: ${bytesToHex(isoDep.hiLayerResponse!)}');
      }
    }

    final nfcF = NfcF.from(tag);
    if (nfcF != null) {
      lines.add('NfcF IDm: ${bytesToHex(nfcF.identifier)}');
      lines.add('SystemCode: ${bytesToHex(nfcF.systemCode)}');
    }

    final mifare = MifareClassic.from(tag);
    if (mifare != null) {
      lines.add(
        'MifareClassic: sectors=${mifare.sectorCount}, blocks=${mifare.blockCount}',
      );
    }

    return lines.join('\n');
  }
}
