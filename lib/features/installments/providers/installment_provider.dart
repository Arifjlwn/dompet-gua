import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../wallets/models/wallet_model.dart';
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
  }) async {
    await ref.read(installmentRepositoryProvider).createContractWithSchedules(
          title: title,
          monthlyAmount: monthlyAmount,
          tenor: tenor,
          dueDay: dueDay,
        );
    ref.invalidateSelf();
  }

  Future<void> markPaid(String scheduleId) async {
    await ref.read(installmentRepositoryProvider).markAsPaid(scheduleId);
    ref.invalidateSelf();
  }

  Future<void> payWithWallet({
    required InstallmentScheduleModel schedule,
    required WalletModel wallet,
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
    ref.invalidateSelf();
  }

  Future<void> removeContract(String contractId) async {
    await ref.read(installmentRepositoryProvider).deleteContract(contractId);
    ref.invalidateSelf();
  }
}