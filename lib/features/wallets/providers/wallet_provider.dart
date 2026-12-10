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

  Future<void> addWallet({
    required String name,
    required String type,
    required int balance,
  }) async {
    await ref.read(walletRepositoryProvider).createWallet(
          name: name,
          walletType: type,
          balance: balance,
        );
    ref.invalidateSelf();
  }

  Future<void> adjustBalance(String id, int newBalance) async {
    await ref.read(walletRepositoryProvider).updateBalance(id, newBalance);
    ref.invalidateSelf();
  }
}