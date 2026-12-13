import '../../features/nfc/models/nfc_card_models.dart';
import '../../features/nfc/services/nfc_card_reader_service.dart';

class NfcCardResult {
  final String cardType;
  final int balance;
  const NfcCardResult({required this.cardType, required this.balance});
}

class NfcCardReader {
  static final NfcCardReaderService _service = NfcCardReaderService();

  static Future<bool> isAvailable() => _service.isHardwareAvailable();

  static Future<void> startScan({
    required void Function(NfcCardResult result) onSuccess,
    required void Function(String message) onError,
  }) async {
    await _service.startScan(
      onResult: (res) {
        if (res.card != null) {
          onSuccess(
            NfcCardResult(
              cardType: res.card!.provider.displayName,
              balance: res.card!.balance,
            ),
          );
        } else {
          onError(res.errorMessage ?? 'Kartu NFC tidak dikenali.');
        }
      },
    );
  }

  static Future<void> stopScan() => _service.stopScan();
}