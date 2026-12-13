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

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: pal.secondary.withValues(alpha: 0.4)),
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
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
            decoration: InputDecoration(
              labelText: tr.amountLabel,
              prefixText: CurrencyFormatter.symbol,
              prefixStyle: TextStyle(
                color: pal.secondary,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
          ),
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
                    tr.restoreLimitSwitch,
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
            if (deductCreditLimit)
              AppDropdownField<String>(
                label: tr.catCredit,
                value: selectedCreditWalletId,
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
          ],
        ],
      ),
    );
  }
}