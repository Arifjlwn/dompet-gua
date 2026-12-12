import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/offline_sync_provider.dart';
import '../models/wallet_model.dart';
import '../repositories/wallet_repository.dart';

final walletRepositoryProvider = Provider((_) => WalletRepository());

final walletsProvider =
    AsyncNotifierProvider<WalletsNotifier, List<WalletModel>>(
  WalletsNotifier.new,
);

class WalletsNotifier extends AsyncNotifier<List<WalletModel>> {
  @override
  Future<List<WalletModel>> build() {
    return ref.read(walletRepositoryProvider).fetchWallets();
  }

  Future<String> addWallet({
    required String name,
    required String type,
    required int balance,
    int creditLimit = 0,
    int dueDay = 10,
  }) async {
    final id = await ref.read(walletRepositoryProvider).createWallet(
          name: name,
          walletType: type,
          balance: balance,
          creditLimit: creditLimit,
          dueDay: dueDay,
        );
    ref.invalidateSelf();
    ref.read(offlineSyncProvider.notifier).refreshCount();
    return id;
  }

  Future<void> adjustBalance(String id, int newBalance) async {
    await ref.read(walletRepositoryProvider).updateBalance(id, newBalance);
    ref.invalidateSelf();
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }

  Future<void> editWallet({
    required String id,
    required String name,
    required String type,
    required int balance,
    int creditLimit = 0,
    int dueDay = 10,
  }) async {
    await ref.read(walletRepositoryProvider).updateWallet(
          id: id,
          name: name,
          walletType: type,
          balance: balance,
          creditLimit: creditLimit,
          dueDay: dueDay,
        );
    ref.invalidateSelf();
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }

  Future<void> deleteWallet(String id) async {
    await ref.read(walletRepositoryProvider).archiveWallet(id);
    ref.invalidateSelf();
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }
}