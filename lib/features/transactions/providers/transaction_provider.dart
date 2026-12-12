import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/offline_sync_provider.dart';
import '../../../core/services/offline_sync_service.dart';
import '../../wallets/models/wallet_model.dart';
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
  Future<List<TransactionModel>> build() async {
    final repo = ref.read(transactionRepositoryProvider);
    if (await repo.hasLocalCache()) {
      final cached = await repo.readCachedTransactions();
      if (!OfflineSyncService.isLocalOnly) {
        _syncSilently();
      }
      return cached;
    }
    return repo.fetchRecent();
  }

  Future<void> _syncSilently() async {
    try {
      final fresh =
          await ref.read(transactionRepositoryProvider).fetchRecent();
      state = AsyncData(fresh);
      ref.read(offlineSyncProvider.notifier).refreshCount();
    } catch (_) {}
  }

  Future<void> addTransaction({
    required String walletId,
    required int currentWalletBalance,
    required String type,
    required int amount,
    required String note,
    DateTime? createdAt,
  }) async {
    final repo = ref.read(transactionRepositoryProvider);
    await repo.createTransaction(
      walletId: walletId,
      type: type,
      amount: amount,
      note: note,
      createdAt: createdAt,
    );

    final delta = type == 'expense' ? -amount : amount;
    await ref
        .read(walletsProvider.notifier)
        .adjustBalance(walletId, currentWalletBalance + delta);

    state = AsyncData(await repo.readCachedTransactions());
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }

  Future<void> updateTransaction({
    required TransactionModel oldTx,
    required String newWalletId,
    required String newType,
    required int newAmount,
    required String newNote,
    required DateTime newCreatedAt,
    required Map<String, WalletModel> walletMap,
  }) async {
    int signed(String type, int amt) => type == 'expense' ? -amt : amt;

    final repo = ref.read(transactionRepositoryProvider);
    await repo.updateTransaction(
      id: oldTx.id,
      walletId: newWalletId,
      type: newType,
      amount: newAmount,
      note: newNote,
      createdAt: newCreatedAt,
    );

    final walletNotifier = ref.read(walletsProvider.notifier);

    if (oldTx.walletId == newWalletId) {
      final w = walletMap[newWalletId];
      if (w != null) {
        final nextBal = w.balance -
            signed(oldTx.type, oldTx.amount) +
            signed(newType, newAmount);
        await walletNotifier.adjustBalance(newWalletId, nextBal);
      }
    } else {
      final oldW = walletMap[oldTx.walletId];
      final newW = walletMap[newWalletId];
      if (oldW != null) {
        await walletNotifier.adjustBalance(
          oldTx.walletId,
          oldW.balance - signed(oldTx.type, oldTx.amount),
        );
      }
      if (newW != null) {
        await walletNotifier.adjustBalance(
          newWalletId,
          newW.balance + signed(newType, newAmount),
        );
      }
    }

    state = AsyncData(await repo.readCachedTransactions());
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }

  Future<void> transferBetweenWallets({
    required WalletModel fromWallet,
    required WalletModel toWallet,
    required int amount,
    required String note,
    DateTime? createdAt,
  }) async {
    final label = note.isEmpty ? 'Transfer ke ${toWallet.name}' : note;
    final repo = ref.read(transactionRepositoryProvider);

    await repo.createTransaction(
      walletId: fromWallet.id,
      type: 'expense',
      amount: amount,
      note: 'Transfer -> ${toWallet.name} ($label)',
      createdAt: createdAt,
    );
    await repo.createTransaction(
      walletId: toWallet.id,
      type: 'income',
      amount: amount,
      note: 'Terima <- ${fromWallet.name} ($label)',
      createdAt: createdAt,
    );

    final walletNotifier = ref.read(walletsProvider.notifier);
    await walletNotifier.adjustBalance(
        fromWallet.id, fromWallet.balance - amount);
    await walletNotifier.adjustBalance(toWallet.id, toWallet.balance + amount);

    state = AsyncData(await repo.readCachedTransactions());
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }

  Future<void> deleteTransaction(
    TransactionModel tx,
    int currentWalletBalance,
  ) async {
    final repo = ref.read(transactionRepositoryProvider);
    await repo.deleteTransaction(tx.id);
    final refundDelta = tx.type == 'expense' ? tx.amount : -tx.amount;
    await ref
        .read(walletsProvider.notifier)
        .adjustBalance(tx.walletId, currentWalletBalance + refundDelta);
    state = AsyncData(await repo.readCachedTransactions());
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }
}