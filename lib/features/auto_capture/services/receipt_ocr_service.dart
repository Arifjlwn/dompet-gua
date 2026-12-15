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
    List<String> availableCategories = const [],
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
        imageQuality: 92,
        maxWidth: 1600,
      );
      if (file == null) {
        return const ReceiptOcrResult();
      }
      return await parseImagePath(
        file.path,
        wallets: wallets,
        availableCategories: availableCategories,
      );
    } catch (e) {
      return ReceiptOcrResult(errorMessage: 'Gagal membuka gambar: $e');
    }
  }

  static Future<ReceiptOcrResult> parseImagePath(
    String path, {
    required List<WalletModel> wallets,
    List<String> availableCategories = const [],
  }) async {
    if (kIsWeb) {
      return const ReceiptOcrResult(
        errorMessage: 'Scan struk OCR hanya aktif di aplikasi Android.',
      );
    }

    final inputImage = InputImage.fromFilePath(path);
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
        availableCategories: availableCategories,
      );
      if (candidate == null) {
        return const ReceiptOcrResult(
          errorMessage: 'Nominal transaksi tidak ditemukan pada gambar.',
        );
      }
      return ReceiptOcrResult(candidate: candidate);
    } catch (e) {
      return ReceiptOcrResult(errorMessage: 'Gagal memindai gambar: $e');
    } finally {
      await recognizer.close();
    }
  }
}