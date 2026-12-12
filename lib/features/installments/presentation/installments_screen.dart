import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/card_brand_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../wallets/models/wallet_model.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../models/installment_model.dart';
import '../providers/installment_provider.dart';
import 'add_installment_sheet.dart';

typedef ScheduleList = List<InstallmentScheduleModel>;

class _MonthlyBillBatch {
  final String providerName;
  final String monthKey;
  final DateTime dueDate;
  final ScheduleList items;

  const _MonthlyBillBatch({
    required this.providerName,
    required this.monthKey,
    required this.dueDate,
    required this.items,
  });

  int get totalAmount => items.fold<int>(0, (s, e) => s + e.amountDue);
}

class InstallmentsScreen extends ConsumerStatefulWidget {
  const InstallmentsScreen({super.key});

  @override
  ConsumerState<InstallmentsScreen> createState() => _InstallmentsScreenState();
}

class _InstallmentsScreenState extends ConsumerState<InstallmentsScreen> {
  String _filter = 'grouped'; // grouped | upcoming | paid
  final Set<String> _expandedProviders = {};

  void _openAdd() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      constraints: const BoxConstraints(maxWidth: 430),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const AddInstallmentSheet(),
    );
  }

  List<_MonthlyBillBatch> _buildMonthlyBatches(
    String providerName,
    ScheduleList unpaidSchedules,
  ) {
    final map = <String, ScheduleList>{};
    for (final s in unpaidSchedules) {
      final key =
          '${s.dueDate.year}-${s.dueDate.month.toString().padLeft(2, '0')}';
      map.putIfAbsent(key, () => []).add(s);
    }

    final batches = <_MonthlyBillBatch>[];
    map.forEach((key, list) {
      list.sort((a, b) => a.dueDate.compareTo(b.dueDate));
      batches.add(
        _MonthlyBillBatch(
          providerName: providerName,
          monthKey: key,
          dueDate: list.first.dueDate,
          items: list,
        ),
      );
    });

    batches.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return batches;
  }

  Future<void> _showPayBatchDialog(_MonthlyBillBatch batch) async {
    final totalBill = batch.totalAmount;
    final allWallets = ref.read(walletsProvider).valueOrNull ?? [];
    final cashWallets = allWallets.where((w) => !w.isCredit).toList();
    final creditWallets = allWallets.where((w) => w.isCredit).toList();

    final enoughWallet = cashWallets.where((w) => w.balance >= totalBill);
    String? selectedWalletId = enoughWallet.isNotEmpty
        ? enoughWallet.first.id
        : (cashWallets.isNotEmpty ? cashWallets.first.id : null);
    bool deductWallet = cashWallets.isNotEmpty;

    final providerLower = batch.providerName.toLowerCase();
    WalletModel? matchedCredit;
    for (final c in creditWallets) {
      final cLower = c.name.toLowerCase();
      if (providerLower.contains(cLower) || cLower.contains(providerLower)) {
        matchedCredit = c;
        break;
      }
    }
    String? selectedCreditId = matchedCredit?.id ??
        (creditWallets.isNotEmpty ? creditWallets.first.id : null);
    bool restoreLimit = matchedCredit != null;

    bool processing = false;
    String? dialogError;
    final fmt = DateFormat('dd MMM yyyy');

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          final selectedWallet = (deductWallet && selectedWalletId != null)
              ? cashWallets.firstWhere((w) => w.id == selectedWalletId)
              : null;
          final targetCredit = (restoreLimit && selectedCreditId != null)
              ? creditWallets.firstWhere((w) => w.id == selectedCreditId)
              : null;
          final isInsufficient =
              selectedWallet != null && selectedWallet.balance < totalBill;
          final remainingAfterPay =
              selectedWallet != null ? selectedWallet.balance - totalBill : 0;

          return AlertDialog(
            backgroundColor: AppColors.surface,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            title: Text(
              batch.items.length > 1
                  ? 'Bayar Gabungan ${batch.providerName}'
                  : 'Bayar ${batch.items.first.contractTitle} (${batch.items.first.installmentNo}/${batch.items.first.totalTenor})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          batch.items.length > 1
                              ? 'Total Tagihan Jatuh Tempo ${fmt.format(batch.dueDate)} (${batch.items.length} cicilan)'
                              : 'Jatuh Tempo ${fmt.format(batch.dueDate)}',
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 11),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          CurrencyFormatter.format(totalBill),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (batch.items.length > 1) ...[
                          const Divider(color: AppColors.border, height: 16),
                          ...batch.items.map((sub) => Padding(
                                padding: const EdgeInsets.only(bottom: 3),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '• ${sub.subLabel ?? sub.providerName} (${sub.installmentNo}/${sub.totalTenor})',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 11),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      CurrencyFormatter.format(sub.amountDue),
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700),
                                    ),
                                  ],
                                ),
                              )),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (cashWallets.isNotEmpty) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Potong Saldo Rekening / E-Wallet',
                            style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ),
                        Switch(
                          activeThumbColor: AppColors.primary,
                          value: deductWallet,
                          onChanged: (v) =>
                              setDlgState(() => deductWallet = v),
                        ),
                      ],
                    ),
                    if (deductWallet) ...[
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: selectedWalletId,
                        isExpanded: true,
                        dropdownColor: AppColors.surfaceLight,
                        decoration: InputDecoration(
                          labelText: 'Sumber Dana',
                          filled: true,
                          fillColor: AppColors.surfaceLight,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: AppColors.border),
                          ),
                        ),
                        items: cashWallets
                            .map((w) => DropdownMenuItem(
                                  value: w.id,
                                  child: Text(
                                    '${w.name} (${CurrencyFormatter.format(w.balance)})',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) =>
                            setDlgState(() => selectedWalletId = v),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: (isInsufficient
                                  ? AppColors.danger
                                  : AppColors.secondary)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isInsufficient
                                ? AppColors.danger
                                : AppColors.secondary.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Text(
                          isInsufficient
                              ? 'Saldo ${selectedWallet.name} kurang (${CurrencyFormatter.format(selectedWallet.balance)}).'
                              : 'Sisa saldo ${selectedWallet!.name} setelah bayar: ${CurrencyFormatter.format(remainingAfterPay)}',
                          style: TextStyle(
                            color: isInsufficient
                                ? AppColors.danger
                                : AppColors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                  if (creditWallets.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Pulihkan Limit Kredit / Pinjaman',
                            style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ),
                        Switch(
                          activeThumbColor: AppColors.primary,
                          value: restoreLimit,
                          onChanged: (v) =>
                              setDlgState(() => restoreLimit = v),
                        ),
                      ],
                    ),
                    if (restoreLimit) ...[
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: selectedCreditId,
                        isExpanded: true,
                        dropdownColor: AppColors.surfaceLight,
                        decoration: InputDecoration(
                          labelText: 'Akun Kredit / Pinjaman',
                          filled: true,
                          fillColor: AppColors.surfaceLight,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: AppColors.border),
                          ),
                        ),
                        items: creditWallets
                            .map((w) => DropdownMenuItem(
                                  value: w.id,
                                  child: Text(
                                    '${w.name} (Sisa: ${CurrencyFormatter.format(w.balance)})',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) =>
                            setDlgState(() => selectedCreditId = v),
                      ),
                    ],
                  ],
                  if (dialogError != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      dialogError!,
                      style:
                          const TextStyle(color: AppColors.danger, fontSize: 11),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: processing ? null : () => Navigator.pop(ctx),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.background,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: (processing || isInsufficient)
                    ? null
                    : () async {
                        setDlgState(() {
                          processing = true;
                          dialogError = null;
                        });
                        try {
                          await ref
                              .read(installmentsProvider.notifier)
                              .payConsolidatedSchedules(
                                providerTitle: batch.providerName,
                                schedules: batch.items,
                                sourceWallet:
                                    deductWallet ? selectedWallet : null,
                                restoreCreditWallet: targetCredit,
                              );
                          if (ctx.mounted) Navigator.pop(ctx);
                        } catch (e) {
                          setDlgState(() {
                            processing = false;
                            dialogError = 'Gagal memproses pembayaran: $e';
                          });
                        }
                      },
                child: Text(
                  processing ? 'Memproses...' : 'Konfirmasi Bayar',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmDeleteContract(String contractId, String title) async {
    bool deleting = false;
    String? dialogError;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Hapus Sub-Kontrak Cicilan?',
              style: TextStyle(fontWeight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Seluruh jadwal angsuran "$title" akan dihapus permanen.',
                style: const TextStyle(fontSize: 13),
              ),
              if (dialogError != null) ...[
                const SizedBox(height: 12),
                Text(dialogError!,
                    style:
                        const TextStyle(color: AppColors.danger, fontSize: 11)),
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
                      setDlgState(() => deleting = true);
                      try {
                        await ref
                            .read(installmentsProvider.notifier)
                            .removeContract(contractId);
                        if (ctx.mounted) Navigator.pop(ctx);
                      } catch (e) {
                        setDlgState(() {
                          deleting = false;
                          dialogError = 'Error hapus kontrak: $e';
                        });
                      }
                    },
              child: Text(deleting ? 'Menghapus...' : 'Hapus'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final asyncList = ref.watch(installmentsProvider);
    final fmt = DateFormat('dd MMM yyyy');
    final now = DateTime.now();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text('Tagihan & Jadwal Cicilan',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              style: TextButton.styleFrom(
                backgroundColor: AppColors.primary.withValues(alpha: 0.16),
                foregroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _openAdd,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
            ),
          ),
        ],
      ),
      body: asyncList.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error memuat cicilan: $e')),
        data: (items) {
          final unpaid = items.where((e) => e.status != 'paid').toList();
          final paid = items.where((e) => e.status == 'paid').toList();

          final totalRemainingDebt =
              unpaid.fold<int>(0, (sum, e) => sum + e.amountDue);
          final dueThisMonth = unpaid
              .where((e) =>
                  e.dueDate.year == now.year && e.dueDate.month == now.month)
              .fold<int>(0, (sum, e) => sum + e.amountDue);
          final progress =
              items.isEmpty ? 0.0 : (paid.length / items.length).clamp(0.0, 1.0);

          // Group seluruh jadwal berdasarkan nama penyedia (case-insensitive)
          final byProviderKey = <String, ScheduleList>{};
          final providerDisplayNames = <String, String>{};
          for (final item in items) {
            final pKey = item.providerName.toLowerCase();
            providerDisplayNames.putIfAbsent(pKey, () => item.providerName);
            byProviderKey.putIfAbsent(pKey, () => []).add(item);
          }

          // Gabungan tagihan bulanan lintas penyedia untuk tab "Tagihan"
          final allMonthlyBatches = <_MonthlyBillBatch>[];
          byProviderKey.forEach((pKey, schedules) {
            final pName = providerDisplayNames[pKey]!;
            final pUnpaid = schedules.where((s) => s.status != 'paid').toList();
            allMonthlyBatches.addAll(_buildMonthlyBatches(pName, pUnpaid));
          });
          allMonthlyBatches.sort((a, b) => a.dueDate.compareTo(b.dueDate));

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [
              // Hero Summary Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1E1B4B), Color(0xFF0F292E)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.35)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TOTAL SISA TANGGUNGAN AKTIF',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      CurrencyFormatter.format(totalRemainingDebt),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Tagihan Bulan Ini: ${CurrencyFormatter.format(dueThisMonth)}',
                          style: const TextStyle(
                              color: AppColors.warning,
                              fontSize: 12,
                              fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '${paid.length}/${items.length} Lunas',
                          style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 7,
                        backgroundColor: Colors.white.withValues(alpha: 0.12),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.primary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Filter Tabs
              Row(
                children: [
                  _tabBtn('grouped', 'Per Akun (${byProviderKey.length})'),
                  const SizedBox(width: 8),
                  _tabBtn(
                      'upcoming', 'Tagihan (${allMonthlyBatches.length})'),
                  const SizedBox(width: 8),
                  _tabBtn('paid', 'Lunas (${paid.length})'),
                ],
              ),
              const SizedBox(height: 14),

              if (items.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Text(
                    'Belum ada cicilan atau pinjaman. Ketuk tombol + Tambah di kanan atas untuk membuat jadwal tagihan.',
                    style:
                        TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  ),
                )
              else if (_filter == 'grouped')
                ...byProviderKey.entries.map((entry) {
                  final pKey = entry.key;
                  final providerName = providerDisplayNames[pKey]!;
                  final schedules = entry.value;
                  final unpaidList =
                      schedules.where((s) => s.status != 'paid').toList();
                  final paidCount = schedules.length - unpaidList.length;
                  final providerRemaining =
                      unpaidList.fold<int>(0, (s, e) => s + e.amountDue);

                  final batches =
                      _buildMonthlyBatches(providerName, unpaidList);
                  final nextBatch = batches.isNotEmpty ? batches.first : null;

                  // Kumpulkan sub-kontrak unik di bawah penyedia ini
                  final contractsMap = <String, ScheduleList>{};
                  for (final s in schedules) {
                    contractsMap.putIfAbsent(s.contractId, () => []).add(s);
                  }

                  final isExpanded = _expandedProviders.contains(pKey);
                  final brandCfg =
                      CardBrandConfig.resolve(providerName, 'credit');
                  final providerProgress = schedules.isEmpty
                      ? 1.0
                      : (paidCount / schedules.length).clamp(0.0, 1.0);

                  return Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Row(
                                children: [
                                  BrandLogoBadge(
                                      config: brandCfg, height: 24),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      providerName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${contractsMap.length} kontrak',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Sisa Pokok + Bunga: ${CurrencyFormatter.format(providerRemaining)}',
                              style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600),
                            ),
                            Text(
                              '$paidCount/${schedules.length}x',
                              style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: providerProgress,
                            minHeight: 6,
                            backgroundColor: AppColors.surfaceLight,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.secondary),
                          ),
                        ),
                        if (nextBatch != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(13),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                  color: AppColors.primary
                                      .withValues(alpha: 0.3)),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        nextBatch.items.length > 1
                                            ? 'Tagihan Gabungan (${nextBatch.items.length} cicilan)'
                                            : 'Tagihan Ke-${nextBatch.items.first.installmentNo}/${nextBatch.items.first.totalTenor}',
                                        style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 11),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        CurrencyFormatter.format(
                                            nextBatch.totalAmount),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Jatuh tempo ${fmt.format(nextBatch.dueDate)}',
                                        style: const TextStyle(
                                            color: AppColors.warning,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: AppColors.background,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 10),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(12)),
                                  ),
                                  onPressed: () =>
                                      _showPayBatchDialog(nextBatch),
                                  child: const Text('Bayar',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12)),
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          const SizedBox(height: 10),
                          const Text(
                            'Seluruh tagihan penyedia ini sudah 100% LUNAS!',
                            style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                                fontSize: 12),
                          ),
                        ],

                        // Tombol Expand Jadwal Bulanan & Rincian Sub-Kontrak
                        const SizedBox(height: 10),
                        InkWell(
                          onTap: () => setState(() {
                            if (isExpanded) {
                              _expandedProviders.remove(pKey);
                            } else {
                              _expandedProviders.add(pKey);
                            }
                          }),
                          borderRadius: BorderRadius.circular(10),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  isExpanded
                                      ? 'Sembunyikan Rincian'
                                      : 'Lihat Jadwal Pembayaran & ${contractsMap.length} Kontrak',
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  isExpanded
                                      ? Icons.keyboard_arrow_up_rounded
                                      : Icons.keyboard_arrow_down_rounded,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                              ],
                            ),
                          ),
                        ),

                        if (isExpanded) ...[
                          const Divider(color: AppColors.border, height: 18),
                          if (batches.length > 1) ...[
                            const Text(
                              'JADWAL PEMBAYARAN GABUNGAN',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 6),
                            ...batches.map((b) => Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${fmt.format(b.dueDate)} (${b.items.length}x)',
                                        style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 12),
                                      ),
                                      Row(
                                        children: [
                                          Text(
                                            CurrencyFormatter.format(
                                                b.totalAmount),
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800),
                                          ),
                                          const SizedBox(width: 8),
                                          InkWell(
                                            onTap: () =>
                                                _showPayBatchDialog(b),
                                            child: const Text(
                                              'Bayar',
                                              style: TextStyle(
                                                color: AppColors.primary,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                )),
                            const SizedBox(height: 8),
                          ],
                          const Text(
                            'RINCIAN PINJAMAN / KONTRAK BERJALAN',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 6),
                          ...contractsMap.entries.map((cEntry) {
                            final cList = cEntry.value;
                            final first = cList.first;
                            final cPaid =
                                cList.where((s) => s.status == 'paid').length;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceLight,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          first.contractTitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700),
                                        ),
                                        Text(
                                          '${CurrencyFormatter.format(first.amountDue)}/bln • Lunas $cPaid/${first.totalTenor}x',
                                          style: const TextStyle(
                                              color: AppColors.textSecondary,
                                              fontSize: 10),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: AppColors.danger,
                                        size: 18),
                                    onPressed: () => _confirmDeleteContract(
                                        first.contractId, first.contractTitle),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ],
                    ),
                  );
                })
              else if (_filter == 'upcoming')
                ...allMonthlyBatches.map((batch) {
                  final isOverdue = batch.dueDate
                      .isBefore(DateTime(now.year, now.month, now.day));

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isOverdue
                            ? AppColors.danger.withValues(alpha: 0.6)
                            : AppColors.border,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                batch.items.length > 1
                                    ? '${batch.providerName} (${batch.items.length} cicilan gabungan)'
                                    : '${batch.items.first.contractTitle} (${batch.items.first.installmentNo}/${batch.items.first.totalTenor})',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800, fontSize: 14),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Jatuh tempo: ${fmt.format(batch.dueDate)}',
                                style: TextStyle(
                                  color: isOverdue
                                      ? AppColors.danger
                                      : AppColors.textSecondary,
                                  fontSize: 11,
                                  fontWeight: isOverdue
                                      ? FontWeight.w700
                                      : FontWeight.normal,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                CurrencyFormatter.format(batch.totalAmount),
                                style: const TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.background,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () => _showPayBatchDialog(batch),
                          child: const Text('Bayar',
                              style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ],
                    ),
                  );
                })
              else
                ...paid.map((item) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${item.contractTitle} (${item.installmentNo}/${item.totalTenor})',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Jatuh tempo: ${fmt.format(item.dueDate)}',
                                  style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 11),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  CurrencyFormatter.format(item.amountDue),
                                  style: const TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text('LUNAS',
                                style: TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11)),
                          ),
                        ],
                      ),
                    )),
            ],
          );
        },
      ),
    );
  }

  Widget _tabBtn(String key, String label) {
    final active = _filter == key;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _filter = key),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active
                ? AppColors.primary.withValues(alpha: 0.2)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border:
                Border.all(color: active ? AppColors.primary : AppColors.border),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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