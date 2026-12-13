import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_formatter.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../transactions/presentation/widgets/tx_datetime_selector.dart';
import '../../models/ojol_shift_model.dart';

Future<StartShiftResult?> showStartShiftDialog(
  BuildContext context, {
  List<String> customPlatforms = const [],
  Future<void> Function(String name)? onAddCustomPlatform,
}) async {
  final tr = ProviderScope.containerOf(context, listen: false)
      .read(appStringsProvider);
  final modalCtrl = TextEditingController(text: '100.000');
  DateTime selectedDate = DateTime.now();
  TimeOfDay selectedTime = TimeOfDay.now();
  final List<String> allPlatforms =
      {...kOjolPlatforms, ...customPlatforms}.toList();
  final Set<String> selectedPlatforms = {allPlatforms.first};
  final dateFmt = DateFormat('dd MMM yyyy');

  return showDialog<StartShiftResult>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDlgState) {
        final pal = ctx.colors;
        return AlertDialog(
          backgroundColor: pal.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Text(tr.startShiftDialogTitle,
              style: TextStyle(
                  color: pal.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w800)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr.activePlatformsHeader,
                    style: TextStyle(
                        color: pal.textSecondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ...allPlatforms.map((platform) {
                      final active = selectedPlatforms.contains(platform);
                      return FilterChip(
                        label: Text(platform,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: active ? pal.primary : pal.textPrimary,
                            )),
                        selected: active,
                        selectedColor: pal.primary.withValues(alpha: 0.18),
                        backgroundColor: pal.surfaceLight,
                        checkmarkColor: pal.primary,
                        side: BorderSide(
                          color: active ? pal.primary : pal.border,
                        ),
                        onSelected: (val) {
                          setDlgState(() {
                            if (val) {
                              selectedPlatforms.add(platform);
                            } else if (selectedPlatforms.length > 1) {
                              selectedPlatforms.remove(platform);
                            }
                          });
                        },
                      );
                    }),
                    ActionChip(
                      label: Text(tr.addAccountChip,
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: pal.primary)),
                      backgroundColor: pal.primary.withValues(alpha: 0.12),
                      side: BorderSide(color: pal.primary),
                      onPressed: () async {
                        final ctrl = TextEditingController();
                        final added = await showDialog<String>(
                          context: ctx,
                          builder: (c2) => AlertDialog(
                            backgroundColor: pal.surface,
                            title: Text(tr.addOjolAccountTitle,
                                style: TextStyle(
                                    color: pal.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800)),
                            content: TextField(
                              controller: ctrl,
                              autofocus: true,
                              textCapitalization: TextCapitalization.words,
                              style: TextStyle(color: pal.textPrimary),
                              decoration: const InputDecoration(
                                hintText: 'Lalamove, ShopeeFood',
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(c2),
                                child: Text(tr.cancel),
                              ),
                              ElevatedButton(
                                onPressed: () =>
                                    Navigator.pop(c2, ctrl.text.trim()),
                                child: Text(tr.save),
                              ),
                            ],
                          ),
                        );
                        ctrl.dispose();
                        if (added != null && added.isNotEmpty) {
                          if (onAddCustomPlatform != null) {
                            await onAddCustomPlatform(added);
                          }
                          setDlgState(() {
                            if (!allPlatforms.contains(added)) {
                              allPlatforms.add(added);
                            }
                            selectedPlatforms.add(added);
                          });
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: pal.surfaceLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: pal.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr.shiftStartTimeHeader,
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: pal.textSecondary,
                              letterSpacing: 0.8)),
                      const SizedBox(height: 4),
                      Text(
                        '${dateFmt.format(selectedDate)} • ${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: pal.primary),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: pal.textPrimary,
                                side: BorderSide(color: pal.border),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 6),
                              ),
                              onPressed: () async {
                                final picked = await showDatePicker(
                                  context: ctx,
                                  initialDate: selectedDate,
                                  firstDate: DateTime.now()
                                      .subtract(const Duration(days: 30)),
                                  lastDate: DateTime.now()
                                      .add(const Duration(days: 1)),
                                );
                                if (picked != null) {
                                  setDlgState(() => selectedDate = picked);
                                }
                              },
                              icon: const Icon(Icons.calendar_today_rounded,
                                  size: 14),
                              label: Text(tr.changeDateBtn,
                                  style: const TextStyle(fontSize: 11)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: pal.textPrimary,
                                side: BorderSide(color: pal.border),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 6),
                              ),
                              onPressed: () async {
                                final base = DateTime(
                                  selectedDate.year,
                                  selectedDate.month,
                                  selectedDate.day,
                                  selectedTime.hour,
                                  selectedTime.minute,
                                );
                                final picked =
                                    await TxDateTimeSelector.pickTime24h(
                                  ctx,
                                  base,
                                );
                                if (picked != null) {
                                  setDlgState(() => selectedTime = picked);
                                }
                              },
                              icon: const Icon(Icons.access_time_rounded,
                                  size: 14),
                              label: Text(tr.changeTimeBtn,
                                  style: const TextStyle(fontSize: 11)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: modalCtrl,
                  scrollPadding: const EdgeInsets.only(bottom: 120),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    ThousandsSeparatorFormatter(),
                  ],
                  style: TextStyle(
                      color: pal.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800),
                  decoration: InputDecoration(
                    labelText: tr.startingCapitalLabel,
                    prefixText: CurrencyFormatter.symbol,
                    prefixStyle: TextStyle(
                        color: pal.primary, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(tr.cancel),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: pal.primary,
                foregroundColor: const Color(0xFF090D16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                final startDt = DateTime(
                  selectedDate.year,
                  selectedDate.month,
                  selectedDate.day,
                  selectedTime.hour,
                  selectedTime.minute,
                );
                Navigator.pop(
                  ctx,
                  StartShiftResult(
                    startTime: startDt,
                    modalAwal:
                        ThousandsSeparatorFormatter.parseNumber(modalCtrl.text),
                    activePlatforms: selectedPlatforms.toList(),
                  ),
                );
              },
              child: Text(tr.goDriveBtn,
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        );
      },
    ),
  );
}

