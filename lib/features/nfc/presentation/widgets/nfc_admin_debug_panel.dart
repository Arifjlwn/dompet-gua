import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/constants/app_colors.dart';
import '../../models/nfc_card_models.dart';
import '../../providers/nfc_provider.dart';

class NfcAdminDebugPanel extends ConsumerWidget {
  final String? debugLog;
  final ValueChanged<EWalletCardProvider> onSimulateCard;

  const NfcAdminDebugPanel({
    super.key,
    required this.debugLog,
    required this.onSimulateCard,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final nfcState = ref.watch(nfcProvider);
    final notifier = ref.read(nfcProvider.notifier);

    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: pal.warning.withValues(alpha: 0.55)),
        boxShadow: pal.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.bug, color: pal.warning, size: 17),
                  const SizedBox(width: 6),
                  Text(
                    'ADMIN NFC DEBUG & TESTER',
                    style: TextStyle(
                      color: pal.warning,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.9,
                    ),
                  ),
                ],
              ),
              if (debugLog != null && debugLog!.isNotEmpty)
                InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: debugLog!));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content:
                            Text('Log diagnostik APDU disalin ke clipboard!'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: pal.primary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(LucideIcons.copy, size: 12, color: pal.primary),
                        const SizedBox(width: 4),
                        Text(
                          'Salin Log Bug',
                          style: TextStyle(
                            color: pal.primary,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: pal.surfaceLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: pal.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'One-Shot Deep Dump (SFI & Record)',
                        style: TextStyle(
                          color: pal.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Sapu seluruh file chip (0x81–0x8A) dalam sekali tempel',
                        style: TextStyle(
                          color: pal.textSecondary,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  activeThumbColor: pal.warning,
                  value: nfcState.deepDumpMode,
                  onChanged: notifier.setDeepDumpMode,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          TextFormField(
            initialValue: nfcState.customApduInput,
            onChanged: notifier.setCustomApduInput,
            maxLines: 2,
            style: TextStyle(
              color: pal.textPrimary,
              fontSize: 11,
              fontFamily: 'monospace',
            ),
            decoration: const InputDecoration(
              labelText: 'Custom APDU Hex (Opsional, 1 baris = 1 perintah)',
              hintText: 'Contoh: 80 32 00 00 04',
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'SIMULASI TAP KARTU (TESTING)',
            style: TextStyle(
              color: pal.textSecondary,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _simChip(pal, 'e-Money', EWalletCardProvider.mandiriEmoney),
              _simChip(pal, 'Flazz', EWalletCardProvider.bcaFlazz),
              _simChip(pal, 'TapCash', EWalletCardProvider.bniTapCash),
              _simChip(pal, 'Brizzi', EWalletCardProvider.briBrizzi),
              _simChip(pal, 'KMT KRL', EWalletCardProvider.kmtKrl),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxHeight: 160),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: pal.surfaceLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: pal.border),
            ),
            child: SingleChildScrollView(
              child: SelectableText(
                (debugLog != null && debugLog!.isNotEmpty)
                    ? debugLog!
                    : 'Belum ada log scan. Aktifkan Deep Dump lalu tempelkan kartu NFC fisik.',
                style: TextStyle(
                  color: pal.textPrimary,
                  fontSize: 10,
                  fontFamily: 'monospace',
                  height: 1.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _simChip(
    AppPalette pal,
    String label,
    EWalletCardProvider provider,
  ) {
    return InkWell(
      onTap: () {
        HapticFeedback.mediumImpact();
        onSimulateCard(provider);
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: pal.surfaceLight,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: pal.border),
        ),
        child: Text(
          '+ $label',
          style: TextStyle(
            color: pal.textPrimary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}