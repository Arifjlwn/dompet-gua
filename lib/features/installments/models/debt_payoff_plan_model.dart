import 'dart:math' as math;
import '../../../core/utils/cycle_date_helper.dart';
import '../../transactions/models/transaction_model.dart';
import '../../wallets/models/wallet_model.dart';
import 'installment_model.dart';

enum DebtSortMode {
  nearestDueDate,
  smallestBalance,
}

class DebtAccountSummary {
  final String id;
  final String title;
  final String providerName;
  final int remainingDebt;
  final int monthlyPayment;
  final int remainingMonths;
  final int totalTenor;
  final int paidCount;
  final DateTime nextDueDate;
  final DateTime lastDueDate;

  const DebtAccountSummary({
    required this.id,
    required this.title,
    required this.providerName,
    required this.remainingDebt,
    required this.monthlyPayment,
    required this.remainingMonths,
    required this.totalTenor,
    required this.paidCount,
    required this.nextDueDate,
    required this.lastDueDate,
  });
}

class DebtPayoffPlanModel {
  final List<DebtAccountSummary> accounts;
  final int totalDebt;
  final int monthlyBurden;
  final int estimatedIncome;
  final double burdenRatioPct;
  final String statusBadge;
  final String statusAdvice;
  final List<double> normalCurve;
  final List<double> extraCurve;
  final int normalMonths;
  final int extraMonths;
  final int monthsSaved;
  final DateTime normalTargetDate;
  final DateTime extraTargetDate;

  const DebtPayoffPlanModel({
    required this.accounts,
    required this.totalDebt,
    required this.monthlyBurden,
    required this.estimatedIncome,
    required this.burdenRatioPct,
    required this.statusBadge,
    required this.statusAdvice,
    required this.normalCurve,
    required this.extraCurve,
    required this.normalMonths,
    required this.extraMonths,
    required this.monthsSaved,
    required this.normalTargetDate,
    required this.extraTargetDate,
  });

