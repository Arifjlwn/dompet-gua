import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../installments/providers/installment_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../transactions/models/transaction_model.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../wallets/providers/wallet_provider.dart';
import 'widgets/net_balance_card.dart';
import 'widgets/wallet_carousel.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  Future<void> _confirmDeleteTx(
    BuildContext context,
    WidgetRef ref,
    TransactionModel tx,
    int currentWalletBalance,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Hapus Transaksi?'),
        content: Text(
          'Hapus "${tx.note}" (${CurrencyFormatter.format(tx.amount)})? Saldo dompet akan dikembalikan otomatis.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () async {
              Navigator.pop(ctx);
              await ref
                  .read(transactionsProvider.notifier)
                  .deleteTransaction(tx, currentWalletBalance);
            },
            child: const Text('Hapus & Kembalikan Saldo'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final walletsAsync = ref.watch(walletsProvider);
    final settings = ref.watch(settingsProvider).valueOrNull;
    final installments = ref.watch(installmentsProvider).valueOrNull ?? [];
    final transactions = ref.watch(transactionsProvider).valueOrNull ?? [];
    final dateFmt = DateFormat('dd MMM, HH:mm');

    final limitDate = DateTime.now().add(const Duration(days: 30));
    final upcomingUnpaid = installments
        .where((e) => e.status == 'unpaid' && e.dueDate.isBefore(limitDate))
        .fold<int>(0, (sum, e) => sum + e.amountDue);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(walletsProvider);
        ref.invalidate(settingsProvider);
        ref.invalidate(installmentsProvider);
        ref.invalidate(transactionsProvider);
      },
      child: walletsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Gagal memuat dompet: $e')),
        data: (wallets) {
          final total = wallets.fold<int>(0, (sum, w) => sum + w.balance);
          final walletMap = {for (final w in wallets) w.id: w};

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              NetBalanceCard(
                totalBalance: total,
                unpaidInstallments: upcomingUnpaid,
                weeklyDivider: settings?.weeklyDivider ?? 4,
              ),
              const SizedBox(height: 22),
              WalletCarousel(wallets: wallets),
              const SizedBox(height: 24),
              const Text(
                'TRANSAKSI TERAKHIR (KETUK UNTUK HAPUS)',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 10),
              if (transactions.isEmpty)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Text(
                    'Belum ada transaksi. Ketuk tombol + di tengah bawah untuk mulai mencatat.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  ),
                )
              else
                ...transactions.take(20).map((t) {
                  final isExpense = t.type == 'expense';
                  final isOjol = t.type == 'side_income';
                  final color = isExpense
                      ? AppColors.danger
                      : (isOjol ? AppColors.primary : AppColors.secondary);
                  final sign = isExpense ? '-' : '+';
                  final wallet = walletMap[t.walletId];

                  return InkWell(
                    onTap: wallet == null
                        ? null
                        : () => _confirmDeleteTx(context, ref, t, wallet.balance),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              isExpense
                                  ? Icons.north_east_rounded
                                  : (isOjol
                                      ? Icons.two_wheeler_rounded
                                      : Icons.south_west_rounded),
                              color: color,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t.note,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700, fontSize: 14),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${wallet?.name ?? 'Dompet'} • ${dateFmt.format(t.createdAt.toLocal())}',
                                  style: const TextStyle(
                                      color: AppColors.textSecondary, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$sign ${CurrencyFormatter.format(t.amount)}',
                            style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.w800,
                                fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}