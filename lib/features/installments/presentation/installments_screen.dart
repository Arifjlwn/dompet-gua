import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../wallets/models/wallet_model.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../models/installment_model.dart';
import '../providers/installment_provider.dart';
import 'add_installment_sheet.dart';

class InstallmentsScreen extends ConsumerStatefulWidget {
  const InstallmentsScreen({super.key});

  @override
  ConsumerState<InstallmentsScreen> createState() => _InstallmentsScreenState();
}

class _InstallmentsScreenState extends ConsumerState<InstallmentsScreen> {
  String _filter = 'grouped'; // grouped | upcoming | paid
  String? _errorLog;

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

  Future<void> _showPayDialog(InstallmentScheduleModel item) async {
    final wallets = ref.read(walletsProvider).valueOrNull ?? [];
    String? selectedWalletId = wallets.isNotEmpty ? wallets.first.id : null;
    bool deductWallet = wallets.isNotEmpty;
    bool processing = false;
    String? dialogError;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Bayar ${item.contractTitle} (${item.installmentNo}/${item.totalTenor})',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Nominal Tagihan',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                    const SizedBox(height: 2),
                    Text(
                      CurrencyFormatter.format(item.amountDue),
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (wallets.isNotEmpty) ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Potong Saldo Dompet Otomatis',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  activeThumbColor: AppColors.primary,
                  value: deductWallet,
                  onChanged: (v) => setDlgState(() => deductWallet = v),
                ),
                if (deductWallet)
                  DropdownButtonFormField<String>(
                    initialValue: selectedWalletId,
                    isExpanded: true,
                    dropdownColor: AppColors.surfaceLight,
                    decoration: InputDecoration(
                      labelText: 'Sumber Dana Dompet',
                      filled: true,
                      fillColor: AppColors.surfaceLight,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                    items: wallets
                        .map((w) => DropdownMenuItem(
                              value: w.id,
                              child: Text(
                                '${w.name} (${CurrencyFormatter.format(w.balance)})',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ))
                        .toList(),
                    onChanged: (v) => setDlgState(() => selectedWalletId = v),
                  ),
              ] else
                const Text(
                  'Belum ada dompet. Tagihan hanya akan ditandai Lunas tanpa memotong saldo.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                ),
              if (dialogError != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.danger),
                  ),
                  child: Text(
                    dialogError!,
                    style: const TextStyle(color: AppColors.danger, fontSize: 11),
                  ),
                ),
              ],
            ],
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
              ),
              onPressed: processing
                  ? null
                  : () async {
                      setDlgState(() {
                        processing = true;
                        dialogError = null;
                      });
                      try {
                        if (deductWallet && selectedWalletId != null) {
                          final WalletModel wallet = wallets
                              .firstWhere((w) => w.id == selectedWalletId);
                          await ref
                              .read(installmentsProvider.notifier)
                              .payWithWallet(schedule: item, wallet: wallet);
                        } else {
                          await ref
                              .read(installmentsProvider.notifier)
                              .markPaid(item.id);
                        }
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
        ),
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Hapus Kontrak Cicilan?',
              style: TextStyle(fontWeight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Seluruh jadwal cicilan "$title" (baik yang belum lunas maupun riwayat lunas) akan dihapus permanen.',
                style: const TextStyle(fontSize: 13),
              ),
              if (dialogError != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.danger),
                  ),
                  child: Text(
                    dialogError!,
                    style: const TextStyle(color: AppColors.danger, fontSize: 11),
                  ),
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
                            .read(installmentsProvider.notifier)
                            .removeContract(contractId);
                        if (ctx.mounted) Navigator.pop(ctx);
                      } catch (e) {
                        setDlgState(() {
                          deleting = false;
                          dialogError = 'Gagal menghapus kontrak: $e';
                        });
                      }
                    },
              child: Text(deleting ? 'Menghapus...' : 'Hapus Permanen'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final asyncData = ref.watch(installmentsProvider);
    final fmt = DateFormat('dd MMM yyyy');

    return asyncData.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.danger.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.danger),
          ),
          child: Text('Error memuat cicilan: $e',
              style: const TextStyle(color: AppColors.danger, fontSize: 12)),
        ),
      ),
      data: (list) {
        final unpaidAll = list.where((e) => e.status == 'unpaid').toList();
        final paidAll = list.where((e) => e.status == 'paid').toList();
        final limit30Days = DateTime.now().add(const Duration(days: 30));
        final dueSoonList = unpaidAll
            .where((e) => e.dueDate.isBefore(limit30Days))
            .toList();

        final totalRemainingDebt =
            unpaidAll.fold<int>(0, (sum, e) => sum + e.amountDue);
        final totalPaidDebt =
            paidAll.fold<int>(0, (sum, e) => sum + e.amountDue);
        final totalAllDebt = totalRemainingDebt + totalPaidDebt;
        final overallProgress =
            totalAllDebt > 0 ? (totalPaidDebt / totalAllDebt).clamp(0.0, 1.0) : 0.0;

        final Map<String, List<InstallmentScheduleModel>> grouped = {};
        for (final item in list) {
          grouped.putIfAbsent(item.contractId, () => []).add(item);
        }

        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(installmentsProvider),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              // Kartu Ringkasan Total Kewajiban Cicilan
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1E1B4B), Color(0xFF0F172A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                      color: const Color(0xFF818CF8).withValues(alpha: 0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'TOTAL SISA POKOK CICILAN',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                          ),
                        ),
                        InkWell(
                          onTap: _openAdd,
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              '+ Kontrak',
                              style: TextStyle(
                                color: AppColors.background,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        CurrencyFormatter.format(totalRemainingDebt),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: overallProgress,
                        minHeight: 8,
                        backgroundColor: Colors.black.withValues(alpha: 0.4),
                        valueColor:
                            const AlwaysStoppedAnimation(AppColors.primary),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Terbayar: ${CurrencyFormatter.format(totalPaidDebt)} (${(overallProgress * 100).toStringAsFixed(0)}%)',
                          style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '${grouped.length} Kontrak Aktif',
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 11),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Filter Segmented Chips
              Row(
                children: [
                  _filterChip('grouped', 'Per Kontrak (${grouped.length})'),
                  const SizedBox(width: 8),
                  _filterChip('upcoming', 'Bulan Ini (${dueSoonList.length})'),
                  const SizedBox(width: 8),
                  _filterChip('paid', 'Lunas (${paidAll.length})'),
                ],
              ),
              const SizedBox(height: 14),

              if (_errorLog != null) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.danger),
                  ),
                  child: Text(_errorLog!,
                      style: const TextStyle(
                          color: AppColors.danger, fontSize: 12)),
                ),
              ],

              if (list.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Text(
                    'Belum ada cicilan tercatat. Ketuk + Kontrak di atas untuk menambahkan jadwal cicilan.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              else if (_filter == 'grouped')
                ...grouped.entries.map((entry) {
                  final contractId = entry.key;
                  final schedules = entry.value;
                  final first = schedules.first;
                  final paidCount =
                      schedules.where((s) => s.status == 'paid').length;
                  final unpaidSchedules =
                      schedules.where((s) => s.status == 'unpaid').toList();
                  final remAmount = unpaidSchedules.fold<int>(
                      0, (sum, s) => sum + s.amountDue);
                  final progress = schedules.isNotEmpty
                      ? (paidCount / schedules.length).clamp(0.0, 1.0)
                      : 0.0;
                  final nextDue = unpaidSchedules.isNotEmpty
                      ? unpaidSchedules.first
                      : null;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Theme(
                      data: Theme.of(context)
                          .copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        tilePadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 6),
                        childrenPadding:
                            const EdgeInsets.fromLTRB(16, 0, 16, 14),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                first.contractTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800, fontSize: 16),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Hapus Kontrak',
                              onPressed: () => _confirmDeleteContract(
                                  contractId, first.contractTitle),
                              icon: const Icon(Icons.delete_outline_rounded,
                                  color: AppColors.danger, size: 20),
                            ),
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Sisa: ${CurrencyFormatter.format(remAmount)}',
                                  style: const TextStyle(
                                      color: AppColors.warning,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13),
                                ),
                                Text(
                                  '$paidCount / ${schedules.length} bln lunas',
                                  style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 6,
                                backgroundColor: AppColors.surfaceLight,
                                valueColor: const AlwaysStoppedAnimation(
                                    AppColors.primary),
                              ),
                            ),
                            if (nextDue != null) ...[
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Berikutnya: ke-${nextDue.installmentNo} (${fmt.format(nextDue.dueDate)})',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 11),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  SizedBox(
                                    height: 32,
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.primary,
                                        foregroundColor: AppColors.background,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10)),
                                      ),
                                      onPressed: () => _showPayDialog(nextDue),
                                      child: const Text('Bayar Bulan Ini',
                                          style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800)),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                        children: schedules.map((s) {
                          final isPaid = s.status == 'paid';
                          return Container(
                            margin: const EdgeInsets.only(top: 8),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  isPaid
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  size: 18,
                                  color: isPaid
                                      ? AppColors.primary
                                      : AppColors.textSecondary,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Angsuran ke-${s.installmentNo} • ${CurrencyFormatter.format(s.amountDue)}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: isPaid
                                              ? AppColors.textSecondary
                                              : Colors.white,
                                        ),
                                      ),
                                      Text(
                                        'Jatuh tempo: ${fmt.format(s.dueDate)}',
                                        style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                                if (!isPaid)
                                  TextButton(
                                    onPressed: () => _showPayDialog(s),
                                    child: const Text('Bayar',
                                        style: TextStyle(
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 12)),
                                  )
                                else
                                  const Text('Lunas',
                                      style: TextStyle(
                                          color: AppColors.primary,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700)),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  );
                })
              else
                ...(_filter == 'upcoming' ? dueSoonList : paidAll).map((item) {
                  final isPaid = item.status == 'paid';
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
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
                                    fontWeight: FontWeight.w700, fontSize: 14),
                              ),
                              const SizedBox(height: 4),
                              Text('Jatuh tempo: ${fmt.format(item.dueDate)}',
                                  style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12)),
                              const SizedBox(height: 4),
                              Text(CurrencyFormatter.format(item.amountDue),
                                  style: TextStyle(
                                      color: isPaid
                                          ? AppColors.primary
                                          : AppColors.warning,
                                      fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ),
                        if (!isPaid)
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.background,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () => _showPayDialog(item),
                            child: const Text('Bayar',
                                style: TextStyle(fontWeight: FontWeight.w800)),
                          )
                        else
                          const Chip(
                            label: Text('Lunas',
                                style: TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11)),
                            backgroundColor: AppColors.surfaceLight,
                          ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  Widget _filterChip(String key, String label) {
    final active = _filter == key;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _filter = key),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          decoration: BoxDecoration(
            color: active
                ? AppColors.primary.withValues(alpha: 0.2)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: active ? AppColors.primary : AppColors.border),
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