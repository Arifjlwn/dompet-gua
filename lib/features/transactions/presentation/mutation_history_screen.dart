import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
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
  String _txFilter = 'all'; // all | expense | income | side_income
  String _datePreset = 'all'; // all | cycle | today | 7d | 30d | custom
  DateTimeRange? _customRange;
  String _searchQuery = '';
  bool _showSearch = false;

  String _datePresetTitle() {
    switch (_datePreset) {
      case 'cycle':
        return 'Periode Gajian';
      case 'today':
        return 'Hari Ini';
      case '7d':
        return '7 Hari Terakhir';
      case '30d':
        return '30 Hari Terakhir';
      case 'custom':
        if (_customRange != null) {
          final fmt = DateFormat('dd MMM');
          return '${fmt.format(_customRange!.start)} - ${fmt.format(_customRange!.end)}';
        }
        return 'Pilih Tanggal';
      default:
        return 'Semua Waktu';
    }
  }

  Future<void> _openWalletPicker(List<WalletModel> wallets) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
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
              const Text('Pilih Rekening / Dompet',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              _pickerTile(
                title: 'Semua Rekening & Kartu',
                subtitle: 'Gabungan seluruh saldo',
                selected: _selectedWalletId == null,
                onTap: () {
                  setState(() => _selectedWalletId = null);
                  Navigator.pop(ctx);
                },
              ),
              ...wallets.map(
                (w) => _pickerTile(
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

  Future<void> _openPeriodPicker() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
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
              const Text('Rentang Waktu Mutasi',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              _pickerTile(
                title: 'Semua Waktu',
                selected: _datePreset == 'all',
                onTap: () {
                  setState(() => _datePreset = 'all');
                  Navigator.pop(ctx);
                },
              ),
              _pickerTile(
                title: 'Periode Gajian Aktif',
                selected: _datePreset == 'cycle',
                onTap: () {
                  setState(() => _datePreset = 'cycle');
                  Navigator.pop(ctx);
                },
              ),
              _pickerTile(
                title: 'Hari Ini',
                selected: _datePreset == 'today',
                onTap: () {
                  setState(() => _datePreset = 'today');
                  Navigator.pop(ctx);
                },
              ),
              _pickerTile(
                title: '7 Hari Terakhir',
                selected: _datePreset == '7d',
                onTap: () {
                  setState(() => _datePreset = '7d');
                  Navigator.pop(ctx);
                },
              ),
              _pickerTile(
                title: '30 Hari Terakhir',
                selected: _datePreset == '30d',
                onTap: () {
                  setState(() => _datePreset = '30d');
                  Navigator.pop(ctx);
                },
              ),
              _pickerTile(
                title: 'Pilih Rentang Tanggal Sendiri...',
                subtitle: 'Atur tanggal mulai & tanggal akhir',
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
          color: selected ? AppColors.primary : Colors.white,
        ),
      ),
      subtitle: subtitle != null
          ? Text(subtitle,
              style:
                  const TextStyle(color: AppColors.textSecondary, fontSize: 11))
          : null,
      trailing: selected
          ? const Icon(Icons.check_circle_rounded,
              color: AppColors.primary, size: 20)
          : null,
      onTap: onTap,
    );
  }

  String _groupDateLabel(DateTime dt, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'Hari Ini • ${DateFormat('dd MMM').format(dt)}';
    if (diff == 1) return 'Kemarin • ${DateFormat('dd MMM').format(dt)}';
    return DateFormat('EEEE, dd MMM yyyy').format(dt);
  }

  @override
  Widget build(BuildContext context) {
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

    // Hitung subtotal bersih per tanggal
    final dailyNetMap = <String, int>{};
    for (final t in filtered) {
      final d = t.createdAt.toLocal();
      final key = '${d.year}-${d.month}-${d.day}';
      final signed = t.type == 'expense' ? -t.amount : t.amount;
      dailyNetMap[key] = (dailyNetMap[key] ?? 0) + signed;
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Mutasi Rekening',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          IconButton(
            onPressed: () => setState(() {
              _showSearch = !_showSearch;
              if (!_showSearch) _searchQuery = '';
            }),
            icon: Icon(
              _showSearch ? Icons.close_rounded : Icons.search_rounded,
              color: AppColors.primary,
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
                  onChanged: (v) => setState(() => _searchQuery = v.trim()),
                  decoration: InputDecoration(
                    hintText: 'Cari catatan transaksi...',
                    hintStyle: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12),
                    prefixIcon: const Icon(Icons.search_rounded,
                        size: 18, color: AppColors.textSecondary),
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
              ],

              // 1. Dua Dropdown Selector Bersih (Rekening & Periode)
              Row(
                children: [
                  Expanded(
                    child: _selectorButton(
                      icon: Icons.account_balance_wallet_outlined,
                      label: selectedWallet?.name ?? 'Semua Rekening',
                      active: selectedWallet != null,
                      onTap: () => _openWalletPicker(wallets),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _selectorButton(
                      icon: Icons.calendar_today_rounded,
                      label: _datePresetTitle(),
                      active: _datePreset != 'all',
                      onTap: _openPeriodPicker,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 2. Hero Cashflow Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF132238), Color(0xFF0E1726)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'ARUS KAS BERSIH',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                          ),
                        ),
                        Text(
                          '${filtered.length} transaksi',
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
                            ? AppColors.secondary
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
                            label: 'Masuk',
                            amount: '+${CurrencyFormatter.format(totalIn)}',
                            color: AppColors.secondary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _flowPill(
                            icon: Icons.north_east_rounded,
                            label: 'Keluar',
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

              // 3. Segmented Control 1 Baris
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    _segmentItem('all', 'Semua'),
                    _segmentItem('expense', 'Keluar'),
                    _segmentItem('income', 'Masuk'),
                    _segmentItem('side_income', 'Ojol'),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 4. Daftar Mutasi Harian
              if (filtered.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Column(
                    children: [
                      Icon(Icons.receipt_long_rounded,
                          size: 32, color: AppColors.textSecondary),
                      SizedBox(height: 8),
                      Text(
                        'Belum ada mutasi di periode ini',
                        style: TextStyle(
                            color: AppColors.textSecondary,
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
                  final prevLocal = i > 0
                      ? filtered[i - 1].createdAt.toLocal()
                      : null;
                  final showDateHeader = prevLocal == null ||
                      local.year != prevLocal.year ||
                      local.month != prevLocal.month ||
                      local.day != prevLocal.day;

                  final dayKey = '${local.year}-${local.month}-${local.day}';
                  final dayNet = dailyNetMap[dayKey] ?? 0;

                  final isExpense = t.type == 'expense';
                  final isOjol = t.type == 'side_income';
                  final color = isExpense
                      ? AppColors.danger
                      : (isOjol ? AppColors.primary : AppColors.secondary);
                  final sign = isExpense ? '-' : '+';
                  final wallet = walletMap[t.walletId];

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (showDateHeader)
                        Padding(
                          padding: EdgeInsets.only(
                              top: i == 0 ? 2 : 14, bottom: 8, left: 2, right: 2),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _groupDateLabel(local, now),
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '${dayNet >= 0 ? '+' : '-'}${CurrencyFormatter.format(dayNet.abs())}',
                                style: TextStyle(
                                  color: dayNet >= 0
                                      ? AppColors.secondary
                                      : AppColors.textSecondary,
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
                                      '${wallet?.name ?? 'Dompet'} • ${timeFmt.format(local)}',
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
          color: active
              ? AppColors.primary.withValues(alpha: 0.14)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: active ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Icon(icon,
                size: 15,
                color: active ? AppColors.primary : AppColors.textSecondary),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: active ? AppColors.primary : Colors.white,
                ),
              ),
            ),
            Icon(Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: active ? AppColors.primary : AppColors.textSecondary),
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
        color: Colors.black.withValues(alpha: 0.28),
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

  Widget _segmentItem(String key, String label) {
    final active = _txFilter == key;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _txFilter = key),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: active ? AppColors.background : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}