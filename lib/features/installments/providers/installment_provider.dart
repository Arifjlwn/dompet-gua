import 'package:flutter_riverpod/flutter_riverpod.dart';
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
  }

  Future<void> markPaid(
    String scheduleId, {
    WalletModel? restoreCreditWallet,
    int? restoreAmount,
  }) async {
    await ref.read(installmentRepositoryProvider).markAsPaid(scheduleId);
    if (restoreCreditWallet != null && restoreAmount != null) {
      await ref.read(walletsProvider.notifier).adjustBalance(
            restoreCreditWallet.id,
            restoreCreditWallet.balance + restoreAmount,
          );
    }
    ref.invalidateSelf();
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
      await ref.read(walletsProvider.notifier).adjustBalance(
            restoreCreditWallet.id,
            restoreCreditWallet.balance + schedule.amountDue,
          );
    }
    ref.invalidateSelf();
  }

  Future<void> removeContract(String contractId) async {
    await ref.read(installmentRepositoryProvider).deleteContract(contractId);
    ref.invalidateSelf();
  }
}