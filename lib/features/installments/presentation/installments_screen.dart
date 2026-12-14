import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/providers/user_prefs_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/cycle_date_helper.dart';
import '../../settings/providers/settings_provider.dart';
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
  String _filter = 'grouped';
  String _kindFilter = 'all';
  final Set<String> _expandedProviders = {};

  void _openAdd() {
    HapticFeedback.lightImpact();
    final pal = context.colors;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: pal.surface,
      constraints: const BoxConstraints(maxWidth: 430),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const AddInstallmentSheet(),
    );
  }

  Future<void> _confirmDeleteContract(String contractId, String title) async {
    final pal = context.colors;
    final tr = ref.read(appStringsProvider);
    bool deleting = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          backgroundColor: pal.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(title,
              style: TextStyle(
                  color: pal.textPrimary, fontWeight: FontWeight.w800)),
          content: Text(tr.emptyBills,
              style: TextStyle(color: pal.textSecondary, fontSize: 13)),
          actions: [
            TextButton(
              onPressed: deleting ? null : () => Navigator.pop(ctx),
              child: Text(tr.cancel),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: pal.danger),
              onPressed: deleting
                  ? null
                  : () async {
                      setDlgState(() => deleting = true);
                      await ref
                          .read(installmentsProvider.notifier)
                          .removeContract(contractId);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
              child: Text(deleting ? tr.savingText : tr.delete),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final asyncList = ref.watch(installmentsProvider);
    final settings = ref.watch(settingsProvider).valueOrNull;
    final prefs = ref.watch(userPrefsProvider);
    final fmt = DateFormat('dd MMM yyyy');
    final shortFmt = DateFormat('dd MMM');
    final now = DateTime.now();

    final payday = settings?.paydayDate ?? 28;
    final isFullOjol = prefs.effectiveFullTimeOjol;
    final cycle = CycleDateHelper.getCycle(
      payday: payday,
      isCalendarMonth: isFullOjol,
    );
    final ojolPct = (settings?.sideIncomeTargetPct ?? 30).clamp(0.0, 100.0);

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        title: Text(tr.billsTitle,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              style: TextButton.styleFrom(
                backgroundColor: pal.primary.withValues(alpha: 0.16),
                foregroundColor: pal.primary,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _openAdd,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(tr.addBtn.replaceAll('+ ', ''),
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 12)),
            ),
          ),
        ],
      ),
      body: asyncList.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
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

          // Hitung tagihan sesuai Siklus Gajian (misal 28 Nov – 27 Des) atau Kalender (Full Ojol)
          final dueThisCycle = unpaid
              .where((e) => CycleDateHelper.isInCycle(
                    e.dueDate,
                    payday: payday,
                    isCalendarMonth: isFullOjol,
                  ))
              .fold<int>(0, (sum, e) => sum + e.amountDue);

          final overdueBeforeCycle = unpaid.where((e) {
            final d = DateTime(e.dueDate.year, e.dueDate.month, e.dueDate.day);
            return d.isBefore(cycle.start);
          }).fold<int>(0, (sum, e) => sum + e.amountDue);

          final ojolSubsidyAmount = prefs.isOjolEnabled
              ? ((dueThisCycle * ojolPct) / 100).round()
              : 0;
          final salaryPortionAmount =
              (dueThisCycle - ojolSubsidyAmount).clamp(0, dueThisCycle);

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

          final cycleRangeLabel =
              '${shortFmt.format(cycle.start)} – ${shortFmt.format(cycle.displayEnd)}';
          final cycleBillTitle = isFullOjol
              ? (tr.isEn ? 'Due This Month' : 'Tagihan Bulan Ini')
              : (tr.isEn ? 'Due This Cycle' : 'Tagihan Siklus Ini');

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              Row(
                children: [
                  _kindPill('all', tr.kindAll),
                  const SizedBox(width: 8),
                  _kindPill('paylater', tr.kindPaylater),
                  const SizedBox(width: 8),
                  _kindPill('loan', tr.kindLoan),
                ],
              ),
              const SizedBox(height: 12),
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          tr.totalActiveDebt,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            cycleRangeLabel,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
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
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '$cycleBillTitle: ${CurrencyFormatter.format(dueThisCycle)}',
                            style: const TextStyle(
                              color: AppColors.warning,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          '${paid.length}/${items.length} ${tr.paidLabel}',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    if (overdueBeforeCycle > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        tr.isEn
                            ? 'Overdue from previous cycle: ${CurrencyFormatter.format(overdueBeforeCycle)}'
                            : 'Tunggakan siklus lalu: ${CurrencyFormatter.format(overdueBeforeCycle)}',
                        style: const TextStyle(
                          color: AppColors.danger,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    // Pecahan beban Porsi Gaji vs Target Subsidi Ojol
                    if (prefs.isOjolEnabled &&
                        dueThisCycle > 0 &&
                        ojolPct > 0) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.32),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Row(
                          children: [
                            if (!isFullOjol) ...[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tr.isEn
                                          ? 'Fixed Salary Portion'
                                          : 'Porsi Gaji Tetap',
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 10,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      CurrencyFormatter.format(
                                          salaryPortionAmount),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 24,
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                color: Colors.white.withValues(alpha: 0.12),
                              ),
                            ],
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tr.isEn
                                        ? 'Ojol Subsidy (${ojolPct.toStringAsFixed(0)}%)'
                                        : 'Target Ojol (${ojolPct.toStringAsFixed(0)}%)',
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 10,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    CurrencyFormatter.format(ojolSubsidyAmount),
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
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
                  _tabBtn(
                      'grouped', '${tr.tabByAccount} (${byProviderKey.length})'),
                  const SizedBox(width: 8),
                  _tabBtn('upcoming',
                      '${tr.tabBills} (${allMonthlyBatches.length})'),
                  const SizedBox(width: 8),
                  _tabBtn('paid', '${tr.tabPaid} (${paid.length})'),
                ],
              ),
              const SizedBox(height: 14),
              if (items.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: pal.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: pal.border),
                  ),
                  child: Text(
                    tr.emptyBills,
                    style: TextStyle(color: pal.textSecondary, fontSize: 13),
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
                      color: pal.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isOverdue
                            ? pal.danger.withValues(alpha: 0.6)
                            : pal.border,
                      ),
                      boxShadow: pal.cardShadow,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                batch.items.length > 1
                                    ? '${batch.providerName} (${batch.items.length}x)'
                                    : '${batch.items.first.contractTitle} (${batch.items.first.installmentNo}/${batch.items.first.totalTenor})',
                                style: TextStyle(
                                    color: pal.textPrimary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${tr.dueDateLabel}: ${fmt.format(batch.dueDate)}',
                                style: TextStyle(
                                  color: isOverdue
                                      ? pal.danger
                                      : pal.textSecondary,
                                  fontSize: 11,
                                  fontWeight: isOverdue
                                      ? FontWeight.w700
                                      : FontWeight.normal,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                CurrencyFormatter.format(batch.totalAmount),
                                style: TextStyle(
                                    color: pal.primary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: pal.primary,
                            foregroundColor: const Color(0xFF090D16),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () => showPayBatchDialog(
                            context: context,
                            ref: ref,
                            batch: batch,
                          ),
                          child: Text(tr.payBtn,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800)),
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
                        color: pal.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: pal.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${item.contractTitle} (${item.installmentNo}/${item.totalTenor})',
                                  style: TextStyle(
                                      color: pal.textPrimary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${tr.dueDateLabel}: ${fmt.format(item.dueDate)}',
                                  style: TextStyle(
                                      color: pal.textSecondary, fontSize: 11),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  CurrencyFormatter.format(item.amountDue),
                                  style: TextStyle(
                                      color: pal.primary,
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
                              color: pal.primary.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(tr.paidLabel.toUpperCase(),
                                style: TextStyle(
                                    color: pal.primary,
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
    final pal = context.colors;
    final active = _kindFilter == key;
    return Expanded(
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _kindFilter = key);
        },
        borderRadius: BorderRadius.circular(11),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          decoration: BoxDecoration(
            color:
                active ? pal.secondary.withValues(alpha: 0.18) : pal.surface,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: active ? pal.secondary : pal.border),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: active ? pal.secondary : pal.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _tabBtn(String key, String label) {
    final pal = context.colors;
    final active = _filter == key;
    return Expanded(
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _filter = key);
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? pal.primary.withValues(alpha: 0.18) : pal.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: active ? pal.primary : pal.border),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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