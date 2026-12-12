import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../models/installment_model.dart';
import '../providers/installment_provider.dart';
import 'add_installment_sheet.dart';
import 'widgets/pay_batch_dialog.dart';
import 'widgets/provider_bill_card.dart';

class InstallmentsScreen extends ConsumerStatefulWidget {
  const InstallmentsScreen({super.key});

  @override
  ConsumerState<InstallmentsScreen> createState() => _InstallmentsScreenState();
}

class _InstallmentsScreenState extends ConsumerState<InstallmentsScreen> {
  String _filter = 'grouped'; // grouped | upcoming | paid
  String _kindFilter = 'all'; // all | paylater | loan
  final Set<String> _expandedProviders = {};

  void _openAdd() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      constraints: const BoxConstraints(maxWidth: 430),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const AddInstallmentSheet(),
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
        data: (rawItems) {
          final items = rawItems.where((e) {
            if (_kindFilter == 'loan') return e.isLoan;
            if (_kindFilter == 'paylater') return !e.isLoan;
            return true;
          }).toList();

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

          final byProviderKey = ScheduleMap();
          final providerNames = <String, String>{};
          for (final item in items) {
            final pKey = item.providerName.toLowerCase();
            providerNames.putIfAbsent(pKey, () => item.providerName);
            byProviderKey.putIfAbsent(pKey, () => []).add(item);
          }

          final allMonthlyBatches = <MonthlyBillBatch>[];
          byProviderKey.forEach((pKey, schedules) {
            final pUnpaid = schedules.where((s) => s.status != 'paid').toList();
            allMonthlyBatches.addAll(
              MonthlyBillBatch.groupUnpaidByMonth(providerNames[pKey]!, pUnpaid),
            );
          });
          allMonthlyBatches.sort((a, b) => a.dueDate.compareTo(b.dueDate));

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [
              // Pemisah Kategori: Semua | PayLater | Pinjaman
              Row(
                children: [
                  _kindPill('all', 'Semua Jenis'),
                  const SizedBox(width: 8),
                  _kindPill('paylater', 'Cicilan / PayLater'),
                  const SizedBox(width: 8),
                  _kindPill('loan', 'Pinjaman'),
                ],
              ),
              const SizedBox(height: 12),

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
                    Text(
                      _kindFilter == 'loan'
                          ? 'SISA TANGGUNGAN PINJAMAN'
                          : (_kindFilter == 'paylater'
                              ? 'SISA TAGIHAN PAYLATER'
                              : 'TOTAL SISA TANGGUNGAN AKTIF'),
                      style: const TextStyle(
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
              const SizedBox(height: 14),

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
                    'Belum ada data pada kategori ini. Ketuk tombol + Tambah di kanan atas untuk membuat jadwal tagihan.',
                    style:
                        TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  ),
                )
              else if (_filter == 'grouped')
                ...byProviderKey.entries.map((entry) {
                  final pKey = entry.key;
                  return ProviderBillCard(
                    providerName: providerNames[pKey]!,
                    schedules: entry.value,
                    isExpanded: _expandedProviders.contains(pKey),
                    onToggleExpand: () => setState(() {
                      if (_expandedProviders.contains(pKey)) {
                        _expandedProviders.remove(pKey);
                      } else {
                        _expandedProviders.add(pKey);
                      }
                    }),
                    onPayBatch: (batch) => showPayBatchDialog(
                      context: context,
                      ref: ref,
                      batch: batch,
                    ),
                    onDeleteContract: _confirmDeleteContract,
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
                          onPressed: () => showPayBatchDialog(
                            context: context,
                            ref: ref,
                            batch: batch,
                          ),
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

  Widget _kindPill(String key, String label) {
    final active = _kindFilter == key;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _kindFilter = key),
        borderRadius: BorderRadius.circular(11),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          decoration: BoxDecoration(
            color: active
                ? AppColors.secondary.withValues(alpha: 0.2)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: active ? AppColors.secondary : AppColors.border,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: active ? AppColors.secondary : AppColors.textSecondary,
            ),
          ),
        ),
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