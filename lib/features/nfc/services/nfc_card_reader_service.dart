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
            await _runAppletDiscoveryDump(isoDep, trace);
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

  Future<void> _runAppletDiscoveryDump(
    IsoDep isoDep,
    List<String> trace,
  ) async {
    trace.add('--- DEEP DUMP MULTI-APPLET DISCOVERY ---');
    final probedFcis = <String>{};

    Future<void> inspectActiveApplet(String tag) async {
      for (final cmd in [
        [0x80, 0x5C, 0x00, 0x02, 0x04],
        [0x80, 0x5C, 0x00, 0x01, 0x04],
        [0x80, 0x5C, 0x00, 0x00, 0x04],
        [0x80, 0x32, 0x00, 0x00, 0x00],
      ]) {
        final r = await NfcApduHelper.sendAuto(isoDep, cmd);
        if (NfcApduHelper.isAnyOk(r)) {
          trace.add(
            '[$tag-Bal] ${NfcApduHelper.listToHex(cmd)} -> ${NfcApduHelper.bytesToHex(r)}',
          );
        }
      }

      for (int sfi = 1; sfi <= 8; sfi++) {
        final p1 = 0x80 | sfi;
        final bin = await NfcApduHelper.sendAuto(
          isoDep,
          [0x00, 0xB0, p1, 0x00, 0x00],
        );
        if (NfcApduHelper.isAnyOk(bin)) {
          trace.add(
            '[$tag-Bin-SFI$sfi] -> ${NfcApduHelper.bytesToHex(bin)}',
          );
        }

        final p2 = (sfi << 3) | 0x04;
        for (int rec = 1; rec <= 3; rec++) {
          final r = await NfcApduHelper.sendAuto(
            isoDep,
            [0x00, 0xB2, rec, p2, 0x00],
          );
          if (NfcApduHelper.isAnyOk(r)) {
            trace.add(
              '[$tag-Rec-SFI$sfi-R$rec] -> ${NfcApduHelper.bytesToHex(r)}',
            );
          } else {
            break;
          }
        }
      }
    }

    // 1. Default Selected Applet (SELECT kosong)
    final defSel = await NfcApduHelper.sendAuto(
      isoDep,
      [0x00, 0xA4, 0x04, 0x00, 0x00],
      trace: trace,
      label: 'Dump-DefaultAID',
    );
    if (NfcApduHelper.isAnyOk(defSel)) {
      probedFcis.add(NfcApduHelper.bytesToHex(defSel));
      await inspectActiveApplet('DefaultAID');
    }

    // 2. PPSE & PSE Directories
    const sysDirs = {
      'PPSE': [
        0x32, 0x50, 0x41, 0x59, 0x2E, 0x53, 0x59, 0x53, 0x2E, 0x44, 0x44, 0x46, 0x30, 0x31,
      ],
      'PSE': [
        0x31, 0x50, 0x41, 0x59, 0x2E, 0x53, 0x59, 0x53, 0x2E, 0x44, 0x44, 0x46, 0x30, 0x31,
      ],
    };
    for (final entry in sysDirs.entries) {
      final res = await NfcApduHelper.sendAuto(
        isoDep,
        [0x00, 0xA4, 0x04, 0x00, entry.value.length, ...entry.value],
        trace: trace,
        label: 'Dump-${entry.key}',
      );
      if (NfcApduHelper.isAnyOk(res)) {
        await inspectActiveApplet(entry.key);
      }
    }

    // 3. Partial AID Enumeration (First + Next Occurrence)
    const prefixes = [
      [0xA0, 0x00, 0x00, 0x00, 0x18],
      [0xA0, 0x00, 0x00, 0x06, 0x14],
      [0xA0, 0x00, 0x00, 0x06, 0x02],
      [0xA0, 0x00, 0x00],
      [0x00, 0x00, 0x00],
      [0xD3, 0x60],
    ];
    for (final p in prefixes) {
      final pHex = NfcApduHelper.listToHex(p).replaceAll(' ', '');
      for (int occ = 0; occ < 4; occ++) {
        final p2 = occ == 0 ? 0x00 : 0x02;
        final res = await NfcApduHelper.sendAuto(
          isoDep,
          [0x00, 0xA4, 0x04, p2, p.length, ...p],
        );
        if (!NfcApduHelper.isAnyOk(res)) break;
        final fciHex = NfcApduHelper.bytesToHex(res);
        trace.add('[Dump-Prefix-$pHex-#$occ] -> $fciHex');
        // Lewati FCI kosong milik 8001 yang sudah di-dump sebelumnya
        if (fciHex != '90 00' && probedFcis.add(fciHex)) {
          await inspectActiveApplet('Prefix-$pHex-#$occ');
        }
      }
    }

    // 4. Explicit BCA Flazz Gen 2 / NSICCS / Gemalto Variations
    const explicitAids = [
      [0xA0, 0x00, 0x00, 0x00, 0x18, 0x0F, 0x00, 0x00, 0x01, 0x80, 0x02],
      [0xA0, 0x00, 0x00, 0x00, 0x18, 0x0F, 0x00, 0x00, 0x01, 0x80, 0x03],
      [0xA0, 0x00, 0x00, 0x00, 0x18, 0x0F, 0x00, 0x00, 0x01, 0x63, 0x42, 0x01],
      [0xA0, 0x00, 0x00, 0x06, 0x14, 0x04, 0x46, 0x6C, 0x61, 0x7A, 0x7A, 0x01],
      [0xA0, 0x00, 0x00, 0x06, 0x14, 0x04, 0x01, 0x00],
      [0xA0, 0x00, 0x00, 0x06, 0x14, 0x04, 0x02, 0x01],
      [0xA0, 0x00, 0x00, 0x06, 0x02, 0x10, 0x10, 0x01],
      [0xA0, 0x00, 0x00, 0x06, 0x02, 0x20, 0x10],
    ];
    for (final aid in explicitAids) {
      final res = await NfcApduHelper.sendAuto(
        isoDep,
        [0x00, 0xA4, 0x04, 0x00, aid.length, ...aid],
      );
      if (NfcApduHelper.isAnyOk(res)) {
        final aidHex = NfcApduHelper.listToHex(aid).replaceAll(' ', '');
        trace.add('[Dump-ExplicitAID-$aidHex] -> ${NfcApduHelper.bytesToHex(res)}');
        await inspectActiveApplet('Explicit-$aidHex');
      }
    }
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