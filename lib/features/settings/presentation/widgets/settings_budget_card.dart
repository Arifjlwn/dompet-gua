import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/providers/user_prefs_provider.dart';
import '../../../../core/services/bill_notification_service.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/cycle_date_helper.dart';
import '../../controllers/settings_controller.dart';
import '../../models/app_settings_model.dart';
import 'settings_section_card.dart';

class SettingsBudgetCard extends ConsumerWidget {
  final AppSettingsModel settings;
  final TextEditingController paydayCtrl;
  final TextEditingController ojolPctCtrl;
  final TextEditingController reminderCtrl;
  final TextEditingController emailsCtrl;
  final int weeklyDivider;
  final bool isOjolMode;
  final int monthlyInstallment;
  final bool saving;
  final VoidCallback onChanged;
  final ValueChanged<int> onDividerChanged;
  final VoidCallback onSave;

  const SettingsBudgetCard({
    super.key,
    required this.settings,
    required this.paydayCtrl,
    required this.ojolPctCtrl,
    required this.reminderCtrl,
    required this.emailsCtrl,
    required this.weeklyDivider,
    required this.isOjolMode,
    required this.monthlyInstallment,
    required this.saving,
    required this.onChanged,
    required this.onDividerChanged,
    required this.onSave,
  });

  Future<void> _handleTestNotification(
    BuildContext context,
    AppPalette pal,
    String lang,
  ) async {
    HapticFeedback.lightImpact();
    final isEn = lang == 'en';
    final granted = await BillNotificationService.requestPermission();
    if (!context.mounted) return;

    if (!granted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: pal.danger,
          behavior: SnackBarBehavior.floating,
          content: Text(
            isEn
                ? 'Notification permission denied. Please enable it in Android Settings.'
                : 'Izin notifikasi ditolak. Aktifkan izin notifikasi di Pengaturan HP.',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
      return;
    }

    await BillNotificationService.sendTestNotification(languageCode: lang);
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: pal.surfaceLight,
        behavior: SnackBarBehavior.floating,
        content: Text(
          isEn
              ? 'Test notification sent! Check your phone status bar.'
              : 'Notifikasi tes dikirim! Cek bilah status HP kamu.',
          style: TextStyle(color: pal.primary, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Future<void> _handleSendMonthlyReport(
    BuildContext context,
    WidgetRef ref,
    AppPalette pal,
  ) async {
    HapticFeedback.lightImpact();
    try {
      final msg = await SettingsController(ref).sendMonthlyReportNow();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: pal.surfaceLight,
          behavior: SnackBarBehavior.floating,
          content: Text(
            msg,
            style: TextStyle(color: pal.primary, fontWeight: FontWeight.w700),
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: pal.danger,
          behavior: SnackBarBehavior.floating,
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final prefs = ref.watch(userPrefsProvider);
    final lang = prefs.languageCode;
    final isFullOjol = isOjolMode && prefs.isFullTimeOjol;

    final previewPayday =
        (int.tryParse(paydayCtrl.text.trim()) ?? settings.paydayDate).clamp(
          1,
          31,
        );
    final previewPct =
        (double.tryParse(ojolPctCtrl.text.trim().replaceAll(',', '.')) ??
                settings.sideIncomeTargetPct)
            .clamp(0.0, 100.0);

    final cycle = CycleDateHelper.getCycle(
      payday: previewPayday,
      isCalendarMonth: isFullOjol,
    );
    final daysLeft = CycleDateHelper.daysLeft(
      payday: previewPayday,
      isCalendarMonth: isFullOjol,
    );
    final dateFmt = DateFormat('dd MMM');
    final estimatedOjolTarget = ((monthlyInstallment * previewPct) / 100)
        .round();
    final estimatedSalaryPortion = (monthlyInstallment - estimatedOjolTarget)
        .clamp(0, monthlyInstallment);

    return Column(
      children: [
        SettingsSectionCard(
          title: tr.secCycle,
          icon: Iconsax.calendar_1,
          children: [
            if (isFullOjol) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: pal.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: pal.primary.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(LucideIcons.bike, size: 18, color: pal.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        tr.isEn
                            ? 'Full-Time Ojol active: billing & target cycle follows calendar month (${dateFmt.format(cycle.start)} – ${dateFmt.format(cycle.displayEnd)}).'
                            : 'Mode Full Ojol aktif: periode tagihan & target otomatis mengikuti bulan kalender (${dateFmt.format(cycle.start)} – ${dateFmt.format(cycle.displayEnd)}).',
                        style: TextStyle(
                          color: pal.textPrimary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    tr.paydayLabel,
                    style: TextStyle(
                      color: pal.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Row(
                    children: [1, 25, 28].map((d) {
                      return Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: _miniChip(pal, '$d', previewPayday == d, () {
                          paydayCtrl.text = d.toString();
                          onChanged();
                        }),
                      );
                    }).toList(),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: paydayCtrl,
                scrollPadding: const EdgeInsets.only(bottom: 140),
                onChanged: (_) => onChanged(),
                keyboardType: TextInputType.number,
                style: TextStyle(color: pal.textPrimary),
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(2),
                ],
                decoration: InputDecoration(labelText: tr.paydayHint),
              ),
              const SizedBox(height: 8),
              Text(
                '${tr.cycleLabel}: ${dateFmt.format(cycle.start)} – ${dateFmt.format(cycle.displayEnd)} ($daysLeft ${tr.daysToPayday})',
                style: TextStyle(
                  color: pal.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Text(
              tr.weeklyDividerLabel,
              style: TextStyle(
                color: pal.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: pal.surfaceLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: pal.border),
              ),
              child: Row(
                children: [
                  _segment(
                    pal,
                    tr.weeks4Label,
                    weeklyDivider == 4,
                    () => onDividerChanged(4),
                  ),
                  _segment(
                    pal,
                    tr.weeks5Label,
                    weeklyDivider == 5,
                    () => onDividerChanged(5),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SettingsSectionCard(
          title: tr.secTarget,
          icon: LucideIcons.bell,
          children: [
            if (isOjolMode) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    tr.ojolSubsidyLabel,
                    style: TextStyle(
                      color: pal.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Row(
                    children: [25, 50, 100].map((p) {
                      return Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: _miniChip(
                          pal,
                          '$p%',
                          ojolPctCtrl.text.trim() == '$p',
                          () {
                            ojolPctCtrl.text = p.toString();
                            onChanged();
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: ojolPctCtrl,
                scrollPadding: const EdgeInsets.only(bottom: 140),
                onChanged: (_) => onChanged(),
                style: TextStyle(color: pal.textPrimary),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  LengthLimitingTextInputFormatter(5),
                ],
                decoration: InputDecoration(labelText: tr.ojolSubsidyHint),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: pal.surfaceLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: pal.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${tr.isEn ? 'Cycle Bills' : 'Tagihan Siklus Ini'}: ${CurrencyFormatter.format(monthlyInstallment)}',
                      style: TextStyle(
                        color: pal.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isFullOjol
                          ? '${tr.isEn ? 'Ojol Target' : 'Target Ojol'} (${previewPct.toStringAsFixed(0)}%): ${CurrencyFormatter.format(estimatedOjolTarget)}'
                          : '${tr.isEn ? 'Ojol Target' : 'Target Ojol'}: ${CurrencyFormatter.format(estimatedOjolTarget)} • ${tr.isEn ? 'Salary' : 'Gaji'}: ${CurrencyFormatter.format(estimatedSalaryPortion)}',
                      style: TextStyle(
                        color: pal.primary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tr.reminderLabel,
                  style: TextStyle(
                    color: pal.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Row(
                  children: [1, 3, 7].map((h) {
                    return Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: _miniChip(
                        pal,
                        'H-$h',
                        reminderCtrl.text.trim() == '$h',
                        () {
                          reminderCtrl.text = h.toString();
                          onChanged();
                        },
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: reminderCtrl,
              scrollPadding: const EdgeInsets.only(bottom: 140),
              onChanged: (_) => onChanged(),
              style: TextStyle(color: pal.textPrimary),
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(2),
              ],
              decoration: InputDecoration(labelText: tr.reminderHint),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: pal.primary,
                  side: BorderSide(color: pal.primary.withValues(alpha: 0.45)),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => _handleTestNotification(context, pal, lang),
                icon: const Icon(LucideIcons.bellRing, size: 16),
                label: Text(
                  tr.isEn
                      ? 'Test Notification on Device'
                      : 'Tes Notifikasi di HP',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: emailsCtrl,
              scrollPadding: const EdgeInsets.only(bottom: 160),
              style: TextStyle(color: pal.textPrimary),
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: tr.reportEmailsLabel),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: pal.secondary,
                  side: BorderSide(
                    color: pal.secondary.withValues(alpha: 0.45),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: saving
                    ? null
                    : () => _handleSendMonthlyReport(context, ref, pal),
                icon: const Icon(LucideIcons.mailCheck, size: 16),
                label: Text(
                  tr.isEn
                      ? 'Send Monthly Report Now'
                      : 'Kirim Laporan ke Email Sekarang',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: pal.primary,
                  foregroundColor: const Color(0xFF090D16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: saving ? null : onSave,
                icon: const Icon(Iconsax.tick_circle, size: 18),
                label: Text(
                  saving ? tr.savingText : tr.saveConfig,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _miniChip(
    AppPalette pal,
    String label,
    bool active,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active
              ? pal.primary.withValues(alpha: 0.18)
              : pal.surfaceLight,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? pal.primary : pal.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: active ? pal.primary : pal.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _segment(
    AppPalette pal,
    String label,
    bool active,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(9),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? pal.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: active ? const Color(0xFF090D16) : pal.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
