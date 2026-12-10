import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_svg_icon.dart';
import '../../settings/providers/settings_provider.dart';
import '../../transactions/providers/transaction_provider.dart';

class OjolScreen extends ConsumerWidget {
  const OjolScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txAsync = ref.watch(transactionsProvider);
    final settings = ref.watch(settingsProvider).valueOrNull;
    final dateFmt = DateFormat('dd MMM, HH:mm');

    return txAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Gagal memuat data ojol: $e')),
      data: (allTx) {
        final ojolList = allTx.where((t) => t.type == 'side_income').toList();
        final totalOjol = ojolList.fold<int>(0, (sum, t) => sum + t.amount);
        final divider = settings?.weeklyDivider ?? 4;
        final pct = settings?.sideIncomeTargetPct ?? 30;

        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(transactionsProvider),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const AppSvgIcon(AppIcons.bike, size: 20, color: AppColors.primary),
                        const SizedBox(width: 8),
                        const Text('TOTAL PENDAPATAN OJOL',
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 11, letterSpacing: 1.1)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      CurrencyFormatter.format(totalOjol),
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.primary),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Aturan Aktif: Target ${pct.toStringAsFixed(0)}% cicilan dibagi $divider minggu',
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text('RIWAYAT TARIKAN',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              if (ojolList.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Text(
                    'Belum ada catatan ojol. Tekan tombol + di bawah lalu pilih tab Ojol.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  ),
                )
              else
                ...ojolList.map((t) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(t.note, style: const TextStyle(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 4),
                              Text(dateFmt.format(t.createdAt.toLocal()),
                                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                            ],
                          ),
                          Text(
                            '+ ${CurrencyFormatter.format(t.amount)}',
                            style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700),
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