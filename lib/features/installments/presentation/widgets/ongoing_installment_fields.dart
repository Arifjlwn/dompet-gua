import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';

class OngoingInstallmentFields extends ConsumerWidget {
  final TextEditingController startNoController;
  final TextEditingController totalTenorController;
  final int remainingMonths;

  const OngoingInstallmentFields({
    super.key,
    required this.startNoController,
    required this.totalTenorController,
    required this.remainingMonths,
  });

  OutlineInputBorder _inputBorder(Color color, {double width = 1.0}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final startNo = (int.tryParse(startNoController.text.trim()) ?? 1).clamp(
      1,
      240,
    );
    final totalTenor =
        (int.tryParse(totalTenorController.text.trim()) ?? startNo).clamp(
          startNo,
          240,
        );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: pal.surfaceLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: pal.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: startNoController,
                  keyboardType: TextInputType.number,
                  style: TextStyle(
                    color: pal.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  decoration: InputDecoration(
                    labelText: tr.isEn ? 'Start No.' : 'Mulai Ke-',
                    filled: true,
                    fillColor: pal.surface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    enabledBorder: _inputBorder(pal.border),
                    focusedBorder: _inputBorder(pal.primary, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: totalTenorController,
                  keyboardType: TextInputType.number,
                  style: TextStyle(
                    color: pal.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  decoration: InputDecoration(
                    labelText: tr.isEn ? 'Total Tenor' : 'Total Tenor',
                    filled: true,
                    fillColor: pal.surface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    enabledBorder: _inputBorder(pal.border),
                    focusedBorder: _inputBorder(pal.primary, width: 1.5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: pal.surface,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: pal.border),
                ),
                child: Text(
                  tr.isEn
                      ? '$remainingMonths mo left'
                      : 'Sisa $remainingMonths bln',
                  style: TextStyle(
                    color: pal.textPrimary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '(#$startNo/$totalTenor – #$totalTenor/$totalTenor)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: pal.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
