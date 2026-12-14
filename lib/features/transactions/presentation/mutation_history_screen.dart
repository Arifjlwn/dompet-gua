import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/utils/cycle_date_helper.dart';
import '../../settings/providers/settings_provider.dart';
import '../../wallets/models/wallet_model.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../providers/transaction_provider.dart';
import 'widgets/mutation_cashflow_card.dart';
import 'widgets/mutation_filter_pickers.dart';
import 'widgets/mutation_tx_list_item.dart';

class MutationHistoryScreen extends ConsumerStatefulWidget {
  final String? initialWalletId;
  final String initialCategory;

  const MutationHistoryScreen({
    super.key,
    this.initialWalletId,
    this.initialCategory = 'all',
  });

  @override
  ConsumerState<MutationHistoryScreen> createState() =>
      _MutationHistoryScreenState();
}

class _MutationHistoryScreenState extends ConsumerState<MutationHistoryScreen> {
  static const int _pageSize = 40;

  late String? _selectedWalletId = widget.initialWalletId;
  late String _selectedCategory =
      widget.initialWalletId == null ? widget.initialCategory : 'all';
  String _txFilter = 'all';
  String _datePreset = 'all';
  DateTimeRange? _customRange;
  String _searchQuery = '';
  bool _showSearch = false;
  int _visibleLimit = _pageSize;

