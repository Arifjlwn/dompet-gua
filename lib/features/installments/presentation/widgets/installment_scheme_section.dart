import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_formatter.dart';
import 'variable_installment_fields.dart';

OutlineInputBorder _calmOutline(Color color, {double width = 1.0}) {
  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: color, width: width),
  );
}

String _fmtPct(double value, bool isEn) {
  final s = value.toStringAsFixed(2);
  return isEn ? s : s.replaceAll('.', ',');
}

String _fmtPct1(double value, bool isEn) {
  final s = value.toStringAsFixed(1);
  return isEn ? s : s.replaceAll('.', ',');
}

class InstallmentSchemeSection extends ConsumerWidget {
  final bool isOngoing;
  final bool isNewDisbursement;
  final bool isNewPaylater;
  final bool showSummaryCard;
  final int principalAmount;
  final int netReceivedAmount;
  final int tenorCount;
  final bool variableMonthly;
  final int startMonthOffset;
  final int variableMonths;
  final int monthOffset;
  final int startInstallmentNo;
  final int? totalTenorOverride;
  final int totalCommitment;
  final DateTime firstDueDate;
  final TextEditingController amountCtrl;
  final TextEditingController tenorCtrl;
  final TextEditingController dueDayCtrl;
  final List<TextEditingController> monthCtrls;
  final ValueChanged<bool> onVariableMonthlyChanged;
  final ValueChanged<int> onStartMonthOffsetChanged;
  final ValueChanged<int> onQuickTenorSelected;
  final VoidCallback onDecrementMonths;
  final VoidCallback onIncrementMonths;
  final VoidCallback onFillAllFromFirst;
  final ValueChanged<int>? onFillFromIndex;
  final VoidCallback? onFillZeroInterest;

