import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import '../../../core/utils/cycle_date_helper.dart';
import '../../installments/models/installment_model.dart';
import '../../transactions/models/transaction_model.dart';
import '../../wallets/models/wallet_model.dart';

class CategorySlice {
  final String name;
  final int amount;
  final double ratio;

  const CategorySlice({
    required this.name,
    required this.amount,
    required this.ratio,
  });
}

class TrendDataPoint {
  final String label;
  final int income;
  final int expense;

  const TrendDataPoint({
    required this.label,
    required this.income,
    required this.expense,
  });
}

class AnalyticsSummaryModel {
  final int mainIncome;
  final int sideIncome;
  final int totalExpense;
  final int netCashflow;
  final double savingsRate;
  final int dailyBurnRate;
  final int totalLiquidAssets;
  final int totalUnpaidDebt;
  final int dueNext30Days;
  final int healthScore;
  final String healthLabel;
  final List<CategorySlice> topCategories;
  final Map<String, int> assetAllocation;
  final int prevCycleExpense;
  final int prevCycleIncome;
  final List<TrendDataPoint> cycleDailyTrend;
  final List<TrendDataPoint> sixMonthTrend;
  final String peakSpendingDay;
  final int txCount;

  const AnalyticsSummaryModel({
    required this.mainIncome,
    required this.sideIncome,
    required this.totalExpense,
    required this.netCashflow,
    required this.savingsRate,
    required this.dailyBurnRate,
    required this.totalLiquidAssets,
    required this.totalUnpaidDebt,
    required this.dueNext30Days,
    required this.healthScore,
    required this.healthLabel,
    required this.topCategories,
    required this.assetAllocation,
    this.prevCycleExpense = 0,
    this.prevCycleIncome = 0,
    this.cycleDailyTrend = const [],
    this.sixMonthTrend = const [],
    this.peakSpendingDay = '-',
    this.txCount = 0,
  });

  factory AnalyticsSummaryModel.empty() => const AnalyticsSummaryModel(
        mainIncome: 0,
        sideIncome: 0,
        totalExpense: 0,
        netCashflow: 0,
        savingsRate: 0,
        dailyBurnRate: 0,
        totalLiquidAssets: 0,
        totalUnpaidDebt: 0,
        dueNext30Days: 0,
        healthScore: 50,
        healthLabel: 'Perlu Waspada',
        topCategories: [],
        assetAllocation: {},
      );

  int get totalIncome => mainIncome + sideIncome;

  static Future<AnalyticsSummaryModel> computeAsync({
    required List<TransactionModel> allTransactions,
    required List<WalletModel> wallets,
    required List<InstallmentScheduleModel> installments,
    required int paydayDate,
    required bool cycleOnly,
  }) {
    final payload = <String, dynamic>{
      'paydayDate': paydayDate,
      'cycleOnly': cycleOnly,
      'transactions': [
        for (final t in allTransactions)
          {
            'type': t.type,
            'amount': t.amount,
            'category': t.parsedCategory,
            'createdAtMs': t.createdAt.millisecondsSinceEpoch,
          },
      ],
      'wallets': [
        for (final w in wallets)
          {
            'isCredit': w.isCredit,
            'walletType': w.walletType,
            'balance': w.balance,
          },
      ],
      'installments': [
        for (final i in installments)
          {
            'status': i.status,
            'amountDue': i.amountDue,
            'dueDateMs': i.dueDate.millisecondsSinceEpoch,
          },
      ],
    };

    return compute(_computeInIsolate, payload);
  }