  static List<double> simulateCurve({
    required List<DebtAccountSummary> accounts,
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

  factory DebtPayoffPlanModel.calculate({
    required List<InstallmentScheduleModel> schedules,
    required List<WalletModel> wallets,
    required List<TransactionModel> transactions,
    required int paydayDate,
    required bool isCalendarMonth,
    required int extraMonthly,
    required DebtSortMode sortMode,
    int? overrideMonthlyIncome,
  }) {
    final cycle = CycleDateHelper.getCycle(
      payday: paydayDate,
      isCalendarMonth: isCalendarMonth,
    );

    final cycleIncome = transactions.where((t) {
      if (t.type != 'income' && t.type != 'side_income') return false;
      final d = t.createdAt.toLocal();
      return !d.isBefore(cycle.start) &&
          d.isBefore(cycle.end.add(const Duration(days: 1)));
    }).fold<int>(0, (sum, t) => sum + t.amount);

    final estimatedIncome =
        overrideMonthlyIncome ?? (cycleIncome > 0 ? cycleIncome : 6000000);

    final byContract = <String, List<InstallmentScheduleModel>>{};
    for (final s in schedules) {
      byContract.putIfAbsent(s.contractId, () => []).add(s);
    }

    final accounts = <DebtAccountSummary>[];
    byContract.forEach((cId, list) {
      final unpaid = list.where((e) => e.status != 'paid').toList()
        ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
      if (unpaid.isEmpty) return;

      final paidCount = list.where((e) => e.status == 'paid').length;
      final remDebt = unpaid.fold<int>(0, (s, e) => s + e.amountDue);
      final monthly = unpaid.first.amountDue;
      accounts.add(
        DebtAccountSummary(
          id: cId,
          title: unpaid.first.contractTitle,
          providerName: unpaid.first.providerName,
          remainingDebt: remDebt,
          monthlyPayment: monthly,
          remainingMonths: unpaid.length,
          totalTenor: unpaid.first.totalTenor,
          paidCount: paidCount,
          nextDueDate: unpaid.first.dueDate,
          lastDueDate: unpaid.last.dueDate,
        ),
      );
    });

    // Hanya tambahkan limit terpakai dari kartu kredit/PayLater jika user belum mencatat jadwal cicilan sama sekali
    if (accounts.isEmpty) {
      for (final w in wallets.where((w) => w.isCredit)) {
        final used =
            (w.effectiveMaxLimit - w.balance).clamp(0, w.effectiveMaxLimit);
        if (used <= 0) continue;
        final now = DateTime.now();
        final due = DateTime(now.year, now.month, w.dueDay.clamp(1, 28));
        final resolvedDue =
            due.isBefore(now) ? DateTime(now.year, now.month + 1, due.day) : due;
        accounts.add(
          DebtAccountSummary(
            id: 'wallet_${w.id}',
            title: w.name,
            providerName: w.name,
            remainingDebt: used,
            monthlyPayment: used,
            remainingMonths: 1,
            totalTenor: 1,
            paidCount: 0,
            nextDueDate: resolvedDue,
            lastDueDate: resolvedDue,
          ),
        );
      }
    }

    if (sortMode == DebtSortMode.nearestDueDate) {
      accounts.sort((a, b) {
        final cmp = a.nextDueDate.compareTo(b.nextDueDate);
        if (cmp != 0) return cmp;
        return a.remainingDebt.compareTo(b.remainingDebt);
      });
    } else {
      accounts.sort((a, b) {
        final cmp = a.remainingDebt.compareTo(b.remainingDebt);
        if (cmp != 0) return cmp;
        return a.nextDueDate.compareTo(b.nextDueDate);
      });
    }

    final totalDebt = accounts.fold<int>(0, (s, a) => s + a.remainingDebt);
    final monthlyBurden =
        accounts.fold<int>(0, (s, a) => s + a.monthlyPayment);
    final ratioPct = estimatedIncome > 0
        ? ((monthlyBurden / estimatedIncome) * 100).clamp(0.0, 200.0)
        : 0.0;

    final String statusBadge;
    final String statusAdvice;
    if (ratioPct <= 30) {
      statusBadge = 'SEHAT';
      statusAdvice =
          'Cicilan masih di bawah batas aman 30% dari pemasukan bulanan.';
    } else if (ratioPct <= 40) {
      statusBadge = 'MULAI BERAT';
      statusAdvice =
          'Cicilan memakan 31–40% pemasukan. Sebaiknya tahan ambil cicilan baru.';
    } else {
      statusBadge = 'TERLALU BERAT';
      statusAdvice =
          'Cicilan melebihi 40% pemasukan. Fokus lunasi tagihan terdekat dulu.';
    }

    final normalCurve = simulateCurve(accounts: accounts, extraPerMonth: 0);
    final extraCurve =
        simulateCurve(accounts: accounts, extraPerMonth: extraMonthly);

    final normalMonths = math.max(0, normalCurve.length - 1);
    final extraMonths = math.max(0, extraCurve.length - 1);
    final monthsSaved = math.max(0, normalMonths - extraMonths);

    DateTime latestDue = DateTime.now();
    for (final a in accounts) {
      if (a.lastDueDate.isAfter(latestDue)) {
        latestDue = a.lastDueDate;
      }
    }

    final normalTargetDate = accounts.isEmpty
        ? DateTime.now()
        : DateTime(latestDue.year, latestDue.month, 1);
    final extraTargetDate = accounts.isEmpty
        ? DateTime.now()
        : DateTime(latestDue.year, latestDue.month - monthsSaved, 1);

    return DebtPayoffPlanModel(
      accounts: accounts,
      totalDebt: totalDebt,
      monthlyBurden: monthlyBurden,
      estimatedIncome: estimatedIncome,
      burdenRatioPct: ratioPct,
      statusBadge: statusBadge,
      statusAdvice: statusAdvice,
      normalCurve: normalCurve,
      extraCurve: extraCurve,
      normalMonths: normalMonths,
      extraMonths: extraMonths,
      monthsSaved: monthsSaved,
      normalTargetDate: normalTargetDate,
      extraTargetDate: extraTargetDate,
    );
  }
}