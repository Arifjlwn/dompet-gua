import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/offline_sync_provider.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../wallets/models/wallet_model.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../models/installment_model.dart';
import '../repositories/installment_repository.dart';

final installmentRepositoryProvider = Provider((_) => InstallmentRepository());

final installmentsProvider =
    AsyncNotifierProvider<InstallmentsNotifier, List<InstallmentScheduleModel>>(
  InstallmentsNotifier.new,
);

class InstallmentsNotifier
    extends AsyncNotifier<List<InstallmentScheduleModel>> {
  @override
  Future<List<InstallmentScheduleModel>> build() {
    return ref.read(installmentRepositoryProvider).fetchSchedules();
  }

  Future<void> addInstallment({
    required String title,
    required int monthlyAmount,
    required int tenor,
    required int dueDay,
    bool startNextMonth = false,
  }) async {
    await ref.read(installmentRepositoryProvider).createContractWithSchedules(
          title: title,
          monthlyAmount: monthlyAmount,
          tenor: tenor,
          dueDay: dueDay,
          startNextMonth: startNextMonth,
        );
    ref.invalidateSelf();
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }

  Future<void> addCustomInstallment({
    required String title,
    required List<int> monthlyAmounts,
    required int dueDay,
    bool startNextMonth = false,
  }) async {
    await ref.read(installmentRepositoryProvider).createCustomSchedulesContract(
          title: title,
          monthlyAmounts: monthlyAmounts,
          dueDay: dueDay,
          startNextMonth: startNextMonth,
        );
    ref.invalidateSelf();
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }

  Future<void> disburseLoan({
    required String title,
    required int disbursedAmount,
    required WalletModel targetWallet,
    required List<int> monthlyAmounts,
    required int dueDay,
    bool startNextMonth = true,
    WalletModel? creditLimitWallet,
    int? limitUsedAmount,
  }) async {
    await ref.read(transactionsProvider.notifier).addTransaction(
          walletId: targetWallet.id,
          currentWalletBalance: targetWallet.balance,
          type: 'income',
          amount: disbursedAmount,
          note: '[Pinjaman Cair] $title',
        );

    if (creditLimitWallet != null && (limitUsedAmount ?? disbursedAmount) > 0) {
      final used = limitUsedAmount ?? disbursedAmount;
      final nextLimit = (creditLimitWallet.balance - used).clamp(0, 1 << 60);
      await ref
          .read(walletsProvider.notifier)
          .adjustBalance(creditLimitWallet.id, nextLimit);
    }

    await ref.read(installmentRepositoryProvider).createCustomSchedulesContract(
          title: title,
          monthlyAmounts: monthlyAmounts,
          dueDay: dueDay,
          startNextMonth: startNextMonth,
        );
    ref.invalidateSelf();
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }

  Future<void> markPaid(
    String scheduleId, {
    WalletModel? restoreCreditWallet,
    int? restoreAmount,
  }) async {
    await ref.read(installmentRepositoryProvider).markAsPaid(scheduleId);
    if (restoreCreditWallet != null && restoreAmount != null) {
      final maxLim = restoreCreditWallet.effectiveMaxLimit;
      final nextLimit = maxLim > 0
          ? (restoreCreditWallet.balance + restoreAmount).clamp(0, maxLim)
          : (restoreCreditWallet.balance + restoreAmount);
      await ref
          .read(walletsProvider.notifier)
          .adjustBalance(restoreCreditWallet.id, nextLimit);
    }
    ref.invalidateSelf();
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }

  Future<void> payWithWallet({
    required InstallmentScheduleModel schedule,
    required WalletModel wallet,
    WalletModel? restoreCreditWallet,
  }) async {
    await ref.read(installmentRepositoryProvider).markAsPaid(schedule.id);
    await ref.read(transactionsProvider.notifier).addTransaction(
          walletId: wallet.id,
          currentWalletBalance: wallet.balance,
          type: 'expense',
          amount: schedule.amountDue,
          note:
              'Cicilan ${schedule.contractTitle} (${schedule.installmentNo}/${schedule.totalTenor})',
        );
    if (restoreCreditWallet != null) {
      final maxLim = restoreCreditWallet.effectiveMaxLimit;
      final nextLimit = maxLim > 0
          ? (restoreCreditWallet.balance + schedule.amountDue).clamp(0, maxLim)
          : (restoreCreditWallet.balance + schedule.amountDue);
      await ref
          .read(walletsProvider.notifier)
          .adjustBalance(restoreCreditWallet.id, nextLimit);
    }
    ref.invalidateSelf();
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }

  /// Bayar gabungan seluruh sub-kontrak dalam satu periode tagihan penyedia
  Future<void> payConsolidatedSchedules({
    required String providerTitle,
    required List<InstallmentScheduleModel> schedules,
    WalletModel? sourceWallet,
    WalletModel? restoreCreditWallet,
  }) async {
    if (schedules.isEmpty) return;
    final totalAmount = schedules.fold<int>(0, (s, e) => s + e.amountDue);
    final repo = ref.read(installmentRepositoryProvider);

    for (final item in schedules) {
      await repo.markAsPaid(item.id);
    }

    if (sourceWallet != null) {
      await ref.read(transactionsProvider.notifier).addTransaction(
            walletId: sourceWallet.id,
            currentWalletBalance: sourceWallet.balance,
            type: 'expense',
            amount: totalAmount,
            note: schedules.length == 1
                ? 'Cicilan ${schedules.first.contractTitle} (${schedules.first.installmentNo}/${schedules.first.totalTenor})'
                : 'Tagihan $providerTitle (${schedules.length} cicilan gabungan)',
          );
    }

    if (restoreCreditWallet != null) {
      final maxLim = restoreCreditWallet.effectiveMaxLimit;
      final nextLimit = maxLim > 0
          ? (restoreCreditWallet.balance + totalAmount).clamp(0, maxLim)
          : (restoreCreditWallet.balance + totalAmount);
      await ref
          .read(walletsProvider.notifier)
          .adjustBalance(restoreCreditWallet.id, nextLimit);
    }

    ref.invalidateSelf();
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }

  Future<void> removeContract(String contractId) async {
    await ref.read(installmentRepositoryProvider).deleteContract(contractId);
    ref.invalidateSelf();
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }
}