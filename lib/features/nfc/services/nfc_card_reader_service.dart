import 'package:flutter/foundation.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/platform_tags.dart';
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

  static const List<List<int>> _mifareProbeKeys = [
    [0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF],
    [0xA0, 0xA1, 0xA2, 0xA3, 0xA4, 0xA5],
    [0xD3, 0xF7, 0xD3, 0xF7, 0xD3, 0xF7],
    [0x00, 0x00, 0x00, 0x00, 0x00, 0x00],
    [0xB0, 0xB1, 0xB2, 0xB3, 0xB4, 0xB5],
    [0x4D, 0x3A, 0x99, 0xC3, 0x51, 0xDD],
    [0x1A, 0x98, 0x2C, 0x7E, 0x45, 0x9A],
    [0xAA, 0xBB, 0xCC, 0xDD, 0xEE, 0xFF],
  ];

  Future<bool> isHardwareAvailable() async {
    if (kIsWeb) return false;
    try {
      return await NfcManager.instance.isAvailable();
    } catch (_) {
      return false;
    }
  }

  List<int>? _parseHexApdu(String rawLine) {
    final cleaned = rawLine.replaceAll(RegExp(r'[^0-9a-fA-F]'), '');
    if (cleaned.length < 8 || cleaned.length.isOdd) return null;
    final bytes = <int>[];
    for (int i = 0; i < cleaned.length; i += 2) {
      final val = int.tryParse(cleaned.substring(i, i + 2), radix: 16);
      if (val == null) return null;
      bytes.add(val);
    }
    return bytes;
  }

  Future<void> startScan({
    required void Function(NfcScanResult result) onResult,
    bool deepDump = false,
    List<String> customApdus = const [],
  }) async {
    if (kIsWeb) {
      onResult(
        const NfcScanResult(
          errorMessage:
              'NFC hardware hanya aktif di HP Android. Gunakan tombol simulasi di bawah untuk preview.',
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
              matchedCard = parsed;
              break;
            }
          }

          final isoDep = IsoDep.from(tag);
          if (isoDep != null && customApdus.isNotEmpty) {
            trace.add('--- CUSTOM APDU EXECUTION ---');
            for (final rawLine in customApdus) {
              final apduBytes = _parseHexApdu(rawLine);
              if (apduBytes != null) {
                await NfcApduHelper.sendAuto(
                  isoDep,
                  apduBytes,
                  trace: trace,
                  label: 'Custom-APDU',
                );
              }
            }
          }

          if (isoDep != null && deepDump) {
            trace.add('--- DEEP DUMP ISO-DEP FILE IDs (0x01..0x10) ---');
            for (int fid = 1; fid <= 16; fid++) {
              final fidHex = NfcApduHelper.bHex(fid);
              var selFid = await NfcApduHelper.sendAuto(
                isoDep,
                [0x00, 0xA4, 0x00, 0x00, 0x02, 0x00, fid],
              );
              if (!NfcApduHelper.isAnyOk(selFid)) {
                selFid = await NfcApduHelper.sendAuto(
                  isoDep,
                  [0x00, 0xA4, 0x02, 0x00, 0x02, 0x00, fid],
                );
              }
              if (NfcApduHelper.isAnyOk(selFid)) {
                trace.add(
                  '[Dump-Fid-$fidHex] SELECT -> ${NfcApduHelper.bytesToHex(selFid)}',
                );
                final bin = await NfcApduHelper.sendAuto(
                  isoDep,
                  [0x00, 0xB0, 0x00, 0x00, 0x00],
                );
                if (NfcApduHelper.isAnyOk(bin)) {
                  trace.add(
                    '[Dump-Fid-$fidHex-Bin] -> ${NfcApduHelper.bytesToHex(bin)}',
                  );
                }
                for (int r = 1; r <= 3; r++) {
                  final rec = await NfcApduHelper.sendAuto(
                    isoDep,
                    [0x00, 0xB2, r, 0x04, 0x00],
                  );
                  if (NfcApduHelper.isAnyOk(rec)) {
                    trace.add(
                      '[Dump-Fid-$fidHex-R$r] -> ${NfcApduHelper.bytesToHex(rec)}',
                    );
                  } else {
                    break;
                  }
                }
              }
            }
          }

          final mifare = MifareClassic.from(tag);
          if (mifare != null && deepDump) {
            trace.add(
              '--- DEEP DUMP MIFARE CLASSIC (${mifare.sectorCount} SECTORS) ---',
            );
            final maxSectors =
                mifare.sectorCount > 16 ? 16 : mifare.sectorCount;
            for (int sector = 0; sector < maxSectors; sector++) {
              String? authedKeyLabel;
              for (final k in _mifareProbeKeys) {
                final keyBytes = Uint8List.fromList(k);
                final keyHex = NfcApduHelper.listToHex(k);
                try {
                  if (await mifare.authenticateSectorWithKeyA(
                    sectorIndex: sector,
                    key: keyBytes,
                  )) {
                    authedKeyLabel = 'KeyA($keyHex)';
                    break;
                  }
                } catch (_) {}
                try {
                  if (await mifare.authenticateSectorWithKeyB(
                    sectorIndex: sector,
                    key: keyBytes,
                  )) {
                    authedKeyLabel = 'KeyB($keyHex)';
                    break;
                  }
                } catch (_) {}
              }

              if (authedKeyLabel == null) {
                trace.add('[Mifare-S$sector] LOCKED');
                continue;
              }

              trace.add('[Mifare-S$sector] AUTH_OK via $authedKeyLabel');
              final startBlock = sector * 4;
              for (int b = 0; b < 4; b++) {
                try {
                  final blockData = await mifare.readBlock(
                    blockIndex: startBlock + b,
                  );
                  trace.add(
                    '  B${startBlock + b}: ${NfcApduHelper.bytesToHex(blockData)}',
                  );
                } catch (e) {
                  trace.add('  B${startBlock + b}: READ_ERR');
                }
              }
            }
          }

          await NfcManager.instance.stopSession();
          final fullLog = trace.join('\n');

          if (matchedCard != null) {
            onResult(
              NfcScanResult(
                card: matchedCard.copyWith(debugLog: fullLog),
                debugLog: fullLog,
              ),
            );
          } else {
            onResult(
              NfcScanResult(
                errorMessage:
                    'Kartu terdeteksi, tetapi jenis kartu belum dikenali. Cek log diagnostik di bawah.',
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
          cardNumber: '0145 2017 0291 3617',
          provider: EWalletCardProvider.bcaFlazz,
          balance: 77598,
          lastScannedAt: now,
          debugLog: 'SIMULATED_CARD: BCA Flazz\nBalance: 77598',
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