import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../sheets/legal_document_sheet.dart';
import 'settings_section_card.dart';

class SettingsDataLegalCards extends ConsumerWidget {
  final VoidCallback onExportCsv;
  final Future<void> Function() onResetTransactions;

  const SettingsDataLegalCards({
    super.key,
    required this.onExportCsv,
    required this.onResetTransactions,
  });

  Future<void> _confirmReset(BuildContext context, AppStrings tr) async {
    final pal = context.colors;
    bool processing = false;
    String? dlgError;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          backgroundColor: pal.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(tr.resetTxTitle,
              style: TextStyle(
                  color: pal.textPrimary, fontWeight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr.resetTxSub,
                  style: TextStyle(color: pal.textSecondary, fontSize: 13)),
              if (dlgError != null) ...[
                const SizedBox(height: 12),
                Text(dlgError!,
                    style: TextStyle(color: pal.danger, fontSize: 11)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: processing ? null : () => Navigator.pop(ctx),
              child: Text(tr.cancel),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: pal.danger),
              onPressed: processing
                  ? null
                  : () async {
                      setDlgState(() {
                        processing = true;
                        dlgError = null;
                      });
                      try {
                        await onResetTransactions();
                        if (ctx.mounted) Navigator.pop(ctx);
                      } catch (e) {
                        setDlgState(() {
                          processing = false;
                          dlgError = 'Error: $e';
                        });
                      }
                    },
              child: Text(processing ? tr.savingText : tr.delete),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);

    return Column(
      children: [
        SettingsSectionCard(
          title: tr.secData,
          icon: LucideIcons.database,
          children: [
            SettingsActionTile(
              icon: LucideIcons.fileSpreadsheet,
              accentColor: pal.secondary,
              title: tr.exportCsvTitle,
              subtitle: tr.exportCsvSub,
              onTap: () {
                HapticFeedback.lightImpact();
                onExportCsv();
              },
            ),
            Divider(color: pal.border, height: 16),
            SettingsActionTile(
              icon: Iconsax.trash_copy,
              accentColor: pal.danger,
              title: tr.resetTxTitle,
              subtitle: tr.resetTxSub,
              onTap: () => _confirmReset(context, tr),
              isDanger: true,
            ),
          ],
        ),
        const SizedBox(height: 16),
        SettingsSectionCard(
          title: tr.secLegal,
          icon: Iconsax.shield_tick,
          children: [
            SettingsActionTile(
              icon: LucideIcons.shieldCheck,
              accentColor: pal.primary,
              title: tr.privacyTitle,
              subtitle: tr.privacySub,
              onTap: () {
                HapticFeedback.lightImpact();
                LegalDocumentSheet.show(
                  context,
                  type: LegalDocType.privacyPolicy,
                  isEn: tr.isEn,
                );
              },
            ),
            Divider(color: pal.border, height: 16),
            SettingsActionTile(
              icon: LucideIcons.fileText,
              accentColor: pal.secondary,
              title: tr.termsTitle,
              subtitle: tr.termsSub,
              onTap: () {
                HapticFeedback.lightImpact();
                LegalDocumentSheet.show(
                  context,
                  type: LegalDocType.termsOfService,
                  isEn: tr.isEn,
                );
              },
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                'DompetGua v1.0.0 • Production',
                style: TextStyle(color: pal.textSecondary, fontSize: 11),
              ),
            ),
          ],
        ),
      ],
    );
  }
}