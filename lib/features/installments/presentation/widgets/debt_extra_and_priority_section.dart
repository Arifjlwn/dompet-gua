import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/card_brand_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../models/debt_payoff_plan_model.dart';

class DebtExtraAndPrioritySection extends StatelessWidget {
  final double extraMonthly;
  final ValueChanged<double> onExtraChanged;
  final DebtSortMode sortMode;
  final VoidCallback onToggleSortMode;
  final List<DebtAccountSummary> accounts;

  const DebtExtraAndPrioritySection({
    super.key,
    required this.extraMonthly,
    required this.onExtraChanged,
    required this.sortMode,
    required this.onToggleSortMode,
    required this.accounts,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final fullDateFmt = DateFormat('dd MMM yyyy');
    final monthFmt = DateFormat('MMM yyyy');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: pal.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: pal.border),
            boxShadow: pal.cardShadow,
          ),
          child: Column(
            children: [
              Text(
                'SIMULASI TAMBAH BAYAR EKSTRA',
                style: TextStyle(
                  color: pal.textSecondary,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: extraMonthly <= 0
                        ? null
                        : () {
                            HapticFeedback.selectionClick();
                            onExtraChanged(
                              (extraMonthly - 100000).clamp(0, 3000000),
                            );
                          },
                    icon: Icon(LucideIcons.circleMinus,
                        color: pal.textSecondary),
                  ),
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text:
                              '+ ${CurrencyFormatter.format(extraMonthly.round())}',
                          style: TextStyle(
                            color: pal.textPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        TextSpan(
                          text: ' / bln',
                          style: TextStyle(
                            color: pal.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: extraMonthly >= 3000000
                        ? null
                        : () {
                            HapticFeedback.selectionClick();
                            onExtraChanged(
                              (extraMonthly + 100000).clamp(0, 3000000),
                            );
                          },
                    icon: Icon(LucideIcons.circlePlus, color: pal.primary),
                  ),
                ],
              ),
              Slider(
                value: extraMonthly,
                min: 0,
                max: 3000000,
                divisions: 30,
                activeColor: pal.warning,
                inactiveColor: pal.surfaceLight,
                onChanged: onExtraChanged,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Rp 0',
                      style: TextStyle(color: pal.textSecondary, fontSize: 10)),
                  Text('Rp 1 Jt',
                      style: TextStyle(color: pal.textSecondary, fontSize: 10)),
                  Text('Rp 2 Jt',
                      style: TextStyle(color: pal.textSecondary, fontSize: 10)),
                  Text('Rp 3 Jt',
                      style: TextStyle(color: pal.textSecondary, fontSize: 10)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'URUTAN BAYAR (${accounts.length})',
              style: TextStyle(
                color: pal.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
              ),
            ),
            InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                onToggleSortMode();
              },
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: pal.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.arrowUpDown, size: 12, color: pal.primary),
                    const SizedBox(width: 5),
                    Text(
                      sortMode == DebtSortMode.nearestDueDate
                          ? 'Jatuh Tempo Terdekat'
                          : 'Sisa Terkecil Dulu',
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
        const SizedBox(height: 10),
        ...List.generate(accounts.length, (i) {
          final acc = accounts[i];
          final brand = CardBrandConfig.resolve(acc.providerName, 'credit');
          final progress = acc.totalTenor > 0
              ? (acc.paidCount / acc.totalTenor).clamp(0.0, 1.0)
              : 0.0;

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: pal.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color:
                    i == 0 ? pal.primary.withValues(alpha: 0.5) : pal.border,
              ),
              boxShadow: pal.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    BrandLogoBadge(config: brand, height: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        acc.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: pal.textPrimary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${CurrencyFormatter.format(acc.monthlyPayment)} / bln',
                      style: TextStyle(
                        color: pal.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Jatuh Tempo: ${fullDateFmt.format(acc.nextDueDate)}',
                      style: TextStyle(
                        color: i == 0 ? pal.primary : pal.textPrimary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: (i == 0 ? pal.primary : pal.warning)
                            .withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Urutan #${i + 1}',
                        style: TextStyle(
                          color: i == 0 ? pal.primary : pal.warning,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        acc.remainingMonths <= 1
                            ? 'Sisa: ${CurrencyFormatter.format(acc.remainingDebt)} • 1x bayar lagi'
                            : 'Sisa: ${CurrencyFormatter.format(acc.remainingDebt)} (${acc.remainingMonths} bln • Lunas ${monthFmt.format(acc.lastDueDate)})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: pal.textSecondary,
                          fontSize: 10.5,
                        ),
                      ),
                    ),
                    if (acc.totalTenor > 1) ...[
                      const SizedBox(width: 8),
                      Text(
                        '${(progress * 100).round()}%',
                        style: TextStyle(
                          color: pal.primary,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ],
                ),
                if (acc.totalTenor > 1) ...[
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      backgroundColor: pal.surfaceLight,
                      valueColor: AlwaysStoppedAnimation<Color>(pal.primary),
                    ),
                  ),
                ],
              ],
            ),
          );
        }),
      ],
    );
  }
}