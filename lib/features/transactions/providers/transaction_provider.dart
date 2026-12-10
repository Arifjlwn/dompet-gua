import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../models/transaction_model.dart';
import '../repositories/transaction_repository.dart';

final transactionRepositoryProvider = Provider((_) => TransactionRepository());

final transactionsProvider =
    AsyncNotifierProvider<TransactionsNotifier, List<TransactionModel>>(
  TransactionsNotifier.new,
);

class TransactionsNotifier extends AsyncNotifier<List<TransactionModel>> {
  @override
  Future<List<TransactionModel>> build() {
    return ref.read(transactionRepositoryProvider).fetchRecent();
  }

  Future<void> addTransaction({
    required String walletId,
    required int currentWalletBalance,
    required String type,
    required int amount,
    required String note,
  }) async {
    await ref.read(transactionRepositoryProvider).createTransaction(
          walletId: walletId,
          type: type,
          amount: amount,
          note: note,
        );

    final delta = type == 'expense' ? -amount : amount;
    await ref
        .read(walletsProvider.notifier)
        .adjustBalance(walletId, currentWalletBalance + delta);

    ref.invalidateSelf();
  }
}