import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/tx_category_helper.dart';
import '../../models/analytics_summary_model.dart';

class CategoryBreakdownCard extends ConsumerWidget {
  final List<CategorySlice> categories;
  final int totalExpense;

  const CategoryBreakdownCard({
    super.key,
    required this.categories,
    required this.totalExpense,
  });

  static const List<Color> _palette = [
    Color(0xFF059669),
    Color(0xFF0284C7),
    Color(0xFFD97706),
    Color(0xFFE11D48),
    Color(0xFF9333EA),
    Color(0xFFDB2777),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: pal.border),
        boxShadow: pal.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr.categorySpendHeader,
            style: TextStyle(
              color: pal.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 12),
          if (categories.isEmpty)
            Text(
              tr.emptyExpensePeriod,
              style: TextStyle(color: pal.textSecondary, fontSize: 12),
            )
          else ...[
            SizedBox(
              height: 150,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 34,
                  sections: List.generate(categories.length, (i) {
                    final item = categories[i];
                    final color = _palette[i % _palette.length];
                    return PieChartSectionData(
                      value: item.amount.toDouble(),
                      color: color,
                      radius: 28,
                      title: item.ratio >= 0.12
                          ? '${(item.ratio * 100).toStringAsFixed(0)}%'
                          : '',
                      titleStyle: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    );
                  }),
                ),
              ),
            ),
            const SizedBox(height: 14),
            ...List.generate(categories.length, (i) {
              final entry = categories[i];
              final color = _palette[i % _palette.length];
              final catIcon = TxCategoryVisual.resolve(
                note: '[${entry.name}]',
                type: 'expense',
              ).icon;

              return Padding(
                padding: const EdgeInsets.only(bottom: 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: Icon(catIcon, size: 13, color: color),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  entry.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      color: pal.textPrimary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${CurrencyFormatter.format(entry.amount)} (${(entry.ratio * 100).toStringAsFixed(0)}%)',
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: entry.ratio,
                        minHeight: 5,
                        backgroundColor: pal.surfaceLight,
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}