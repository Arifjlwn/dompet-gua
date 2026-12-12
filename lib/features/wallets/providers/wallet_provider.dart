import 'package:flutter_riverpod/flutter_riverpod.dart';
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
  }) async {
    final id = await ref.read(walletRepositoryProvider).createWallet(
          name: name,
          walletType: type,
          balance: balance,
        );
    ref.invalidateSelf();
    return id;
  }

  Future<void> adjustBalance(String id, int newBalance) async {
    await ref.read(walletRepositoryProvider).updateBalance(id, newBalance);
    ref.invalidateSelf();
  }

  Future<void> editWallet({
    required String id,
    required String name,
    required String type,
    required int balance,
  }) async {
    await ref.read(walletRepositoryProvider).updateWallet(
          id: id,
          name: name,
          walletType: type,
          balance: balance,
        );
    ref.invalidateSelf();
  }

  Future<void> deleteWallet(String id) async {
    await ref.read(walletRepositoryProvider).archiveWallet(id);
    ref.invalidateSelf();
  }
}