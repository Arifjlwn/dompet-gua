import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../models/debt_payoff_plan_model.dart';

class DtiGaugeCard extends StatelessWidget {
  final DebtPayoffPlanModel plan;
  final VoidCallback onEditIncomeTap;

  const DtiGaugeCard({
    super.key,
    required this.plan,
    required this.onEditIncomeTap,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final ratio = plan.burdenRatioPct;
    final statusColor = ratio <= 30
        ? pal.primary
        : (ratio <= 40 ? pal.warning : pal.danger);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: pal.border),
        boxShadow: pal.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'PORSI CICILAN DARI PEMASUKAN',
                style: TextStyle(
                  color: pal.textSecondary,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
              InkWell(
                onTap: onEditIncomeTap,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: pal.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Iconsax.edit_2_copy, size: 11, color: pal.primary),
                      const SizedBox(width: 4),
                      Text(
                        'Atur Gaji',
                        style: TextStyle(
                          color: pal.primary,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tagihan / Bln',
                      style: TextStyle(
                        color: pal.textSecondary,
                        fontSize: 10.5,
                      ),
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        CurrencyFormatter.format(plan.monthlyBurden),
                        style: TextStyle(
                          color: pal.danger,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 112,
                height: 112,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 100,
                      height: 100,
                      child: CircularProgressIndicator(
                        value: (ratio / 100).clamp(0.0, 1.0),
                        strokeWidth: 9,
                        backgroundColor: pal.surfaceLight,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(statusColor),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${ratio.toStringAsFixed(0)}%',
                          style: TextStyle(
                            color: pal.textPrimary,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            plan.statusBadge,
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Pemasukan / Bln',
                      style: TextStyle(
                        color: pal.textSecondary,
                        fontSize: 10.5,
                      ),
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        CurrencyFormatter.format(plan.estimatedIncome),
                        style: TextStyle(
                          color: pal.textPrimary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _zoneBar(pal.primary, 'Sehat ≤30%', ratio <= 30),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _zoneBar(
                  pal.warning,
                  'Berat 31–40%',
                  ratio > 30 && ratio <= 40,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _zoneBar(pal.danger, 'Over >40%', ratio > 40),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: pal.surfaceLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: pal.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Sisa Tagihan: ${CurrencyFormatter.format(plan.totalDebt)} (${plan.accounts.length} cicilan aktif)',
                  style: TextStyle(
                    color: pal.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  plan.statusAdvice,
                  style: TextStyle(
                    color: pal.textSecondary,
                    fontSize: 10.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _zoneBar(Color color, String label, bool active) {
    return Column(
      children: [
        Container(
          height: 5,
          decoration: BoxDecoration(
            color: active ? color : color.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: active ? color : color.withValues(alpha: 0.65),
            fontSize: 9.5,
            fontWeight: active ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}