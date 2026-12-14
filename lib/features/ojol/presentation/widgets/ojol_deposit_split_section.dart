import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/card_brand_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_formatter.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../wallets/models/wallet_model.dart';

class OjolDepositSplitSection extends ConsumerWidget {
  final List<String> activePlatforms;
  final Map<String, TextEditingController> platformCtrls;
  final int reimbursedTotal;
  final bool grossIncludesReimbursement;
  final ValueChanged<bool> onGrossIncludesReimbursementChanged;
  final List<WalletModel> cashWallets;
  final String? activeWalletId;
  final ValueChanged<String?> onPrimaryWalletChanged;
  final bool splitCashDeposit;
  final ValueChanged<bool> onSplitCashDepositChanged;
  final TextEditingController cashSetorCtrl;
  final String? activeCashWalletId;
  final ValueChanged<String?> onCashWalletChanged;
  final int gross;
  final int reimbursementDeduction;
  final int opsCost;
  final int netProfit;
  final int primaryPart;
  final int perHour;
  final int orderCount;
  final int perOrder;
  final VoidCallback onInputChanged;

  const OjolDepositSplitSection({
    super.key,
    required this.activePlatforms,
    required this.platformCtrls,
    required this.reimbursedTotal,
    required this.grossIncludesReimbursement,
    required this.onGrossIncludesReimbursementChanged,
    required this.cashWallets,
    required this.activeWalletId,
    required this.onPrimaryWalletChanged,
    required this.splitCashDeposit,
    required this.onSplitCashDepositChanged,
    required this.cashSetorCtrl,
    required this.activeCashWalletId,
    required this.onCashWalletChanged,
    required this.gross,
    required this.reimbursementDeduction,
    required this.opsCost,
    required this.netProfit,
    required this.primaryPart,
    required this.perHour,
    required this.orderCount,
    required this.perOrder,
    required this.onInputChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final isGrossEmpty = gross <= 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              tr.grossIncomeHeader,
              style: TextStyle(
                color: pal.textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: (isGrossEmpty ? pal.warning : pal.primary)
                    .withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: (isGrossEmpty ? pal.warning : pal.primary)
                      .withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                isGrossEmpty
                    ? (tr.isEn ? 'REQUIRED' : 'WAJIB DIISI')
                    : '✓ ${CurrencyFormatter.format(gross)}',
                style: TextStyle(
                  color: isGrossEmpty ? pal.warning : pal.primary,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...activePlatforms.map((platform) {
          final ctrl = platformCtrls[platform]!;
          final hasValue = ctrl.text.trim().isNotEmpty;
          final borderCol = isGrossEmpty
              ? pal.primary.withValues(alpha: 0.6)
              : pal.primary.withValues(alpha: 0.35);

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextField(
              controller: ctrl,
              scrollPadding: const EdgeInsets.only(bottom: 140),
              keyboardType: TextInputType.number,
              onChanged: (_) => onInputChanged(),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                ThousandsSeparatorFormatter(),
              ],
              style: TextStyle(
                color: pal.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
              decoration: InputDecoration(
                labelText: '$platform *',
                labelStyle: TextStyle(
                  color: pal.primary,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
                floatingLabelBehavior: FloatingLabelBehavior.always,
                hintText: reimbursedTotal > 0
                    ? (tr.isEn ? '0 (incl. toll)' : '0 (termasuk rembes)')
                    : '0',
                hintStyle: TextStyle(
                  color: pal.textSecondary.withValues(alpha: 0.45),
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
                prefixText: CurrencyFormatter.symbol,
                prefixStyle: TextStyle(
                  color: pal.primary,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
                suffixIcon: hasValue
                    ? IconButton(
                        icon: Icon(
                          Icons.cancel_rounded,
                          size: 18,
                          color: pal.textSecondary,
                        ),
                        onPressed: () {
                          ctrl.clear();
                          onInputChanged();
                        },
                      )
                    : Icon(
                        Icons.edit_rounded,
                        size: 16,
                        color: pal.primary.withValues(alpha: 0.75),
                      ),
                filled: true,
                fillColor: pal.primary.withValues(alpha: 0.05),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: borderCol, width: 1.4),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: pal.primary, width: 2.0),
                ),
              ),
            ),
          );
        }),
        if (reimbursedTotal > 0)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: pal.secondary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: pal.secondary.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr.isEn
                            ? 'Gross includes ${CurrencyFormatter.format(reimbursedTotal)} reimbursement'
                            : 'Pendapatan di atas sudah termasuk rembes ${CurrencyFormatter.format(reimbursedTotal)}',
                        style: TextStyle(
                          color: pal.textPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        tr.isEn
                            ? 'Deducts toll/parking refund so pure net profit stays accurate'
                            : 'Otomatis pisahkan uang ganti tol/parkir dari profit bersih',
                        style: TextStyle(
                          color: pal.textSecondary,
                          fontSize: 9.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  activeThumbColor: pal.secondary,
                  value: grossIncludesReimbursement,
                  onChanged: onGrossIncludesReimbursementChanged,
                ),
              ],
            ),
          ),
        if (cashWallets.isEmpty)
          Text(
            tr.emptyWallets,
            style: TextStyle(color: pal.danger, fontSize: 12),
          )
        else ...[
          AppDropdownField<String>(
            label: splitCashDeposit
                ? (tr.isEn
                    ? 'Non-Cash Wallet (${CurrencyFormatter.format(primaryPart)})'
                    : 'Dompet Non-Tunai (${CurrencyFormatter.format(primaryPart)})')
                : tr.depositToWalletLabel,
            value: activeWalletId,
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
            onChanged: onPrimaryWalletChanged,
          ),
          if (cashWallets.length > 1) ...[
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tr.isEn
                      ? 'Split Cash & Non-Cash Deposit'
                      : 'Pisah Setoran Tunai & Non-Tunai',
                  style: TextStyle(
                    color: pal.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Switch(
                  activeThumbColor: pal.primary,
                  value: splitCashDeposit,
                  onChanged: onSplitCashDepositChanged,
                ),
              ],
            ),
            if (splitCashDeposit) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: cashSetorCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => onInputChanged(),
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        ThousandsSeparatorFormatter(),
                      ],
                      style: TextStyle(
                        color: pal.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                      decoration: InputDecoration(
                        labelText: tr.isEn ? 'Cash Amount' : 'Nominal Tunai',
                        floatingLabelBehavior: FloatingLabelBehavior.always,
                        hintText: '0',
                        prefixText: CurrencyFormatter.symbol,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppDropdownField<String>(
                      label: tr.isEn ? 'Cash Wallet' : 'Dompet Tunai',
                      value: activeCashWalletId,
                      options: cashWallets
                          .map(
                            (w) => AppDropdownOption<String>(
                              value: w.id,
                              label: w.name,
                              leading: BrandLogoBadge(
                                config: CardBrandConfig.resolve(
                                  w.name,
                                  w.walletType,
                                ),
                                height: 18,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: onCashWalletChanged,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: pal.primary.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: pal.primary.withValues(alpha: 0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (gross > 0 && (opsCost > 0 || reimbursementDeduction > 0)) ...[
                Text(
                  '${CurrencyFormatter.format(gross)}${reimbursementDeduction > 0 ? ' - ${CurrencyFormatter.format(reimbursementDeduction)} rembes' : ''}${opsCost > 0 ? ' - ${CurrencyFormatter.format(opsCost)} ops' : ''}',
                  style: TextStyle(
                    color: pal.textSecondary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr.netProfitHeader,
                        style: TextStyle(
                          color: pal.textSecondary,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        CurrencyFormatter.format(netProfit),
                        style: TextStyle(
                          color: pal.primary,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        tr.avgPerHourHeader,
                        style: TextStyle(
                          color: pal.textSecondary,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${CurrencyFormatter.format(perHour)}/h',
                        style: TextStyle(
                          color: pal.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (orderCount > 0) ...[
                        const SizedBox(height: 2),
                        Text(
                          '${CurrencyFormatter.format(perOrder)}/order',
                          style: TextStyle(
                            color: pal.primary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}