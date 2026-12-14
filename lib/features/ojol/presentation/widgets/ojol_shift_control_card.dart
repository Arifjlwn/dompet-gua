import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/providers/custom_presets_provider.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../transactions/presentation/sheets/add_transaction_sheet.dart';
import '../../controllers/ojol_shift_controller.dart';
import '../sheets/ojol_add_expense_sheet.dart';
import '../sheets/ojol_finish_shift_sheet.dart';
import '../sheets/ojol_start_shift_sheet.dart';

class OjolShiftControlCard extends ConsumerWidget {
  const OjolShiftControlCard({super.key});

  Future<void> _startShift(BuildContext context, WidgetRef ref) async {
    final presets = ref.read(customPresetsProvider);
    final res = await showStartShiftSheet(
      context,
      customPlatforms: presets.ojolPlatforms,
      onAddCustomPlatform: (name) =>
          ref.read(customPresetsProvider.notifier).addOjolPlatform(name),
    );
    if (res == null) return;
    HapticFeedback.mediumImpact();
    await ref.read(ojolShiftProvider.notifier).startShift(
          startTime: res.startTime,
          modalTunai: res.modalTunai,
          modalAplikasi: res.modalAplikasi,
          activePlatforms: res.activePlatforms,
        );
  }

  void _openQuickOjolBonus(BuildContext context) {
    HapticFeedback.lightImpact();
    final pal = context.colors;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: pal.surface,
      constraints: const BoxConstraints(maxWidth: 430),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const AddTransactionSheet(ojolQuickMode: true),
    );
  }

  Future<void> _addExpense(
    BuildContext context,
    WidgetRef ref,
    String category,
  ) async {
    final exp = await showAddShiftExpenseSheet(context, category);
    if (exp == null) return;
    HapticFeedback.selectionClick();
    await ref.read(ojolShiftProvider.notifier).addExpense(exp);
  }

  void _finishShift(
    BuildContext context,
    WidgetRef ref,
    OjolShiftState shift,
  ) {
    final pal = context.colors;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: pal.surface,
      constraints: const BoxConstraints(maxWidth: 430),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => OjolFinishShiftSheet(
        shiftStart: shift.shiftStart ?? DateTime.now(),
        modalTunai: shift.modalTunai,
        modalAplikasi: shift.modalAplikasi,
        activePlatforms: shift.activePlatforms,
        onSaved: () => ref.read(ojolShiftProvider.notifier).endOrCancelShift(),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final shift = ref.watch(ojolShiftProvider);
    final ctrl = ref.read(ojolShiftProvider.notifier);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: shift.isActive ? pal.primary : pal.border,
          width: shift.isActive ? 1.4 : 1.0,
        ),
        boxShadow: pal.cardShadow,
      ),
      child: !shift.isActive
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(LucideIcons.bike, size: 15, color: pal.primary),
                    const SizedBox(width: 7),
                    Text(
                      tr.shiftModeHeader,
                      style: TextStyle(
                        color: pal.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  tr.shiftModeDesc,
                  style: TextStyle(color: pal.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: pal.primary,
                      foregroundColor: const Color(0xFF090D16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => _startShift(context, ref),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(
                      tr.startShiftBtn,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 40,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: pal.primary,
                      side: BorderSide(
                        color: pal.primary.withValues(alpha: 0.4),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => _openQuickOjolBonus(context),
                    icon: const Icon(LucideIcons.zap, size: 15),
                    label: Text(
                      tr.isEn
                          ? 'Quick Log Bonus / Tips (No Shift)'
                          : 'Catat Insentif / Tips (Tanpa Shift)',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: pal.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              '${shift.activePlatforms.join(' + ')} • ${DateFormat('dd MMM, HH:mm').format(shift.shiftStart!)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: pal.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: pal.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Iconsax.clock, size: 11, color: pal.primary),
                          const SizedBox(width: 4),
                          Text(
                            shift.elapsedLabel,
                            style: TextStyle(
                              color: pal.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: pal.surfaceLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: pal.border),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _modalMiniBox(
                              pal: pal,
                              label: tr.isEn
                                  ? 'Cash Float (Left)'
                                  : 'Modal Tunai (Sisa)',
                              value: CurrencyFormatter.format(
                                  shift.remainingCashFloat),
                              sub:
                                  '${tr.isEn ? 'Init' : 'Awal'}: ${CurrencyFormatter.format(shift.modalTunai)}',
                              valueColor: pal.textPrimary,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 28,
                            margin: const EdgeInsets.symmetric(horizontal: 8),
                            color: pal.border,
                          ),
                          Expanded(
                            child: _modalMiniBox(
                              pal: pal,
                              label: tr.isEn
                                  ? 'Driver App Credit'
                                  : 'Modal di Aplikasi',
                              value: CurrencyFormatter.format(
                                  shift.modalAplikasi),
                              sub:
                                  '${tr.isEn ? 'Ops' : 'Biaya Ops'}: -${CurrencyFormatter.format(shift.totalOpsExpense)}',
                              valueColor: pal.secondary,
                            ),
                          ),
                        ],
                      ),
                      Divider(color: pal.border, height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            tr.isEn ? 'Completed Trips' : 'Jumlah Orderan',
                            style: TextStyle(
                              color: pal.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (shift.orderCount > 0)
                                InkWell(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    ctrl.decrementOrder();
                                  },
                                  borderRadius: BorderRadius.circular(8),
                                  child: Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: Icon(
                                      Icons.remove_circle_outline_rounded,
                                      size: 16,
                                      color: pal.textSecondary,
                                    ),
                                  ),
                                ),
                              const SizedBox(width: 4),
                              InkWell(
                                onTap: () {
                                  HapticFeedback.lightImpact();
                                  ctrl.incrementOrder();
                                },
                                borderRadius: BorderRadius.circular(9),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: pal.primary.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(9),
                                    border: Border.all(
                                      color: pal.primary.withValues(alpha: 0.45),
                                    ),
                                  ),
                                  child: Text(
                                    '+1 Order (${shift.orderCount})',
                                    style: TextStyle(
                                      color: pal.primary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _quickExpenseBtn(
                      context,
                      ref,
                      'Bensin',
                      'Bensin',
                      LucideIcons.fuel,
                    ),
                    const SizedBox(width: 6),
                    _quickExpenseBtn(
                      context,
                      ref,
                      'Tol',
                      'Tol',
                      LucideIcons.nfc,
                    ),
                    const SizedBox(width: 6),
                    _quickExpenseBtn(
                      context,
                      ref,
                      'Parkir',
                      'Parkir',
                      Icons.local_parking_rounded,
                    ),
                    const SizedBox(width: 6),
                    _quickExpenseBtn(
                      context,
                      ref,
                      'Makan',
                      'Makan / Minum',
                      LucideIcons.utensils,
                    ),
                  ],
                ),
                if (shift.expenses.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  ...shift.expenses.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final item = entry.value;
                    final sourceTag = item.walletName != null
                        ? ' • ${item.walletName}${item.deductWallet ? '' : ' (NFC)'}'
                        : '';
                    return Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: pal.surfaceLight,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: pal.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${item.category} • ${DateFormat('HH:mm').format(item.time)}$sourceTag',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: pal.textPrimary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            CurrencyFormatter.format(item.amount),
                            style: TextStyle(
                              color:
                                  item.reimbursed ? pal.secondary : pal.danger,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 4),
                          InkWell(
                            onTap: () => ctrl.removeExpenseAt(idx),
                            child: Icon(
                              LucideIcons.x,
                              size: 15,
                              color: pal.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: pal.danger,
                          side: BorderSide(color: pal.danger),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => ctrl.endOrCancelShift(),
                        child: Text(tr.cancel),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: pal.primary,
                          foregroundColor: const Color(0xFF090D16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => _finishShift(context, ref, shift),
                        icon: const Icon(Icons.stop_circle_rounded, size: 18),
                        label: Text(
                          tr.stopShiftBtn,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _modalMiniBox({
    required AppPalette pal,
    required String label,
    required String value,
    required String sub,
    required Color valueColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: pal.textSecondary, fontSize: 9.5),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 1),
        Text(
          sub,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: pal.textSecondary, fontSize: 9),
        ),
      ],
    );
  }

  Widget _quickExpenseBtn(
    BuildContext context,
    WidgetRef ref,
    String chipLabel,
    String dialogCategory,
    IconData icon,
  ) {
    final pal = context.colors;
    return Expanded(
      child: InkWell(
        onTap: () => _addExpense(context, ref, dialogCategory),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          decoration: BoxDecoration(
            color: pal.surfaceLight,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: pal.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 13, color: pal.primary),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  chipLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: pal.textPrimary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}