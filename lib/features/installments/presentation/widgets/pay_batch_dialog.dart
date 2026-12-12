import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../wallets/models/wallet_model.dart';
import '../../../wallets/providers/wallet_provider.dart';
import '../../models/installment_model.dart';
import '../../providers/installment_provider.dart';

Future<void> showPayBatchDialog({
  required BuildContext context,
  required WidgetRef ref,
  required MonthlyBillBatch batch,
}) async {
  final totalBill = batch.totalAmount;
  final allWallets = ref.read(walletsProvider).valueOrNull ?? [];
  final cashWallets = allWallets.where((w) => !w.isCredit).toList();
  final creditWallets = allWallets.where((w) => w.isCredit).toList();

  final enoughWallet = cashWallets.where((w) => w.balance >= totalBill);
  String? selectedWalletId = enoughWallet.isNotEmpty
      ? enoughWallet.first.id
      : (cashWallets.isNotEmpty ? cashWallets.first.id : null);
  bool deductWallet = cashWallets.isNotEmpty;

  final providerLower = batch.providerName.toLowerCase();
  WalletModel? matchedCredit;
  for (final c in creditWallets) {
    final cLower = c.name.toLowerCase();
    if (providerLower.contains(cLower) || cLower.contains(providerLower)) {
      matchedCredit = c;
      break;
    }
  }
  String? selectedCreditId = matchedCredit?.id ??
      (creditWallets.isNotEmpty ? creditWallets.first.id : null);
  bool restoreLimit = matchedCredit != null;

  bool processing = false;
  String? dialogError;
  final fmt = DateFormat('dd MMM yyyy');

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDlgState) {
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
          backgroundColor: AppColors.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Text(
            batch.items.length > 1
                ? 'Bayar Gabungan ${batch.providerName}'
                : 'Bayar ${batch.items.first.contractTitle} (${batch.items.first.installmentNo}/${batch.items.first.totalTenor})',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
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
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        batch.items.length > 1
                            ? 'Total Tagihan Jatuh Tempo ${fmt.format(batch.dueDate)} (${batch.items.length} cicilan)'
                            : 'Jatuh Tempo ${fmt.format(batch.dueDate)}',
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 11),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        CurrencyFormatter.format(totalBill),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (batch.items.length > 1) ...[
                        const Divider(color: AppColors.border, height: 16),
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
                                      style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 11),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    CurrencyFormatter.format(sub.amountDue),
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700),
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
                      const Expanded(
                        child: Text(
                          'Potong Saldo Rekening / E-Wallet',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                      Switch(
                        activeThumbColor: AppColors.primary,
                        value: deductWallet,
                        onChanged: (v) => setDlgState(() => deductWallet = v),
                      ),
                    ],
                  ),
                  if (deductWallet) ...[
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: selectedWalletId,
                      isExpanded: true,
                      dropdownColor: AppColors.surfaceLight,
                      decoration: InputDecoration(
                        labelText: 'Sumber Dana',
                        filled: true,
                        fillColor: AppColors.surfaceLight,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                      ),
                      items: cashWallets
                          .map((w) => DropdownMenuItem(
                                value: w.id,
                                child: Text(
                                  '${w.name} (${CurrencyFormatter.format(w.balance)})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ))
                          .toList(),
                      onChanged: (v) =>
                          setDlgState(() => selectedWalletId = v),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: (isInsufficient
                                ? AppColors.danger
                                : AppColors.secondary)
                            .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isInsufficient
                              ? AppColors.danger
                              : AppColors.secondary.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        isInsufficient
                            ? 'Saldo ${selectedWallet.name} kurang (${CurrencyFormatter.format(selectedWallet.balance)}).'
                            : 'Sisa saldo ${selectedWallet!.name} setelah bayar: ${CurrencyFormatter.format(remainingAfterPay)}',
                        style: TextStyle(
                          color: isInsufficient
                              ? AppColors.danger
                              : AppColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
                if (creditWallets.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Pulihkan Limit Kredit / Pinjaman',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                      Switch(
                        activeThumbColor: AppColors.primary,
                        value: restoreLimit,
                        onChanged: (v) => setDlgState(() => restoreLimit = v),
                      ),
                    ],
                  ),
                  if (restoreLimit) ...[
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: selectedCreditId,
                      isExpanded: true,
                      dropdownColor: AppColors.surfaceLight,
                      decoration: InputDecoration(
                        labelText: 'Akun Kredit / Pinjaman',
                        filled: true,
                        fillColor: AppColors.surfaceLight,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                      ),
                      items: creditWallets
                          .map((w) => DropdownMenuItem(
                                value: w.id,
                                child: Text(
                                  '${w.name} (Sisa: ${CurrencyFormatter.format(w.balance)})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ))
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
                    style:
                        const TextStyle(color: AppColors.danger, fontSize: 11),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: processing ? null : () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.background,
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
                          dialogError = 'Gagal memproses pembayaran: $e';
                        });
                      }
                    },
              child: Text(
                processing ? 'Memproses...' : 'Konfirmasi Bayar',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        );
      },
    ),
  );
}