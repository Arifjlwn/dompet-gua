import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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
  Future<List<TransactionModel>> build() {
    return ref.read(transactionRepositoryProvider).fetchRecent();
  }

  Future<void> addTransaction({
    required String walletId,
    required int currentWalletBalance,
    required String type,
    required int amount,
    required String note,
    DateTime? createdAt,
  }) async {
    await ref.read(transactionRepositoryProvider).createTransaction(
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

    ref.invalidateSelf();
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

    await Supabase.instance.client.from('transactions').update({
      'wallet_id': newWalletId,
      'type': newType,
      'amount': newAmount,
      'note': newNote,
      'created_at': newCreatedAt.toUtc().toIso8601String(),
    }).eq('id', oldTx.id);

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

    ref.invalidateSelf();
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
    await walletNotifier.adjustBalance(fromWallet.id, fromWallet.balance - amount);
    await walletNotifier.adjustBalance(toWallet.id, toWallet.balance + amount);

    ref.invalidateSelf();
  }

  Future<void> deleteTransaction(
    TransactionModel tx,
    int currentWalletBalance,
  ) async {
    await Supabase.instance.client.from('transactions').delete().eq('id', tx.id);
    final refundDelta = tx.type == 'expense' ? tx.amount : -tx.amount;
    await ref
        .read(walletsProvider.notifier)
        .adjustBalance(tx.walletId, currentWalletBalance + refundDelta);
    ref.invalidateSelf();
  }
}