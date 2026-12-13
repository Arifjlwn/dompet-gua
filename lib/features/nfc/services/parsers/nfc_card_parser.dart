import 'package:nfc_manager/nfc_manager.dart';
import '../../models/nfc_card_models.dart';

abstract class NfcCardParser {
  String get parserName;
  Future<NfcCardInfo?> tryParse(NfcTag tag, List<String> trace);
}