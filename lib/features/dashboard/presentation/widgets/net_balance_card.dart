import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_svg_icon.dart';

class NetBalanceCard extends StatelessWidget {
  final int totalBalance;
  final int unpaidInstallments;
  final int weeklyDivider;

  const NetBalanceCard({
    super.key,
    required this.totalBalance,
    required this.unpaidInstallments,
    required this.weeklyDivider,
  });

  @override
  Widget build(BuildContext context) {
    final safe = totalBalance - unpaidInstallments;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF162238), Color(0xFF0F172A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TOTAL SALDO GABUNGAN',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 11, letterSpacing: 1.2),
          ),
          const SizedBox(height: 6),
          Text(
            CurrencyFormatter.format(totalBalance),
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 30, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.background.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppSvgIcon(
                  AppIcons.shield,
                  size: 16,
                  color: safe >= 0 ? AppColors.primary : AppColors.danger,
                ),
                const SizedBox(width: 8),
                Text(
                  'Sisa Aman: ${CurrencyFormatter.format(safe)}',
                  style: TextStyle(
                    color: safe >= 0 ? AppColors.primary : AppColors.danger,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Target Ojol Mingguan (1/${weeklyDivider}x) aktif di Fase 4',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }
}