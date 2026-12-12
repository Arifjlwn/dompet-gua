import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import 'settings_section_card.dart';

class SettingsDataLegalCards extends ConsumerWidget {
  final VoidCallback onExportCsv;
  final Future<void> Function() onResetTransactions;

  const SettingsDataLegalCards({
    super.key,
    required this.onExportCsv,
    required this.onResetTransactions,
  });

  void _showLegalDialog(BuildContext context, String title, String body) {
    final pal = context.colors;
    final tr = ProviderScope.containerOf(context).read(appStringsProvider);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title,
            style: TextStyle(
                color: pal.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Text(
            body,
            style: TextStyle(color: pal.textSecondary, fontSize: 12, height: 1.5),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr.close),
          ),
        ],
      ),
    );
  }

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
          icon: Icons.storage_rounded,
          children: [
            SettingsActionTile(
              icon: Icons.table_chart_rounded,
              accentColor: pal.secondary,
              title: tr.exportCsvTitle,
              subtitle: tr.exportCsvSub,
              onTap: onExportCsv,
            ),
            Divider(color: pal.border, height: 16),
            SettingsActionTile(
              icon: Icons.delete_sweep_rounded,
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
          icon: Icons.shield_outlined,
          children: [
            SettingsActionTile(
              icon: Icons.privacy_tip_outlined,
              accentColor: pal.primary,
              title: tr.privacyTitle,
              subtitle: tr.privacySub,
              onTap: () => _showLegalDialog(context, tr.privacyTitle, tr.privacySub),
            ),
            Divider(color: pal.border, height: 16),
            SettingsActionTile(
              icon: Icons.description_outlined,
              accentColor: pal.secondary,
              title: tr.termsTitle,
              subtitle: tr.termsSub,
              onTap: () => _showLegalDialog(context, tr.termsTitle, tr.termsSub),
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