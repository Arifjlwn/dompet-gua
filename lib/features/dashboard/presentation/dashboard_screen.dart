import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/providers/offline_sync_provider.dart';
import '../../../core/providers/user_prefs_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/cycle_date_helper.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../installments/providers/installment_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../transactions/presentation/mutation_history_screen.dart';
import '../../transactions/presentation/sheets/edit_transaction_sheet.dart';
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

  void _openFullMutations() {
    HapticFeedback.lightImpact();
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
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final prefs = ref.watch(userPrefsProvider);
    final walletsAsync = ref.watch(walletsProvider);
    final settings = ref.watch(settingsProvider).valueOrNull;
    final installments = ref.watch(installmentsProvider).valueOrNull ?? [];
    final transactions = ref.watch(transactionsProvider).valueOrNull ?? [];
    final syncState = ref.watch(offlineSyncProvider);
    final dateFmt = DateFormat('dd MMM, HH:mm');

    final payday = settings?.paydayDate ?? 28;
    final isFullOjol = prefs.effectiveFullTimeOjol;
    final cycle = CycleDateHelper.getCycle(
      payday: payday,
      isCalendarMonth: isFullOjol,
    );
    final daysLeft = CycleDateHelper.daysLeft(
      payday: payday,
      isCalendarMonth: isFullOjol,
    );

    // Tagihan aktif hingga akhir siklus berjalan (selaras dengan tab Cicilan)
    final cycleUnpaid = installments.where((e) {
      if (e.status == 'paid') return false;
      final d = DateTime(e.dueDate.year, e.dueDate.month, e.dueDate.day);
      return d.isBefore(cycle.end);
    }).fold<int>(0, (sum, e) => sum + e.amountDue);

    final cycleBillLabel = isFullOjol
        ? (tr.isEn ? 'Due this month' : 'Tagihan bulan ini')
        : (tr.isEn ? 'Due this cycle' : 'Tagihan siklus ini');
    final countdownLabel = isFullOjol
        ? (tr.isEn ? '$daysLeft days left' : '$daysLeft hari lagi')
        : '$daysLeft ${tr.daysToPayday}';

    return RefreshIndicator(
      onRefresh: () async {
        HapticFeedback.mediumImpact();
        await ref.read(offlineSyncProvider.notifier).syncNow();
        ref.invalidate(walletsProvider);
        ref.invalidate(settingsProvider);
        ref.invalidate(installmentsProvider);
        ref.invalidate(transactionsProvider);
      },
      child: walletsAsync.when(
        loading: () => const DashboardSkeletonLoader(),
        error: (e, _) => Center(child: Text('Error: $e')),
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

          final previewItems = filteredTx.take(6).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              if (syncState.pendingCount > 0) ...[
                InkWell(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    ref.read(offlineSyncProvider.notifier).syncNow();
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: pal.warning.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: pal.warning.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          syncState.isSyncing
                              ? Icons.sync_rounded
                              : Icons.cloud_off_rounded,
                          size: 16,
                          color: pal.warning,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${syncState.pendingCount} offline',
                            style: TextStyle(
                              color: pal.warning,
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
                unpaidInstallments: cycleUnpaid,
                weeklyDivider: settings?.weeklyDivider ?? 4,
                daysUntilPayday: daysLeft,
                cycleBillLabel: cycleBillLabel,
                countdownLabel: countdownLabel,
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
                      Text(
                        tr.recentMutations,
                        style: TextStyle(
                          color: pal.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                        ),
                      ),
                      if (selectedWallet != null) ...[
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _selectedWalletId = null);
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: pal.primary.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${selectedWallet.name.toUpperCase()} ×',
                              style: TextStyle(
                                color: pal.primary,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  InkWell(
                    onTap: _openFullMutations,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 3),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            tr.seeAll,
                            style: TextStyle(
                              color: pal.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(Icons.chevron_right_rounded,
                              size: 16, color: pal.primary),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _filterPill('all', tr.filterAll),
                  const SizedBox(width: 6),
                  _filterPill('expense', tr.filterOut),
                  const SizedBox(width: 6),
                  _filterPill('income', tr.filterIn),
                  const SizedBox(width: 6),
                  _filterPill('side_income', tr.filterOjol),
                ],
              ),
              const SizedBox(height: 12),
              if (previewItems.isEmpty)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: pal.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: pal.border),
                  ),
                  child: Text(
                    tr.emptyMutationsFilter,
                    style: TextStyle(color: pal.textSecondary, fontSize: 13),
                  ),
                )
              else
                ...List.generate(previewItems.length, (idx) {
                  final t = previewItems[idx];
                  final isExpense = t.type == 'expense';
                  final isOjol = t.type == 'side_income';
                  final color = isExpense
                      ? pal.danger
                      : (isOjol ? pal.primary : pal.secondary);
                  final sign = isExpense ? '-' : '+';
                  final wallet = walletMap[t.walletId];

                  return TweenAnimationBuilder<double>(
                    key: ValueKey('dash_tx_${t.id}'),
                    tween: Tween<double>(begin: 0.0, end: 1.0),
                    duration: Duration(milliseconds: 220 + (idx * 45)),
                    curve: Curves.easeOutCubic,
                    builder: (context, anim, child) {
                      return Opacity(
                        opacity: anim,
                        child: Transform.translate(
                          offset: Offset(0, 10 * (1 - anim)),
                          child: child,
                        ),
                      );
                    },
                    child: InkWell(
                      onTap: wallets.isEmpty
                          ? null
                          : () {
                              HapticFeedback.lightImpact();
                              EditTransactionSheet.show(
                                context,
                                transaction: t,
                                wallets: wallets,
                                walletMap: walletMap,
                              );
                            },
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: pal.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: pal.border),
                          boxShadow: pal.cardShadow,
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
                                    style: TextStyle(
                                        color: pal.textPrimary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${wallet?.name ?? 'Wallet'} • ${dateFmt.format(t.createdAt.toLocal())}',
                                    style: TextStyle(
                                        color: pal.textSecondary, fontSize: 11),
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
    final pal = context.colors;
    final active = _txFilter == key;
    return Expanded(
      child: InkWell(
        onTap: () {
          if (_txFilter == key) return;
          HapticFeedback.selectionClick();
          setState(() => _txFilter = key);
        },
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: active ? pal.primary.withValues(alpha: 0.18) : pal.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: active ? pal.primary : pal.border),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: active ? pal.primary : pal.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}