import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/thousands_formatter.dart';

class VariableInstallmentFields extends StatelessWidget {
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

  InputDecoration _dec(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppColors.surfaceLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
      );

  @override
  Widget build(BuildContext context) {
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
                  color: AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Jumlah Bulan:', style: TextStyle(fontSize: 12)),
                    Row(
                      children: [
                        InkWell(
                          onTap: monthCount > 1 ? onDecrementMonths : null,
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(Icons.remove_circle_outline,
                                size: 20, color: AppColors.primary),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            '$monthCount',
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 14),
                          ),
                        ),
                        InkWell(
                          onTap: monthCount < 12 ? onIncrementMonths : null,
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(Icons.add_circle_outline,
                                size: 20, color: AppColors.primary),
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
              width: 110,
              child: TextField(
                controller: dueDayController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(2),
                ],
                decoration: _dec('Tgl Tempo'),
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
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              decoration:
                  _dec('Bulan ke-${i + 1} (${monthNameFmt.format(mDate)})')
                      .copyWith(prefixText: 'Rp '),
            ),
          );
        }),
      ],
    );
  }
}