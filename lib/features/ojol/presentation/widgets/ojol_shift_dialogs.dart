import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/thousands_formatter.dart';
import '../../models/ojol_shift_model.dart';

Future<StartShiftResult?> showStartShiftDialog(
  BuildContext context, {
  List<String> customPlatforms = const [],
  Future<void> Function(String name)? onAddCustomPlatform,
}) async {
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
      builder: (ctx, setDlgState) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Mulai Shift Narik',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('AKUN YANG DINYALAKAN (BISA >1)',
                  style: TextStyle(
                      color: AppColors.textSecondary,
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
                            color: active ? AppColors.primary : Colors.white,
                          )),
                      selected: active,
                      selectedColor: AppColors.primary.withValues(alpha: 0.2),
                      backgroundColor: AppColors.surfaceLight,
                      checkmarkColor: AppColors.primary,
                      side: BorderSide(
                        color: active ? AppColors.primary : AppColors.border,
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
                    label: const Text('+ Akun',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary)),
                    backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                    side: const BorderSide(color: AppColors.primary),
                    onPressed: () async {
                      final ctrl = TextEditingController();
                      final added = await showDialog<String>(
                        context: ctx,
                        builder: (c2) => AlertDialog(
                          backgroundColor: AppColors.surface,
                          title: const Text('Tambah Akun Ojol',
                              style: TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w800)),
                          content: TextField(
                            controller: ctrl,
                            autofocus: true,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              hintText: 'Contoh: Lalamove, ShopeeFood',
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(c2),
                              child: const Text('Batal'),
                            ),
                            ElevatedButton(
                              onPressed: () =>
                                  Navigator.pop(c2, ctrl.text.trim()),
                              child: const Text('Simpan'),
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
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('WAKTU MULAI NARIK',
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                            letterSpacing: 0.8)),
                    const SizedBox(height: 4),
                    Text(
                      '${dateFmt.format(selectedDate)} • ${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')} WIB',
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: AppColors.border),
                              padding: const EdgeInsets.symmetric(vertical: 6),
                            ),
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: selectedDate,
                                firstDate: DateTime.now()
                                    .subtract(const Duration(days: 30)),
                                lastDate:
                                    DateTime.now().add(const Duration(days: 1)),
                              );
                              if (picked != null) {
                                setDlgState(() => selectedDate = picked);
                              }
                            },
                            icon: const Icon(Icons.calendar_today_rounded,
                                size: 14),
                            label: const Text('Ubah Tgl',
                                style: TextStyle(fontSize: 11)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: AppColors.border),
                              padding: const EdgeInsets.symmetric(vertical: 6),
                            ),
                            onPressed: () async {
                              final picked = await showTimePicker(
                                    context: ctx,
                                    initialTime: selectedTime,
                                    builder: (context, child) => MediaQuery(
                                        data: MediaQuery.of(context)
                                            .copyWith(alwaysUse24HourFormat: true),
                                        child: child!,
                                    ),
                                );
                              if (picked != null) {
                                setDlgState(() => selectedTime = picked);
                              }
                            },
                            icon: const Icon(Icons.access_time_rounded,
                                size: 14),
                            label: const Text('Ubah Jam',
                                style: TextStyle(fontSize: 11)),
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
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  ThousandsSeparatorFormatter(),
                ],
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                decoration: InputDecoration(
                  labelText: 'Modal Awal di Tangan (Rp)',
                  prefixText: 'Rp ',
                  prefixStyle: const TextStyle(
                      color: AppColors.primary, fontWeight: FontWeight.w800),
                  filled: true,
                  fillColor: AppColors.surfaceLight,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.background,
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
            child: const Text('Gass Narik!',
                style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    ),
  );
}

Future<ShiftExpense?> showAddExpenseDialog(
  BuildContext context,
  String initialCategory,
) async {
  final amountCtrl = TextEditingController();
  String category = initialCategory;
  bool reimbursed = false;

  return showDialog<ShiftExpense>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDlgState) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Catat Biaya Shift',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<String>(
              initialValue: category,
              isExpanded: true,
              dropdownColor: AppColors.surfaceLight,
              decoration: InputDecoration(
                labelText: 'Jenis Pengeluaran',
                filled: true,
                fillColor: AppColors.surfaceLight,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
              items: const [
                DropdownMenuItem(value: 'Bensin', child: Text('Bensin')),
                DropdownMenuItem(value: 'Tol', child: Text('Tol')),
                DropdownMenuItem(
                    value: 'e-Money', child: Text('e-Money / Flazz')),
                DropdownMenuItem(value: 'Parkir', child: Text('Parkir')),
                DropdownMenuItem(value: 'Lainnya', child: Text('Lainnya')),
              ],
              onChanged: (v) => setDlgState(() => category = v ?? 'Bensin'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amountCtrl,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                ThousandsSeparatorFormatter(),
              ],
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              decoration: InputDecoration(
                labelText: 'Nominal (Rp)',
                prefixText: 'Rp ',
                prefixStyle: const TextStyle(
                    color: AppColors.primary, fontWeight: FontWeight.w800),
                filled: true,
                fillColor: AppColors.surfaceLight,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Dirembes Konsumen?',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w700)),
                      Text('Jika aktif, tidak memotong profit bersih',
                          style: TextStyle(
                              fontSize: 10, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                Switch(
                  activeThumbColor: AppColors.primary,
                  value: reimbursed,
                  onChanged: (v) => setDlgState(() => reimbursed = v),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.background,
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
            child: const Text('Tambahkan',
                style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    ),
  );
}