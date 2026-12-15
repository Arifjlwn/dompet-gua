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

  static String _buildSpatiallyOrderedText(RecognizedText recognized) {
    final allLines = <TextLine>[];
    for (final block in recognized.blocks) {
      allLines.addAll(block.lines);
    }
    if (allLines.isEmpty) return recognized.text.trim();

    allLines.sort(
      (a, b) => a.boundingBox.center.dy.compareTo(b.boundingBox.center.dy),
    );

    final rows = <List<TextLine>>[];
    for (final line in allLines) {
      final cy = line.boundingBox.center.dy;
      final h = line.boundingBox.height;
      bool placed = false;

      for (final row in rows) {
        final anchor = row.first;
        final anchorCy = anchor.boundingBox.center.dy;
        final tolerance =
            (h > anchor.boundingBox.height ? h : anchor.boundingBox.height) *
                0.65;
        if ((cy - anchorCy).abs() <= (tolerance < 18.0 ? 18.0 : tolerance)) {
          row.add(line);
          placed = true;
          break;
        }
      }

      if (!placed) {
        rows.add([line]);
      }
    }

    final formattedRows = <String>[];
    for (final row in rows) {
      row.sort((a, b) => a.boundingBox.left.compareTo(b.boundingBox.left));
      final joined = row
          .map((e) => e.text.trim())
          .where((t) => t.isNotEmpty)
          .join(' | ');
      if (joined.isNotEmpty) {
        formattedRows.add(joined);
      }
    }

    return formattedRows.join('\n');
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
      final orderedText = _buildSpatiallyOrderedText(recognized);
      if (orderedText.isEmpty) {
        return const ReceiptOcrResult(
          errorMessage:
              'Teks tidak terbaca pada gambar. Coba foto yang lebih jelas.',
        );
      }

      final candidate = BankNotificationParser.parseReceiptOcrText(
        orderedText,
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