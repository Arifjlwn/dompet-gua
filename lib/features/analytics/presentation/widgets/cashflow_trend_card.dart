import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../models/analytics_summary_model.dart';

class CashflowTrendCard extends ConsumerStatefulWidget {
  final AnalyticsSummaryModel summary;

  const CashflowTrendCard({super.key, required this.summary});

  @override
  ConsumerState<CashflowTrendCard> createState() => _CashflowTrendCardState();
}

class _CashflowTrendCardState extends ConsumerState<CashflowTrendCard> {
  bool _showMonthly6M = true;

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final points = _showMonthly6M
        ? widget.summary.sixMonthTrend
        : widget.summary.cycleDailyTrend;

    final prevExp = widget.summary.prevCycleExpense;
    final currExp = widget.summary.totalExpense;
    final expDeltaPct = prevExp > 0
        ? (((currExp - prevExp) / prevExp) * 100).round()
        : 0;

    double maxY = 100000;
    for (final p in points) {
      if (p.income > maxY) maxY = p.income.toDouble();
      if (p.expense > maxY) maxY = p.expense.toDouble();
    }
    maxY *= 1.15;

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
          Row(
            children: [
              Icon(Iconsax.trend_up, size: 15, color: pal.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'TREN ARUS KAS & INSIGHT',
                  style: TextStyle(
                    color: pal.textSecondary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
              _modeToggle(pal, '6 Bulan', true),
              const SizedBox(width: 6),
              _modeToggle(pal, 'Harian', false),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _legendDot(pal.primary, 'Pemasukan'),
              const SizedBox(width: 14),
              _legendDot(pal.danger, 'Pengeluaran'),
              const Spacer(),
              if (prevExp > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: (expDeltaPct <= 0 ? pal.primary : pal.danger)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    expDeltaPct <= 0
                        ? 'Hemat ${expDeltaPct.abs()}% vs siklus lalu'
                        : 'Naik $expDeltaPct% vs siklus lalu',
                    style: TextStyle(
                      color: expDeltaPct <= 0 ? pal.primary : pal.danger,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 175,
            child: points.isEmpty
                ? Center(
                    child: Text(
                      'Belum ada data tren transaksi pada rentang ini.',
                      style: TextStyle(color: pal.textSecondary, fontSize: 12),
                    ),
                  )
                : LineChart(
                    LineChartData(
                      minX: 0,
                      maxX: math.max(1, points.length - 1).toDouble(),
                      minY: 0,
                      maxY: maxY,
                      lineTouchData: LineTouchData(
                        touchTooltipData: LineTouchTooltipData(
                          getTooltipColor: (_) => const Color(0xFF0F172A),
                          tooltipRoundedRadius: 10,
                          fitInsideHorizontally: true,
                          getTooltipItems: (touchedSpots) {
                            return touchedSpots.map((spot) {
                              final isExpenseLine = spot.barIndex == 1;
                              final prefix =
                                  isExpenseLine ? 'Keluar: ' : 'Masuk: ';
                              return LineTooltipItem(
                                '$prefix${CurrencyFormatter.format(spot.y.round())}',
                                TextStyle(
                                  color:
                                      isExpenseLine ? pal.danger : pal.primary,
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
                        horizontalInterval: maxY / 3,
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
                            reservedSize: 42,
                            interval: maxY / 3,
                            getTitlesWidget: (val, _) {
                              if (val <= 0) {
                                return Text(
                                  '0',
                                  style: TextStyle(
                                    color: pal.textSecondary,
                                    fontSize: 9,
                                  ),
                                );
                              }
                              final jt = val / 1000000;
                              final lbl = jt >= 1
                                  ? '${jt.toStringAsFixed(1)}jt'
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
                                1, (points.length / 5).ceilToDouble()),
                            getTitlesWidget: (val, _) {
                              final idx = val.round();
                              if (idx < 0 || idx >= points.length) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  points[idx].label,
                                  style: TextStyle(
                                    color: pal.textSecondary,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w600,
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
                            for (int i = 0; i < points.length; i++)
                              FlSpot(
                                  i.toDouble(), points[i].income.toDouble()),
                          ],
                          isCurved: true,
                          preventCurveOverShooting: true,
                          color: pal.primary,
                          barWidth: 2.6,
                          dotData: FlDotData(show: points.length <= 8),
                          belowBarData: BarAreaData(
                            show: true,
                            color: pal.primary.withValues(alpha: 0.12),
                          ),
                        ),
                        LineChartBarData(
                          spots: [
                            for (int i = 0; i < points.length; i++)
                              FlSpot(
                                  i.toDouble(), points[i].expense.toDouble()),
                          ],
                          isCurved: true,
                          preventCurveOverShooting: true,
                          color: pal.danger,
                          barWidth: 2.6,
                          dotData: FlDotData(show: points.length <= 8),
                          belowBarData: BarAreaData(
                            show: true,
                            color: pal.danger.withValues(alpha: 0.10),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _miniInsight(
                  pal,
                  'Hari Terboros',
                  widget.summary.peakSpendingDay,
                  pal.warning,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _miniInsight(
                  pal,
                  'Rata-rata / Hari',
                  CurrencyFormatter.format(widget.summary.dailyBurnRate),
                  const Color(0xFF38BDF8),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _miniInsight(
                  pal,
                  'Total Transaksi',
                  '${widget.summary.txCount}x',
                  pal.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _modeToggle(AppPalette pal, String label, bool isMonthly) {
    final active = _showMonthly6M == isMonthly;
    return InkWell(
      onTap: () {
        if (_showMonthly6M == isMonthly) return;
        HapticFeedback.selectionClick();
        setState(() => _showMonthly6M = isMonthly);
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active ? pal.primary.withValues(alpha: 0.18) : pal.surfaceLight,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? pal.primary : pal.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? pal.primary : pal.textSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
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

  Widget _miniInsight(
      AppPalette pal, String label, String value, Color accent) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: pal.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: pal.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: pal.textSecondary, fontSize: 9.5),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: accent,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}