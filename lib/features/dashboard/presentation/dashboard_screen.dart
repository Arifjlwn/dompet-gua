import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/providers/offline_sync_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/cycle_date_helper.dart';
import '../../installments/providers/installment_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../transactions/presentation/mutation_history_screen.dart';
import '../../transactions/presentation/widgets/edit_transaction_sheet.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../wallets/providers/wallet_provider.dart';
import 'widgets/net_balance_card.dart';
import 'widgets/wallet_carousel.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen>
    with WidgetsBindingObserver {
  String _walletCategory = 'all';
  String? _selectedWalletId;
  String _txFilter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() => ref.read(offlineSyncProvider.notifier).syncNow());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(offlineSyncProvider.notifier).syncNow();
    }
  }

  String _categoryBadgeLabel(String cat) {
    switch (cat) {
      case 'bank_cash':
        return 'BANK & TUNAI';
      case 'ewallet':
        return 'E-WALLET';
      case 'nfc_card':
        return 'KARTU NFC';
      case 'credit':
        return 'KREDIT & PAYLATER';
      default:
        return '';
    }
  }

  void _openFullMutations() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MutationHistoryScreen(
          initialWalletId: _selectedWalletId,
          initialCategory: _walletCategory,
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
    final syncState = ref.watch(offlineSyncProvider);
    final dateFmt = DateFormat('dd MMM, HH:mm');

    final cycle = CycleDateHelper.getCycle(payday: settings?.paydayDate ?? 28);
    final limitDate = DateTime.now().add(const Duration(days: 30));
    final upcomingUnpaid = installments
        .where((e) => e.status == 'unpaid' && e.dueDate.isBefore(limitDate))
        .fold<int>(0, (sum, e) => sum + e.amountDue);

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(offlineSyncProvider.notifier).syncNow();
        ref.invalidate(walletsProvider);
        ref.invalidate(settingsProvider);
        ref.invalidate(installmentsProvider);
        ref.invalidate(transactionsProvider);
      },
      child: walletsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Gagal memuat dompet: $e')),
        data: (wallets) {
          final total = wallets
              .where((w) => !w.isCredit)
              .fold<int>(0, (sum, w) => sum + w.balance);
          final walletMap = {for (final w in wallets) w.id: w};
          final selectedWallet =
              _selectedWalletId != null ? walletMap[_selectedWalletId] : null;

          final filteredTx = transactions.where((t) {
            final wallet = walletMap[t.walletId];
            if (selectedWallet != null && t.walletId != selectedWallet.id) {
              return false;
            }
            final matchCategory = _walletCategory == 'all' ||
                (wallet != null &&
                    ((_walletCategory == 'bank_cash' &&
                            (wallet.walletType == 'bank' ||
                                wallet.walletType == 'cash')) ||
                        (_walletCategory == 'ewallet' &&
                            wallet.walletType == 'ewallet') ||
                        (_walletCategory == 'nfc_card' &&
                            wallet.walletType == 'nfc_card') ||
                        (_walletCategory == 'credit' && wallet.isCredit)));
            if (!matchCategory) return false;
            return _txFilter == 'all' || t.type == _txFilter;
          }).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              if (syncState.pendingCount > 0) ...[
                InkWell(
                  onTap: () => ref.read(offlineSyncProvider.notifier).syncNow(),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: AppColors.warning.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          syncState.isSyncing
                              ? Icons.sync_rounded
                              : Icons.cloud_off_rounded,
                          size: 16,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            syncState.isSyncing
                                ? 'Menyinkronkan ${syncState.pendingCount} data ke cloud...'
                                : '${syncState.pendingCount} data tersimpan offline • Ketuk untuk sinkron',
                            style: const TextStyle(
                              color: AppColors.warning,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              NetBalanceCard(
                totalBalance: total,
                unpaidInstallments: upcomingUnpaid,
                weeklyDivider: settings?.weeklyDivider ?? 4,
                daysUntilPayday:
                    cycle.end.difference(DateTime.now()).inDays.clamp(1, 31),
              ),
              const SizedBox(height: 22),
              WalletCarousel(
                wallets: wallets,
                selectedCategory: _walletCategory,
                selectedWalletId: _selectedWalletId,
                onCategoryChanged: (cat) => setState(() {
                  _walletCategory = cat;
                  _selectedWalletId = null;
                }),
                onWalletSelected: (id) =>
                    setState(() => _selectedWalletId = id),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Text(
                        'MUTASI TERBARU',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                        ),
                      ),
                      if (selectedWallet != null) ...[
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () =>
                              setState(() => _selectedWalletId = null),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${selectedWallet.name.toUpperCase()} ×',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ] else if (_walletCategory != 'all') ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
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
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  InkWell(
                    onTap: _openFullMutations,
                    borderRadius: BorderRadius.circular(12),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Cek Mutasi',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(width: 2),
                          Icon(Icons.chevron_right_rounded,
                              size: 16, color: AppColors.primary),
                        ],
                      ),
                    ),
                  ),
                ],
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
                  child: const Text(
                    'Belum ada transaksi pada filter ini.',
                    style:
                        TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  ),
                )
              else
                ...filteredTx.take(6).map((t) {
                  final isExpense = t.type == 'expense';
                  final isOjol = t.type == 'side_income';
                  final color = isExpense
                      ? AppColors.danger
                      : (isOjol ? AppColors.primary : AppColors.secondary);
                  final sign = isExpense ? '-' : '+';
                  final wallet = walletMap[t.walletId];

                  return InkWell(
                    onTap: wallets.isEmpty
                        ? null
                        : () => EditTransactionSheet.show(
                              context,
                              transaction: t,
                              wallets: wallets,
                              walletMap: walletMap,
                            ),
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
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${wallet?.name ?? 'Dompet'} • ${dateFmt.format(t.createdAt.toLocal())}',
                                  style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 11),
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
            color: active
                ? AppColors.primary.withValues(alpha: 0.2)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border:
                Border.all(color: active ? AppColors.primary : AppColors.border),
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