import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../models/installment_model.dart';
import '../providers/installment_provider.dart';
import 'add_installment_sheet.dart';

class InstallmentsScreen extends ConsumerWidget {
  const InstallmentsScreen({super.key});

  void _openAdd(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const AddInstallmentSheet(),
    );
  }

  Future<void> _confirmPay(
    BuildContext context,
    WidgetRef ref,
    InstallmentScheduleModel item,
  ) async {
    final wallets = ref.read(walletsProvider).valueOrNull ?? [];
    if (wallets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Buat minimal 1 dompet dulu di Beranda')),
      );
      return;
    }

    String selectedId = wallets.first.id;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Bayar ${item.title}'),
        content: StatefulBuilder(
          builder: (_, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tagihan ke-${item.installmentNo}: ${CurrencyFormatter.format(item.amountDue)}'),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: selectedId,
                dropdownColor: AppColors.surfaceLight,
                items: wallets
                    .map((w) => DropdownMenuItem(value: w.id, child: Text(w.name)))
                    .toList(),
                onChanged: (v) => setState(() => selectedId = v ?? selectedId),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.background,
            ),
            onPressed: () async {
              final wallet = wallets.firstWhere((w) => w.id == selectedId);
              Navigator.pop(ctx);
              await ref.read(installmentsProvider.notifier).payInstallment(
                    item: item,
                    walletId: wallet.id,
                    currentWalletBalance: wallet.balance,
                  );
            },
            child: const Text('Konfirmasi Bayar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncList = ref.watch(installmentsProvider);
    final fmt = DateFormat('dd MMM yyyy');

    return asyncList.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Gagal memuat cicilan: $e')),
      data: (list) {
        final unpaid = list.where((e) => e.status == 'unpaid').toList();
        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(installmentsProvider),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('TAGIHAN BELUM LUNAS',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w700)),
                  TextButton(
                    onPressed: () => _openAdd(context),
                    child: const Text('+ Kontrak Baru', style: TextStyle(color: AppColors.primary)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (unpaid.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Text(
                    'Tidak ada cicilan tertunggak. Ketuk + Kontrak Baru untuk menambah.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  ),
                )
              else
                ...unpaid.map((item) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${item.title} (${item.installmentNo}/${item.totalTenor})',
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                                const SizedBox(height: 4),
                                Text('Jatuh tempo: ${fmt.format(item.dueDate)}',
                                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                                const SizedBox(height: 6),
                                Text(CurrencyFormatter.format(item.amountDue),
                                    style: const TextStyle(color: AppColors.warning, fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.background,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: () => _confirmPay(context, ref, item),
                            child: const Text('Bayar', style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                    )),
            ],
          ),
        );
      },
    );
  }
}