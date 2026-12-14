import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/card_brand_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_formatter.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../wallets/models/wallet_model.dart';

typedef WalletList = List<WalletModel>;

class LoanDisbursementFields extends ConsumerWidget {
  final TextEditingController disbursedController;
  final TextEditingController netReceivedController;
  final WalletList cashWallets;
  final WalletList creditWallets;
  final String? selectedTargetWalletId;
  final ValueChanged<String?> onTargetWalletChanged;
  final bool deductCreditLimit;
  final ValueChanged<bool> onDeductCreditChanged;
  final String? selectedCreditWalletId;
  final ValueChanged<String?> onCreditWalletChanged;

  const LoanDisbursementFields({
    super.key,
    required this.disbursedController,
    required this.netReceivedController,
    required this.cashWallets,
    required this.creditWallets,
    required this.selectedTargetWalletId,
    required this.onTargetWalletChanged,
    required this.deductCreditLimit,
    required this.onDeductCreditChanged,
    required this.selectedCreditWalletId,
    required this.onCreditWalletChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final principal =
        ThousandsSeparatorFormatter.parseNumber(disbursedController.text);
    final rawNet =
        ThousandsSeparatorFormatter.parseNumber(netReceivedController.text);
    final isEmpty = principal <= 0;
    final hasCustomNet =
        netReceivedController.text.trim().isNotEmpty && rawNet > 0;
    final adminFee = (hasCustomNet && principal > rawNet)
        ? (principal - rawNet)
        : 0;
    final adminFeePct =
        (principal > 0 && adminFee > 0) ? (adminFee / principal) * 100 : 0.0;

    WalletModel? selectedCredit;
    if (selectedCreditWalletId != null) {
      for (final w in creditWallets) {
        if (w.id == selectedCreditWalletId) {
          selectedCredit = w;
          break;
        }
      }
    }
    selectedCredit ??= creditWallets.isNotEmpty ? creditWallets.first : null;

    final isOverLimit =
        selectedCredit != null && principal > selectedCredit.balance;
    final nextLimit = selectedCredit != null
        ? (selectedCredit.balance - principal).clamp(0, 90000000000000)
        : 0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: pal.secondary.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr.newLoanTab.toUpperCase(),
            style: TextStyle(
              color: pal.secondary,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: disbursedController,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              ThousandsSeparatorFormatter(),
            ],
            style: TextStyle(
              color: pal.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
            decoration: InputDecoration(
              labelText: tr.isEn ? 'Loan Principal' : 'Nominal Pinjaman',
              labelStyle: TextStyle(
                color: pal.secondary,
                fontWeight: FontWeight.w800,
              ),
              hintText: '0',
              hintStyle: TextStyle(
                color: pal.textSecondary.withValues(alpha: 0.45),
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
              filled: true,
              fillColor: pal.secondary.withValues(alpha: isEmpty ? 0.11 : 0.06),
              prefixText: CurrencyFormatter.symbol,
              prefixStyle: TextStyle(
                color: pal.secondary,
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
              suffixIcon: isEmpty
                  ? Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: pal.secondary.withValues(alpha: 0.20),
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                color: pal.secondary.withValues(alpha: 0.6),
                              ),
                            ),
                            child: Text(
                              tr.isEn ? 'REQUIRED' : 'WAJIB',
                              style: TextStyle(
                                color: pal.secondary,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : null,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: pal.secondary.withValues(alpha: isEmpty ? 0.85 : 0.45),
                  width: isEmpty ? 1.6 : 1.2,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: pal.secondary,
                  width: 2.2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: netReceivedController,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              ThousandsSeparatorFormatter(),
            ],
            style: TextStyle(
              color: pal.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
            decoration: InputDecoration(
              labelText: tr.isEn
                  ? 'Net Cash Received (Optional)'
                  : 'Dana Diterima Bersih (Opsional)',
              hintText: principal > 0
                  ? (tr.isEn
                      ? 'Auto ${CurrencyFormatter.format(principal)} (no fee)'
                      : 'Otomatis ${CurrencyFormatter.format(principal)}')
                  : (tr.isEn
                      ? 'Leave blank if no admin fee'
                      : 'Kosongkan jika cair penuh'),
              hintStyle: TextStyle(
                color: pal.textSecondary.withValues(alpha: 0.55),
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
              prefixText: CurrencyFormatter.symbol,
              prefixStyle: TextStyle(
                color: pal.primary,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
          ),
          if (adminFee > 0) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: pal.warning.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: pal.warning.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    tr.isEn
                        ? 'Upfront Service / Admin Fee'
                        : 'Biaya Layanan / Admin Awal',
                    style: TextStyle(
                      color: pal.warning,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${CurrencyFormatter.format(adminFee)} (${adminFeePct.toStringAsFixed(1)}%)',
                    style: TextStyle(
                      color: pal.warning,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (cashWallets.isEmpty)
            Text(
              tr.emptyWallets,
              style: TextStyle(color: pal.danger, fontSize: 12),
            )
          else
            AppDropdownField<String>(
              label: tr.toWalletLabel,
              value: selectedTargetWalletId,
              options: cashWallets
                  .map(
                    (w) => AppDropdownOption<String>(
                      value: w.id,
                      label: w.name,
                      subtitle: CurrencyFormatter.format(w.balance),
                      leading: BrandLogoBadge(
                        config: CardBrandConfig.resolve(w.name, w.walletType),
                        height: 22,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: onTargetWalletChanged,
            ),
          if (creditWallets.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    tr.isEn
                        ? 'Deduct Credit / Loan Limit'
                        : 'Potong Limit Kredit / Pinjaman',
                    style: TextStyle(
                      color: pal.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Switch(
                  activeThumbColor: pal.primary,
                  value: deductCreditLimit,
                  onChanged: onDeductCreditChanged,
                ),
              ],
            ),
            if (deductCreditLimit) ...[
              AppDropdownField<String>(
                label: tr.creditAccountLabel,
                value: selectedCredit?.id,
                options: creditWallets
                    .map(
                      (w) => AppDropdownOption<String>(
                        value: w.id,
                        label: w.name,
                        subtitle: CurrencyFormatter.format(w.balance),
                        leading: BrandLogoBadge(
                          config: CardBrandConfig.resolve(w.name, w.walletType),
                          height: 22,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: onCreditWalletChanged,
              ),
              if (selectedCredit != null && principal > 0) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: (isOverLimit ? pal.danger : pal.primary)
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isOverLimit
                          ? pal.danger
                          : pal.primary.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    isOverLimit
                        ? (tr.isEn
                            ? 'Loan exceeds available limit (${CurrencyFormatter.format(selectedCredit.balance)})'
                            : 'Pinjaman melebihi sisa limit (${CurrencyFormatter.format(selectedCredit.balance)})')
                        : (tr.isEn
                            ? 'Limit after disbursement: ${CurrencyFormatter.format(selectedCredit.balance)} → ${CurrencyFormatter.format(nextLimit)}'
                            : 'Sisa limit setelah cair: ${CurrencyFormatter.format(selectedCredit.balance)} → ${CurrencyFormatter.format(nextLimit)}'),
                    style: TextStyle(
                      color: isOverLimit ? pal.danger : pal.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ],
        ],
      ),
    );
  }
}