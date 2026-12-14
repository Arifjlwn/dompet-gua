import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_formatter.dart';

class VariableInstallmentFields extends ConsumerWidget {
  final int monthCount;
  final int monthOffset;
  final int startInstallmentNo;
  final int? totalTenorDisplay;
  final bool isOngoing;
  final List<TextEditingController> monthControllers;
  final TextEditingController dueDayController;
  final VoidCallback onDecrementMonths;
  final VoidCallback onIncrementMonths;
  final VoidCallback onFillAllFromFirst;

  const VariableInstallmentFields({
    super.key,
    required this.monthCount,
    required this.monthOffset,
    this.startInstallmentNo = 1,
    this.totalTenorDisplay,
    this.isOngoing = false,
    required this.monthControllers,
    required this.dueDayController,
    required this.onDecrementMonths,
    required this.onIncrementMonths,
    required this.onFillAllFromFirst,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final now = DateTime.now();
    final monthNameFmt = DateFormat('MMM yyyy');
    final firstHasValue = monthControllers.isNotEmpty &&
        monthControllers.first.text.trim().isNotEmpty;
    final canQuickFill = monthCount > 1 && firstHasValue;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: pal.surfaceLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: pal.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      tr.monthsUnit,
                      style: TextStyle(color: pal.textPrimary, fontSize: 12),
                    ),
                    if (isOngoing)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: pal.primary.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '$monthCount ${tr.monthsUnit}',
                          style: TextStyle(
                            color: pal.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      )
                    else
                      Row(
                        children: [
                          InkWell(
                            onTap: monthCount > 1
                                ? () {
                                    HapticFeedback.selectionClick();
                                    onDecrementMonths();
                                  }
                                : null,
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                Icons.remove_circle_outline,
                                size: 20,
                                color: monthCount > 1
                                    ? pal.primary
                                    : pal.textSecondary.withValues(alpha: 0.4),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              '$monthCount',
                              style: TextStyle(
                                color: pal.textPrimary,
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: monthCount < 240
                                ? () {
                                    HapticFeedback.selectionClick();
                                    onIncrementMonths();
                                  }
                                : null,
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                Icons.add_circle_outline,
                                size: 20,
                                color: monthCount < 240
                                    ? pal.primary
                                    : pal.textSecondary.withValues(alpha: 0.4),
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 115,
              child: TextField(
                controller: dueDayController,
                keyboardType: TextInputType.number,
                style: TextStyle(color: pal.textPrimary),
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(2),
                ],
                decoration: InputDecoration(labelText: tr.dueDateLabel),
              ),
            ),
          ],
        ),
        if (monthCount > 1) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: InkWell(
              onTap: canQuickFill
                  ? () {
                      HapticFeedback.selectionClick();
                      onFillAllFromFirst();
                    }
                  : null,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: canQuickFill
                      ? pal.primary.withValues(alpha: 0.14)
                      : pal.surfaceLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: canQuickFill
                        ? pal.primary.withValues(alpha: 0.45)
                        : pal.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_fix_high_rounded,
                      size: 13,
                      color: canQuickFill ? pal.primary : pal.textSecondary,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      tr.isEn
                          ? 'Copy #$startInstallmentNo to all ($monthCount)'
                          : 'Samakan Semua dari #$startInstallmentNo',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: canQuickFill ? pal.primary : pal.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 10),
        ...List.generate(monthCount, (i) {
          final mDate = DateTime(now.year, now.month + monthOffset + i, 1);
          final installNo = startInstallmentNo + i;
          final numberTag = totalTenorDisplay != null
              ? '#$installNo/$totalTenorDisplay'
              : '#$installNo';

          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TextField(
              controller: monthControllers[i],
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                ThousandsSeparatorFormatter(),
              ],
              style: TextStyle(
                color: pal.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
              decoration: InputDecoration(
                labelText: '$numberTag (${monthNameFmt.format(mDate)})',
                prefixText: CurrencyFormatter.symbol,
              ),
            ),
          );
        }),
      ],
    );
  }
}