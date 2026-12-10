import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../settings/providers/settings_provider.dart';
import '../../../wallets/providers/wallet_provider.dart';
import 'widgets/net_balance_card.dart';
import 'widgets/wallet_carousel.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final walletsAsync = ref.watch(walletsProvider);
    final settings = ref.watch(settingsProvider).valueOrNull;

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(walletsProvider);
        ref.invalidate(settingsProvider);
      },
      child: walletsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Gagal memuat dompet: $e')),
        data: (wallets) {
          final total = wallets.fold<int>(0, (sum, w) => sum + w.balance);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              NetBalanceCard(
                totalBalance: total,
                unpaidInstallments: 0,
                weeklyDivider: settings?.weeklyDivider ?? 4,
              ),
              const SizedBox(height: 20),
              WalletCarousel(wallets: wallets),
            ],
          );
        },
      ),
    );
  }
}