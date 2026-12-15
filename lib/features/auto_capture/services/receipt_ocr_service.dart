import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import '../../wallets/models/wallet_model.dart';
import '../models/captured_tx_candidate.dart';
import 'bank_notification_parser.dart';

class ReceiptOcrResult {
  final CapturedTxCandidate? candidate;
  final String? errorMessage;

  const ReceiptOcrResult({this.candidate, this.errorMessage});
}

class ReceiptOcrService {
  static Future<ReceiptOcrResult> pickAndParse({
    required ImageSource source,
    required List<WalletModel> wallets,
  }) async {
    if (kIsWeb) {
      return const ReceiptOcrResult(
        errorMessage: 'Scan struk OCR hanya aktif di aplikasi Android.',
      );
    }

    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(
        source: source,
        imageQuality: 90,
        maxWidth: 1600,
      );
      if (file == null) {
        return const ReceiptOcrResult();
      }

      final inputImage = InputImage.fromFilePath(file.path);
      final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
      try {
        final recognized = await recognizer.processImage(inputImage);
        final rawText = recognized.text.trim();
        if (rawText.isEmpty) {
          return const ReceiptOcrResult(
            errorMessage:
                'Teks tidak terbaca pada gambar. Coba foto yang lebih jelas.',
          );
        }

        final candidate = BankNotificationParser.parseReceiptOcrText(
          rawText,
          wallets: wallets,
        );
        if (candidate == null) {
          return const ReceiptOcrResult(
            errorMessage: 'Nominal transaksi tidak ditemukan pada gambar.',
          );
        }
        return ReceiptOcrResult(candidate: candidate);
      } finally {
        await recognizer.close();
      }
    } catch (e) {
      return ReceiptOcrResult(errorMessage: 'Gagal memindai gambar: $e');
    }
  }
}