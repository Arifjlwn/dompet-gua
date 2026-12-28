import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/card_brand_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../wallets/models/wallet_model.dart';
import '../../models/installment_model.dart';

class ProviderBillCard extends ConsumerStatefulWidget {
  final String providerName;
  final ScheduleList schedules;
  final WalletModel? linkedCreditWallet;
  final bool isExpanded;
  final VoidCallback onToggleExpand;
  final ValueChanged<MonthlyBillBatch> onPayBatch;
  final ValueChanged<ScheduleList>? onEditContract;
  final void Function(String contractId, String title) onDeleteContract;

  const ProviderBillCard({
    super.key,
    required this.providerName,
    required this.schedules,
    this.linkedCreditWallet,
    required this.isExpanded,
    required this.onToggleExpand,
    required this.onPayBatch,
    this.onEditContract,
    required this.onDeleteContract,
  });

  @override
  ConsumerState<ProviderBillCard> createState() => _ProviderBillCardState();
}

class _ProviderBillCardState extends ConsumerState<ProviderBillCard> {
  bool _showPaidHistory = false;

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final fmt = DateFormat('dd MMM yyyy');
    final shortFmt = DateFormat('dd MMM');

    final schedules = widget.schedules;
    final providerName = widget.providerName;
    final unpaidList = schedules.where((s) => s.status != 'paid').toList();
    final paidCount = schedules.length - unpaidList.length;
    final providerRemaining = unpaidList.fold<int>(
      0,
      (s, e) => s + e.amountDue,
    );
    final isLoan = schedules.any((s) => s.isLoan);

    // Hanya tampilkan rincian pokok vs bunga jika terhubung dompet kredit
    // dan ada minimal satu termin unpaid yang menyimpan principal_amount.
    final knownPrincipalCount = unpaidList
        .where((s) => s.principalAmount != null)
        .length;
    final hasPrincipalTracking =
        widget.linkedCreditWallet != null &&
        unpaidList.isNotEmpty &&
        knownPrincipalCount > 0;
    final isPartialPrincipal =
        hasPrincipalTracking && knownPrincipalCount < unpaidList.length;
    final totalPrincipalToRestore = hasPrincipalTracking
        ? unpaidList.fold<int>(0, (s, e) => s + e.effectivePrincipal)
        : 0;
    final totalInterestDiff = hasPrincipalTracking
        ? (providerRemaining - totalPrincipalToRestore)
        : 0;

    final batches = MonthlyBillBatch.groupUnpaidByMonth(
      providerName,
      unpaidList,
    );
    final nextBatch = batches.isNotEmpty ? batches.first : null;

    final contractsMap = ScheduleMap();
    for (final s in schedules) {
      contractsMap.putIfAbsent(s.contractId, () => []).add(s);
    }

    final activeEntries = <MapEntry<String, ScheduleList>>[];
    final paidEntries = <MapEntry<String, ScheduleList>>[];
    for (final entry in contractsMap.entries) {
      if (entry.value.any((s) => s.status != 'paid')) {
        activeEntries.add(entry);
      } else {
        paidEntries.add(entry);
      }
    }

    activeEntries.sort((a, b) {
      final aDue = a.value
          .where((s) => s.status != 'paid')
          .map((s) => s.dueDate)
          .reduce((x, y) => x.isBefore(y) ? x : y);
      final bDue = b.value
          .where((s) => s.status != 'paid')
          .map((s) => s.dueDate)
          .reduce((x, y) => x.isBefore(y) ? x : y);
      return aDue.compareTo(bDue);
    });

    final brandCfg = CardBrandConfig.resolve(providerName, 'credit');
    final providerProgress = schedules.isEmpty
        ? 1.0
        : (paidCount / schedules.length).clamp(0.0, 1.0);

