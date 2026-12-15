import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/providers/user_prefs_provider.dart';
import '../../../core/theme/card_brand_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/cycle_date_helper.dart';
import '../../settings/providers/settings_provider.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../models/installment_model.dart';
import '../providers/installment_provider.dart';

class _DebtAccountSummary {
  final String id;
  final String title;
  final String providerName;
  final int remainingDebt;
  final int monthlyPayment;
  final int remainingMonths;
  final int totalTenor;
  final int paidCount;
  final DateTime nextDueDate;

  const _DebtAccountSummary({
    required this.id,
    required this.title,
    required this.providerName,
    required this.remainingDebt,
    required this.monthlyPayment,
    required this.remainingMonths,
    required this.totalTenor,
    required this.paidCount,
    required this.nextDueDate,
  });
}

class DebtPayoffPlannerScreen extends ConsumerStatefulWidget {
  const DebtPayoffPlannerScreen({super.key});

  @override
  ConsumerState<DebtPayoffPlannerScreen> createState() =>
      _DebtPayoffPlannerScreenState();
}

class _DebtPayoffPlannerScreenState
    extends ConsumerState<DebtPayoffPlannerScreen> {
  double _extraMonthly = 500000;
  bool _snowballShortestFirst = true;
  int? _overrideMonthlyIncome;

  List<double> _simulateCurve({
    required List<_DebtAccountSummary> accounts,
    required int extraPerMonth,
  }) {
    if (accounts.isEmpty) return [0];
    final balances = accounts.map((a) => a.remainingDebt.toDouble()).toList();
    final mins = accounts.map((a) => a.monthlyPayment.toDouble()).toList();

    final curve = <double>[
      balances.fold<double>(0, (s, e) => s + e),
    ];

    for (int m = 1; m <= 60; m++) {
      double extraPool = extraPerMonth.toDouble();
      for (int i = 0; i < balances.length; i++) {
        if (balances[i] <= 0) {
          extraPool += mins[i];
          continue;
        }
        final pay = math.min(balances[i], mins[i]);
        balances[i] -= pay;
        if (balances[i] <= 0) {
          extraPool += (mins[i] - pay);
        }
      }
      for (int i = 0; i < balances.length; i++) {
        if (balances[i] <= 0 || extraPool <= 0) continue;
        final bonus = math.min(balances[i], extraPool);
        balances[i] -= bonus;
        extraPool -= bonus;
      }
      final rem = balances.fold<double>(0, (s, e) => s + e);
      curve.add(rem);
      if (rem <= 0) break;
    }
    return curve;
  }

  Future<void> _editMonthlyIncomeDialog(int currentIncome) async {
    final pal = context.colors;
    final ctrl = TextEditingController(text: '$currentIncome');
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Pemasukan Bulanan (Gaji)',
          style: TextStyle(
            color: pal.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: TextStyle(
            color: pal.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
          decoration: const InputDecoration(
            prefixText: 'Rp ',
            labelText: 'Nominal pemasukan per bulan',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: pal.primary,
              foregroundColor: const Color(0xFF090D16),
            ),
            onPressed: () {
              final v = int.tryParse(ctrl.text.trim()) ?? currentIncome;
              Navigator.pop(ctx, v.clamp(500000, 1000000000));
            },
            child: const Text(
              'Terapkan',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (result != null && mounted) {
      setState(() => _overrideMonthlyIncome = result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final schedules = ref.watch(installmentsProvider).valueOrNull ?? [];
    final wallets = ref.watch(walletsProvider).valueOrNull ?? [];
    final txs = ref.watch(transactionsProvider).valueOrNull ?? [];
    final settings = ref.watch(settingsProvider).valueOrNull;
    final prefs = ref.watch(userPrefsProvider);

    final payday = settings?.paydayDate ?? 28;
    final isFullOjol = prefs.effectiveFullTimeOjol;
    final cycle = CycleDateHelper.getCycle(
      payday: payday,
      isCalendarMonth: isFullOjol,
    );

    final cycleIncome = txs.where((t) {
      if (t.type != 'income' && t.type != 'side_income') return false;
      final d = t.createdAt.toLocal();
      return !d.isBefore(cycle.start) &&
          d.isBefore(cycle.end.add(const Duration(days: 1)));
    }).fold<int>(0, (sum, t) => sum + t.amount);

    final estimatedIncome = _overrideMonthlyIncome ??
        (cycleIncome > 0 ? cycleIncome : 6000000);

    final byContract = <String, List<InstallmentScheduleModel>>{};
    for (final s in schedules) {
      byContract.putIfAbsent(s.contractId, () => []).add(s);
    }

    final accounts = <_DebtAccountSummary>[];
    byContract.forEach((cId, list) {
      final unpaid = list.where((e) => e.status != 'paid').toList()
        ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
      if (unpaid.isEmpty) return;

      final paidCount = list.where((e) => e.status == 'paid').length;
      final remDebt = unpaid.fold<int>(0, (s, e) => s + e.amountDue);
      final monthly = unpaid.first.amountDue;
      accounts.add(
        _DebtAccountSummary(
          id: cId,
          title: unpaid.first.contractTitle,
          providerName: unpaid.first.providerName,
          remainingDebt: remDebt,
          monthlyPayment: monthly,
          remainingMonths: unpaid.length,
          totalTenor: unpaid.first.totalTenor,
          paidCount: paidCount,
          nextDueDate: unpaid.first.dueDate,
        ),
      );
    });

    for (final w in wallets.where((w) => w.isCredit)) {
      final used =
          (w.effectiveMaxLimit - w.balance).clamp(0, w.effectiveMaxLimit);
      if (used <= 0) continue;
      final alreadyCovered = accounts.any((a) =>
          a.providerName.toLowerCase().contains(w.name.toLowerCase()) ||
          w.name.toLowerCase().contains(a.providerName.toLowerCase()));
      if (!alreadyCovered) {
        accounts.add(
          _DebtAccountSummary(
            id: 'wallet_${w.id}',
            title: w.name,
            providerName: w.name,
            remainingDebt: used,
            monthlyPayment: used,
            remainingMonths: 1,
            totalTenor: 1,
            paidCount: 0,
            nextDueDate: DateTime.now().add(const Duration(days: 15)),
          ),
        );
      }
    }

    if (_snowballShortestFirst) {
      accounts.sort((a, b) => a.remainingDebt.compareTo(b.remainingDebt));
    } else {
      accounts.sort((a, b) => b.monthlyPayment.compareTo(a.monthlyPayment));
    }

    final totalDebt = accounts.fold<int>(0, (s, a) => s + a.remainingDebt);
    final monthlyBurden =
        accounts.fold<int>(0, (s, a) => s + a.monthlyPayment);
    final dtiRatio = estimatedIncome > 0
        ? ((monthlyBurden / estimatedIncome) * 100).clamp(0.0, 150.0)
        : 0.0;

    final dtiColor = dtiRatio <= 30
        ? pal.primary
        : (dtiRatio <= 40 ? pal.warning : pal.danger);
    final dtiStatusLabel = dtiRatio <= 30
        ? 'AMAN (<30%)'
        : (dtiRatio <= 40 ? 'WASPADA (30-40%)' : 'KRITIS (>40%)');

    final normalCurve = _simulateCurve(accounts: accounts, extraPerMonth: 0);
    final extraCurve = _simulateCurve(
      accounts: accounts,
      extraPerMonth: _extraMonthly.round(),
    );

    final normalMonths = math.max(0, normalCurve.length - 1);
    final extraMonths = math.max(0, extraCurve.length - 1);
    final monthsSaved = math.max(0, normalMonths - extraMonths);

    final now = DateTime.now();
    final monthFmt = DateFormat('MMM yyyy');
    final normalTargetDate = DateTime(now.year, now.month + normalMonths, 1);
    final extraTargetDate = DateTime(now.year, now.month + extraMonths, 1);

    final chartMaxX = math.max(1, normalMonths).toDouble();
    final chartMaxY = math.max(100000.0, totalDebt.toDouble() * 1.08);

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr.isEn ? 'Debt Payoff Planner' : 'Perencana Pelunasan Utang',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            Text(
              'Debt-to-Income & Simulasi Bebas Utang',
              style: TextStyle(
                color: pal.textSecondary,
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 44),
            children: [
              // 1. KARTU GAUGE RASIO UTANG VS GAJI (DTI)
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'RASIO UTANG VS GAJI (DTI)',
                          style: TextStyle(
                            color: pal.textSecondary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                        InkWell(
                          onTap: () =>
                              _editMonthlyIncomeDialog(estimatedIncome),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: pal.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Iconsax.edit_2_copy,
                                    size: 11, color: pal.primary),
                                const SizedBox(width: 4),
                                Text(
                                  'Ubah Gaji',
                                  style: TextStyle(
                                    color: pal.primary,
                                    fontSize: 10,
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
                                'Cicilan / Bln',
                                style: TextStyle(
                                  color: pal.textSecondary,
                                  fontSize: 10.5,
                                ),
                              ),
                              const SizedBox(height: 3),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  CurrencyFormatter.format(monthlyBurden),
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
                          width: 116,
                          height: 116,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox(
                                width: 104,
                                height: 104,
                                child: CircularProgressIndicator(
                                  value: (dtiRatio / 100).clamp(0.0, 1.0),
                                  strokeWidth: 9,
                                  backgroundColor: pal.surfaceLight,
                                  valueColor:
                                      AlwaysStoppedAnimation<Color>(dtiColor),
                                ),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${dtiRatio.toStringAsFixed(0)}%',
                                    style: TextStyle(
                                      color: pal.textPrimary,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: dtiColor.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      dtiRatio <= 30
                                          ? 'AMAN'
                                          : (dtiRatio <= 40
                                              ? 'WASPADA'
                                              : 'KRITIS'),
                                      style: TextStyle(
                                        color: dtiColor,
                                        fontSize: 8.5,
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
                                'Gaji / Pemasukan',
                                style: TextStyle(
                                  color: pal.textSecondary,
                                  fontSize: 10.5,
                                ),
                              ),
                              const SizedBox(height: 3),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  CurrencyFormatter.format(estimatedIncome),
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
                          child: _zoneBar(
                            pal.primary,
                            'Aman <30%',
                            dtiRatio <= 30,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _zoneBar(
                            pal.warning,
                            'Waspada 30-40%',
                            dtiRatio > 30 && dtiRatio <= 40,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _zoneBar(
                            pal.danger,
                            'Kritis >40%',
                            dtiRatio > 40,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: pal.surfaceLight,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: pal.border),
                      ),
                      child: Text(
                        'Total Sisa Utang: ${CurrencyFormatter.format(totalDebt)} • ${accounts.length} Akun Aktif ($dtiStatusLabel)',
                        style: TextStyle(
                          color: pal.textSecondary,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 2. GRAFIK PROYEKSI PELUNASAN UTANG
              Container(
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
                          'PROYEKSI PELUNASAN UTANG',
                          style: TextStyle(
                            color: pal.textSecondary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                        Text(
                          accounts.isEmpty
                              ? 'Bebas Utang'
                              : 'Lunas ${monthFmt.format(extraTargetDate)}',
                          style: TextStyle(
                            color: pal.warning,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      accounts.isEmpty
                          ? 'Tidak ada tanggungan cicilan aktif saat ini'
                          : 'Standar: ${monthFmt.format(normalTargetDate)} ($normalMonths bln) → Ekstra: ${monthFmt.format(extraTargetDate)} ($extraMonths bln)',
                      style: TextStyle(
                        color: pal.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 165,
                      child: accounts.isEmpty
                          ? Center(
                              child: Text(
                                '🎉 Semua cicilan & limit sudah lunas!',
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
                                          1, (chartMaxX / 4).ceilToDouble()),
                                      getTitlesWidget: (val, _) {
                                        final m = val.round();
                                        if (m > normalMonths) {
                                          return const SizedBox.shrink();
                                        }
                                        final dt = DateTime(
                                            now.year, now.month + m, 1);
                                        return Padding(
                                          padding:
                                              const EdgeInsets.only(top: 5),
                                          child: Text(
                                            DateFormat('MMM').format(dt),
                                            style: TextStyle(
                                              color: pal.textSecondary,
                                              fontSize: 9.5,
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
                                      for (int i = 0;
                                          i < normalCurve.length;
                                          i++)
                                        FlSpot(i.toDouble(), normalCurve[i]),
                                    ],
                                    isCurved: true,
                                    color: pal.primary,
                                    barWidth: 2.6,
                                    dotData: const FlDotData(show: false),
                                    belowBarData: BarAreaData(
                                      show: true,
                                      color:
                                          pal.primary.withValues(alpha: 0.12),
                                    ),
                                  ),
                                  if (_extraMonthly > 0)
                                    LineChartBarData(
                                      spots: [
                                        for (int i = 0;
                                            i < extraCurve.length;
                                            i++)
                                          FlSpot(i.toDouble(), extraCurve[i]),
                                      ],
                                      isCurved: true,
                                      color: pal.warning,
                                      barWidth: 2.8,
                                      dashArray: [6, 4],
                                      dotData: FlDotData(
                                        show: true,
                                        checkToShowDot: (spot, _) =>
                                            spot.x.round() == extraMonths,
                                      ),
                                      belowBarData: BarAreaData(
                                        show: true,
                                        color: pal.warning
                                            .withValues(alpha: 0.14),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                    ),
                    if (accounts.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: pal.warning.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: pal.warning.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          monthsSaved > 0
                              ? '✨ Lunas $monthsSaved bulan lebih cepat (Target ${monthFmt.format(extraTargetDate)})!'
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
              ),
              const SizedBox(height: 14),

              // 3. SLIDER TAMBAH PEMBAYARAN EKSTRA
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
                      'TAMBAH PEMBAYARAN EKSTRA',
                      style: TextStyle(
                        color: pal.textSecondary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: _extraMonthly <= 0
                              ? null
                              : () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _extraMonthly =
                                      (_extraMonthly - 100000)
                                          .clamp(0, 3000000));
                                },
                          icon: Icon(LucideIcons.circleMinus,
                              color: pal.textSecondary),
                        ),
                        RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text:
                                    '+ ${CurrencyFormatter.format(_extraMonthly.round())}',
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
                          onPressed: _extraMonthly >= 3000000
                              ? null
                              : () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _extraMonthly =
                                      (_extraMonthly + 100000)
                                          .clamp(0, 3000000));
                                },
                          icon: Icon(LucideIcons.circlePlus,
                              color: pal.primary),
                        ),
                      ],
                    ),
                    Slider(
                      value: _extraMonthly,
                      min: 0,
                      max: 3000000,
                      divisions: 30,
                      activeColor: pal.warning,
                      inactiveColor: pal.surfaceLight,
                      onChanged: (v) {
                        setState(() => _extraMonthly = v);
                      },
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Rp 0',
                            style: TextStyle(
                                color: pal.textSecondary, fontSize: 10)),
                        Text('Rp 1 Jt',
                            style: TextStyle(
                                color: pal.textSecondary, fontSize: 10)),
                        Text('Rp 2 Jt',
                            style: TextStyle(
                                color: pal.textSecondary, fontSize: 10)),
                        Text('Rp 3 Jt',
                            style: TextStyle(
                                color: pal.textSecondary, fontSize: 10)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 4. DAFTAR PRIORITAS CICILAN AKTIF
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'PRIORITAS PELUNASAN (${accounts.length})',
                    style: TextStyle(
                      color: pal.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() =>
                          _snowballShortestFirst = !_snowballShortestFirst);
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: pal.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _snowballShortestFirst
                            ? 'Metode: Snowball (Terkecil)'
                            : 'Metode: Beban Terbesar',
                        style: TextStyle(
                          color: pal.primary,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ...List.generate(accounts.length, (i) {
                final acc = accounts[i];
                final brand = CardBrandConfig.resolve(
                  acc.providerName,
                  'credit',
                );
                final progress = acc.totalTenor > 0
                    ? (acc.paidCount / acc.totalTenor).clamp(0.0, 1.0)
                    : 0.0;
                final lunasEst = DateTime(
                    now.year, now.month + acc.remainingMonths, 1);

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: pal.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: i == 0
                          ? pal.primary.withValues(alpha: 0.5)
                          : pal.border,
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
                            'Sisa Utang: ${CurrencyFormatter.format(acc.remainingDebt)}',
                            style: TextStyle(
                              color: pal.textSecondary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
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
                              'Prioritas ${i + 1}',
                              style: TextStyle(
                                color: i == 0 ? pal.primary : pal.warning,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${acc.remainingMonths} bln tersisa • Lunas ${monthFmt.format(lunasEst)}',
                              style: TextStyle(
                                color: pal.textSecondary,
                                fontSize: 10.5,
                              ),
                            ),
                          ),
                          Text(
                            '${(progress * 100).round()}%',
                            style: TextStyle(
                              color: pal.primary,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 5,
                          backgroundColor: pal.surfaceLight,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(pal.primary),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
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