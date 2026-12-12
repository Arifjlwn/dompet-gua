import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_formatter.dart';

class VariableInstallmentFields extends ConsumerWidget {
  final int monthCount;
  final int monthOffset;
  final List<TextEditingController> monthControllers;
  final TextEditingController dueDayController;
  final VoidCallback onDecrementMonths;
  final VoidCallback onIncrementMonths;

  const VariableInstallmentFields({
    super.key,
    required this.monthCount,
    required this.monthOffset,
    required this.monthControllers,
    required this.dueDayController,
    required this.onDecrementMonths,
    required this.onIncrementMonths,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final now = DateTime.now();
    final monthNameFmt = DateFormat('MMM yyyy');

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: pal.surfaceLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: pal.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(tr.monthsUnit,
                        style: TextStyle(color: pal.textPrimary, fontSize: 12)),
                    Row(
                      children: [
                        InkWell(
                          onTap: monthCount > 1 ? onDecrementMonths : null,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(Icons.remove_circle_outline,
                                size: 20, color: pal.primary),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            '$monthCount',
                            style: TextStyle(
                                color: pal.textPrimary,
                                fontWeight: FontWeight.w800,
                                fontSize: 14),
                          ),
                        ),
                        InkWell(
                          onTap: monthCount < 12 ? onIncrementMonths : null,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(Icons.add_circle_outline,
                                size: 20, color: pal.primary),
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
        const SizedBox(height: 10),
        ...List.generate(monthCount, (i) {
          final mDate = DateTime(now.year, now.month + monthOffset + i, 1);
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
                  fontWeight: FontWeight.w700),
              decoration: InputDecoration(
                labelText: '#${i + 1} (${monthNameFmt.format(mDate)})',
                prefixText: CurrencyFormatter.symbol,
              ),
            ),
          );
        }),
      ],
    );
  }
}