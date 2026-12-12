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
  });

  int get totalIncome => mainIncome + sideIncome;

  factory AnalyticsSummaryModel.compute({
    required List<TransactionModel> allTransactions,
    required List<WalletModel> wallets,
    required List<InstallmentScheduleModel> installments,
    required int paydayDate,
    required bool cycleOnly,
  }) {
    final cycle = CycleDateHelper.getCycle(payday: paydayDate);
    final txList = cycleOnly
        ? allTransactions.where((t) {
            final d = t.createdAt.toLocal();
            return !d.isBefore(cycle.start) &&
                d.isBefore(cycle.end.add(const Duration(days: 1)));
          }).toList()
        : allTransactions;

    int income = 0;
    int side = 0;
    int expense = 0;
    final catMap = <String, int>{};

    for (final t in txList) {
      if (t.type == 'income') income += t.amount;
      if (t.type == 'side_income') side += t.amount;
      if (t.type == 'expense') {
        expense += t.amount;
        final cleanCat = t.parsedCategory
            .replaceAll(RegExp(r'\s*•\s*\d+x$'), '')
            .trim();
        catMap[cleanCat] = (catMap[cleanCat] ?? 0) + t.amount;
      }
    }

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

    for (final w in wallets) {
      if (w.isCredit) continue;
      liquid += w.balance;
      switch (w.walletType) {
        case 'bank':
          allocation['Bank'] = (allocation['Bank'] ?? 0) + w.balance;
          break;
        case 'ewallet':
          allocation['E-Wallet'] = (allocation['E-Wallet'] ?? 0) + w.balance;
          break;
        case 'nfc_card':
          allocation['Kartu NFC'] = (allocation['Kartu NFC'] ?? 0) + w.balance;
          break;
        default:
          allocation['Tunai'] = (allocation['Tunai'] ?? 0) + w.balance;
      }
    }

    final unpaid = installments.where((e) => e.status != 'paid').toList();
    final totalDebt = unpaid.fold<int>(0, (s, e) => s + e.amountDue);
    final limit30 = DateTime.now().add(const Duration(days: 30));
    final due30 = unpaid
        .where((e) => e.dueDate.isBefore(limit30))
        .fold<int>(0, (s, e) => s + e.amountDue);

    // Hitung Skor Kesehatan Finansial (0 - 100)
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
    );
  }
}