Future<ShiftExpense?> showAddExpenseDialog(
  BuildContext context,
  String initialCategory,
) async {
  final tr = ProviderScope.containerOf(context, listen: false)
      .read(appStringsProvider);
  final amountCtrl = TextEditingController();
  String category = initialCategory;
  bool reimbursed = false;

  Widget catIcon(AppPalette pal, IconData icon) => Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: pal.primary.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Icon(icon, size: 16, color: pal.primary),
      );

  return showDialog<ShiftExpense>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDlgState) {
        final pal = ctx.colors;
        return AlertDialog(
          backgroundColor: pal.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Text(tr.logExpenseTitle,
              style: TextStyle(
                  color: pal.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w800)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppDropdownField<String>(
                  label: tr.expenseTypeLabel,
                  value: category,
                  options: [
                    AppDropdownOption(
                      value: 'Bensin',
                      label: 'Bensin / Fuel',
                      leading: catIcon(pal, Icons.local_gas_station_rounded),
                    ),
                    AppDropdownOption(
                      value: 'Tol',
                      label: 'Tol / Toll',
                      leading: catIcon(pal, Icons.add_road_rounded),
                    ),
                    AppDropdownOption(
                      value: 'e-Money',
                      label: 'e-Money / Flazz',
                      leading: catIcon(pal, Icons.contactless_rounded),
                    ),
                    AppDropdownOption(
                      value: 'Parkir',
                      label: 'Parkir / Parking',
                      leading: catIcon(pal, Icons.local_parking_rounded),
                    ),
                    AppDropdownOption(
                      value: 'Lainnya',
                      label: 'Lainnya / Other',
                      leading: catIcon(pal, Icons.receipt_long_rounded),
                    ),
                  ],
                  onChanged: (v) => setDlgState(() => category = v),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  autofocus: true,
                  scrollPadding: const EdgeInsets.only(bottom: 120),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    ThousandsSeparatorFormatter(),
                  ],
                  style: TextStyle(
                      color: pal.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800),
                  decoration: InputDecoration(
                    labelText: tr.amountLabel,
                    prefixText: CurrencyFormatter.symbol,
                    prefixStyle: TextStyle(
                        color: pal.primary, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tr.reimbursedSwitchTitle,
                              style: TextStyle(
                                  color: pal.textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700)),
                          Text(tr.reimbursedSwitchSub,
                              style: TextStyle(
                                  fontSize: 10, color: pal.textSecondary)),
                        ],
                      ),
                    ),
                    Switch(
                      activeThumbColor: pal.primary,
                      value: reimbursed,
                      onChanged: (v) => setDlgState(() => reimbursed = v),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(tr.cancel),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: pal.primary,
                foregroundColor: const Color(0xFF090D16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                final val =
                    ThousandsSeparatorFormatter.parseNumber(amountCtrl.text);
                if (val <= 0) return;
                Navigator.pop(
                  ctx,
                  ShiftExpense(
                    category: category,
                    amount: val,
                    reimbursed: reimbursed,
                    time: DateTime.now(),
                  ),
                );
              },
              child: Text(tr.addExpenseBtn,
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        );
      },
    ),
  );
}