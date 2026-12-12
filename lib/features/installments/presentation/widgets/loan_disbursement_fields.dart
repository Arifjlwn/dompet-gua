import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_formatter.dart';
import '../../../wallets/models/wallet_model.dart';

typedef WalletList = List<WalletModel>;

class LoanDisbursementFields extends StatelessWidget {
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

  InputDecoration _dec(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppColors.surfaceLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.secondary.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'DETAIL PENCAIRAN DANA HARI INI',
            style: TextStyle(
              color: AppColors.secondary,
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
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            decoration: _dec('Dana Cair Bersih Masuk Rekening (Rp)').copyWith(
              prefixText: 'Rp ',
              prefixStyle: const TextStyle(
                color: AppColors.secondary,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (cashWallets.isEmpty)
            const Text(
              'Buat rekening bank / e-wallet dulu di Beranda.',
              style: TextStyle(color: AppColors.danger, fontSize: 12),
            )
          else
            DropdownButtonFormField<String>(
              initialValue: selectedTargetWalletId,
              isExpanded: true,
              dropdownColor: AppColors.surface,
              decoration: _dec('Masuk ke Rekening / E-Wallet'),
              items: cashWallets
                  .map((w) => DropdownMenuItem(
                        value: w.id,
                        child: Text(
                          '${w.name} (${CurrencyFormatter.format(w.balance)})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ))
                  .toList(),
              onChanged: onTargetWalletChanged,
            ),
          if (creditWallets.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Potong Limit Kartu Pinjaman',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
                Switch(
                  activeThumbColor: AppColors.primary,
                  value: deductCreditLimit,
                  onChanged: onDeductCreditChanged,
                ),
              ],
            ),
            if (deductCreditLimit)
              DropdownButtonFormField<String>(
                initialValue: selectedCreditWalletId,
                isExpanded: true,
                dropdownColor: AppColors.surface,
                decoration: _dec('Akun Limit Pinjaman'),
                items: creditWallets
                    .map((w) => DropdownMenuItem(
                          value: w.id,
                          child: Text(
                            '${w.name} (Sisa: ${CurrencyFormatter.format(w.balance)})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ))
                    .toList(),
                onChanged: onCreditWalletChanged,
              ),
          ],
        ],
      ),
    );
  }
}