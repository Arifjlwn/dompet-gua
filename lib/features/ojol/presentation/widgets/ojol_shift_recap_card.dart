import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../models/ojol_shift_model.dart';

class OjolShiftRecapCard extends ConsumerWidget {
  final DateTime shiftStart;
  final DateTime endDateTime;
  final String durationText;
  final bool isInvalidRange;
  final int modalTunai;
  final int modalAplikasi;
  final int remainingFloat;
  final int opsCost;
  final int reimbursedTotal;
  final List<ShiftExpense> expenses;
  final VoidCallback onPickEndDate;
  final VoidCallback onPickEndTime;
  final VoidCallback onAddExpense;
  final ValueChanged<int> onRemoveExpense;

  const OjolShiftRecapCard({
    super.key,
    required this.shiftStart,
    required this.endDateTime,
    required this.durationText,
    required this.isInvalidRange,
    required this.modalTunai,
    required this.modalAplikasi,
    required this.remainingFloat,
    required this.opsCost,
    required this.reimbursedTotal,
    required this.expenses,
    required this.onPickEndDate,
    required this.onPickEndTime,
    required this.onAddExpense,
    required this.onRemoveExpense,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final dtFmt = DateFormat('dd MMM, HH:mm');
    final totalModal = modalTunai + modalAplikasi;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isInvalidRange ? pal.danger : pal.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${dtFmt.format(shiftStart)} – ${dtFmt.format(endDateTime)} ($durationText)',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12,
              color: isInvalidRange ? pal.danger : pal.primary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: pal.textPrimary,
                    side: BorderSide(color: pal.border),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                  ),
                  onPressed: onPickEndDate,
                  icon: const Icon(Icons.calendar_today_rounded, size: 13),
                  label: Text(
                    tr.changeDateBtn,
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: pal.textPrimary,
                    side: BorderSide(color: pal.border),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                  ),
                  onPressed: onPickEndTime,
                  icon: const Icon(Icons.access_time_rounded, size: 13),
                  label: Text(
                    tr.changeTimeBtn,
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              ),
            ],
          ),
          if (isInvalidRange) ...[
            const SizedBox(height: 6),
            Text(
              tr.invalidTimeRangeMsg,
              style: TextStyle(color: pal.danger, fontSize: 11),
            ),
          ],
          Divider(color: pal.border, height: 18),
          _rekapRow(
            pal,
            '${tr.isEn ? 'Cash Float' : 'Modal Tunai'} (${tr.isEn ? 'Left' : 'Sisa'}: ${CurrencyFormatter.format(remainingFloat)})',
            CurrencyFormatter.format(modalTunai),
          ),
          _rekapRow(
            pal,
            tr.isEn ? 'Driver App Credit' : 'Modal di Aplikasi',
            CurrencyFormatter.format(modalAplikasi),
            valueColor: pal.secondary,
          ),
          _rekapRow(
            pal,
            tr.isEn ? 'Total Starting Capital' : 'Total Modal Awal',
            CurrencyFormatter.format(totalModal),
          ),
          Divider(color: pal.border, height: 14),
          _rekapRow(
            pal,
            tr.opsCostLabel,
            '- ${CurrencyFormatter.format(opsCost)}',
            valueColor: opsCost > 0 ? pal.danger : pal.textSecondary,
          ),
          _rekapRow(
            pal,
            tr.reimbursedLabel,
            CurrencyFormatter.format(reimbursedTotal),
            valueColor: reimbursedTotal > 0 ? pal.secondary : pal.textSecondary,
          ),
          Divider(color: pal.border, height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                tr.isEn ? 'EXPENSE ITEMS' : 'RINCIAN BIAYA SHIFT',
                style: TextStyle(
                  color: pal.textSecondary,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
              InkWell(
                onTap: onAddExpense,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: pal.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: pal.primary.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    tr.isEn ? '+ Add Cost' : '+ Tambah Biaya',
                    style: TextStyle(
                      color: pal.primary,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (expenses.isEmpty) ...[
            const SizedBox(height: 6),
            Text(
              tr.isEn
                  ? 'No fuel, toll, parking, or meal expenses logged.'
                  : 'Belum ada biaya bensin, tol, parkir, atau makan.',
              style: TextStyle(color: pal.textSecondary, fontSize: 11),
            ),
          ] else ...[
            const SizedBox(height: 8),
            ...expenses.asMap().entries.map((entry) {
              final idx = entry.key;
              final item = entry.value;
              final badgeLabel = item.walletName != null
                  ? '${item.walletName}${item.deductWallet ? ' • Potong' : ' • NFC'}'
                  : (tr.isEn ? 'Cash' : 'Tunai');

              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: pal.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: pal.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.category,
                            style: TextStyle(
                              color: pal.textPrimary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$badgeLabel${item.reimbursed ? ' • Rembes' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: pal.textSecondary,
                              fontSize: 9.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      CurrencyFormatter.format(item.amount),
                      style: TextStyle(
                        color: item.reimbursed ? pal.secondary : pal.danger,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 6),
                    InkWell(
                      onTap: () => onRemoveExpense(idx),
                      child: Icon(
                        Icons.close_rounded,
                        size: 15,
                        color: pal.textSecondary,
                      ),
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

  Widget _rekapRow(
    AppPalette pal,
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: pal.textSecondary, fontSize: 12),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? pal.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}