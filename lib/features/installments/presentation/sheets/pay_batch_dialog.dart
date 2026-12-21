import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/card_brand_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_formatter.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/smooth_motion.dart';
import '../../../wallets/models/wallet_model.dart';
import '../../../wallets/providers/wallet_provider.dart';
import '../../models/installment_model.dart';
import '../../providers/installment_provider.dart';

Future<void> showPayBatchDialog({
  required BuildContext context,
  required WidgetRef ref,
  required MonthlyBillBatch batch,
}) async {
  final pal = context.colors;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: pal.surface,
    constraints: const BoxConstraints(maxWidth: 430),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _PayBatchSheet(batch: batch),
  );
}

class _PayBatchSheet extends ConsumerStatefulWidget {
  final MonthlyBillBatch batch;
  const _PayBatchSheet({required this.batch});

  @override
  ConsumerState<_PayBatchSheet> createState() => _PayBatchSheetState();
}

class _PayBatchSheetState extends ConsumerState<_PayBatchSheet> {
  static const _quickFees = [0, 1000, 2500, 5000, 6500];

  final _adminFeeCtrl = TextEditingController();
  String? _selectedWalletId;
  String? _selectedCreditId;
  bool _deductWallet = true;
  bool _restoreLimit = false;
  bool _initialized = false;
  bool _processing = false;
  String? _errorMsg;

  @override
  void dispose() {
    _adminFeeCtrl.dispose();
    super.dispose();
  }

