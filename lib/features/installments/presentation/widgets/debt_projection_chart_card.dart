import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../models/debt_payoff_plan_model.dart';

class DebtProjectionChartCard extends StatelessWidget {
  final DebtPayoffPlanModel plan;
  final int extraMonthly;

  const DebtProjectionChartCard({
    super.key,
    required this.plan,
    required this.extraMonthly,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final now = DateTime.now();
    final monthFmt = DateFormat('MMM yyyy');
    final chartMaxX = math.max(1, plan.normalMonths).toDouble();
    final chartMaxY = math.max(100000.0, plan.totalDebt.toDouble() * 1.08);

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
                'KAPAN SEMUA CICILAN LUNAS?',
                style: TextStyle(
                  color: pal.textSecondary,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: pal.warning.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  plan.accounts.isEmpty
                      ? 'Lunas'
                      : 'Target: ${monthFmt.format(plan.extraTargetDate)}',
                  style: TextStyle(
                    color: pal.warning,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (plan.accounts.isNotEmpty) ...[
            Row(
              children: [
                _legendItem(
                  pal.primary,
                  'Normal (${monthFmt.format(plan.normalTargetDate)})',
                ),
                const SizedBox(width: 14),
                if (extraMonthly > 0)
                  _legendItem(
                    pal.warning,
                    'Pakai Ekstra (${monthFmt.format(plan.extraTargetDate)})',
                  ),
              ],
            ),
            const SizedBox(height: 14),
          ],
          SizedBox(
            height: 165,
            child: plan.accounts.isEmpty
                ? Center(
                    child: Text(
                      '🎉 Tidak ada cicilan aktif saat ini!',
                      style: TextStyle(
                        color: pal.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  )
                : LineChart(
                    LineChartData(
                      minX: 0,
                      maxX: chartMaxX,
                      minY: 0,
                      maxY: chartMaxY,
                      lineTouchData: LineTouchData(
                        touchTooltipData: LineTouchTooltipData(
                          getTooltipColor: (_) => const Color(0xFF0F172A),
                          tooltipRoundedRadius: 10,
                          getTooltipItems: (touchedSpots) {
                            return touchedSpots.map((spot) {
                              final isExtraLine = spot.barIndex == 1;
                              final prefix =
                                  isExtraLine ? 'Ekstra: ' : 'Normal: ';
                              return LineTooltipItem(
                                '$prefix${CurrencyFormatter.format(spot.y.round())}',
                                TextStyle(
                                  color: isExtraLine ? pal.warning : pal.primary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              );
                            }).toList();
                          },
                        ),
                      ),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: chartMaxY / 3,
                        getDrawingHorizontalLine: (_) => FlLine(
                          color: pal.border.withValues(alpha: 0.6),
                          strokeWidth: 1,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 44,
                            interval: chartMaxY / 3,
                            getTitlesWidget: (val, _) {
                              if (val <= 0) {
                                return Text(
                                  'Rp 0',
                                  style: TextStyle(
                                    color: pal.textSecondary,
                                    fontSize: 9,
                                  ),
                                );
                              }
                              final jt = val / 1000000;
                              final lbl = jt >= 1
                                  ? '${jt.toStringAsFixed(0)}jt'
                                  : '${(val / 1000).round()}k';
                              return Text(
                                lbl,
                                style: TextStyle(
                                  color: pal.textSecondary,
                                  fontSize: 9,
                                ),
                              );
                            },
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: math.max(
                                1, (chartMaxX / 4).ceilToDouble()),
                            getTitlesWidget: (val, _) {
                              final m = val.round();
                              if (m > plan.normalMonths) {
                                return const SizedBox.shrink();
                              }
                              final dt = DateTime(now.year, now.month + m, 1);
                              return Padding(
                                padding: const EdgeInsets.only(top: 5),
                                child: Text(
                                  DateFormat('MMM yy').format(dt),
                                  style: TextStyle(
                                    color: pal.textSecondary,
                                    fontSize: 9,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          spots: [
                            for (int i = 0; i < plan.normalCurve.length; i++)
                              FlSpot(i.toDouble(), plan.normalCurve[i]),
                          ],
                          isCurved: true,
                          preventCurveOverShooting: true,
                          color: pal.primary,
                          barWidth: 2.6,
                          dotData: const FlDotData(show: false),
                          belowBarData: BarAreaData(
                            show: true,
                            color: pal.primary.withValues(alpha: 0.12),
                          ),
                        ),
                        if (extraMonthly > 0)
                          LineChartBarData(
                            spots: [
                              for (int i = 0; i < plan.extraCurve.length; i++)
                                FlSpot(i.toDouble(), plan.extraCurve[i]),
                            ],
                            isCurved: true,
                            preventCurveOverShooting: true,
                            color: pal.warning,
                            barWidth: 2.8,
                            dashArray: [6, 4],
                            dotData: FlDotData(
                              show: true,
                              checkToShowDot: (spot, _) =>
                                  spot.x.round() == plan.extraMonths,
                            ),
                            belowBarData: BarAreaData(
                              show: true,
                              color: pal.warning.withValues(alpha: 0.14),
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
          if (plan.accounts.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: pal.warning.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: pal.warning.withValues(alpha: 0.4),
                ),
              ),
              child: Text(
                plan.monthsSaved > 0
                    ? '✨ Tambah ${CurrencyFormatter.format(extraMonthly)}/bln bikin lunas ${plan.monthsSaved} bulan lebih cepat!'
                    : 'Geser slider di bawah untuk simulasi percepatan pelunasan.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: pal.warning,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _legendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}