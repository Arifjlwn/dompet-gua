import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/cycle_date_helper.dart';
import '../../settings/providers/settings_provider.dart';
import '../../wallets/models/wallet_model.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../providers/transaction_provider.dart';
import 'widgets/edit_transaction_sheet.dart';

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
  late String? _selectedWalletId = widget.initialWalletId;
  String _txFilter = 'all';
  String _datePreset = 'all';
  DateTimeRange? _customRange;
  String _searchQuery = '';
  bool _showSearch = false;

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

  Future<void> _openWalletPicker(List<WalletModel> wallets, AppStrings tr) async {
    final pal = context.colors;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: pal.surface,
      constraints: const BoxConstraints(maxWidth: 430),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr.selectWalletLabel,
                  style: TextStyle(
                      color: pal.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              _pickerTile(
                pal: pal,
                title: tr.allAccountsLabel,
                selected: _selectedWalletId == null,
                onTap: () {
                  setState(() => _selectedWalletId = null);
                  Navigator.pop(ctx);
                },
              ),
              ...wallets.map(
                (w) => _pickerTile(
                  pal: pal,
                  title: w.name,
                  subtitle: CurrencyFormatter.format(w.balance),
                  selected: _selectedWalletId == w.id,
                  onTap: () {
                    setState(() => _selectedWalletId = w.id);
                    Navigator.pop(ctx);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openPeriodPicker(AppStrings tr) async {
    final pal = context.colors;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: pal.surface,
      constraints: const BoxConstraints(maxWidth: 430),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr.txTimeHeader,
                  style: TextStyle(
                      color: pal.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              _pickerTile(
                pal: pal,
                title: tr.allTimeLabel,
                selected: _datePreset == 'all',
                onTap: () {
                  setState(() => _datePreset = 'all');
                  Navigator.pop(ctx);
                },
              ),
              _pickerTile(
                pal: pal,
                title: tr.cycleOnlyTab,
                selected: _datePreset == 'cycle',
                onTap: () {
                  setState(() => _datePreset = 'cycle');
                  Navigator.pop(ctx);
                },
              ),
              _pickerTile(
                pal: pal,
                title: tr.todayLabel,
                selected: _datePreset == 'today',
                onTap: () {
                  setState(() => _datePreset = 'today');
                  Navigator.pop(ctx);
                },
              ),
              _pickerTile(
                pal: pal,
                title: tr.last7DaysLabel,
                selected: _datePreset == '7d',
                onTap: () {
                  setState(() => _datePreset = '7d');
                  Navigator.pop(ctx);
                },
              ),
              _pickerTile(
                pal: pal,
                title: tr.last30DaysLabel,
                selected: _datePreset == '30d',
                onTap: () {
                  setState(() => _datePreset = '30d');
                  Navigator.pop(ctx);
                },
              ),
              _pickerTile(
                pal: pal,
                title: tr.customDateLabel,
                selected: _datePreset == 'custom',
                onTap: () async {
                  Navigator.pop(ctx);
                  final now = DateTime.now();
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2020),
                    lastDate: now.add(const Duration(days: 365)),
                    initialDateRange: _customRange ??
                        DateTimeRange(
                          start: now.subtract(const Duration(days: 7)),
                          end: now,
                        ),
                  );
                  if (picked != null && mounted) {
                    setState(() {
                      _customRange = picked;
                      _datePreset = 'custom';
                    });
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pickerTile({
    required AppPalette pal,
    required String title,
    String? subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: selected ? pal.primary : pal.textPrimary,
        ),
      ),
      subtitle: subtitle != null
          ? Text(subtitle,
              style: TextStyle(color: pal.textSecondary, fontSize: 11))
          : null,
      trailing: selected
          ? Icon(Icons.check_circle_rounded, color: pal.primary, size: 20)
          : null,
      onTap: onTap,
    );
  }

  String _groupDateLabel(DateTime dt, DateTime now, AppStrings tr) {
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return '${tr.todayLabel} • ${DateFormat('dd MMM').format(dt)}';
    if (diff == 1) {
      return '${tr.yesterdayLabel} • ${DateFormat('dd MMM').format(dt)}';
    }
    return DateFormat('EEEE, dd MMM yyyy').format(dt);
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
    final timeFmt = DateFormat('HH:mm');

    final filtered = transactions.where((t) {
      final wallet = walletMap[t.walletId];

      if (_selectedWalletId != null) {
        if (t.walletId != _selectedWalletId) return false;
      } else if (widget.initialCategory != 'all') {
        final matchCat = wallet != null &&
            ((widget.initialCategory == 'bank_cash' &&
                    (wallet.walletType == 'bank' ||
                        wallet.walletType == 'cash')) ||
                (widget.initialCategory == 'ewallet' &&
                    wallet.walletType == 'ewallet') ||
                (widget.initialCategory == 'nfc_card' &&
                    wallet.walletType == 'nfc_card'));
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
    final netFlow = totalIn - totalOut;

    final dailyNetMap = <String, int>{};
    for (final t in filtered) {
      final d = t.createdAt.toLocal();
      final key = '${d.year}-${d.month}-${d.day}';
      final signed = t.type == 'expense' ? -t.amount : t.amount;
      dailyNetMap[key] = (dailyNetMap[key] ?? 0) + signed;
    }

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        title: Text(
          tr.mutationHistoryTitle,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          IconButton(
            onPressed: () => setState(() {
              _showSearch = !_showSearch;
              if (!_showSearch) _searchQuery = '';
            }),
            icon: Icon(
              _showSearch ? Icons.close_rounded : Icons.search_rounded,
              color: pal.primary,
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
            children: [
              if (_showSearch) ...[
                TextField(
                  autofocus: true,
                  style: TextStyle(color: pal.textPrimary),
                  onChanged: (v) => setState(() => _searchQuery = v.trim()),
                  decoration: InputDecoration(
                    hintText: tr.searchTxHint,
                    prefixIcon: Icon(Icons.search_rounded,
                        size: 18, color: pal.textSecondary),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Row(
                children: [
                  Expanded(
                    child: _selectorButton(
                      pal: pal,
                      icon: Icons.account_balance_wallet_outlined,
                      label: selectedWallet?.name ?? tr.allAccountsLabel,
                      active: selectedWallet != null,
                      onTap: () => _openWalletPicker(wallets, tr),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _selectorButton(
                      pal: pal,
                      icon: Icons.calendar_today_rounded,
                      label: _datePresetTitle(tr),
                      active: _datePreset != 'all',
                      onTap: () => _openPeriodPicker(tr),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF132238), Color(0xFF0E1726)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          tr.netCashflowHeader,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                          ),
                        ),
                        Text(
                          '${filtered.length} ${tr.txCountUnit}',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${netFlow >= 0 ? '+' : '-'}${CurrencyFormatter.format(netFlow.abs())}',
                      style: TextStyle(
                        color: netFlow >= 0
                            ? AppColors.primary
                            : AppColors.danger,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _flowPill(
                            icon: Icons.south_west_rounded,
                            label: tr.filterIn,
                            amount: '+${CurrencyFormatter.format(totalIn)}',
                            color: const Color(0xFF38BDF8),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _flowPill(
                            icon: Icons.north_east_rounded,
                            label: tr.filterOut,
                            amount: '-${CurrencyFormatter.format(totalOut)}',
                            color: AppColors.danger,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: pal.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: pal.border),
                ),
                child: Row(
                  children: [
                    _segmentItem(pal, 'all', tr.filterAll),
                    _segmentItem(pal, 'expense', tr.filterOut),
                    _segmentItem(pal, 'income', tr.filterIn),
                    _segmentItem(pal, 'side_income', tr.filterOjol),
                  ],
                ),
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
                      Icon(Icons.receipt_long_rounded,
                          size: 32, color: pal.textSecondary),
                      const SizedBox(height: 8),
                      Text(
                        tr.emptyMutationsPeriod,
                        style: TextStyle(
                            color: pal.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                )
              else
                ...List.generate(filtered.length, (i) {
                  final t = filtered[i];
                  final local = t.createdAt.toLocal();
                  final prevLocal =
                      i > 0 ? filtered[i - 1].createdAt.toLocal() : null;
                  final showDateHeader = prevLocal == null ||
                      local.year != prevLocal.year ||
                      local.month != prevLocal.month ||
                      local.day != prevLocal.day;

                  final dayKey = '${local.year}-${local.month}-${local.day}';
                  final dayNet = dailyNetMap[dayKey] ?? 0;

                  final isExpense = t.type == 'expense';
                  final isOjol = t.type == 'side_income';
                  final color = isExpense
                      ? pal.danger
                      : (isOjol ? pal.primary : pal.secondary);
                  final sign = isExpense ? '-' : '+';
                  final wallet = walletMap[t.walletId];

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (showDateHeader)
                        Padding(
                          padding: EdgeInsets.only(
                              top: i == 0 ? 2 : 14,
                              bottom: 8,
                              left: 2,
                              right: 2),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _groupDateLabel(local, now, tr),
                                style: TextStyle(
                                  color: pal.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '${dayNet >= 0 ? '+' : '-'}${CurrencyFormatter.format(dayNet.abs())}',
                                style: TextStyle(
                                  color: dayNet >= 0
                                      ? pal.secondary
                                      : pal.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      InkWell(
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
                          margin: const EdgeInsets.only(bottom: 8),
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
                                      '${wallet?.name ?? 'Wallet'} • ${timeFmt.format(local)}',
                                      style: TextStyle(
                                          color: pal.textSecondary,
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
                      ),
                    ],
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _selectorButton({
    required AppPalette pal,
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: active ? pal.primary.withValues(alpha: 0.14) : pal.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: active ? pal.primary : pal.border),
          boxShadow: pal.cardShadow,
        ),
        child: Row(
          children: [
            Icon(icon,
                size: 15, color: active ? pal.primary : pal.textSecondary),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: active ? pal.primary : pal.textPrimary,
                ),
              ),
            ),
            Icon(Icons.keyboard_arrow_down_rounded,
                size: 16, color: active ? pal.primary : pal.textSecondary),
          ],
        ),
      ),
    );
  }

  Widget _flowPill({
    required IconData icon,
    required String label,
    required String amount,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 10)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    amount,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _segmentItem(AppPalette pal, String key, String label) {
    final active = _txFilter == key;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _txFilter = key),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active ? pal.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: active ? const Color(0xFF090D16) : pal.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}