  void _setAdminFee(int amount) {
    HapticFeedback.selectionClick();
    final formatted = amount > 0
        ? ThousandsSeparatorFormatter.formatNumber(amount)
        : '';
    _adminFeeCtrl.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final batch = widget.batch;
    final totalBill = batch.totalAmount;
    final totalPrincipal = batch.totalPrincipal;
    final totalInterestPart = batch.totalInterestOrFee;
    final fmt = DateFormat('dd MMM yyyy');

    final allWallets = ref.watch(walletsProvider).valueOrNull ?? [];
    final cashWallets = allWallets
        .where((w) => !w.isCredit && w.walletType != 'nfc_card')
        .toList();
    final creditWallets = allWallets.where((w) => w.isCredit).toList();

    final providerLower = batch.providerName.trim().toLowerCase();
    WalletModel? matchedCredit;
    for (final c in creditWallets) {
      final cLower = c.name.trim().toLowerCase();
      if (cLower == providerLower ||
          providerLower.contains(cLower) ||
          cLower.contains(providerLower)) {
        matchedCredit = c;
        break;
      }
    }
    final isCreditLocked = matchedCredit != null;

    if (!_initialized) {
      _initialized = true;
      final enoughWallet = cashWallets.where((w) => w.balance >= totalBill);
      _selectedWalletId = enoughWallet.isNotEmpty
          ? enoughWallet.first.id
          : (cashWallets.isNotEmpty ? cashWallets.first.id : null);
      _deductWallet = cashWallets.isNotEmpty;
      _selectedCreditId =
          matchedCredit?.id ??
          (creditWallets.isNotEmpty ? creditWallets.first.id : null);
      _restoreLimit = isCreditLocked;
    }

    final selectedWallet = (_deductWallet && _selectedWalletId != null)
        ? cashWallets.where((w) => w.id == _selectedWalletId).firstOrNull
        : null;
    final targetCredit = (_restoreLimit && _selectedCreditId != null)
        ? creditWallets.where((w) => w.id == _selectedCreditId).firstOrNull
        : null;

    final adminFee = _deductWallet
        ? ThousandsSeparatorFormatter.parseNumber(_adminFeeCtrl.text)
        : 0;
    final totalToPay = totalBill + adminFee;

    final isInsufficient =
        selectedWallet != null && selectedWallet.balance < totalToPay;
    final remainingAfterPay = selectedWallet != null
        ? selectedWallet.balance - totalToPay
        : 0;

    final titleText = batch.items.length > 1
        ? '${tr.payConsolidatedTitle} ${batch.providerName}'
        : '${tr.payBtn} ${batch.items.first.contractTitle} (${batch.items.first.installmentNo}/${batch.items.first.totalTenor})';

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SheetDragHandle(),
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: pal.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: pal.primary.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Icon(
                    Icons.receipt_long_rounded,
                    color: pal.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titleText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: pal.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${tr.dueDateLabel} ${fmt.format(batch.dueDate)} • ${batch.items.length}x',
                        style: TextStyle(
                          color: pal.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: _processing ? null : () => Navigator.pop(context),
                  icon: Icon(
                    Icons.close_rounded,
                    color: pal.textSecondary,
                    size: 20,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: pal.surfaceLight,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: pal.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr.isEn ? 'TOTAL PAYMENT' : 'TOTAL PEMBAYARAN',
                    style: TextStyle(
                      color: pal.textSecondary,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    CurrencyFormatter.format(totalToPay),
                    style: TextStyle(
                      color: pal.primary,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (adminFee > 0) ...[
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          tr.isEn
                              ? 'Installment Bill'
                              : 'Tagihan Pokok + Bunga',
                          style: TextStyle(
                            color: pal.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                        Text(
                          CurrencyFormatter.format(totalBill),
                          style: TextStyle(
                            color: pal.textPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          tr.isEn ? 'Admin / Service Fee' : 'Biaya Admin',
                          style: TextStyle(
                            color: pal.warning,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '+ ${CurrencyFormatter.format(adminFee)}',
                          style: TextStyle(
                            color: pal.warning,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (batch.items.length > 1) ...[
                    Divider(color: pal.border, height: 18),
                    ...batch.items.map(
                      (sub) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '• ${sub.subLabel ?? sub.providerName} (${sub.installmentNo}/${sub.totalTenor})',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: pal.textSecondary,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              CurrencyFormatter.format(sub.amountDue),
                              style: TextStyle(
                                color: pal.textPrimary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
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
            if (cashWallets.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: pal.surfaceLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: pal.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        tr.deductWalletSwitch,
                        style: TextStyle(
                          color: pal.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Switch(
                      activeThumbColor: pal.primary,
                      value: _deductWallet,
                      onChanged: (v) => setState(() => _deductWallet = v),
                    ),
                  ],
                ),
              ),
              if (_deductWallet) ...[
                const SizedBox(height: 10),
                AppDropdownField<String>(
                  label: tr.fundingSourceLabel,
                  value: selectedWallet?.id,
                  options: cashWallets
                      .map(
                        (w) => AppDropdownOption<String>(
                          value: w.id,
                          label: w.name,
                          subtitle: CurrencyFormatter.format(w.balance),
                          leading: BrandLogoBadge(
                            config: CardBrandConfig.resolve(
                              w.name,
                              w.walletType,
                            ),
                            height: 22,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _selectedWalletId = v),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _adminFeeCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    ThousandsSeparatorFormatter(),
                  ],
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(
                    color: pal.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                  decoration: InputDecoration(
                    labelText: tr.isEn
                        ? 'Payment Admin Fee (Optional)'
                        : 'Biaya Admin Bayar (Opsional)',
                    hintText: tr.isEn
                        ? '0 (logged separately as Admin Fee)'
                        : '0 (dicatat terpisah sbg Biaya Admin)',
                    hintStyle: TextStyle(
                      color: pal.textSecondary.withValues(alpha: 0.55),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                    prefixText: CurrencyFormatter.symbol,
                    prefixStyle: TextStyle(
                      color: pal.warning,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _quickFees.map((fee) {
                    final active = adminFee == fee;
                    final label = fee == 0
                        ? 'Rp 0'
                        : fee == 2500
                        ? '2,5rb'
                        : fee == 6500
                        ? '6,5rb'
                        : '${fee ~/ 1000}rb';
                    return InkWell(
                      onTap: () => _setAdminFee(fee),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: active
                              ? (fee == 0 ? pal.primary : pal.warning)
                                    .withValues(alpha: 0.18)
                              : pal.surfaceLight,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: active
                                ? (fee == 0 ? pal.primary : pal.warning)
                                : pal.border,
                          ),
                        ),
                        child: Text(
                          label,
                          style: TextStyle(
                            color: active
                                ? (fee == 0 ? pal.primary : pal.warning)
                                : pal.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                if (selectedWallet != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: (isInsufficient ? pal.danger : pal.secondary)
                          .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isInsufficient
                            ? pal.danger
                            : pal.secondary.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      isInsufficient
                          ? '${tr.insufficientBalanceMsg} (${CurrencyFormatter.format(selectedWallet.balance)})'
                          : '${tr.remainingAfterPayMsg}: ${CurrencyFormatter.format(remainingAfterPay)}',
                      style: TextStyle(
                        color: isInsufficient ? pal.danger : pal.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ],
            if (creditWallets.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: pal.surfaceLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: pal.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        tr.restoreLimitSwitch,
                        style: TextStyle(
                          color: pal.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Switch(
                      activeThumbColor: pal.primary,
                      value: _restoreLimit,
                      onChanged: (v) => setState(() => _restoreLimit = v),
                    ),
                  ],
                ),
              ),
              if (_restoreLimit && targetCredit != null) ...[
                const SizedBox(height: 8),
                if (isCreditLocked)
                  _lockedCreditCard(
                    pal,
                    tr,
                    targetCredit,
                    totalPrincipal,
                    totalInterestPart,
                  )
                else ...[
                  AppDropdownField<String>(
                    label: tr.creditAccountLabel,
                    value: _selectedCreditId,
                    options: creditWallets
                        .map(
                          (w) => AppDropdownOption<String>(
                            value: w.id,
                            label: w.name,
                            subtitle: CurrencyFormatter.format(w.balance),
                            leading: BrandLogoBadge(
                              config: CardBrandConfig.resolve(
                                w.name,
                                w.walletType,
                              ),
                              height: 22,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _selectedCreditId = v),
                  ),
                  if (totalInterestPart > 0) ...[
                    const SizedBox(height: 6),
                    Text(
                      tr.isEn
                          ? 'Restores principal ${CurrencyFormatter.format(totalPrincipal)} (interest/fee ${CurrencyFormatter.format(totalInterestPart)} excluded).'
                          : 'Kembali pokok ${CurrencyFormatter.format(totalPrincipal)} (bunga/biaya ${CurrencyFormatter.format(totalInterestPart)} tidak menambah limit).',
                      style: TextStyle(
                        color: pal.textSecondary,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ],
              ],
            ],
            if (_errorMsg != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorMsg!,
                style: TextStyle(color: pal.danger, fontSize: 11.5),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: pal.primary,
                  foregroundColor: const Color(0xFF090D16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: (_processing || isInsufficient)
                    ? null
                    : () async {
                        HapticFeedback.mediumImpact();
                        setState(() {
                          _processing = true;
                          _errorMsg = null;
                        });
                        try {
                          await ref
                              .read(installmentsProvider.notifier)
                              .payConsolidatedSchedules(
                                providerTitle: batch.providerName,
                                schedules: batch.items,
                                sourceWallet: _deductWallet
                                    ? selectedWallet
                                    : null,
                                restoreCreditWallet: targetCredit,
                                adminFee: adminFee,
                              );
                          if (context.mounted) Navigator.pop(context);
                        } catch (e) {
                          if (!mounted) return;
                          setState(() {
                            _processing = false;
                            _errorMsg = 'Error: $e';
                          });
                        }
                      },
                child: Text(
                  _processing ? tr.savingText : tr.confirmPayBtn,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _lockedCreditCard(
    AppPalette pal,
    AppStrings tr,
    WalletModel targetCredit,
    int totalPrincipal,
    int totalInterestPart,
  ) {
    final maxLim = targetCredit.creditLimit;
    final nextLimit = maxLim > 0
        ? (targetCredit.balance + totalPrincipal).clamp(0, maxLim)
        : (targetCredit.balance + totalPrincipal);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: pal.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: pal.primary.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          BrandLogoBadge(
            config: CardBrandConfig.resolve(
              targetCredit.name,
              targetCredit.walletType,
            ),
            height: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  targetCredit.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: pal.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${CurrencyFormatter.format(targetCredit.balance)} → ${CurrencyFormatter.format(nextLimit)}',
                    maxLines: 1,
                    style: TextStyle(
                      color: pal.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (totalInterestPart > 0) ...[
                  const SizedBox(height: 2),
                  Text(
                    tr.isEn
                        ? 'Principal ${CurrencyFormatter.format(totalPrincipal)} • fee/interest ${CurrencyFormatter.format(totalInterestPart)} excluded'
                        : 'Kembali pokok ${CurrencyFormatter.format(totalPrincipal)} • bunga/biaya ${CurrencyFormatter.format(totalInterestPart)} dikecualikan',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: pal.textSecondary, fontSize: 9.5),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: pal.primary.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.lock_rounded, size: 13, color: pal.primary),
          ),
        ],
      ),
    );
  }
}