  const InstallmentSchemeSection({
    super.key,
    required this.isOngoing,
    this.isNewDisbursement = false,
    this.isNewPaylater = false,
    this.showSummaryCard = true,
    this.principalAmount = 0,
    this.netReceivedAmount = 0,
    this.tenorCount = 1,
    required this.variableMonthly,
    required this.startMonthOffset,
    required this.variableMonths,
    required this.monthOffset,
    required this.startInstallmentNo,
    required this.totalTenorOverride,
    required this.totalCommitment,
    required this.firstDueDate,
    required this.amountCtrl,
    required this.tenorCtrl,
    required this.dueDayCtrl,
    required this.monthCtrls,
    required this.onVariableMonthlyChanged,
    required this.onStartMonthOffsetChanged,
    required this.onQuickTenorSelected,
    required this.onDecrementMonths,
    required this.onIncrementMonths,
    required this.onFillAllFromFirst,
    this.onFillFromIndex,
    this.onFillZeroInterest,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final monthlyAmt = ThousandsSeparatorFormatter.parseNumber(amountCtrl.text);
    final isAmountEmpty = monthlyAmt <= 0;
    final safeTenor = (int.tryParse(tenorCtrl.text.trim()) ?? 1).clamp(1, 240);
    final zeroEstMonthly = principalAmount > 0
        ? (principalAmount / safeTenor).round()
        : 0;
    final isRoundedZero =
        principalAmount > 0 && (principalAmount % safeTenor != 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              tr.scheduleSchemeHeader,
              style: TextStyle(
                color: pal.textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
              ),
            ),
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: pal.surfaceLight,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: pal.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _segChip(
                    pal: pal,
                    label: tr.fixedMonthlyLabel,
                    active: !variableMonthly,
                    onTap: () => onVariableMonthlyChanged(false),
                  ),
                  _segChip(
                    pal: pal,
                    label: tr.variableMonthlyLabel,
                    active: variableMonthly,
                    onTap: () => onVariableMonthlyChanged(true),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (!variableMonthly) ...[
          TextField(
            controller: amountCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              ThousandsSeparatorFormatter(),
            ],
            style: TextStyle(
              color: pal.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
            decoration: InputDecoration(
              labelText: tr.monthlyBillLabel,
              hintText: '0',
              hintStyle: TextStyle(
                color: pal.textSecondary.withValues(alpha: 0.4),
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
              filled: true,
              fillColor: pal.surfaceLight,
              prefixText: CurrencyFormatter.symbol,
              prefixStyle: TextStyle(
                color: pal.textSecondary,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
              suffixIcon: isAmountEmpty
                  ? Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: pal.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              tr.isEn ? 'REQUIRED' : 'WAJIB',
                              style: TextStyle(
                                color: pal.primary,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : null,
              enabledBorder: _calmOutline(pal.border),
              focusedBorder: _calmOutline(pal.primary, width: 1.7),
            ),
          ),
          if (isNewPaylater &&
              zeroEstMonthly > 0 &&
              onFillZeroInterest != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: InkWell(
                onTap: onFillZeroInterest,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: pal.surfaceLight,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: pal.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_fix_high_rounded,
                        size: 13,
                        color: pal.primary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        tr.isEn
                            ? 'Fill 0% (${isRoundedZero ? '~' : ''}${CurrencyFormatter.format(zeroEstMonthly)}/mo)'
                            : 'Isi 0% bunga (${isRoundedZero ? '~' : ''}${CurrencyFormatter.format(zeroEstMonthly)}/bln)',
                        style: TextStyle(
                          color: pal.primary,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          if (isOngoing)
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 92,
                  child: TextField(
                    controller: dueDayCtrl,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: pal.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(2),
                    ],
                    decoration: InputDecoration(
                      labelText: tr.isEn ? 'Due Day' : 'Tempo Tgl',
                      filled: true,
                      fillColor: pal.surfaceLight,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 13,
                      ),
                      enabledBorder: _calmOutline(pal.border),
                      focusedBorder: _calmOutline(pal.primary, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildStartMonthStepper(
                    pal: pal,
                    tr: tr,
                    firstDueDate: firstDueDate,
                    offset: startMonthOffset,
                    compact: true,
                  ),
                ),
              ],
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: tenorCtrl,
                    keyboardType: TextInputType.number,
                    style: TextStyle(
                      color: pal.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(3),
                    ],
                    decoration: InputDecoration(
                      labelText: tr.tenorMonthsLabel,
                      filled: true,
                      fillColor: pal.surfaceLight,
                      enabledBorder: _calmOutline(pal.border),
                      focusedBorder: _calmOutline(pal.primary, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: dueDayCtrl,
                    keyboardType: TextInputType.number,
                    style: TextStyle(
                      color: pal.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(2),
                    ],
                    decoration: InputDecoration(
                      labelText: tr.dueDayLabel,
                      filled: true,
                      fillColor: pal.surfaceLight,
                      enabledBorder: _calmOutline(pal.border),
                      focusedBorder: _calmOutline(pal.primary, width: 1.5),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [1, 3, 6, 12, 24, 30].map((t) {
                final currentTenor = int.tryParse(tenorCtrl.text.trim()) ?? 0;
                final active = currentTenor == t;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: t == 30 ? 0 : 6),
                    child: InkWell(
                      onTap: () => onQuickTenorSelected(t),
                      borderRadius: BorderRadius.circular(9),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        decoration: BoxDecoration(
                          color: active
                              ? pal.primary.withValues(alpha: 0.14)
                              : pal.surfaceLight,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: active
                                ? pal.primary.withValues(alpha: 0.65)
                                : pal.border,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${t}x',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: active ? pal.primary : pal.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ] else
          VariableInstallmentFields(
            monthCount: variableMonths,
            monthOffset: monthOffset,
            startInstallmentNo: startInstallmentNo,
            totalTenorDisplay: totalTenorOverride,
            isOngoing: isOngoing,
            monthControllers: monthCtrls,
            dueDayController: dueDayCtrl,
            onDecrementMonths: onDecrementMonths,
            onIncrementMonths: onIncrementMonths,
            onFillAllFromFirst: onFillAllFromFirst,
            onFillFromIndex: onFillFromIndex,
          ),
        if (!isOngoing || variableMonthly) ...[
          const SizedBox(height: 12),
          Text(
            tr.firstBillStartHeader,
            style: TextStyle(
              color: pal.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
            ),
          ),
          const SizedBox(height: 6),
          _buildStartMonthStepper(
            pal: pal,
            tr: tr,
            firstDueDate: firstDueDate,
            offset: startMonthOffset,
            compact: false,
          ),
        ],
        if (showSummaryCard) ...[
          const SizedBox(height: 12),
          InstallmentSummaryCard(
            totalCommitment: totalCommitment,
            firstDueDate: firstDueDate,
            isNewDisbursement: isNewDisbursement,
            isNewPaylater: isNewPaylater,
            principalAmount: principalAmount,
            netReceivedAmount: netReceivedAmount,
            tenorCount: tenorCount,
          ),
        ],
      ],
    );
  }

  Widget _buildStartMonthStepper({
    required AppPalette pal,
    required AppStrings tr,
    required DateTime firstDueDate,
    required int offset,
    required bool compact,
  }) {
    final canPrev = offset > 0;
    final canNext = offset < 12;
    final dateLabel = DateFormat('dd MMM yyyy').format(firstDueDate);
    final shortLabel = DateFormat('MMM yyyy').format(firstDueDate);
    final tag = offset == 0
        ? (tr.isEn ? 'This month' : 'Bulan ini')
        : offset == 1
        ? (tr.isEn ? 'Next month' : 'Bulan depan')
        : (tr.isEn ? '+$offset mo' : '+$offset bln');
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueOnly = DateTime(
      firstDueDate.year,
      firstDueDate.month,
      firstDueDate.day,
    );
    final isPast = dueOnly.isBefore(today);

    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: pal.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isPast ? pal.warning.withValues(alpha: 0.55) : pal.border,
        ),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: canPrev
                ? () {
                    HapticFeedback.selectionClick();
                    onStartMonthOffsetChanged(offset - 1);
                  }
                : null,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(
                Icons.chevron_left_rounded,
                size: 20,
                color: canPrev
                    ? pal.textPrimary
                    : pal.textSecondary.withValues(alpha: 0.3),
              ),
            ),
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    compact ? shortLabel : dateLabel,
                    maxLines: 1,
                    style: TextStyle(
                      color: pal.textPrimary,
                      fontSize: compact ? 12 : 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    isPast ? '$tag • ${tr.isEn ? 'passed' : 'lewat'}' : tag,
                    maxLines: 1,
                    style: TextStyle(
                      color: isPast ? pal.warning : pal.textSecondary,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: canNext
                ? () {
                    HapticFeedback.selectionClick();
                    onStartMonthOffsetChanged(offset + 1);
                  }
                : null,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: canNext
                    ? pal.textPrimary
                    : pal.textSecondary.withValues(alpha: 0.3),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _segChip({
    required AppPalette pal,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: active ? pal.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: active ? FontWeight.w800 : FontWeight.w600,
            color: active ? pal.textPrimary : pal.textSecondary,
          ),
        ),
      ),
    );
  }
}

class InstallmentSummaryCard extends ConsumerWidget {
  final int totalCommitment;
  final DateTime firstDueDate;
  final bool isNewDisbursement;
  final bool isNewPaylater;
  final bool isOngoing;
  final int principalAmount;
  final int ongoingOriginalPrincipal;
  final int netReceivedAmount;
  final int tenorCount;
  final int totalTenor;
  final bool principalIsProportional;
  final String? limitPreviewText;
  final bool limitPreviewIsError;

  const InstallmentSummaryCard({
    super.key,
    required this.totalCommitment,
    required this.firstDueDate,
    this.isNewDisbursement = false,
    this.isNewPaylater = false,
    this.isOngoing = false,
    this.principalAmount = 0,
    this.ongoingOriginalPrincipal = 0,
    this.netReceivedAmount = 0,
    this.tenorCount = 1,
    this.totalTenor = 1,
    this.principalIsProportional = false,
    this.limitPreviewText,
    this.limitPreviewIsError = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final dateFmt = DateFormat('dd MMM yyyy');

    final showLoanMetrics =
        isNewDisbursement && principalAmount > 0 && totalCommitment > 0;
    final showPaylaterMetrics =
        !isNewDisbursement &&
        isNewPaylater &&
        principalAmount > 0 &&
        totalCommitment > 0;
    final showOngoingMetrics =
        !isNewDisbursement &&
        !isNewPaylater &&
        isOngoing &&
        principalAmount > 0 &&
        totalCommitment > 0;

    final safeNet = netReceivedAmount > 0 ? netReceivedAmount : principalAmount;
    final adminFee = (principalAmount - safeNet).clamp(0, principalAmount);
    final interestAmount = totalCommitment - principalAmount;
    final totalCost = totalCommitment - safeNet;
    final months = tenorCount.clamp(1, 240);
    final effectiveTotalPct = safeNet > 0 ? (totalCost / safeNet) * 100 : 0.0;
    final effectiveMonthlyPct = effectiveTotalPct / months;
    final previewColor = limitPreviewIsError ? pal.danger : pal.primary;

    final plDiff = totalCommitment - principalAmount;
    final plIsZero = plDiff.abs() <= months;
    final plPct = principalAmount > 0 ? (plDiff / principalAmount) * 100 : 0.0;
    final plMonthlyPct = plPct / months;

    final ogDiff = totalCommitment - principalAmount;
    final ogIsZero = ogDiff.abs() <= months;
    final ogPrincipalPerMonth = (principalAmount / months).round();
    final ogInterestPerMonth = (ogDiff / months).round();
    final ogFlatMonthlyPct =
        (principalIsProportional && ongoingOriginalPrincipal > 0 && ogDiff > 0)
        ? (ogDiff / (ongoingOriginalPrincipal * months)) * 100
        : 0.0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.surfaceLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: pal.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr.totalCommitmentHeader,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: pal.textSecondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        CurrencyFormatter.format(totalCommitment),
                        style: TextStyle(
                          color: pal.primary,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    tr.nearestDueHeader,
                    style: TextStyle(
                      color: pal.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    dateFmt.format(firstDueDate),
                    style: TextStyle(
                      color: pal.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (showOngoingMetrics) ...[
            Divider(color: pal.border, height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tr.isEn ? 'Principal (limit restore)' : 'Pokok (balik limit)',
                  style: TextStyle(color: pal.textSecondary, fontSize: 11),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      months > 1
                          ? '${CurrencyFormatter.format(principalAmount)} (${CurrencyFormatter.format(ogPrincipalPerMonth)}/bln)'
                          : CurrencyFormatter.format(principalAmount),
                      style: TextStyle(
                        color: pal.textPrimary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  !ogIsZero && ogDiff < 0
                      ? (tr.isEn ? 'Difference' : 'Selisih')
                      : (tr.isEn ? 'Interest / fee' : 'Bunga / biaya luar'),
                  style: TextStyle(color: pal.textSecondary, fontSize: 11),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      ogIsZero
                          ? (tr.isEn ? '0% (No Interest)' : '0% (Tanpa Bunga)')
                          : ogDiff > 0
                          ? (ogFlatMonthlyPct > 0
                                ? '${CurrencyFormatter.format(ogDiff)} (${CurrencyFormatter.format(ogInterestPerMonth)}/bln • ${_fmtPct(ogFlatMonthlyPct, tr.isEn)}%/bln)'
                                : (months > 1
                                      ? '${CurrencyFormatter.format(ogDiff)} (${CurrencyFormatter.format(ogInterestPerMonth)}/bln)'
                                      : CurrencyFormatter.format(ogDiff)))
                          : '- ${CurrencyFormatter.format(ogDiff.abs())}',
                      style: TextStyle(
                        color: !ogIsZero && ogDiff > 0
                            ? pal.warning
                            : pal.primary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (showPaylaterMetrics) ...[
            Divider(color: pal.border, height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tr.isEn
                      ? 'Purchase Price (Principal)'
                      : 'Harga Belanja (Pokok)',
                  style: TextStyle(color: pal.textSecondary, fontSize: 11),
                ),
                Text(
                  CurrencyFormatter.format(principalAmount),
                  style: TextStyle(
                    color: pal.textPrimary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: (!plIsZero && plDiff > 0 ? pal.warning : pal.primary)
                    .withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    !plIsZero && plDiff < 0
                        ? (tr.isEn
                              ? 'Discount / Difference'
                              : 'Selisih / Diskon')
                        : (tr.isEn
                              ? 'Total Interest & Fee'
                              : 'Total Bunga & Biaya'),
                    style: TextStyle(
                      color: !plIsZero && plDiff > 0
                          ? pal.warning
                          : pal.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        plIsZero
                            ? (tr.isEn
                                  ? '0% (No Interest)'
                                  : '0% (Tanpa Bunga)')
                            : plDiff > 0
                            ? '${CurrencyFormatter.format(plDiff)} (${_fmtPct1(plPct, tr.isEn)}% • ${_fmtPct(plMonthlyPct, tr.isEn)}%/bln)'
                            : '- ${CurrencyFormatter.format(plDiff.abs())}',
                        style: TextStyle(
                          color: !plIsZero && plDiff > 0
                              ? pal.warning
                              : pal.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (showLoanMetrics) ...[
            Divider(color: pal.border, height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tr.isEn ? 'Net Cash Received' : 'Dana Diterima Bersih',
                  style: TextStyle(color: pal.textSecondary, fontSize: 11),
                ),
                Text(
                  CurrencyFormatter.format(safeNet),
                  style: TextStyle(
                    color: pal.textPrimary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            if (adminFee > 0) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    tr.isEn ? 'Upfront Service Fee' : 'Biaya Layanan / Admin',
                    style: TextStyle(color: pal.textSecondary, fontSize: 11),
                  ),
                  Text(
                    CurrencyFormatter.format(adminFee),
                    style: TextStyle(
                      color: pal.warning,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tr.isEn ? 'Installment Interest' : 'Bunga Cicilan',
                  style: TextStyle(color: pal.textSecondary, fontSize: 11),
                ),
                Text(
                  CurrencyFormatter.format(
                    interestAmount > 0 ? interestAmount : 0,
                  ),
                  style: TextStyle(
                    color: pal.textPrimary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: (totalCost > 0 ? pal.warning : pal.primary).withValues(
                  alpha: 0.12,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    tr.isEn ? 'Total Cost & Interest' : 'Total Biaya & Bunga',
                    style: TextStyle(
                      color: totalCost > 0 ? pal.warning : pal.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        totalCost > 0
                            ? '${CurrencyFormatter.format(totalCost)} (${_fmtPct1(effectiveTotalPct, tr.isEn)}% • ${_fmtPct(effectiveMonthlyPct, tr.isEn)}%/bln)'
                            : (tr.isEn
                                  ? '0% (No Interest)'
                                  : '0% (Tanpa Bunga)'),
                        style: TextStyle(
                          color: totalCost > 0 ? pal.warning : pal.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (limitPreviewText != null && limitPreviewText!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: previewColor.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                limitPreviewText!,
                style: TextStyle(
                  color: previewColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
