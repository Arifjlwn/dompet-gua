import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/card_brand_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../wallets/models/wallet_model.dart';
import '../../../wallets/providers/wallet_provider.dart';
import '../../models/installment_model.dart';
import '../../providers/installment_provider.dart';

Future<void> showPayBatchDialog({
  required BuildContext context,
  required WidgetRef ref,
  required MonthlyBillBatch batch,
}) async {
  final tr = ref.read(appStringsProvider);
  final totalBill = batch.totalAmount;
  final allWallets = ref.read(walletsProvider).valueOrNull ?? [];
  final cashWallets = allWallets
      .where((w) => !w.isCredit && w.walletType != 'nfc_card')
      .toList();
  final creditWallets = allWallets.where((w) => w.isCredit).toList();

  final enoughWallet = cashWallets.where((w) => w.balance >= totalBill);
  String? selectedWalletId = enoughWallet.isNotEmpty
      ? enoughWallet.first.id
      : (cashWallets.isNotEmpty ? cashWallets.first.id : null);
  bool deductWallet = cashWallets.isNotEmpty;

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
  String? selectedCreditId = matchedCredit?.id ??
      (creditWallets.isNotEmpty ? creditWallets.first.id : null);
  bool restoreLimit = isCreditLocked;

  bool processing = false;
  String? dialogError;
  final fmt = DateFormat('dd MMM yyyy');

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDlgState) {
        final pal = ctx.colors;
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
          backgroundColor: pal.surface,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Text(
            batch.items.length > 1
                ? '${tr.payConsolidatedTitle} ${batch.providerName}'
                : '${tr.payBtn} ${batch.items.first.contractTitle} (${batch.items.first.installmentNo}/${batch.items.first.totalTenor})',
            style: TextStyle(
              color: pal.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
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
                    color: pal.surfaceLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: pal.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${tr.dueDateLabel} ${fmt.format(batch.dueDate)} (${batch.items.length}x)',
                        style:
                            TextStyle(color: pal.textSecondary, fontSize: 11),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        CurrencyFormatter.format(totalBill),
                        style: TextStyle(
                          color: pal.primary,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (batch.items.length > 1) ...[
                        Divider(color: pal.border, height: 16),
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
                                      style: TextStyle(
                                        color: pal.textSecondary,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    CurrencyFormatter.format(sub.amountDue),
                                    style: TextStyle(
                                      color: pal.textPrimary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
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
                      Expanded(
                        child: Text(
                          tr.deductWalletSwitch,
                          style: TextStyle(
                            color: pal.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Switch(
                        activeThumbColor: pal.primary,
                        value: deductWallet,
                        onChanged: (v) => setDlgState(() => deductWallet = v),
                      ),
                    ],
                  ),
                  if (deductWallet) ...[
                    const SizedBox(height: 8),
                    AppDropdownField<String>(
                      label: tr.fundingSourceLabel,
                      value: selectedWalletId,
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
                      onChanged: (v) =>
                          setDlgState(() => selectedWalletId = v),
                    ),
                    const SizedBox(height: 10),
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
                          color: isInsufficient
                              ? pal.danger
                              : pal.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
                if (creditWallets.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          tr.restoreLimitSwitch,
                          style: TextStyle(
                            color: pal.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Switch(
                        activeThumbColor: pal.primary,
                        value: restoreLimit,
                        onChanged: (v) => setDlgState(() => restoreLimit = v),
                      ),
                    ],
                  ),
                  if (restoreLimit && targetCredit != null) ...[
                    const SizedBox(height: 8),
                    if (isCreditLocked)
                      _lockedCreditCard(pal, targetCredit, totalBill)
                    else
                      AppDropdownField<String>(
                        label: tr.creditAccountLabel,
                        value: selectedCreditId,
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
                        onChanged: (v) =>
                            setDlgState(() => selectedCreditId = v),
                      ),
                  ],
                ],
                if (dialogError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    dialogError!,
                    style: TextStyle(color: pal.danger, fontSize: 11),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: processing ? null : () => Navigator.pop(ctx),
              child: Text(tr.cancel),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: pal.primary,
                foregroundColor: const Color(0xFF090D16),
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
                          dialogError = 'Error: $e';
                        });
                      }
                    },
              child: Text(
                processing ? tr.savingText : tr.confirmPayBtn,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        );
      },
    ),
  );
}

Widget _lockedCreditCard(
  AppPalette pal,
  WalletModel targetCredit,
  int totalBill,
) {
  final maxLim = targetCredit.effectiveMaxLimit;
  final nextLimit = maxLim > 0
      ? (targetCredit.balance + totalBill).clamp(0, maxLim)
      : (targetCredit.balance + totalBill);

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
          child: Icon(
            Icons.lock_rounded,
            size: 13,
            color: pal.primary,
          ),
        ),
      ],
    ),
  );
}