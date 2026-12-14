import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_formatter.dart';
import 'variable_installment_fields.dart';

class InstallmentSchemeSection extends ConsumerWidget {
  final bool isOngoing;
  final bool variableMonthly;
  final bool startNextMonth;
  final int variableMonths;
  final int monthOffset;
  final int startInstallmentNo;
  final int? totalTenorOverride;
  final int totalCommitment;
  final DateTime firstDueDate;
  final TextEditingController amountCtrl;
  final TextEditingController tenorCtrl;
  final TextEditingController dueDayCtrl;
  final List<TextEditingController> monthCtrls;
  final ValueChanged<bool> onVariableMonthlyChanged;
  final ValueChanged<bool> onStartNextMonthChanged;
  final ValueChanged<int> onQuickTenorSelected;
  final VoidCallback onDecrementMonths;
  final VoidCallback onIncrementMonths;
  final VoidCallback onFillAllFromFirst;

  const InstallmentSchemeSection({
    super.key,
    required this.isOngoing,
    required this.variableMonthly,
    required this.startNextMonth,
    required this.variableMonths,
    required this.monthOffset,
    required this.startInstallmentNo,
    required this.totalTenorOverride,
    required this.totalCommitment,
    required this.firstDueDate,
    required this.amountCtrl,
    required this.tenorCtrl,
    required this.dueDayCtrl,
    required this.monthCtrls,
    required this.onVariableMonthlyChanged,
    required this.onStartNextMonthChanged,
    required this.onQuickTenorSelected,
    required this.onDecrementMonths,
    required this.onIncrementMonths,
    required this.onFillAllFromFirst,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final dateFmt = DateFormat('dd MMM yyyy');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              tr.scheduleSchemeHeader,
              style: TextStyle(
                color: pal.textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
              ),
            ),
            Row(
              children: [
                _miniToggle(
                  pal: pal,
                  label: tr.fixedMonthlyLabel,
                  active: !variableMonthly,
                  onTap: () => onVariableMonthlyChanged(false),
                ),
                const SizedBox(width: 6),
                _miniToggle(
                  pal: pal,
                  label: tr.variableMonthlyLabel,
                  active: variableMonthly,
                  onTap: () => onVariableMonthlyChanged(true),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (!variableMonthly) ...[
          TextField(
            controller: amountCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              ThousandsSeparatorFormatter(),
            ],
            style: TextStyle(
              color: pal.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
            decoration: InputDecoration(
              labelText: tr.monthlyBillLabel,
              prefixText: CurrencyFormatter.symbol,
              prefixStyle: TextStyle(
                color: pal.primary,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (isOngoing)
            TextField(
              controller: dueDayCtrl,
              keyboardType: TextInputType.number,
              style: TextStyle(color: pal.textPrimary),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(2),
              ],
              decoration: InputDecoration(labelText: tr.dueDayLabel),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: tenorCtrl,
                    keyboardType: TextInputType.number,
                    style: TextStyle(color: pal.textPrimary),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(3),
                    ],
                    decoration:
                        InputDecoration(labelText: tr.tenorMonthsLabel),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: dueDayCtrl,
                    keyboardType: TextInputType.number,
                    style: TextStyle(color: pal.textPrimary),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(2),
                    ],
                    decoration: InputDecoration(labelText: tr.dueDayLabel),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [1, 3, 6, 12, 24, 30].map((t) {
                final currentTenor = int.tryParse(tenorCtrl.text.trim()) ?? 0;
                final active = currentTenor == t;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: t == 30 ? 0 : 6),
                    child: InkWell(
                      onTap: () => onQuickTenorSelected(t),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        decoration: BoxDecoration(
                          color: active
                              ? pal.primary.withValues(alpha: 0.18)
                              : pal.surfaceLight,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: active ? pal.primary : pal.border,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${t}x',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: active ? pal.primary : pal.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ] else
          VariableInstallmentFields(
            monthCount: variableMonths,
            monthOffset: monthOffset,
            startInstallmentNo: startInstallmentNo,
            totalTenorDisplay: totalTenorOverride,
            isOngoing: isOngoing,
            monthControllers: monthCtrls,
            dueDayController: dueDayCtrl,
            onDecrementMonths: onDecrementMonths,
            onIncrementMonths: onIncrementMonths,
            onFillAllFromFirst: onFillAllFromFirst,
          ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              tr.firstBillStartHeader,
              style: TextStyle(
                color: pal.textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
              ),
            ),
            Row(
              children: [
                _miniToggle(
                  pal: pal,
                  label: tr.thisMonthLabel,
                  active: !startNextMonth,
                  onTap: () => onStartNextMonthChanged(false),
                ),
                const SizedBox(width: 6),
                _miniToggle(
                  pal: pal,
                  label: tr.nextMonthLabel,
                  active: startNextMonth,
                  onTap: () => onStartNextMonthChanged(true),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: pal.surfaceLight,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: pal.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr.totalCommitmentHeader,
                    style: TextStyle(
                      color: pal.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    CurrencyFormatter.format(totalCommitment),
                    style: TextStyle(
                      color: pal.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    tr.nearestDueHeader,
                    style: TextStyle(
                      color: pal.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    dateFmt.format(firstDueDate),
                    style: TextStyle(
                      color: pal.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _miniToggle({
    required AppPalette pal,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color:
              active ? pal.primary.withValues(alpha: 0.18) : pal.surfaceLight,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? pal.primary : pal.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: active ? pal.primary : pal.textSecondary,
          ),
        ),
      ),
    );
  }
}