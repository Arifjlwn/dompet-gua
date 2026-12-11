import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../transactions/providers/transaction_provider.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txAsync = ref.watch(transactionsProvider);

    return txAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Gagal memuat analisa: $e')),
      data: (list) {
        final totalIn = list
            .where((t) => t.type == 'income')
            .fold<int>(0, (s, t) => s + t.amount);
        final totalOjol = list
            .where((t) => t.type == 'side_income')
            .fold<int>(0, (s, t) => s + t.amount);
        final totalOut = list
            .where((t) => t.type == 'expense')
            .fold<int>(0, (s, t) => s + t.amount);

        final net = (totalIn + totalOjol) - totalOut;
        final maxVal = [totalIn, totalOjol, totalOut, 100000]
            .reduce((a, b) => a > b ? a : b)
            .toDouble();

        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(transactionsProvider),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('ARUS KAS BERSIH',
                        style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                            letterSpacing: 1.1)),
                    const SizedBox(height: 6),
                    Text(
                      CurrencyFormatter.format(net),
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: net >= 0 ? AppColors.primary : AppColors.danger,
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      height: 190,
                      child: BarChart(
                        BarChartData(
                          maxY: maxVal * 1.2,
                          gridData: const FlGridData(show: false),
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            leftTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (val, _) {
                                  const labels = ['Masuk', 'Ojol', 'Keluar'];
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      labels[val.toInt()],
                                      style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 12),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          barGroups: [
                            _bar(0, totalIn.toDouble(), AppColors.secondary),
                            _bar(1, totalOjol.toDouble(), AppColors.primary),
                            _bar(2, totalOut.toDouble(), AppColors.danger),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _summaryRow('Pemasukan Utama', totalIn, AppColors.secondary),
              _summaryRow('Pendapatan Ojol', totalOjol, AppColors.primary),
              _summaryRow('Total Pengeluaran', totalOut, AppColors.danger),
            ],
          ),
        );
      },
    );
  }

  BarChartGroupData _bar(int x, double y, Color color) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          color: color,
          width: 28,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
        ),
      ],
    );
  }

  Widget _summaryRow(String label, int amount, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          Text(
            CurrencyFormatter.format(amount),
            style: TextStyle(color: color, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}