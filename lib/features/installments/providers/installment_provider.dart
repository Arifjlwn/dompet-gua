import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../transactions/providers/transaction_provider.dart';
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

  Future<void> payInstallment({
    required InstallmentScheduleModel item,
    required String walletId,
    required int currentWalletBalance,
  }) async {
    await ref.read(installmentRepositoryProvider).markAsPaid(item.id);
    await ref.read(transactionsProvider.notifier).addTransaction(
          walletId: walletId,
          currentWalletBalance: currentWalletBalance,
          type: 'expense',
          amount: item.amountDue,
          note: 'Cicilan ${item.title} (${item.installmentNo}/${item.totalTenor})',
        );
    ref.invalidateSelf();
  }
}