  final ScrollController _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollCtrl.removeListener(_onScroll);
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    final pos = _scrollCtrl.position;
    if (pos.pixels >= pos.maxScrollExtent - 280) {
      setState(() => _visibleLimit += _pageSize);
    }
  }

  void _resetPagination() {
    _visibleLimit = _pageSize;
    if (_scrollCtrl.hasClients && _scrollCtrl.offset > 0) {
      _scrollCtrl.jumpTo(0);
    }
  }

  String _walletFilterLabel(WalletModel? selectedWallet, AppStrings tr) {
    if (selectedWallet != null) return selectedWallet.name;
    switch (_selectedCategory) {
      case 'bank_cash':
        return tr.catBankCash;
      case 'ewallet':
        return tr.catEwallet;
      case 'nfc_card':
        return tr.catNfc;
      case 'credit':
        return tr.catCredit;
      default:
        return tr.allAccountsLabel;
    }
  }

  String _datePresetTitle(AppStrings tr) {
    switch (_datePreset) {
      case 'cycle':
        return tr.cycleOnlyTab;
      case 'today':
        return tr.todayLabel;
      case '7d':
        return tr.last7DaysLabel;
      case '30d':
        return tr.last30DaysLabel;
      case 'custom':
        if (_customRange != null) {
          final fmt = DateFormat('dd MMM');
          return '${fmt.format(_customRange!.start)} - ${fmt.format(_customRange!.end)}';
        }
        return tr.customDateLabel;
      default:
        return tr.allTimeLabel;
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final wallets = ref.watch(walletsProvider).valueOrNull ?? [];
    final transactions = ref.watch(transactionsProvider).valueOrNull ?? [];
    final settings = ref.watch(settingsProvider).valueOrNull;

    final walletMap = {for (final w in wallets) w.id: w};
    final selectedWallet =
        _selectedWalletId != null ? walletMap[_selectedWalletId] : null;
    final cycle = CycleDateHelper.getCycle(payday: settings?.paydayDate ?? 28);
    final now = DateTime.now();

    final filtered = transactions.where((t) {
      final wallet = walletMap[t.walletId];

      if (_selectedWalletId != null) {
        if (t.walletId != _selectedWalletId) return false;
      } else if (_selectedCategory != 'all') {
        final matchCat = wallet != null &&
            ((_selectedCategory == 'bank_cash' &&
                    (wallet.walletType == 'bank' ||
                        wallet.walletType == 'cash')) ||
                (_selectedCategory == 'ewallet' &&
                    wallet.walletType == 'ewallet') ||
                (_selectedCategory == 'nfc_card' &&
                    wallet.walletType == 'nfc_card') ||
                (_selectedCategory == 'credit' && wallet.isCredit));
        if (!matchCat) return false;
      }

      final localTime = t.createdAt.toLocal();
      if (_datePreset == 'today') {
        if (localTime.year != now.year ||
            localTime.month != now.month ||
            localTime.day != now.day) {
          return false;
        }
      } else if (_datePreset == '7d') {
        if (localTime.isBefore(now.subtract(const Duration(days: 7)))) {
          return false;
        }
      } else if (_datePreset == '30d') {
        if (localTime.isBefore(now.subtract(const Duration(days: 30)))) {
          return false;
        }
      } else if (_datePreset == 'cycle') {
        final endInclusive = cycle.end.add(const Duration(days: 1));
        if (localTime.isBefore(cycle.start) ||
            !localTime.isBefore(endInclusive)) {
          return false;
        }
      } else if (_datePreset == 'custom' && _customRange != null) {
        final startDay = DateTime(_customRange!.start.year,
            _customRange!.start.month, _customRange!.start.day);
        final endExclusive = DateTime(_customRange!.end.year,
            _customRange!.end.month, _customRange!.end.day + 1);
        if (localTime.isBefore(startDay) || !localTime.isBefore(endExclusive)) {
          return false;
        }
      }

      final matchType = _txFilter == 'all' || t.type == _txFilter;
      final matchSearch = _searchQuery.isEmpty ||
          t.note.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (wallet?.name.toLowerCase().contains(_searchQuery.toLowerCase()) ??
              false);
      return matchType && matchSearch;
    }).toList();

    final totalIn = filtered
        .where((t) => t.type != 'expense')
        .fold<int>(0, (s, t) => s + t.amount);
    final totalOut = filtered
        .where((t) => t.type == 'expense')
        .fold<int>(0, (s, t) => s + t.amount);

    final dailyNetMap = <String, int>{};
    for (final t in filtered) {
      final d = t.createdAt.toLocal();
      final key = '${d.year}-${d.month}-${d.day}';
      final signed = t.type == 'expense' ? -t.amount : t.amount;
      dailyNetMap[key] = (dailyNetMap[key] ?? 0) + signed;
    }

    final displayCount = filtered.length < _visibleLimit
        ? filtered.length
        : _visibleLimit;
    final hasMore = displayCount < filtered.length;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        title: Text(
          tr.mutationHistoryTitle,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          IconButton(
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() {
                _showSearch = !_showSearch;
                if (!_showSearch) _searchQuery = '';
                _resetPagination();
              });
            },
            icon: Icon(
              _showSearch ? LucideIcons.x : Iconsax.search_normal_1_copy,
              color: pal.primary,
              size: 20,
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: ListView(
            controller: _scrollCtrl,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
            children: [
              if (_showSearch) ...[
                TextField(
                  autofocus: true,
                  style: TextStyle(color: pal.textPrimary),
                  onChanged: (v) => setState(() {
                    _searchQuery = v.trim();
                    _resetPagination();
                  }),
                  decoration: InputDecoration(
                    hintText: tr.searchTxHint,
                    prefixIcon: Icon(
                      Iconsax.search_normal_1_copy,
                      size: 18,
                      color: pal.textSecondary,
                    ),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Row(
                children: [
                  Expanded(
                    child: MutationFilterSelectorButton(
                      icon: Iconsax.wallet_3_copy,
                      label: _walletFilterLabel(selectedWallet, tr),
                      active:
                          selectedWallet != null || _selectedCategory != 'all',
                      onTap: () => showMutationWalletPicker(
                        context: context,
                        wallets: wallets,
                        selectedWalletId: _selectedWalletId,
                        tr: tr,
                        onSelected: (id) => setState(() {
                          _selectedWalletId = id;
                          _selectedCategory = 'all';
                          _resetPagination();
                        }),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: MutationFilterSelectorButton(
                      icon: Iconsax.calendar_1_copy,
                      label: _datePresetTitle(tr),
                      active: _datePreset != 'all',
                      onTap: () => showMutationPeriodPicker(
                        context: context,
                        currentPreset: _datePreset,
                        customRange: _customRange,
                        tr: tr,
                        onPresetSelected: (p) => setState(() {
                          _datePreset = p;
                          _resetPagination();
                        }),
                        onCustomRangeSelected: (range) => setState(() {
                          _customRange = range;
                          _datePreset = 'custom';
                          _resetPagination();
                        }),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              MutationCashflowCard(
                txCount: filtered.length,
                totalIn: totalIn,
                totalOut: totalOut,
              ),
              const SizedBox(height: 12),
              MutationTypeSegmentBar(
                selectedFilter: _txFilter,
                onChanged: (val) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _txFilter = val;
                    _resetPagination();
                  });
                },
              ),
              const SizedBox(height: 14),
              if (filtered.isEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
                  decoration: BoxDecoration(
                    color: pal.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: pal.border),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Iconsax.receipt_item_copy,
                        size: 32,
                        color: pal.textSecondary,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        tr.emptyMutationsPeriod,
                        style: TextStyle(
                          color: pal.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                ...List.generate(displayCount, (i) {
                  final t = filtered[i];
                  final local = t.createdAt.toLocal();
                  final prevLocal =
                      i > 0 ? filtered[i - 1].createdAt.toLocal() : null;
                  final showDateHeader = prevLocal == null ||
                      local.year != prevLocal.year ||
                      local.month != prevLocal.month ||
                      local.day != prevLocal.day;
                  final dayKey = '${local.year}-${local.month}-${local.day}';

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (showDateHeader)
                        MutationDayHeader(
                          date: local,
                          dailyNet: dailyNetMap[dayKey] ?? 0,
                          isFirst: i == 0,
                        ),
                      MutationTxListItem(
                        transaction: t,
                        wallets: wallets,
                        walletMap: walletMap,
                      ),
                    ],
                  );
                }),
                if (hasMore)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: pal.primary,
                        side: BorderSide(
                          color: pal.primary.withValues(alpha: 0.4),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() => _visibleLimit += _pageSize);
                      },
                      icon: const Icon(LucideIcons.chevronDown, size: 18),
                      label: Text(
                        tr.isEn
                            ? 'Show more (${filtered.length - displayCount} remaining)'
                            : 'Tampilkan lebih banyak (${filtered.length - displayCount} tersisa)',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}