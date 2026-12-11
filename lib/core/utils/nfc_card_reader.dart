import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/platform_tags.dart';

class NfcCardResult {
  final String cardType;
  final int balance;
  const NfcCardResult({required this.cardType, required this.balance});
}

class NfcCardReader {
  static Future<bool> isAvailable() async {
    if (kIsWeb) return false;
    return NfcManager.instance.isAvailable();
  }

  static Future<void> startScan({
    required void Function(NfcCardResult result) onSuccess,
    required void Function(String message) onError,
  }) async {
    if (!await isAvailable()) {
      onError('NFC tidak tersedia atau belum diaktifkan di perangkat ini.');
      return;
    }

    await NfcManager.instance.startSession(
      onDiscovered: (NfcTag tag) async {
        try {
          final isoDep = IsoDep.from(tag);
          if (isoDep == null) {
            await NfcManager.instance.stopSession();
            onError('Kartu tidak didukung. Gunakan e-Money, Flazz, TapCash, atau Brizzi.');
            return;
          }

          // Cek Saldo Mandiri e-Money (APDU Get Balance)
          final emoneyResp = await isoDep.transceive(
            data: Uint8List.fromList([0x00, 0xB5, 0x00, 0x00, 0x0A]),
          );
          if (emoneyResp.length >= 6 &&
              emoneyResp[emoneyResp.length - 2] == 0x90 &&
              emoneyResp[emoneyResp.length - 1] == 0x00) {
            final bal = (emoneyResp[0] & 0xFF) |
                ((emoneyResp[1] & 0xFF) << 8) |
                ((emoneyResp[2] & 0xFF) << 16) |
                ((emoneyResp[3] & 0xFF) << 24);
            await NfcManager.instance.stopSession();
            onSuccess(NfcCardResult(cardType: 'Mandiri e-Money', balance: bal));
            return;
          }

          // Select BCA Flazz AID & Read Balance
          final flazzSelect = await isoDep.transceive(
            data: Uint8List.fromList([
              0x00, 0xA4, 0x04, 0x00, 0x0B,
              0xA0, 0x00, 0x00, 0x00, 0x18, 0x43, 0x4D, 0x00, 0x01, 0x00, 0x01,
            ]),
          );
          if (flazzSelect.length >= 2 &&
              flazzSelect[flazzSelect.length - 2] == 0x90) {
            final flazzBal = await isoDep.transceive(
              data: Uint8List.fromList([0x80, 0x32, 0x00, 0x00, 0x04]),
            );
            if (flazzBal.length >= 6) {
              final bal = ((flazzBal[0] & 0xFF) << 16) |
                  ((flazzBal[1] & 0xFF) << 8) |
                  (flazzBal[2] & 0xFF);
              await NfcManager.instance.stopSession();
              onSuccess(NfcCardResult(cardType: 'BCA Flazz', balance: bal));
              return;
            }
          }

          await NfcManager.instance.stopSession();
          onError('Format kartu belum dikenali. Input saldo manual di kolom bawah.');
        } catch (e) {
          await NfcManager.instance.stopSession();
          onError('Gagal membaca kartu: tempelkan kartu lebih stabil di belakang HP.');
        }
      },
    );
  }

  static Future<void> stopScan() async {
    if (!kIsWeb) {
      await NfcManager.instance.stopSession();
    }
  }
}