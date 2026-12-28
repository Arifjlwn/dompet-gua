import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/providers/user_prefs_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/cycle_date_helper.dart';
import '../../settings/providers/settings_provider.dart';
import '../../transactions/models/transaction_model.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../wallets/models/wallet_model.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../models/installment_model.dart';
import '../providers/installment_provider.dart';
import 'debt_payoff_planner_screen.dart';
import 'sheets/add_installment_sheet.dart';
import 'sheets/edit_installment_sheet.dart';
import 'sheets/pay_batch_dialog.dart';
import 'widgets/installments_hero_card.dart';
import 'widgets/provider_bill_card.dart';

class InstallmentsScreen extends ConsumerStatefulWidget {
  const InstallmentsScreen({super.key});

  @override
  ConsumerState<InstallmentsScreen> createState() => _InstallmentsScreenState();
}

class _InstallmentsScreenState extends ConsumerState<InstallmentsScreen> {
  String _filter = 'grouped';
  String _kindFilter = 'all';
  int _cycleOffset = 0;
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

  void _openEditContract(ScheduleList contractSchedules) {
    if (contractSchedules.isEmpty) return;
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
      builder: (_) =>
          EditInstallmentSheet(contractSchedules: contractSchedules),
    );
  }

  WalletModel? _matchCreditWallet(
    String providerName,
    List<WalletModel> creditWallets,
  ) {
    final providerLower = providerName.trim().toLowerCase();
    if (providerLower.isEmpty) return null;
    for (final c in creditWallets) {
      final cLower = c.name.trim().toLowerCase();
      if (cLower.isEmpty) continue;
      if (cLower == providerLower ||
          providerLower.contains(cLower) ||
          cLower.contains(providerLower)) {
        return c;
      }
    }
    return null;
  }

  bool _isSalaryIncome(TransactionModel tx) {
    if (tx.type != 'income') return false;
    final noteLower = tx.note.trim().toLowerCase();
    final catLower = tx.parsedCategory.trim().toLowerCase();

    const excludedPrefixes = ['terima <-', 'terima<-', 'transfer'];
    for (final prefix in excludedPrefixes) {
      if (noteLower.startsWith(prefix)) return false;
    }

    const excludedKeywords = [
      'pinjaman cair',
      'pinjaman',
      'loan',
      'pencairan',
      'refund',
      'pengembalian',
      'cashback',
      'reimburse',
      'hutang',
      'utang',
    ];
    for (final kw in excludedKeywords) {
      if (catLower.contains(kw) || noteLower.contains(kw)) return false;
    }
    return true;
  }

  int _sumCycleSalary({
    required List<TransactionModel> transactions,
    required ({DateTime start, DateTime displayEnd}) range,
    required int payday,
    required bool isFullOjol,
    required int offset,
  }) {
    int total = 0;
    for (final tx in transactions) {
      if (!_isSalaryIncome(tx)) continue;
      final local = tx.createdAt.toLocal();
      final d = DateTime(local.year, local.month, local.day);
      final inRange = offset == 0
          ? CycleDateHelper.isInCycle(
              d,
              payday: payday,
              isCalendarMonth: isFullOjol,
            )
          : (!d.isBefore(range.start) && !d.isAfter(range.displayEnd));
      if (inRange) total += tx.amount;
    }
    return total;
  }

  ({
    int salaryPortion,
    int ojolTarget,
    double effectiveOjolPct,
    bool isSalaryCapped,
  })
  _computeCycleSplit({
    required int totalCycleAmount,
    required bool isOjolEnabled,
    required bool isFullOjol,
    required double ojolPct,
    int? maxSalaryCap,
  }) {
    if (!isOjolEnabled || totalCycleAmount <= 0) {
      return (
        salaryPortion: totalCycleAmount,
        ojolTarget: 0,
        effectiveOjolPct: ojolPct,
        isSalaryCapped: false,
      );
    }

    final rawOjolTarget = ((totalCycleAmount * ojolPct) / 100).round();
    final rawSalaryPortion = (totalCycleAmount - rawOjolTarget).clamp(
      0,
      totalCycleAmount,
    );

    if (!isFullOjol &&
        maxSalaryCap != null &&
        maxSalaryCap > 0 &&
        rawSalaryPortion > maxSalaryCap) {
      final ojolTarget = (totalCycleAmount - maxSalaryCap).clamp(
        0,
        totalCycleAmount,
      );
      return (
        salaryPortion: maxSalaryCap,
        ojolTarget: ojolTarget,
        effectiveOjolPct: (ojolTarget / totalCycleAmount) * 100,
        isSalaryCapped: true,
      );
    }

    return (
      salaryPortion: rawSalaryPortion,
      ojolTarget: rawOjolTarget,
      effectiveOjolPct: ojolPct,
      isSalaryCapped: false,
    );
  }

  DateTime _clampMonthDay(int year, int month, int day) {
    final first = DateTime(year, month, 1);
    final maxDay = DateTime(first.year, first.month + 1, 0).day;
    return DateTime(first.year, first.month, day.clamp(1, maxDay));
  }

  ({DateTime start, DateTime displayEnd}) _getCycleRange({
    required DateTime baseStart,
    required DateTime baseDisplayEnd,
    required int payday,
    required bool isFullOjol,
    required int offset,
  }) {
    if (offset == 0) {
      return (
        start: DateTime(baseStart.year, baseStart.month, baseStart.day),
        displayEnd: DateTime(
          baseDisplayEnd.year,
          baseDisplayEnd.month,
          baseDisplayEnd.day,
        ),
      );
    }

    final start = isFullOjol
        ? DateTime(baseStart.year, baseStart.month + offset, 1)
        : _clampMonthDay(baseStart.year, baseStart.month + offset, payday);
    final nextStart = isFullOjol
        ? DateTime(baseStart.year, baseStart.month + offset + 1, 1)
        : _clampMonthDay(baseStart.year, baseStart.month + offset + 1, payday);
    final displayEnd = DateTime(
      nextStart.year,
      nextStart.month,
      nextStart.day - 1,
    );
    return (start: start, displayEnd: displayEnd);
  }

  ScheduleList _itemsInCycle({
    required ScheduleList allItems,
    required ({DateTime start, DateTime displayEnd}) range,
    required int payday,
    required bool isFullOjol,
    required int offset,
  }) {
    final list = allItems.where((e) {
      if (offset == 0) {
        return CycleDateHelper.isInCycle(
          e.dueDate,
          payday: payday,
          isCalendarMonth: isFullOjol,
        );
      }
      final d = DateTime(e.dueDate.year, e.dueDate.month, e.dueDate.day);
      return !d.isBefore(range.start) && !d.isAfter(range.displayEnd);
    }).toList();
    list.sort((a, b) {
      final cmp = a.dueDate.compareTo(b.dueDate);
      if (cmp != 0) return cmp;
      final tCmp = a.contractTitle.compareTo(b.contractTitle);
      if (tCmp != 0) return tCmp;
      return a.installmentNo.compareTo(b.installmentNo);
    });
    return list;
  }

  String _formatCycleRange(DateTime start, DateTime end, int currentYear) {
    final shortFmt = DateFormat('dd MMM');
    final shortYearFmt = DateFormat('dd MMM yy');
    final showYear = start.year != currentYear || end.year != currentYear;
    if (!showYear) {
      return '${shortFmt.format(start)} – ${shortFmt.format(end)}';
    }
    final startStr = start.year == end.year
        ? shortFmt.format(start)
        : shortYearFmt.format(start);
    return '$startStr – ${shortYearFmt.format(end)}';
  }

  String _cycleTitle({
    required AppStrings tr,
    required bool isFullOjol,
    required int offset,
  }) {
    if (offset == 0) {
      return isFullOjol
          ? (tr.isEn ? 'DUE THIS MONTH' : 'TAGIHAN BULAN INI')
          : (tr.isEn ? 'DUE THIS CYCLE' : 'TAGIHAN SIKLUS INI');
    }
    if (offset == 1) {
      return isFullOjol
          ? (tr.isEn ? 'NEXT MONTH' : 'BULAN BERIKUTNYA')
          : (tr.isEn ? 'NEXT CYCLE' : 'SIKLUS BERIKUTNYA');
    }
    if (offset > 1) {
      return isFullOjol
          ? (tr.isEn ? 'MONTH +$offset' : 'BULAN +$offset')
          : (tr.isEn ? 'CYCLE +$offset' : 'SIKLUS +$offset');
    }
    if (offset == -1) {
      return isFullOjol
          ? (tr.isEn ? 'LAST MONTH' : 'BULAN LALU')
          : (tr.isEn ? 'LAST CYCLE' : 'SIKLUS LALU');
    }
    return isFullOjol
        ? (tr.isEn ? 'MONTH $offset' : 'BULAN $offset')
        : (tr.isEn ? 'CYCLE $offset' : 'SIKLUS $offset');
  }

  void _openCycleBillsSheet({
    required String title,
    required String rangeLabel,
    required ScheduleList unpaidItems,
    required ScheduleList paidItems,
    required int totalAmount,
  }) {
    if (unpaidItems.isEmpty && paidItems.isEmpty) return;
    HapticFeedback.lightImpact();
    final pal = context.colors;
    final tr = ref.read(appStringsProvider);
    final fmt = DateFormat('dd MMM yyyy');
    final subLabel = paidItems.isNotEmpty
        ? '$rangeLabel • ${unpaidItems.length} ${tr.isEn ? 'left' : 'sisa'} • ${paidItems.length} ${tr.isEn ? 'paid' : 'lunas'}'
        : '$rangeLabel • ${unpaidItems.length} ${tr.isEn ? 'bill(s)' : 'tagihan'}';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: pal.surface,
      constraints: const BoxConstraints(maxWidth: 430, maxHeight: 580),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: pal.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: pal.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subLabel,
                          style: TextStyle(
                            color: pal.textSecondary,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        tr.isEn ? 'Cycle Total' : 'Total Siklus',
                        style: TextStyle(
                          color: pal.textSecondary,
                          fontSize: 10,
                        ),
                      ),
                      Text(
                        CurrencyFormatter.format(totalAmount),
                        style: TextStyle(
                          color: pal.primary,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Divider(color: pal.border, height: 20),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (unpaidItems.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            tr.isEn
                                ? 'UNPAID (${unpaidItems.length})'
                                : 'BELUM DIBAYAR (${unpaidItems.length})',
                            style: TextStyle(
                              color: pal.warning,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        ...unpaidItems.map(
                          (item) => Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: pal.surfaceLight,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: pal.border),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${item.contractTitle} (${item.installmentNo}/${item.totalTenor})',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: pal.textPrimary,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${tr.dueDateLabel}: ${fmt.format(item.dueDate)}',
                                        style: TextStyle(
                                          color: pal.textSecondary,
                                          fontSize: 10.5,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        CurrencyFormatter.format(
                                          item.amountDue,
                                        ),
                                        style: TextStyle(
                                          color: pal.primary,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: pal.primary,
                                    foregroundColor: const Color(0xFF090D16),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  onPressed: () {
                                    Navigator.pop(sheetCtx);
                                    if (!mounted) return;
                                    final monthKey =
                                        '${item.dueDate.year}-${item.dueDate.month.toString().padLeft(2, '0')}';
                                    showPayBatchDialog(
                                      context: context,
                                      ref: ref,
                                      batch: MonthlyBillBatch(
                                        providerName: item.providerName,
                                        monthKey: monthKey,
                                        dueDate: item.dueDate,
                                        items: [item],
                                      ),
                                    );
                                  },
                                  child: Text(
                                    tr.payBtn,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      if (paidItems.isNotEmpty) ...[
                        Padding(
                          padding: EdgeInsets.only(
                            top: unpaidItems.isNotEmpty ? 8 : 0,
                            bottom: 8,
                          ),
                          child: Text(
                            tr.isEn
                                ? 'PAID (${paidItems.length})'
                                : 'SUDAH LUNAS (${paidItems.length})',
                            style: TextStyle(
                              color: pal.primary,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        ...paidItems.map(
                          (item) => Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: pal.surfaceLight.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: pal.primary.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${item.contractTitle} (${item.installmentNo}/${item.totalTenor})',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: pal.textSecondary,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${tr.dueDateLabel}: ${fmt.format(item.dueDate)}',
                                        style: TextStyle(
                                          color: pal.textSecondary.withValues(
                                            alpha: 0.8,
                                          ),
                                          fontSize: 10.5,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        CurrencyFormatter.format(
                                          item.amountDue,
                                        ),
                                        style: TextStyle(
                                          color: pal.primary.withValues(
                                            alpha: 0.85,
                                          ),
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: pal.primary.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Iconsax.tick_circle,
                                        size: 12,
                                        color: pal.primary,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        tr.paidLabel.toUpperCase(),
                                        style: TextStyle(
                                          color: pal.primary,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            title,
            style: TextStyle(
              color: pal.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            tr.isEn
                ? 'Delete this installment contract and all its schedules?'
                : 'Hapus kontrak cicilan ini beserta seluruh jadwalnya?',
            style: TextStyle(color: pal.textSecondary, fontSize: 13),
          ),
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
    final allWallets = ref.watch(walletsProvider).valueOrNull ?? [];
    final allTransactions = ref.watch(transactionsProvider).valueOrNull ?? [];
    final creditWallets = allWallets.where((w) => w.isCredit).toList();
    final settings = ref.watch(settingsProvider).valueOrNull;
    final prefs = ref.watch(userPrefsProvider);
    final fmt = DateFormat('dd MMM yyyy');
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
        title: Text(
          tr.billsTitle,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              style: TextButton.styleFrom(
                backgroundColor: pal.primary.withValues(alpha: 0.16),
                foregroundColor: pal.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _openAdd,
              icon: const Icon(Iconsax.add, size: 18),
              label: Text(
                tr.addBtn.replaceAll('+ ', ''),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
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

          final totalRemainingDebt = unpaid.fold<int>(
            0,
            (sum, e) => sum + e.amountDue,
          );

          int minOffset = 0;
          int maxOffset = 0;
          if (items.isNotEmpty) {
            DateTime earliestDue = items.first.dueDate;
            DateTime latestDue = items.first.dueDate;
            for (final e in items) {
              if (e.dueDate.isBefore(earliestDue)) earliestDue = e.dueDate;
              if (e.dueDate.isAfter(latestDue)) latestDue = e.dueDate;
            }
            final earliestDateOnly = DateTime(
              earliestDue.year,
              earliestDue.month,
              earliestDue.day,
            );
            final latestDateOnly = DateTime(
              latestDue.year,
              latestDue.month,
              latestDue.day,
            );
            for (int i = -1; i >= -120; i--) {
              final r = _getCycleRange(
                baseStart: cycle.start,
                baseDisplayEnd: cycle.displayEnd,
                payday: payday,
                isFullOjol: isFullOjol,
                offset: i,
              );
              if (!earliestDateOnly.isAfter(r.displayEnd)) {
                minOffset = i;
              } else {
                break;
              }
            }
            for (int i = 1; i <= 120; i++) {
              final r = _getCycleRange(
                baseStart: cycle.start,
                baseDisplayEnd: cycle.displayEnd,
                payday: payday,
                isFullOjol: isFullOjol,
                offset: i,
              );
              if (!latestDateOnly.isBefore(r.start)) {
                maxOffset = i;
              } else {
                break;
              }
            }
          }

          final safeOffset = _cycleOffset.clamp(minOffset, maxOffset);
          final selectedRange = _getCycleRange(
            baseStart: cycle.start,
            baseDisplayEnd: cycle.displayEnd,
            payday: payday,
            isFullOjol: isFullOjol,
            offset: safeOffset,
          );
          final currentRange = _getCycleRange(
            baseStart: cycle.start,
            baseDisplayEnd: cycle.displayEnd,
            payday: payday,
            isFullOjol: isFullOjol,
            offset: 0,
          );
          final selectedCycleItems = _itemsInCycle(
            allItems: items,
            range: selectedRange,
            payday: payday,
            isFullOjol: isFullOjol,
            offset: safeOffset,
          );
          final selectedUnpaidItems = selectedCycleItems
              .where((e) => e.status != 'paid')
              .toList();
          final selectedPaidItems = selectedCycleItems
              .where((e) => e.status == 'paid')
              .toList();

          final dueSelectedCycle = selectedUnpaidItems.fold<int>(
            0,
            (sum, e) => sum + e.amountDue,
          );
          final paidSelectedCycle = selectedPaidItems.fold<int>(
            0,
            (sum, e) => sum + e.amountDue,
          );
          final totalSelectedCycle = dueSelectedCycle + paidSelectedCycle;

          final overdueBeforeCycle = unpaid
              .where((e) {
                final d = DateTime(
                  e.dueDate.year,
                  e.dueDate.month,
                  e.dueDate.day,
                );
                return d.isBefore(cycle.start);
              })
              .fold<int>(0, (sum, e) => sum + e.amountDue);

          int? upcomingOffset;
          String? upcomingCycleTitle;
          String? upcomingCycleRange;
          int upcomingCycleAmount = 0;
          int upcomingCycleBillCount = 0;
          if (safeOffset == 0 && maxOffset >= 1) {
            for (int i = 1; i <= maxOffset; i++) {
              final r = _getCycleRange(
                baseStart: cycle.start,
                baseDisplayEnd: cycle.displayEnd,
                payday: payday,
                isFullOjol: isFullOjol,
                offset: i,
              );
              final futureItems = _itemsInCycle(
                allItems: unpaid,
                range: r,
                payday: payday,
                isFullOjol: isFullOjol,
                offset: i,
              );
              final futureSum = futureItems.fold<int>(
                0,
                (sum, e) => sum + e.amountDue,
              );
              if (futureSum > 0) {
                upcomingOffset = i;
                upcomingCycleTitle = i == 1
                    ? (isFullOjol
                          ? (tr.isEn ? 'Next Month' : 'Bulan berikutnya')
                          : (tr.isEn ? 'Next Cycle' : 'Berikutnya'))
                    : (isFullOjol
                          ? (tr.isEn ? 'Month +$i' : 'Bulan +$i')
                          : (tr.isEn ? 'Cycle +$i' : 'Siklus +$i'));
                upcomingCycleRange = _formatCycleRange(
                  r.start,
                  r.displayEnd,
                  now.year,
                );
                upcomingCycleAmount = futureSum;
                upcomingCycleBillCount = futureItems.length;
                break;
              }
            }
          }

          // Batas porsi gaji dari pemasukan `income` (non-transfer/pinjaman/refund).
          // Untuk siklus depan yang belum ada gaji tercatat, estimasi pakai gaji siklus ini.
          final selectedCycleSalary = _sumCycleSalary(
            transactions: allTransactions,
            range: selectedRange,
            payday: payday,
            isFullOjol: isFullOjol,
            offset: safeOffset,
          );
          final currentCycleSalary = safeOffset == 0
              ? selectedCycleSalary
              : _sumCycleSalary(
                  transactions: allTransactions,
                  range: currentRange,
                  payday: payday,
                  isFullOjol: isFullOjol,
                  offset: 0,
                );

          final int? salaryCapAmount;
          final bool isSalaryCapEstimated;
          if (selectedCycleSalary > 0) {
            salaryCapAmount = selectedCycleSalary;
            isSalaryCapEstimated = false;
          } else if (safeOffset > 0 && currentCycleSalary > 0) {
            salaryCapAmount = currentCycleSalary;
            isSalaryCapEstimated = true;
          } else {
            salaryCapAmount = null;
            isSalaryCapEstimated = false;
          }

          final split = _computeCycleSplit(
            totalCycleAmount: totalSelectedCycle,
            isOjolEnabled: prefs.isOjolEnabled,
            isFullOjol: isFullOjol,
            ojolPct: ojolPct,
            maxSalaryCap: salaryCapAmount,
          );

          final progress = items.isEmpty
              ? 0.0
              : (paid.length / items.length).clamp(0.0, 1.0);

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
              MonthlyBillBatch.groupUnpaidByMonth(
                providerNames[pKey]!,
                pUnpaid,
              ),
            );
          });
          allMonthlyBatches.sort((a, b) => a.dueDate.compareTo(b.dueDate));

          final cycleRangeLabel = _formatCycleRange(
            selectedRange.start,
            selectedRange.displayEnd,
            now.year,
          );
          final cycleBillTitle = _cycleTitle(
            tr: tr,
            isFullOjol: isFullOjol,
            offset: safeOffset,
          );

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
              InstallmentsHeroCard(
                totalRemainingDebt: totalRemainingDebt,
                paidCount: paid.length,
                totalCount: items.length,
                progress: progress,
                cycleBillTitle: cycleBillTitle,
                cycleRangeLabel: cycleRangeLabel,
                dueThisCycle: dueSelectedCycle,
                paidThisCycle: paidSelectedCycle,
                totalCycleAmount: totalSelectedCycle,
                overdueBeforeCycle: overdueBeforeCycle,
                isOjolEnabled: prefs.isOjolEnabled,
                isFullOjol: isFullOjol,
                ojolPct: ojolPct,
                effectiveOjolPct: split.effectiveOjolPct,
                salaryPortionAmount: split.salaryPortion,
                ojolSubsidyAmount: split.ojolTarget,
                isSalaryCapped: split.isSalaryCapped,
                salaryCapAmount: salaryCapAmount,
                isSalaryCapEstimated: isSalaryCapEstimated,
                cycleOffset: safeOffset,
                canGoPrev: safeOffset > minOffset,
                canGoNext: safeOffset < maxOffset,
                unpaidCycleBillCount: selectedUnpaidItems.length,
                paidCycleBillCount: selectedPaidItems.length,
                upcomingCycleTitle: upcomingCycleTitle,
                upcomingCycleRange: upcomingCycleRange,
                upcomingCycleAmount: upcomingCycleAmount,
                upcomingCycleBillCount: upcomingCycleBillCount,
                onPrevCycle: safeOffset > minOffset
                    ? () {
                        HapticFeedback.selectionClick();
                        setState(() => _cycleOffset = safeOffset - 1);
                      }
                    : null,
                onNextCycle: safeOffset < maxOffset
                    ? () {
                        HapticFeedback.selectionClick();
                        setState(() => _cycleOffset = safeOffset + 1);
                      }
                    : null,
                onResetCycle: safeOffset != 0
                    ? () {
                        HapticFeedback.selectionClick();
                        setState(() => _cycleOffset = 0);
                      }
                    : null,
                onTapUpcoming: upcomingOffset != null
                    ? () {
                        HapticFeedback.selectionClick();
                        setState(() => _cycleOffset = upcomingOffset!);
                      }
                    : null,
                onViewCycleBills: selectedCycleItems.isNotEmpty
                    ? () => _openCycleBillsSheet(
                        title: cycleBillTitle,
                        rangeLabel: cycleRangeLabel,
                        unpaidItems: selectedUnpaidItems,
                        paidItems: selectedPaidItems,
                        totalAmount: totalSelectedCycle,
                      )
                    : null,
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: () {
                  HapticFeedback.lightImpact();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DebtPayoffPlannerScreen(),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        pal.primary.withValues(alpha: 0.16),
                        pal.warning.withValues(alpha: 0.12),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: pal.primary.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Iconsax.chart_21, size: 20, color: pal.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Simulator Bebas Utang & Rasio DTI',
                              style: TextStyle(
                                color: pal.textPrimary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Cek kesehatan rasio cicilan vs gaji & proyeksi lunas lebih cepat',
                              style: TextStyle(
                                color: pal.textSecondary,
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Iconsax.arrow_right_3_copy,
                        size: 16,
                        color: pal.primary,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _tabBtn(
                    'grouped',
                    '${tr.tabByAccount} (${byProviderKey.length})',
                  ),
                  const SizedBox(width: 8),
                  _tabBtn(
                    'upcoming',
                    '${tr.tabBills} (${allMonthlyBatches.length})',
                  ),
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
                  child: Column(
                    children: [
                      Icon(
                        Iconsax.receipt_item_copy,
                        size: 30,
                        color: pal.textSecondary,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        tr.emptyBills,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: pal.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                )
              else if (_filter == 'grouped')
                ...byProviderKey.entries.map((entry) {
                  final pKey = entry.key;
                  final pName = providerNames[pKey]!;
                  return ProviderBillCard(
                    providerName: pName,
                    schedules: entry.value,
                    linkedCreditWallet: _matchCreditWallet(
                      pName,
                      creditWallets,
                    ),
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
                    onEditContract: _openEditContract,
                    onDeleteContract: _confirmDeleteContract,
                  );
                })
              else if (_filter == 'upcoming')
                ...allMonthlyBatches.map((batch) {
                  final isOverdue = batch.dueDate.isBefore(
                    DateTime(now.year, now.month, now.day),
                  );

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
                                  fontSize: 14,
                                ),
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
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: pal.primary,
                            foregroundColor: const Color(0xFF090D16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () => showPayBatchDialog(
                            context: context,
                            ref: ref,
                            batch: batch,
                          ),
                          child: Text(
                            tr.payBtn,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  );
                })
              else
                ...paid.map(
                  (item) => Container(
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
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${tr.dueDateLabel}: ${fmt.format(item.dueDate)}',
                                style: TextStyle(
                                  color: pal.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                CurrencyFormatter.format(item.amountDue),
                                style: TextStyle(
                                  color: pal.primary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: pal.primary.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Iconsax.tick_circle,
                                size: 13,
                                color: pal.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                tr.paidLabel.toUpperCase(),
                                style: TextStyle(
                                  color: pal.primary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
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
            color: active ? pal.secondary.withValues(alpha: 0.18) : pal.surface,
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
