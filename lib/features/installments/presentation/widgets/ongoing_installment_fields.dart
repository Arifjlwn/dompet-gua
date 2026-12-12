import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final startNo =
        (int.tryParse(startNoController.text.trim()) ?? 1).clamp(1, 240);
    final totalTenor =
        (int.tryParse(totalTenorController.text.trim()) ?? startNo)
            .clamp(startNo, 240);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: pal.warning.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr.ongoingTab.toUpperCase(),
            style: TextStyle(
              color: pal.warning,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: startNoController,
                  keyboardType: TextInputType.number,
                  style: TextStyle(color: pal.textPrimary),
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  decoration: InputDecoration(
                      labelText: tr.isEn ? 'Start No.' : 'Mulai Ke-'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: totalTenorController,
                  keyboardType: TextInputType.number,
                  style: TextStyle(color: pal.textPrimary),
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  decoration: InputDecoration(
                      labelText: tr.isEn ? 'Total Tenor' : 'Total Tenor'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '$remainingMonths ${tr.monthsUnit} (#$startNo/$totalTenor – #$totalTenor/$totalTenor)',
            style: TextStyle(
              color: pal.primary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}