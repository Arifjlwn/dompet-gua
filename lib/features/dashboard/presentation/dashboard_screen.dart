import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/cycle_date_helper.dart';
import '../../installments/providers/installment_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../transactions/models/transaction_model.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../wallets/providers/wallet_provider.dart';
import 'widgets/net_balance_card.dart';
import 'widgets/wallet_carousel.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  String _walletCategory = 'all'; // all | bank_cash | ewallet | nfc_card
  String _txFilter = 'all'; // all | expense | income | side_income
  String _searchQuery = '';

  String _categoryBadgeLabel(String cat) {
    switch (cat) {
      case 'bank_cash':
        return 'BANK & TUNAI';
      case 'ewallet':
        return 'E-WALLET';
      case 'nfc_card':
        return 'KARTU NFC';
      default:
        return '';
    }
  }

  Future<void> _confirmDeleteTx(
    TransactionModel tx,
    int currentWalletBalance,
  ) async {
    String? dialogError;
    bool deleting = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Hapus Transaksi?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hapus "${tx.note}" (${CurrencyFormatter.format(tx.amount)})? Saldo dompet akan dikembalikan otomatis.',
              ),
              if (dialogError != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.danger),
                  ),
                  child: Text(dialogError!,
                      style: const TextStyle(color: AppColors.danger, fontSize: 11)),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: deleting ? null : () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: deleting
                  ? null
                  : () async {
                      setDlgState(() {
                        deleting = true;
                        dialogError = null;
                      });
                      try {
                        await ref
                            .read(transactionsProvider.notifier)
                            .deleteTransaction(tx, currentWalletBalance);
                        if (ctx.mounted) Navigator.pop(ctx);
                      } catch (e) {
                        setDlgState(() {
                          deleting = false;
                          dialogError = 'Error hapus transaksi: $e';
                        });
                      }
                    },
              child: Text(deleting ? 'Menghapus...' : 'Hapus & Kembalikan Saldo'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final walletsAsync = ref.watch(walletsProvider);
    final settings = ref.watch(settingsProvider).valueOrNull;
    final installments = ref.watch(installmentsProvider).valueOrNull ?? [];
    final transactions = ref.watch(transactionsProvider).valueOrNull ?? [];
    final dateFmt = DateFormat('dd MMM, HH:mm');

    final cycle = CycleDateHelper.getCycle(payday: settings?.paydayDate ?? 28);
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

          final filteredTx = transactions.where((t) {
            final wallet = walletMap[t.walletId];
            final matchCategory = _walletCategory == 'all' ||
                (wallet != null &&
                    ((_walletCategory == 'bank_cash' &&
                            (wallet.walletType == 'bank' ||
                                wallet.walletType == 'cash')) ||
                        (_walletCategory == 'ewallet' &&
                            wallet.walletType == 'ewallet') ||
                        (_walletCategory == 'nfc_card' &&
                            wallet.walletType == 'nfc_card')));
            final matchType = _txFilter == 'all' || t.type == _txFilter;
            final matchSearch = _searchQuery.isEmpty ||
                t.note.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                (wallet?.name.toLowerCase().contains(_searchQuery.toLowerCase()) ??
                    false);
            return matchCategory && matchType && matchSearch;
          }).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              NetBalanceCard(
                totalBalance: total,
                unpaidInstallments: upcomingUnpaid,
                weeklyDivider: settings?.weeklyDivider ?? 4,
                daysUntilPayday: cycle.end.difference(DateTime.now()).inDays.clamp(1, 31),
              ),
              const SizedBox(height: 22),
              WalletCarousel(
                wallets: wallets,
                selectedCategory: _walletCategory,
                onCategoryChanged: (cat) => setState(() => _walletCategory = cat),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  const Text(
                    'MUTASI & RIWAYAT TRANSAKSI',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                  if (_walletCategory != 'all') ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _categoryBadgeLabel(_walletCategory),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                onChanged: (v) => setState(() => _searchQuery = v.trim()),
                decoration: InputDecoration(
                  hintText: 'Cari transaksi (contoh: Bensin, Makan, Transfer)...',
                  hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  prefixIcon: const Icon(Icons.search_rounded, size: 18, color: AppColors.textSecondary),
                  isDense: true,
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _filterPill('all', 'Semua'),
                  const SizedBox(width: 6),
                  _filterPill('expense', 'Keluar'),
                  const SizedBox(width: 6),
                  _filterPill('income', 'Masuk'),
                  const SizedBox(width: 6),
                  _filterPill('side_income', 'Ojol'),
                ],
              ),
              const SizedBox(height: 12),
              if (filteredTx.isEmpty)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    _walletCategory == 'all'
                        ? 'Tidak ada transaksi yang cocok.'
                        : 'Belum ada transaksi pada kategori ${_categoryBadgeLabel(_walletCategory)}.',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  ),
                )
              else
                ...filteredTx.take(30).map((t) {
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
                        : () => _confirmDeleteTx(t, wallet.balance),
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

  Widget _filterPill(String key, String label) {
    final active = _txFilter == key;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _txFilter = key),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: active ? AppColors.primary.withValues(alpha: 0.2) : AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: active ? AppColors.primary : AppColors.border),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: active ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}