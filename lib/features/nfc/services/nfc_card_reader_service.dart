import 'package:flutter/foundation.dart';
import 'package:nfc_manager/nfc_manager.dart';
import '../models/nfc_card_models.dart';
import 'nfc_apdu_helper.dart';
import 'parsers/bca_flazz_parser.dart';
import 'parsers/bri_brizzi_parser.dart';
import 'parsers/bni_tapcash_parser.dart';
import 'parsers/kmt_jaklingko_parser.dart';
import 'parsers/mandiri_emoney_parser.dart';
import 'parsers/nfc_card_parser.dart';

class NfcCardReaderService {
  final List<NfcCardParser> _parsers = [
    MandiriEmoneyParser(),
    BcaFlazzParser(),
    BniTapCashParser(),
    BriBrizziParser(),
    KmtJaklingkoParser(),
  ];

  Future<bool> isHardwareAvailable() async {
    if (kIsWeb) return false;
    try {
      return await NfcManager.instance.isAvailable();
    } catch (_) {
      return false;
    }
  }

  Future<void> startScan({
    required void Function(NfcScanResult result) onResult,
  }) async {
    if (kIsWeb) {
      onResult(
        const NfcScanResult(
          errorMessage:
              'NFC hardware hanya aktif di HP Android. Gunakan ikon + kartu di kanan atas untuk simulasi.',
          debugLog: 'WEB_ENVIRONMENT: Hardware NFC tidak tersedia di browser.',
        ),
      );
      return;
    }

    final available = await isHardwareAvailable();
    if (!available) {
      onResult(
        const NfcScanResult(
          errorMessage:
              'Sensor NFC belum aktif. Nyalakan NFC di pengaturan HP kamu terlebih dulu.',
          debugLog: 'NFC_DISABLED: NfcManager.isAvailable() == false',
        ),
      );
      return;
    }

    await NfcManager.instance.startSession(
      onDiscovered: (NfcTag tag) async {
        final trace = <String>[NfcApduHelper.buildTagHeader(tag)];
        try {
          NfcCardInfo? matchedCard;
          for (final parser in _parsers) {
            final parsed = await parser.tryParse(tag, trace);
            if (parsed != null) {
              trace.add('MATCHED_PARSER: ${parser.parserName}');
              matchedCard = parsed.copyWith(debugLog: trace.join('\n'));
              break;
            }
          }

          await NfcManager.instance.stopSession();
          final fullLog = trace.join('\n');

          if (matchedCard != null) {
            onResult(NfcScanResult(card: matchedCard, debugLog: fullLog));
          } else {
            onResult(
              NfcScanResult(
                errorMessage:
                    'Kartu terdeteksi, tetapi jenis kartu belum dikenali. Tempelkan ulang.',
                debugLog: '$fullLog\nRESULT: UNRECOGNIZED_CARD',
              ),
            );
          }
        } catch (e) {
          await NfcManager.instance.stopSession();
          trace.add('EXCEPTION: $e');
          onResult(
            NfcScanResult(
              errorMessage:
                  'Kartu bergeser saat dibaca. Tahan kartu 1-2 detik di belakang HP.',
              debugLog: trace.join('\n'),
            ),
          );
        }
      },
    );
  }

  Future<void> stopScan() async {
    if (kIsWeb) return;
    try {
      await NfcManager.instance.stopSession();
    } catch (_) {}
  }

  NfcCardInfo createSimulatedCard(EWalletCardProvider provider) {
    final now = DateTime.now();
    switch (provider) {
      case EWalletCardProvider.bcaFlazz:
        return NfcCardInfo(
          cardNumber: '5264 1900 8421 7730',
          provider: EWalletCardProvider.bcaFlazz,
          balance: 48500,
          lastScannedAt: now,
          debugLog: 'SIMULATED_CARD: BCA Flazz Gen 2\nBalance: 48500',
        );
      case EWalletCardProvider.bniTapCash:
        return NfcCardInfo(
          cardNumber: '7546 1100 3290 4412',
          provider: EWalletCardProvider.bniTapCash,
          balance: 62000,
          lastScannedAt: now,
          debugLog: 'SIMULATED_CARD: BNI TapCash\nBalance: 62000',
        );
      case EWalletCardProvider.briBrizzi:
        return NfcCardInfo(
          cardNumber: '6032 8810 2201 9914',
          provider: EWalletCardProvider.briBrizzi,
          balance: 35000,
          lastScannedAt: now,
          debugLog: 'SIMULATED_CARD: BRI Brizzi\nBalance: 35000',
        );
      case EWalletCardProvider.kmtKrl:
        return NfcCardInfo(
          cardNumber: '01 2E 44 89 10 22 33 44',
          provider: EWalletCardProvider.kmtKrl,
          balance: 27500,
          lastScannedAt: now,
          debugLog: 'SIMULATED_CARD: KMT KRL FeliCa\nBalance: 27500',
        );
      default:
        return NfcCardInfo(
          cardNumber: '6032 9825 4965 0636',
          provider: EWalletCardProvider.mandiriEmoney,
          balance: 7500,
          lastScannedAt: now,
          debugLog: 'SIMULATED_CARD: Mandiri e-Money\nBalance: 7500',
          chipTransactions: [
            NfcTransactionItem(
              id: 'sim_1',
              title: 'Pembayaran',
              amount: -5000,
              balanceAfter: 7500,
              timestamp: now.subtract(const Duration(hours: 3)),
              fromChip: true,
              location: 'Merchant EDC (183009-FC75)',
              terminalId: '18300900-FC750000',
            ),
            NfcTransactionItem(
              id: 'sim_2',
              title: 'Jalan tol',
              amount: -11000,
              balanceAfter: 46500,
              timestamp: now.subtract(const Duration(days: 4, hours: 2)),
              fromChip: true,
              location: 'Gerbang Tol (010404-387B)',
              terminalId: '01040400-387B0600',
            ),
            NfcTransactionItem(
              id: 'sim_3',
              title: 'Top Up Saldo',
              amount: 50000,
              balanceAfter: 112000,
              timestamp: now.subtract(const Duration(days: 6)),
              fromChip: true,
              location: "Livin' by Mandiri (290101-277B)",
              terminalId: '29010100-277B1F00',
            ),
          ],
        );
    }
  }
}