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

  static String _toHex(Uint8List bytes) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase()).join(' ');

  static bool _isOk(Uint8List resp) =>
      resp.length >= 2 &&
      resp[resp.length - 2] == 0x90 &&
      resp[resp.length - 1] == 0x00;

  static int _parseLittleEndian4(Uint8List data) =>
      (data[0] & 0xFF) |
      ((data[1] & 0xFF) << 8) |
      ((data[2] & 0xFF) << 16) |
      ((data[3] & 0xFF) << 24);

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
            final mifare = MifareClassic.from(tag);
            await NfcManager.instance.stopSession();
            if (mifare != null) {
              onError('Kartu Mifare Classic (Non-IsoDep). Silakan input saldo manual.');
            } else {
              onError('Tag NFC terdeteksi, namun bukan kartu pembayaran IsoDep.');
            }
            return;
          }

          // 1A. Mandiri e-Money / Indomaret Gen Baru (SELECT AID 00..01 lalu GET BALANCE 00 B5)
          final emoneySelect = await isoDep.transceive(
            data: Uint8List.fromList([
              0x00, 0xA4, 0x04, 0x00, 0x08,
              0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x01,
            ]),
          );
          if (_isOk(emoneySelect)) {
            final emoneyBal = await isoDep.transceive(
              data: Uint8List.fromList([0x00, 0xB5, 0x00, 0x00, 0x0A]),
            );
            if (_isOk(emoneyBal) && emoneyBal.length >= 6) {
              await NfcManager.instance.stopSession();
              onSuccess(NfcCardResult(
                cardType: 'Mandiri e-Money',
                balance: _parseLittleEndian4(emoneyBal),
              ));
              return;
            }
          }

          // 1B. Mandiri e-Money Gen Lama (Langsung 00 B5 tanpa SELECT AID)
          final emoneyLegacy = await isoDep.transceive(
            data: Uint8List.fromList([0x00, 0xB5, 0x00, 0x00, 0x0A]),
          );
          if (_isOk(emoneyLegacy) && emoneyLegacy.length >= 6) {
            await NfcManager.instance.stopSession();
            onSuccess(NfcCardResult(
              cardType: 'Mandiri e-Money',
              balance: _parseLittleEndian4(emoneyLegacy),
            ));
            return;
          }

          // 2. BCA Flazz Gen 1 & Gen 2
          final flazzSelect = await isoDep.transceive(
            data: Uint8List.fromList([
              0x00, 0xA4, 0x04, 0x00, 0x0B,
              0xA0, 0x00, 0x00, 0x00, 0x18, 0x43, 0x4D, 0x00, 0x01, 0x00, 0x01,
            ]),
          );
          if (_isOk(flazzSelect)) {
            final flazzBal = await isoDep.transceive(
              data: Uint8List.fromList([0x80, 0x32, 0x00, 0x00, 0x04]),
            );
            if (_isOk(flazzBal) && flazzBal.length >= 5) {
              final bal = ((flazzBal[0] & 0xFF) << 16) |
                  ((flazzBal[1] & 0xFF) << 8) |
                  (flazzBal[2] & 0xFF);
              await NfcManager.instance.stopSession();
              onSuccess(NfcCardResult(cardType: 'BCA Flazz', balance: bal));
              return;
            }
          }

          // 3. BNI TapCash
          final tapCashSelect = await isoDep.transceive(
            data: Uint8List.fromList([
              0x00, 0xA4, 0x04, 0x00, 0x08,
              0xA0, 0x00, 0x42, 0x4E, 0x49, 0x10, 0x00, 0x01,
            ]),
          );
          if (_isOk(tapCashSelect)) {
            final tcBal = await isoDep.transceive(
              data: Uint8List.fromList([0x90, 0x32, 0x03, 0x00, 0x00]),
            );
            if (tcBal.length >= 6 &&
                tcBal[tcBal.length - 2] == 0x91 &&
                tcBal[tcBal.length - 1] == 0x00) {
              final bal = ((tcBal[0] & 0xFF) << 16) |
                  ((tcBal[1] & 0xFF) << 8) |
                  (tcBal[2] & 0xFF);
              await NfcManager.instance.stopSession();
              onSuccess(NfcCardResult(cardType: 'BNI TapCash', balance: bal));
              return;
            }
          }

          // 4. BRI Brizzi
          final brizziSelect = await isoDep.transceive(
            data: Uint8List.fromList([
              0x00, 0xA4, 0x04, 0x00, 0x07,
              0xA0, 0x00, 0x00, 0x00, 0x01, 0x00, 0x01,
            ]),
          );
          if (_isOk(brizziSelect)) {
            final brizziBal = await isoDep.transceive(
              data: Uint8List.fromList([0x00, 0xB2, 0x01, 0x0C, 0x00]),
            );
            if (_isOk(brizziBal) && brizziBal.length >= 6) {
              final bal = ((brizziBal[0] & 0xFF) << 16) |
                  ((brizziBal[1] & 0xFF) << 8) |
                  (brizziBal[2] & 0xFF);
              await NfcManager.instance.stopSession();
              onSuccess(NfcCardResult(cardType: 'BRI Brizzi', balance: bal));
              return;
            }
          }

          // 5. KMT KRL / JakLingko
          final kmtResp = await isoDep.transceive(
            data: Uint8List.fromList([0x00, 0xB0, 0x81, 0x00, 0x10]),
          );
          if (_isOk(kmtResp) && kmtResp.length >= 6) {
            await NfcManager.instance.stopSession();
            onSuccess(NfcCardResult(
              cardType: 'KMT / JakLingko',
              balance: _parseLittleEndian4(kmtResp),
            ));
            return;
          }

          await NfcManager.instance.stopSession();
          final hist = isoDep.historicalBytes != null
              ? _toHex(isoDep.historicalBytes!)
              : 'none';
          onError(
            'Kartu IsoDep belum dikenali (Hist: $hist | Sel: ${_toHex(emoneySelect)} | Resp: ${_toHex(emoneyLegacy)}).',
          );
        } catch (e) {
          await NfcManager.instance.stopSession();
          onError('Gagal membaca chip kartu: $e');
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