import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/offline_sync_provider.dart';
import '../../../core/services/offline_sync_service.dart';
import '../../installments/providers/installment_provider.dart';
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
  static const int _maxSafeMoney = 90000000000000;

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
      final fresh = await ref.read(transactionRepositoryProvider).fetchRecent();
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
    int? overrideNextBalance,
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
    final nextBalance = overrideNextBalance ?? (currentWalletBalance + delta);
    await ref
        .read(walletsProvider.notifier)
        .adjustBalance(walletId, nextBalance);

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
        final nextBal =
            w.balance -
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
      fromWallet.id,
      fromWallet.balance - amount,
    );
    await walletNotifier.adjustBalance(toWallet.id, toWallet.balance + amount);

    state = AsyncData(await repo.readCachedTransactions());
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }

  /// Dipanggil otomatis saat kontrak pinjaman dihapus dari menu Cicilan.
  Future<int> removeDisbursementByContractTitle(
    String cleanContractTitle,
  ) async {
    final repo = ref.read(transactionRepositoryProvider);
    final allTx = state.valueOrNull ?? await repo.readCachedTransactions();
    final expectedNote =
        '[pinjaman cair] ${cleanContractTitle.trim().toLowerCase()}';

    final matched = allTx
        .where(
          (t) =>
              t.type == 'income' && t.note.trim().toLowerCase() == expectedNote,
        )
        .firstOrNull;
    if (matched == null) return 0;

    await repo.deleteTransaction(matched.id);

    final wallets = ref.read(walletsProvider).valueOrNull ?? [];
    final targetWallet = wallets
        .where((w) => w.id == matched.walletId)
        .firstOrNull;
    if (targetWallet != null) {
      final nextBal = (targetWallet.balance - matched.amount).clamp(
        0,
        _maxSafeMoney,
      );
      await ref
          .read(walletsProvider.notifier)
          .adjustBalance(targetWallet.id, nextBal);
    }

    state = AsyncData(await repo.readCachedTransactions());
    return matched.amount;
  }

  /// Dipanggil otomatis saat kontrak PayLater (yang belum pernah dibayar) dihapus.
  /// Mencocokkan nominal agar tidak salah hapus bila ada beberapa kontrak bernama sama.
  Future<int> removePaylaterByContractTitle(
    String cleanContractTitle, {
    int? expectedAmount,
  }) async {
    final repo = ref.read(transactionRepositoryProvider);
    final allTx = state.valueOrNull ?? await repo.readCachedTransactions();
    final expectedNote =
        '[paylater] ${cleanContractTitle.trim().toLowerCase()}';

    final matches = allTx
        .where(
          (t) =>
              t.type == 'expense' &&
              t.note.trim().toLowerCase() == expectedNote,
        )
        .toList();
    if (matches.isEmpty) return 0;

    TransactionModel? matched;
    if (expectedAmount != null) {
      final exact = matches.where((t) => t.amount == expectedAmount).toList();
      if (exact.isNotEmpty) {
        matched = exact.first;
      } else if (matches.length == 1) {
        matched = matches.first;
      }
    } else if (matches.length == 1) {
      matched = matches.first;
    }

    if (matched == null) return 0;

    await repo.deleteTransaction(matched.id);

    final wallets =
        ref.read(walletsProvider).valueOrNull ??
        await ref.read(walletRepositoryProvider).readCachedWallets();
    final targetWallet = wallets
        .where((w) => w.id == matched!.walletId)
        .firstOrNull;
    if (targetWallet != null) {
      final maxCap = (targetWallet.isCredit && targetWallet.creditLimit > 0)
          ? targetWallet.creditLimit
          : _maxSafeMoney;
      final nextBal = (targetWallet.balance + matched.amount).clamp(0, maxCap);
      await ref
          .read(walletsProvider.notifier)
          .adjustBalance(targetWallet.id, nextBal);
    }

    state = AsyncData(await repo.readCachedTransactions());
    return matched.amount;
  }

  Future<void> deleteTransaction(
    TransactionModel tx,
    int currentWalletBalance,
  ) async {
    final repo = ref.read(transactionRepositoryProvider);
    await repo.deleteTransaction(tx.id);

    final wallets = ref.read(walletsProvider).valueOrNull ?? [];
    final sourceWallet = wallets.where((w) => w.id == tx.walletId).firstOrNull;
    final maxCap =
        (sourceWallet != null &&
            sourceWallet.isCredit &&
            sourceWallet.creditLimit > 0 &&
            tx.type == 'expense')
        ? sourceWallet.creditLimit
        : _maxSafeMoney;

    final refundDelta = tx.type == 'expense' ? tx.amount : -tx.amount;
    await ref
        .read(walletsProvider.notifier)
        .adjustBalance(
          tx.walletId,
          (currentWalletBalance + refundDelta).clamp(0, maxCap),
        );

    final trimmedNote = tx.note.trim();
    if (trimmedNote.startsWith('[Pinjaman Cair]')) {
      final cleanTitle = trimmedNote.replaceFirst('[Pinjaman Cair]', '').trim();

      await ref
          .read(installmentsProvider.notifier)
          .removeContractByTitle(cleanTitle);

      final tLower = cleanTitle.toLowerCase();
      final creditWallet = wallets.where((w) {
        if (!w.isCredit) return false;
        final wLower = w.name.trim().toLowerCase();
        return tLower == wLower ||
            tLower.startsWith(wLower) ||
            tLower.contains(wLower);
      }).firstOrNull;

      if (creditWallet != null) {
        final maxLim = creditWallet.creditLimit;
        final restored = maxLim > 0
            ? (creditWallet.balance + tx.amount).clamp(0, maxLim)
            : (creditWallet.balance + tx.amount).clamp(0, _maxSafeMoney);
        await ref
            .read(walletsProvider.notifier)
            .adjustBalance(creditWallet.id, restored);
      }
    } else if (trimmedNote.startsWith('[PayLater]')) {
      final cleanTitle = trimmedNote.replaceFirst('[PayLater]', '').trim();
      await ref
          .read(installmentsProvider.notifier)
          .removeContractByTitle(cleanTitle, expectedAmount: tx.amount);
    }

    state = AsyncData(await repo.readCachedTransactions());
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }
}
