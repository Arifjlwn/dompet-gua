import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/offline_sync_provider.dart';
import '../../../core/services/offline_sync_service.dart';
import '../models/wallet_model.dart';
import '../repositories/wallet_repository.dart';

final walletRepositoryProvider = Provider((_) => WalletRepository());

final walletsProvider =
    AsyncNotifierProvider<WalletsNotifier, List<WalletModel>>(
  WalletsNotifier.new,
);

class WalletsNotifier extends AsyncNotifier<List<WalletModel>> {
  @override
  Future<List<WalletModel>> build() async {
    final repo = ref.read(walletRepositoryProvider);
    if (await repo.hasLocalCache()) {
      final cached = await repo.readCachedWallets();
      if (!OfflineSyncService.isLocalOnly) {
        _syncSilently();
      }
      return cached;
    }
    return repo.fetchWallets();
  }

  Future<void> _syncSilently() async {
    try {
      final fresh = await ref.read(walletRepositoryProvider).fetchWallets();
      state = AsyncData(fresh);
      ref.read(offlineSyncProvider.notifier).refreshCount();
    } catch (_) {}
  }

  Future<String> addWallet({
    required String name,
    required String type,
    required int balance,
    int creditLimit = 0,
    int dueDay = 10,
  }) async {
    final repo = ref.read(walletRepositoryProvider);
    final id = await repo.createWallet(
      name: name,
      walletType: type,
      balance: balance,
      creditLimit: creditLimit,
      dueDay: dueDay,
    );
    state = AsyncData(await repo.readCachedWallets());
    ref.read(offlineSyncProvider.notifier).refreshCount();
    return id;
  }

  Future<void> adjustBalance(String id, int newBalance) async {
    final repo = ref.read(walletRepositoryProvider);
    await repo.updateBalance(id, newBalance);
    state = AsyncData(await repo.readCachedWallets());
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
    final repo = ref.read(walletRepositoryProvider);
    await repo.updateWallet(
      id: id,
      name: name,
      walletType: type,
      balance: balance,
      creditLimit: creditLimit,
      dueDay: dueDay,
    );
    state = AsyncData(await repo.readCachedWallets());
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }

  Future<void> deleteWallet(String id) async {
    final repo = ref.read(walletRepositoryProvider);
    await repo.archiveWallet(id);
    state = AsyncData(await repo.readCachedWallets());
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }
}