    final detailsLabel = activeEntries.isNotEmpty
        ? '${tr.showDetails} (${activeEntries.length})'
        : '${tr.isEn ? 'Paid History' : 'Riwayat Lunas'} (${paidEntries.length})';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: pal.border),
        boxShadow: pal.cardShadow,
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
                    BrandLogoBadge(config: brandCfg, height: 24),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        providerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: pal.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (isLoan ? pal.secondary : pal.primary).withValues(
                    alpha: 0.16,
                  ),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  isLoan ? 'LOAN' : 'PAYLATER',
                  style: TextStyle(
                    color: isLoan ? pal.secondary : pal.primary,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  '${tr.remainingBill}: ${CurrencyFormatter.format(providerRemaining)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: pal.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$paidCount/${schedules.length}x',
                style: TextStyle(
                  color: pal.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          if (hasPrincipalTracking) ...[
            const SizedBox(height: 3),
            Text.rich(
              TextSpan(
                style: TextStyle(
                  color: pal.textSecondary,
                  fontSize: 10.2,
                  fontWeight: FontWeight.w600,
                ),
                children: [
                  TextSpan(
                    text: tr.isEn
                        ? 'Principal ${CurrencyFormatter.format(totalPrincipalToRestore)}'
                        : 'Pokok balik limit ${CurrencyFormatter.format(totalPrincipalToRestore)}',
                  ),
                  const TextSpan(text: '  •  '),
                  TextSpan(
                    text: totalInterestDiff >= 0
                        ? (tr.isEn
                              ? 'Interest ${CurrencyFormatter.format(totalInterestDiff)}'
                              : 'Bunga ${CurrencyFormatter.format(totalInterestDiff)}')
                        : (tr.isEn
                              ? 'Diff -${CurrencyFormatter.format(totalInterestDiff.abs())}'
                              : 'Selisih -${CurrencyFormatter.format(totalInterestDiff.abs())}'),
                    style: TextStyle(
                      color: totalInterestDiff > 0 ? pal.warning : pal.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (isPartialPrincipal)
                    TextSpan(
                      text: tr.isEn ? ' (est.)' : ' (est.)',
                      style: TextStyle(
                        color: pal.textSecondary.withValues(alpha: 0.75),
                      ),
                    ),
                ],
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: providerProgress,
              minHeight: 6,
              backgroundColor: pal.surfaceLight,
              valueColor: AlwaysStoppedAnimation<Color>(pal.secondary),
            ),
          ),
          if (nextBatch != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: pal.surfaceLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: pal.primary.withValues(alpha: 0.35)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nextBatch.items.length > 1
                              ? '${nextBatch.items.length}x ${tr.tabBills}'
                              : '#${nextBatch.items.first.installmentNo}/${nextBatch.items.first.totalTenor}',
                          style: TextStyle(
                            color: pal.textSecondary,
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          CurrencyFormatter.format(nextBatch.totalAmount),
                          style: TextStyle(
                            color: pal.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${tr.dueDateLabel} ${fmt.format(nextBatch.dueDate)}',
                          style: TextStyle(
                            color: pal.warning,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: pal.primary,
                      foregroundColor: const Color(0xFF090D16),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => widget.onPayBatch(nextBatch),
                    child: Text(
                      tr.payBtn,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Iconsax.tick_circle, size: 14, color: pal.primary),
                const SizedBox(width: 5),
                Text(
                  '100% ${tr.paidLabel.toUpperCase()}',
                  style: TextStyle(
                    color: pal.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          InkWell(
            onTap: widget.onToggleExpand,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    widget.isExpanded ? tr.hideDetails : detailsLabel,
                    style: TextStyle(
                      color: pal.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 4),
                  AnimatedRotation(
                    turns: widget.isExpanded ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      LucideIcons.chevronDown,
                      size: 15,
                      color: pal.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (widget.isExpanded) ...[
            Divider(color: pal.border, height: 18),
            if (hasPrincipalTracking) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: pal.surfaceLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: pal.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _summaryRow(
                      label: tr.isEn ? 'Remaining Bill' : 'Sisa Tagihan',
                      value: CurrencyFormatter.format(providerRemaining),
                      labelColor: pal.textSecondary,
                      valueColor: pal.textPrimary,
                    ),
                    const SizedBox(height: 4),
                    _summaryRow(
                      label: tr.isEn
                          ? 'Total Limit to Restore'
                          : 'Pokok Kembali ke Limit',
                      value: CurrencyFormatter.format(totalPrincipalToRestore),
                      labelColor: pal.textSecondary,
                      valueColor: pal.primary,
                    ),
                    const SizedBox(height: 4),
                    _summaryRow(
                      label: totalInterestDiff >= 0
                          ? (tr.isEn
                                ? 'Total Interest & Fee'
                                : 'Total Bunga & Biaya')
                          : (tr.isEn ? 'Difference / Discount' : 'Selisih'),
                      value: totalInterestDiff >= 0
                          ? CurrencyFormatter.format(totalInterestDiff)
                          : '- ${CurrencyFormatter.format(totalInterestDiff.abs())}',
                      labelColor: pal.textSecondary,
                      valueColor: totalInterestDiff > 0
                          ? pal.warning
                          : pal.primary,
                    ),
                    if (isPartialPrincipal) ...[
                      const SizedBox(height: 5),
                      Text(
                        tr.isEn
                            ? 'Some older schedules have no principal data (estimated from bill amount).'
                            : 'Sebagian termin lama belum punya data pokok (fallback ke nominal tagihan).',
                        style: TextStyle(
                          color: pal.textSecondary.withValues(alpha: 0.8),
                          fontSize: 9.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            ...activeEntries.map((cEntry) {
              final cList = cEntry.value;
              final first = cList.first;
              final cUnpaid = cList.where((s) => s.status != 'paid').toList()
                ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
              final cPaid = cList.length - cUnpaid.length;
              final cRemaining = cUnpaid.fold<int>(
                0,
                (sum, s) => sum + s.amountDue,
              );
              final nextDue = shortFmt.format(cUnpaid.first.dueDate);
              final amountLabel = cUnpaid.length > 1
                  ? '${tr.isEn ? 'Rem' : 'Sisa'} ${CurrencyFormatter.format(cRemaining)}'
                  : CurrencyFormatter.format(cRemaining);

              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: pal.surfaceLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: pal.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            first.contractTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: pal.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            '$amountLabel • $cPaid/${first.totalTenor}x • ${tr.isEn ? 'Due' : 'Tempo'} $nextDue',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: pal.textSecondary,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.onEditContract != null)
                      SizedBox(
                        width: 32,
                        height: 32,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: Icon(
                            Iconsax.edit_2_copy,
                            color: pal.primary,
                            size: 16,
                          ),
                          onPressed: () => widget.onEditContract!(cList),
                        ),
                      ),
                    SizedBox(
                      width: 32,
                      height: 32,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        icon: Icon(
                          Iconsax.trash_copy,
                          color: pal.danger,
                          size: 16,
                        ),
                        onPressed: () => widget.onDeleteContract(
                          first.contractId,
                          first.contractTitle,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
            if (paidEntries.isNotEmpty) ...[
              if (activeEntries.isNotEmpty)
                InkWell(
                  onTap: () =>
                      setState(() => _showPaidHistory = !_showPaidHistory),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Iconsax.tick_circle,
                          size: 12,
                          color: pal.textSecondary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          tr.isEn
                              ? '${paidEntries.length} paid contract(s) • ${_showPaidHistory ? 'Hide' : 'Show'}'
                              : '${paidEntries.length} cicilan sudah lunas • ${_showPaidHistory ? 'Sembunyikan' : 'Lihat'}',
                          style: TextStyle(
                            color: pal.textSecondary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (_showPaidHistory || activeEntries.isEmpty) ...[
                const SizedBox(height: 4),
                ...paidEntries.map((cEntry) {
                  final cList = cEntry.value;
                  final first = cList.first;
                  final totalPaid = cList.fold<int>(
                    0,
                    (sum, s) => sum + s.amountDue,
                  );

                  return Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: pal.surfaceLight.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: pal.primary.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      first.contractTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: pal.textSecondary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 1.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: pal.primary.withValues(
                                        alpha: 0.14,
                                      ),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Text(
                                      tr.paidLabel.toUpperCase(),
                                      style: TextStyle(
                                        color: pal.primary,
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '${CurrencyFormatter.format(totalPaid)} • ${cList.length}/${first.totalTenor}x',
                                style: TextStyle(
                                  color: pal.textSecondary.withValues(
                                    alpha: 0.8,
                                  ),
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (widget.onEditContract != null)
                          SizedBox(
                            width: 32,
                            height: 32,
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              icon: Icon(
                                Iconsax.edit_2_copy,
                                color: pal.primary.withValues(alpha: 0.75),
                                size: 15,
                              ),
                              onPressed: () => widget.onEditContract!(cList),
                            ),
                          ),
                        SizedBox(
                          width: 32,
                          height: 32,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            icon: Icon(
                              Iconsax.trash_copy,
                              color: pal.danger.withValues(alpha: 0.75),
                              size: 16,
                            ),
                            onPressed: () => widget.onDeleteContract(
                              first.contractId,
                              first.contractTitle,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ],
          ],
        ],
      ),
    );
  }

  Widget _summaryRow({
    required String label,
    required String value,
    required Color labelColor,
    required Color valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: labelColor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
