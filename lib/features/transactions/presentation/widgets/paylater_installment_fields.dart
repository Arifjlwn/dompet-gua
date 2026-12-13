import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_formatter.dart';
import '../../../wallets/models/wallet_model.dart';

class PayLaterInstallmentFields extends ConsumerWidget {
  final WalletModel wallet;
  final int totalAmount;
  final int selectedTenor;
  final ValueChanged<int> onTenorChanged;
  final bool startNextMonth;
  final ValueChanged<bool> onStartNextMonthChanged;
  final TextEditingController customMonthlyController;

  const PayLaterInstallmentFields({
    super.key,
    required this.wallet,
    required this.totalAmount,
    required this.selectedTenor,
    required this.onTenorChanged,
    required this.startNextMonth,
    required this.onStartNextMonthChanged,
    required this.customMonthlyController,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);

    final customMonthly =
        ThousandsSeparatorFormatter.parseNumber(customMonthlyController.text);
    final autoMonthly =
        totalAmount > 0 ? (totalAmount / selectedTenor).ceil() : 0;
    final effectiveMonthly = customMonthly > 0 ? customMonthly : autoMonthly;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: pal.warning.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                tr.isEn ? 'PAYLATER INSTALLMENT' : 'CICILAN PAYLATER',
                style: TextStyle(
                  color: pal.warning,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: pal.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  tr.isEn ? 'Auto-sync to Bills' : 'Auto masuk Cicilan',
                  style: TextStyle(
                    color: pal.primary,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [1, 3, 6, 12].map((t) {
              final active = selectedTenor == t;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: t == 12 ? 0 : 6),
                  child: InkWell(
                    onTap: () => onTenorChanged(t),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: active
                            ? pal.warning.withValues(alpha: 0.2)
                            : pal.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: active ? pal.warning : pal.border,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${t}x',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: active ? pal.warning : pal.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                tr.firstBillStartHeader,
                style: TextStyle(
                  color: pal.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Row(
                children: [
                  _pill(
                    pal: pal,
                    label: tr.thisMonthLabel,
                    active: !startNextMonth,
                    onTap: () => onStartNextMonthChanged(false),
                  ),
                  const SizedBox(width: 6),
                  _pill(
                    pal: pal,
                    label: tr.nextMonthLabel,
                    active: startNextMonth,
                    onTap: () => onStartNextMonthChanged(true),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: customMonthlyController,
            scrollPadding: const EdgeInsets.only(bottom: 140),
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              ThousandsSeparatorFormatter(),
            ],
            style: TextStyle(
              color: pal.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
            decoration: InputDecoration(
              isDense: true,
              labelText: tr.isEn
                  ? 'Monthly Bill (optional if with fee/interest)'
                  : 'Cicilan / bulan (opsional jika ada bunga)',
              hintText: autoMonthly > 0
                  ? ThousandsSeparatorFormatter.formatNumber(autoMonthly)
                  : '0',
              prefixText: CurrencyFormatter.symbol,
            ),
          ),
          if (effectiveMonthly > 0) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${selectedTenor}x ${CurrencyFormatter.format(effectiveMonthly)}/bln',
                  style: TextStyle(
                    color: pal.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  tr.isEn
                      ? 'Due day ${wallet.dueDay}'
                      : 'Tempo tgl ${wallet.dueDay}',
                  style: TextStyle(
                    color: pal.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _pill({
    required AppPalette pal,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: active ? pal.primary.withValues(alpha: 0.18) : pal.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? pal.primary : pal.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: active ? pal.primary : pal.textSecondary,
          ),
        ),
      ),
    );
  }
}