  static AnalyticsSummaryModel _computeInIsolate(Map<String, dynamic> args) {
    final paydayDate = args['paydayDate'] as int;
    final cycleOnly = args['cycleOnly'] as bool;
    final rawTxs = args['transactions'] as List;
    final rawWallets = args['wallets'] as List;
    final rawInst = args['installments'] as List;

    final cycle = CycleDateHelper.getCycle(payday: paydayDate);
    final cycleEndExclusive = cycle.end.add(const Duration(days: 1));
    final prevCycleStart = DateTime(
        cycle.start.year, cycle.start.month - 1, cycle.start.day);

    int income = 0;
    int side = 0;
    int expense = 0;
    int prevExpense = 0;
    int prevIncome = 0;
    int txCount = 0;

    final catMap = <String, int>{};
    final weekdaySpend = <int, int>{};
    final dailyBucket = <String, List<int>>{};
    final monthlyBucket = <String, List<int>>{};

    final now = DateTime.now();
    for (int i = 5; i >= 0; i--) {
      final mDate = DateTime(now.year, now.month - i, 1);
      final key =
          '${mDate.year}-${mDate.month.toString().padLeft(2, '0')}';
      monthlyBucket[key] = [0, 0];
    }

    for (final item in rawTxs) {
      final t = item as Map<String, dynamic>;
      final d = DateTime.fromMillisecondsSinceEpoch(t['createdAtMs'] as int)
          .toLocal();
      final type = t['type'] as String;
      final amount = t['amount'] as int;

      final mKey = '${d.year}-${d.month.toString().padLeft(2, '0')}';
      if (monthlyBucket.containsKey(mKey)) {
        if (type == 'income' || type == 'side_income') {
          monthlyBucket[mKey]![0] += amount;
        } else if (type == 'expense') {
          monthlyBucket[mKey]![1] += amount;
        }
      }

      if (!d.isBefore(prevCycleStart) && d.isBefore(cycle.start)) {
        if (type == 'expense') prevExpense += amount;
        if (type == 'income' || type == 'side_income') prevIncome += amount;
      }

      if (cycleOnly) {
        if (d.isBefore(cycle.start) || !d.isBefore(cycleEndExclusive)) {
          continue;
        }
      }

      txCount++;
      final dayKey = DateFormat('dd/MM').format(d);
      dailyBucket.putIfAbsent(dayKey, () => [0, 0]);

      if (type == 'income') {
        income += amount;
        dailyBucket[dayKey]![0] += amount;
      }
      if (type == 'side_income') {
        side += amount;
        dailyBucket[dayKey]![0] += amount;
      }
      if (type == 'expense') {
        expense += amount;
        dailyBucket[dayKey]![1] += amount;
        weekdaySpend[d.weekday] = (weekdaySpend[d.weekday] ?? 0) + amount;
        final rawCat = t['category'] as String;
        final cleanCat =
            rawCat.replaceAll(RegExp(r'\s*•\s*\d+x$'), '').trim();
        catMap[cleanCat] = (catMap[cleanCat] ?? 0) + amount;
      }
    }

    const dayNames = <int, String>{
      1: 'Senin',
      2: 'Selasa',
      3: 'Rabu',
      4: 'Kamis',
      5: 'Jumat',
      6: 'Sabtu',
      7: 'Minggu',
    };
    String peakDay = '-';
    int peakAmt = 0;
    weekdaySpend.forEach((wd, amt) {
      if (amt > peakAmt) {
        peakAmt = amt;
        peakDay = dayNames[wd] ?? '-';
      }
    });

    final dailyTrend = dailyBucket.entries
        .map((e) => TrendDataPoint(
              label: e.key,
              income: e.value[0],
              expense: e.value[1],
            ))
        .toList();

    final sixMonthTrend = <TrendDataPoint>[];
    monthlyBucket.forEach((key, vals) {
      final parts = key.split('-');
      final dt = DateTime(int.parse(parts[0]), int.parse(parts[1]), 1);
      sixMonthTrend.add(
        TrendDataPoint(
          label: DateFormat('MMM').format(dt),
          income: vals[0],
          expense: vals[1],
        ),
      );
    });

    final sortedCats = catMap.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final slices = sortedCats
        .map((e) => CategorySlice(
              name: e.key,
              amount: e.value,
              ratio: expense > 0 ? (e.value / expense).clamp(0.0, 1.0) : 0.0,
            ))
        .toList();

    final totalIn = income + side;
    final net = totalIn - expense;
    final savRate =
        totalIn > 0 ? ((net / totalIn) * 100).clamp(-100.0, 100.0) : 0.0;
    final elapsed =
        DateTime.now().difference(cycle.start).inDays.clamp(1, 31);
    final burnRate = (expense / elapsed).round();

    int liquid = 0;
    final allocation = <String, int>{
      'Bank': 0,
      'E-Wallet': 0,
      'Kartu NFC': 0,
      'Tunai': 0,
    };

    for (final item in rawWallets) {
      final w = item as Map<String, dynamic>;
      if (w['isCredit'] == true) continue;
      final bal = w['balance'] as int;
      liquid += bal;
      switch (w['walletType'] as String) {
        case 'bank':
          allocation['Bank'] = (allocation['Bank'] ?? 0) + bal;
          break;
        case 'ewallet':
          allocation['E-Wallet'] = (allocation['E-Wallet'] ?? 0) + bal;
          break;
        case 'nfc_card':
          allocation['Kartu NFC'] = (allocation['Kartu NFC'] ?? 0) + bal;
          break;
        default:
          allocation['Tunai'] = (allocation['Tunai'] ?? 0) + bal;
      }
    }

    int totalDebt = 0;
    int due30 = 0;
    final limit30 = DateTime.now().add(const Duration(days: 30));

    for (final item in rawInst) {
      final inst = item as Map<String, dynamic>;
      if (inst['status'] == 'paid') continue;
      final dueAmt = inst['amountDue'] as int;
      totalDebt += dueAmt;
      final dueDate =
          DateTime.fromMillisecondsSinceEpoch(inst['dueDateMs'] as int);
      if (dueDate.isBefore(limit30)) {
        due30 += dueAmt;
      }
    }

    int score = 50;
    if (net > 0) score += 20;
    if (savRate >= 20) score += 15;
    if (liquid >= due30 && due30 > 0) score += 15;
    if (due30 > liquid && due30 > 0) score -= 20;
    if (net < 0) score -= 15;
    score = score.clamp(10, 100);

    final label = score >= 75
        ? 'Sangat Sehat'
        : (score >= 45 ? 'Perlu Waspada' : 'Prioritas Pelunasan');

    return AnalyticsSummaryModel(
      mainIncome: income,
      sideIncome: side,
      totalExpense: expense,
      netCashflow: net,
      savingsRate: savRate,
      dailyBurnRate: burnRate,
      totalLiquidAssets: liquid,
      totalUnpaidDebt: totalDebt,
      dueNext30Days: due30,
      healthScore: score,
      healthLabel: label,
      topCategories: slices,
      assetAllocation: allocation,
      prevCycleExpense: prevExpense,
      prevCycleIncome: prevIncome,
      cycleDailyTrend: dailyTrend,
      sixMonthTrend: sixMonthTrend,
      peakSpendingDay: peakDay,
      txCount: txCount,
    );
  }
}