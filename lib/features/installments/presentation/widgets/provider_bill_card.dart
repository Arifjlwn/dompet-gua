import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/card_brand_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../models/installment_model.dart';

class ProviderBillCard extends StatelessWidget {
  final String providerName;
  final ScheduleList schedules;
  final bool isExpanded;
  final VoidCallback onToggleExpand;
  final ValueChanged<MonthlyBillBatch> onPayBatch;
  final void Function(String contractId, String title) onDeleteContract;

  const ProviderBillCard({
    super.key,
    required this.providerName,
    required this.schedules,
    required this.isExpanded,
    required this.onToggleExpand,
    required this.onPayBatch,
    required this.onDeleteContract,
  });

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd MMM yyyy');
    final unpaidList = schedules.where((s) => s.status != 'paid').toList();
    final paidCount = schedules.length - unpaidList.length;
    final providerRemaining =
        unpaidList.fold<int>(0, (s, e) => s + e.amountDue);
    final isLoan = schedules.any((s) => s.isLoan);

    final batches =
        MonthlyBillBatch.groupUnpaidByMonth(providerName, unpaidList);
    final nextBatch = batches.isNotEmpty ? batches.first : null;

    final contractsMap = ScheduleMap();
    for (final s in schedules) {
      contractsMap.putIfAbsent(s.contractId, () => []).add(s);
    }

    final brandCfg = CardBrandConfig.resolve(providerName, 'credit');
    final providerProgress = schedules.isEmpty
        ? 1.0
        : (paidCount / schedules.length).clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Row(
                  children: [
                    BrandLogoBadge(config: brandCfg, height: 24),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        providerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: (isLoan ? AppColors.secondary : AppColors.primary)
                          .withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      isLoan ? 'PINJAMAN' : 'PAYLATER',
                      style: TextStyle(
                        color:
                            isLoan ? AppColors.secondary : AppColors.primary,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      '${contractsMap.length} kontrak',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Sisa Tagihan: ${CurrencyFormatter.format(providerRemaining)}',
                style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600),
              ),
              Text(
                '$paidCount/${schedules.length}x',
                style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: providerProgress,
              minHeight: 6,
              backgroundColor: AppColors.surfaceLight,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppColors.secondary),
            ),
          ),
          if (nextBatch != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nextBatch.items.length > 1
                              ? 'Tagihan Gabungan (${nextBatch.items.length} cicilan)'
                              : 'Tagihan Ke-${nextBatch.items.first.installmentNo}/${nextBatch.items.first.totalTenor}',
                          style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w700,
                              fontSize: 11),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          CurrencyFormatter.format(nextBatch.totalAmount),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Jatuh tempo ${fmt.format(nextBatch.dueDate)}',
                          style: const TextStyle(
                              color: AppColors.warning,
                              fontSize: 11,
                              fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.background,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => onPayBatch(nextBatch),
                    child: const Text('Bayar',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 12)),
                  ),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 10),
            const Text(
              'Seluruh tagihan penyedia ini sudah 100% LUNAS!',
              style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                  fontSize: 12),
            ),
          ],
          const SizedBox(height: 10),
          InkWell(
            onTap: onToggleExpand,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    isExpanded
                        ? 'Sembunyikan Rincian'
                        : 'Lihat Jadwal Pembayaran & ${contractsMap.length} Kontrak',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) ...[
            const Divider(color: AppColors.border, height: 18),
            if (batches.length > 1) ...[
              const Text(
                'JADWAL PEMBAYARAN GABUNGAN',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 6),
              ...batches.map((b) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${fmt.format(b.dueDate)} (${b.items.length}x)',
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 12),
                        ),
                        Row(
                          children: [
                            Text(
                              CurrencyFormatter.format(b.totalAmount),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: () => onPayBatch(b),
                              child: const Text(
                                'Bayar',
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )),
              const SizedBox(height: 8),
            ],
            const Text(
              'RINCIAN KONTRAK BERJALAN',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 6),
            ...contractsMap.entries.map((cEntry) {
              final cList = cEntry.value;
              final first = cList.first;
              final cPaid = cList.where((s) => s.status == 'paid').length;
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            first.contractTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${CurrencyFormatter.format(first.amountDue)}/bln • Sisa ${cList.length - cPaid}x (Tenor ${first.totalTenor} bln)',
                            style: const TextStyle(
                                color: AppColors.textSecondary, fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: AppColors.danger, size: 18),
                      onPressed: () => onDeleteContract(
                          first.contractId, first.contractTitle),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}