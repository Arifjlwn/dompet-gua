import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/cycle_date_helper.dart';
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

  InputDecoration _dec(String label, {String? hint}) => InputDecoration(
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: AppColors.surfaceLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = ref.watch(appStringsProvider);
    final previewPayday =
        (int.tryParse(paydayCtrl.text.trim()) ?? settings.paydayDate)
            .clamp(1, 31);
    final previewPct =
        (double.tryParse(ojolPctCtrl.text.trim().replaceAll(',', '.')) ??
                settings.sideIncomeTargetPct)
            .clamp(0.0, 500.0);

    final cycle = CycleDateHelper.getCycle(payday: previewPayday);
    final daysLeft = CycleDateHelper.daysLeft(payday: previewPayday);
    final dateFmt = DateFormat('dd MMM');
    final estimatedOjolTarget =
        ((monthlyInstallment * previewPct) / 100).round();

    return Column(
      children: [
        SettingsSectionCard(
          title: tr.secCycle,
          icon: Icons.calendar_month_rounded,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Tanggal Gajian',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700)),
                Row(
                  children: [1, 25, 28].map((d) {
                    return Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: _miniChip('Tgl $d', previewPayday == d, () {
                        paydayCtrl.text = '$d';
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
              onChanged: (_) => onChanged(),
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(2),
              ],
              decoration: _dec('Tanggal Gajian Rutin (1 - 31)'),
            ),
            const SizedBox(height: 8),
            Text(
              '${tr.cycleLabel}: ${dateFmt.format(cycle.start)} – ${dateFmt.format(cycle.end)} ($daysLeft ${tr.daysToPayday})',
              style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 14),
            const Text('Pembagi Jatah Aman Mingguan',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  _segment('4 Minggu (Standar)', weeklyDivider == 4,
                      () => onDividerChanged(4)),
                  _segment('5 Minggu (Ketat)', weeklyDivider == 5,
                      () => onDividerChanged(5)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SettingsSectionCard(
          title: tr.secTarget,
          icon: Icons.notifications_active_outlined,
          children: [
            if (isOjolMode) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Subsidi Cicilan dari Ojol',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700)),
                  Row(
                    children: [25, 50, 100].map((p) {
                      return Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: _miniChip(
                            '$p%', ojolPctCtrl.text.trim() == '$p', () {
                          ojolPctCtrl.text = '$p';
                          onChanged();
                        }),
                      );
                    }).toList(),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: ojolPctCtrl,
                onChanged: (_) => onChanged(),
                style: const TextStyle(color: Colors.white),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  LengthLimitingTextInputFormatter(5),
                ],
                decoration: _dec('Target Subsidi Cicilan (%)'),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  monthlyInstallment > 0
                      ? 'Cicilan 30 hari: ${CurrencyFormatter.format(monthlyInstallment)} × ${previewPct.toStringAsFixed(0)}% = Target Ojol ${CurrencyFormatter.format(estimatedOjolTarget)}/bln'
                      : 'Target otomatis dihitung dari persentase tagihan cicilan 30 hari ke depan.',
                  style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      height: 1.4),
                ),
              ),
              const SizedBox(height: 14),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Pengingat Jatuh Tempo',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700)),
                Row(
                  children: [1, 3, 7].map((h) {
                    return Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: _miniChip('H-$h', reminderCtrl.text.trim() == '$h',
                          () {
                        reminderCtrl.text = '$h';
                        onChanged();
                      }),
                    );
                  }).toList(),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: reminderCtrl,
              onChanged: (_) => onChanged(),
              style: const TextStyle(color: Colors.white),
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(2),
              ],
              decoration: _dec('Pengingat Sebelum Tempo (Hari)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: emailsCtrl,
              style: const TextStyle(color: Colors.white),
              keyboardType: TextInputType.emailAddress,
              decoration: _dec('Email Laporan Bulanan',
                  hint: 'Pisahkan dengan koma jika > 1'),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.background,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: saving ? null : onSave,
                icon: const Icon(Icons.check_circle_rounded, size: 18),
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

  Widget _miniChip(String label, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active
              ? AppColors.primary.withValues(alpha: 0.2)
              : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(8),
          border:
              Border.all(color: active ? AppColors.primary : AppColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: active ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _segment(String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: active ? AppColors.background : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}