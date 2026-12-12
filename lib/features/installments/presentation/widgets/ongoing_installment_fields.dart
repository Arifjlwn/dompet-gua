import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';

class OngoingInstallmentFields extends StatelessWidget {
  final TextEditingController startNoController;
  final TextEditingController totalTenorController;
  final int remainingMonths;

  const OngoingInstallmentFields({
    super.key,
    required this.startNoController,
    required this.totalTenorController,
    required this.remainingMonths,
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
    final startNo = (int.tryParse(startNoController.text.trim()) ?? 1).clamp(1, 240);
    final totalTenor =
        (int.tryParse(totalTenorController.text.trim()) ?? startNo)
            .clamp(startNo, 240);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'PINJAMAN / CICILAN SUDAH BERJALAN',
            style: TextStyle(
              color: AppColors.warning,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Saldo rekening & limit kartu tidak akan diubah. Hanya menjadwalkan sisa angsuran yang belum dibayar.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: startNoController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  decoration: _dec('Sisa Mulai Ke-'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: totalTenorController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  decoration: _dec('Total Tenor Kontrak'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Otomatis membuat $remainingMonths jadwal tagihan: angsuran ke-$startNo/$totalTenor s/d $totalTenor/$totalTenor.',
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}