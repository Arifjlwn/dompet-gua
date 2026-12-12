import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/offline_sync_provider.dart';
import '../../../core/services/offline_sync_service.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../wallets/models/wallet_model.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../models/installment_model.dart';
import '../repositories/installment_repository.dart';

final installmentRepositoryProvider = Provider((_) => InstallmentRepository());

final installmentsProvider =
    AsyncNotifierProvider<InstallmentsNotifier, ScheduleList>(
  InstallmentsNotifier.new,
);

class InstallmentsNotifier extends AsyncNotifier<ScheduleList> {
  @override
  Future<ScheduleList> build() async {
    final repo = ref.read(installmentRepositoryProvider);
    if (await repo.hasLocalCache()) {
      final cached = await repo.readCachedSchedules();
      if (!OfflineSyncService.isLocalOnly) {
        _syncSilently();
      }
      return cached;
    }
    return repo.fetchSchedules();
  }

  Future<void> _syncSilently() async {
    try {
      final fresh =
          await ref.read(installmentRepositoryProvider).fetchSchedules();
      state = AsyncData(fresh);
      ref.read(offlineSyncProvider.notifier).refreshCount();
    } catch (_) {}
  }

  Future<void> addInstallment({
    required String title,
    required int monthlyAmount,
    required int tenor,
    required int dueDay,
    bool startNextMonth = false,
    int startInstallmentNo = 1,
    int? totalTenorOverride,
  }) async {
    final repo = ref.read(installmentRepositoryProvider);
    await repo.createContractWithSchedules(
      title: title,
      monthlyAmount: monthlyAmount,
      tenor: tenor,
      dueDay: dueDay,
      startNextMonth: startNextMonth,
      startInstallmentNo: startInstallmentNo,
      totalTenorOverride: totalTenorOverride,
    );
    state = AsyncData(await repo.readCachedSchedules());
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }

  Future<void> addCustomInstallment({
    required String title,
    required List<int> monthlyAmounts,
    required int dueDay,
    bool startNextMonth = false,
    int startInstallmentNo = 1,
    int? totalTenorOverride,
  }) async {
    final repo = ref.read(installmentRepositoryProvider);
    await repo.createCustomSchedulesContract(
      title: title,
      monthlyAmounts: monthlyAmounts,
      dueDay: dueDay,
      startNextMonth: startNextMonth,
      startInstallmentNo: startInstallmentNo,
      totalTenorOverride: totalTenorOverride,
    );
    state = AsyncData(await repo.readCachedSchedules());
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
          note: '[Pinjaman Cair] ${title.replaceAll('[Pinjaman]', '').trim()}',
        );

    if (creditLimitWallet != null && (limitUsedAmount ?? disbursedAmount) > 0) {
      final used = limitUsedAmount ?? disbursedAmount;
      final nextLimit = (creditLimitWallet.balance - used).clamp(0, 1 << 60);
      await ref
          .read(walletsProvider.notifier)
          .adjustBalance(creditLimitWallet.id, nextLimit);
    }

    final repo = ref.read(installmentRepositoryProvider);
    await repo.createCustomSchedulesContract(
      title: title,
      monthlyAmounts: monthlyAmounts,
      dueDay: dueDay,
      startNextMonth: startNextMonth,
    );
    state = AsyncData(await repo.readCachedSchedules());
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }

  Future<void> payConsolidatedSchedules({
    required String providerTitle,
    required ScheduleList schedules,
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

    state = AsyncData(await repo.readCachedSchedules());
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }

  Future<void> removeContract(String contractId) async {
    final repo = ref.read(installmentRepositoryProvider);
    await repo.deleteContract(contractId);
    state = AsyncData(await repo.readCachedSchedules());
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }
}