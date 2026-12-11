import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/cycle_date_helper.dart';
import '../../installments/providers/installment_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../wallets/providers/wallet_provider.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  bool _cycleOnly = true;
  final _extraSaveCtrl = TextEditingController(text: '500000');

  @override
  void dispose() {
    _extraSaveCtrl.dispose();
    super.dispose();
  }

  String _extractCategory(String note) {
    final match = RegExp(r'^\[([^\]]+)\]').firstMatch(note.trim());
    if (match != null) return match.group(1)!;
    return 'Umum / Lainnya';
  }

  @override
  Widget build(BuildContext context) {
    final txAsync = ref.watch(transactionsProvider);
    final settings = ref.watch(settingsProvider).valueOrNull;
    final wallets = ref.watch(walletsProvider).valueOrNull ?? [];
    final installments = ref.watch(installmentsProvider).valueOrNull ?? [];

    final totalWealth = wallets.fold<int>(0, (s, w) => s + w.balance);
    final totalDebt = installments
        .where((e) => e.status == 'unpaid')
        .fold<int>(0, (s, e) => s + e.amountDue);

    return txAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Gagal memuat analisa: $e')),
      data: (allTx) {
        final cycle = CycleDateHelper.getCycle(payday: settings?.paydayDate ?? 28);
        final txList = _cycleOnly
            ? allTx.where((t) {
                final d = t.createdAt.toLocal();
                return !d.isBefore(cycle.start) &&
                    d.isBefore(cycle.end.add(const Duration(days: 1)));
              }).toList()
            : allTx;

        int income = 0;
        int sideIncome = 0;
        int expense = 0;
        final Map<String, int> categoryTotals = {};

        for (final t in txList) {
          if (t.type == 'income') income += t.amount;
          if (t.type == 'side_income') sideIncome += t.amount;
          if (t.type == 'expense') {
            expense += t.amount;
            final cat = _extractCategory(t.note);
            categoryTotals[cat] = (categoryTotals[cat] ?? 0) + t.amount;
          }
        }

        final sortedCategories = categoryTotals.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        final totalIn = income + sideIncome;
        final net = totalIn - expense;
        final savingsRate = totalIn > 0 ? ((net / totalIn) * 100).clamp(-100, 100) : 0.0;
        final elapsedDays = DateTime.now().difference(cycle.start).inDays.clamp(1, 31);
        final dailyBurnRate = (expense / elapsedDays).round();
        final maxVal = [income, sideIncome, expense, 1].reduce((a, b) => a > b ? a : b).toDouble();

        final extraMonthly = (int.tryParse(_extraSaveCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 500000).clamp(10000, 100000000);
        final monthsToDebtFree = totalDebt > 0 ? (totalDebt / extraMonthly).ceil() : 0;
        final emergencyTarget = (expense > 0 ? expense : 3000000) * 3;
        final emergencyGap = (emergencyTarget - totalWealth).clamp(0, 999999999);
        final monthsToEmergency = emergencyGap > 0 ? (emergencyGap / extraMonthly).ceil() : 0;

        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(transactionsProvider);
            ref.invalidate(walletsProvider);
            ref.invalidate(installmentsProvider);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              Row(
                children: [
                  _periodChip(true, 'Periode Gajian Ini'),
                  const SizedBox(width: 8),
                  _periodChip(false, 'Semua Riwayat'),
                ],
              ),
              const SizedBox(height: 14),

              // Kartu Arus Kas & Daily Burn Rate
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0F292E), Color(0xFF0F172A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'SURPLUS / DEFISIT ARUS KAS',
                          style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.0),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Savings ${savingsRate.toStringAsFixed(0)}%',
                            style: TextStyle(
                              color: savingsRate >= 20 ? AppColors.primary : AppColors.warning,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${net >= 0 ? '+' : ''}${CurrencyFormatter.format(net)}',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: net >= 0 ? AppColors.primary : AppColors.danger,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Rata-rata pengeluaran harian (Burn Rate): ${CurrencyFormatter.format(dailyBurnRate)}/hari',
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 165,
                      child: BarChart(
                        BarChartData(
                          maxY: maxVal * 1.2,
                          gridData: const FlGridData(show: false),
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (val, _) {
                                  const labels = ['Gaji', 'Ojol', 'Keluar'];
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      labels[val.toInt()],
                                      style: const TextStyle(
                                          color: AppColors.textSecondary, fontSize: 11),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          barGroups: [
                            _bar(0, income.toDouble(), AppColors.secondary),
                            _bar(1, sideIncome.toDouble(), AppColors.primary),
                            _bar(2, expense.toDouble(), AppColors.danger),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _rowStat('Pemasukan Utama', income, AppColors.secondary),
              const SizedBox(height: 8),
              _rowStat('Pendapatan Ojol', sideIncome, AppColors.primary),
              const SizedBox(height: 8),
              _rowStat('Total Pengeluaran', expense, AppColors.danger),

              // Top Spending Breakdown ala Revolut
              if (sortedCategories.isNotEmpty) ...[
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'PENGELUARAN TERBESAR PER KATEGORI',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...sortedCategories.take(5).map((entry) {
                        final pct = expense > 0 ? (entry.value / expense) : 0.0;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    entry.key,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700, fontSize: 13),
                                  ),
                                  Text(
                                    '${CurrencyFormatter.format(entry.value)} (${(pct * 100).toStringAsFixed(0)}%)',
                                    style: const TextStyle(
                                        color: AppColors.danger,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: pct.clamp(0.0, 1.0),
                                  minHeight: 6,
                                  backgroundColor: AppColors.surfaceLight,
                                  valueColor: const AlwaysStoppedAnimation(AppColors.danger),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // Kalkulator Simulasi Finansial
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'KALKULATOR SIMULASI FINANSIAL',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _extraSaveCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Kemampuan Sisihkan Uang / Bulan (Rp)',
                        filled: true,
                        fillColor: AppColors.surfaceLight,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            totalDebt == 0
                                ? '• Bebas Hutang: Kamu tidak punya sisa cicilan!'
                                : '• Pelunasan Cicilan (${CurrencyFormatter.format(totalDebt)}): Lunas dalam ~$monthsToDebtFree bulan.',
                            style: const TextStyle(color: Colors.white, fontSize: 12, height: 1.5),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            emergencyGap == 0
                                ? '• Dana Darurat (3x Pengeluaran): Sudah aman terpenuhi!'
                                : '• Dana Darurat (${CurrencyFormatter.format(emergencyTarget)}): Kurang ${CurrencyFormatter.format(emergencyGap)} (~$monthsToEmergency bulan).',
                            style: const TextStyle(color: AppColors.primary, fontSize: 12, height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _periodChip(bool isCycle, String label) {
    final active = _cycleOnly == isCycle;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _cycleOnly = isCycle),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? AppColors.primary.withValues(alpha: 0.2) : AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: active ? AppColors.primary : AppColors.border),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: active ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  BarChartGroupData _bar(int x, double y, Color color) => BarChartGroupData(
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

  Widget _rowStat(String title, int amount, Color color) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            Text(CurrencyFormatter.format(amount),
                style: TextStyle(color: color, fontWeight: FontWeight.w800)),
          ],
        ),
      );
}