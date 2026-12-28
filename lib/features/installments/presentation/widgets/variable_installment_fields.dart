import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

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
  final ValueChanged<int>? onFillFromIndex;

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
    this.onFillFromIndex,
  });

  OutlineInputBorder _calmBorder(Color color, {double width = 1.0}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final now = DateTime.now();
    final monthNameFmt = DateFormat('MMM yyyy');
    final firstHasValue =
        monthControllers.isNotEmpty &&
        ThousandsSeparatorFormatter.parseNumber(monthControllers.first.text) >
            0;
    final canQuickFill = monthCount > 1 && firstHasValue;
    final endInstallmentNo = startInstallmentNo + monthCount - 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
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
                          color: pal.primary.withValues(alpha: 0.14),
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
              width: 112,
              child: TextField(
                controller: dueDayController,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: pal.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(2),
                ],
                decoration: InputDecoration(
                  labelText: tr.dueDateLabel,
                  filled: true,
                  fillColor: pal.surfaceLight,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 13,
                  ),
                  enabledBorder: _calmBorder(pal.border),
                  focusedBorder: _calmBorder(pal.primary, width: 1.5),
                ),
              ),
            ),
          ],
        ),
        if (monthCount > 1) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              if (monthCount > 2)
                Expanded(
                  child: Text(
                    tr.isEn
                        ? 'Tip: tap ↓ on any row to copy down.'
                        : 'Tip: tap ↓ di baris mana pun utk salin ke sisa bulan.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      color: pal.textSecondary,
                      height: 1.25,
                    ),
                  ),
                )
              else
                const Spacer(),
              const SizedBox(width: 8),
              InkWell(
                onTap: canQuickFill
                    ? () {
                        HapticFeedback.selectionClick();
                        onFillAllFromFirst();
                      }
                    : null,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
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
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: canQuickFill ? pal.primary : pal.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 10),
        ...List.generate(monthCount, (i) {
          final mDate = DateTime(now.year, now.month + monthOffset + i, 1);
          final installNo = startInstallmentNo + i;
          final numberTag = totalTenorDisplay != null
              ? '#$installNo/$totalTenorDisplay'
              : '#$installNo';
          final rowHasValue =
              ThousandsSeparatorFormatter.parseNumber(
                monthControllers[i].text,
              ) >
              0;
          final canCopyDown =
              monthCount > 1 &&
              i < monthCount - 1 &&
              rowHasValue &&
              onFillFromIndex != null;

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
                filled: true,
                fillColor: pal.surfaceLight,
                prefixText: CurrencyFormatter.symbol,
                prefixStyle: TextStyle(
                  color: pal.textSecondary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
                suffixIcon: canCopyDown
                    ? Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: InkWell(
                          onTap: () => onFillFromIndex!(i),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: pal.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: pal.primary.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.arrow_downward_rounded,
                                  size: 12,
                                  color: pal.primary,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  tr.isEn
                                      ? 'to #$endInstallmentNo'
                                      : 's/d #$endInstallmentNo',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: pal.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : null,
                suffixIconConstraints: const BoxConstraints(
                  minWidth: 0,
                  minHeight: 0,
                ),
                enabledBorder: _calmBorder(pal.border),
                focusedBorder: _calmBorder(pal.primary, width: 1.5),
              ),
            ),
          );
        }),
      ],
    );
  }
}
