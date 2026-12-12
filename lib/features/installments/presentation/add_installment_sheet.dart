import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/thousands_formatter.dart';
import '../providers/installment_provider.dart';

class AddInstallmentSheet extends ConsumerStatefulWidget {
  const AddInstallmentSheet({super.key});

  @override
  ConsumerState<AddInstallmentSheet> createState() => _AddInstallmentSheetState();
}

class _AddInstallmentSheetState extends ConsumerState<AddInstallmentSheet> {
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _tenorCtrl = TextEditingController(text: '12');
  final _dueDayCtrl = TextEditingController(text: '10');
  bool _saving = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _amountCtrl.addListener(_onInputChanged);
    _tenorCtrl.addListener(_onInputChanged);
    _dueDayCtrl.addListener(_onInputChanged);
  }

  void _onInputChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _amountCtrl.removeListener(_onInputChanged);
    _tenorCtrl.removeListener(_onInputChanged);
    _dueDayCtrl.removeListener(_onInputChanged);
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _tenorCtrl.dispose();
    _dueDayCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _titleCtrl.text.trim();
    final amount = ThousandsSeparatorFormatter.parseNumber(_amountCtrl.text);
    final tenor = (int.tryParse(_tenorCtrl.text.trim()) ?? 0).clamp(1, 240);
    final dueDay = (int.tryParse(_dueDayCtrl.text.trim()) ?? 0).clamp(1, 31);

    if (title.isEmpty || amount <= 0) {
      setState(() => _errorMsg = 'Isi nama cicilan dan nominal per bulan lebih dari 0.');
      return;
    }

    setState(() {
      _saving = true;
      _errorMsg = null;
    });

    try {
      await ref.read(installmentsProvider.notifier).addInstallment(
            title: title,
            monthlyAmount: amount,
            tenor: tenor,
            dueDay: dueDay,
          );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorMsg = 'Error database: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final monthly = ThousandsSeparatorFormatter.parseNumber(_amountCtrl.text);
    final tenor = (int.tryParse(_tenorCtrl.text.trim()) ?? 1).clamp(1, 240);
    final dueDay = (int.tryParse(_dueDayCtrl.text.trim()) ?? 10).clamp(1, 31);
    final totalCommitment = monthly * tenor;

    final now = DateTime.now();
    final maxDay = DateTime(now.year, now.month + 1, 0).day;
    final firstDueDate = DateTime(now.year, now.month, dueDay > maxDay ? maxDay : dueDay);
    final dateFmt = DateFormat('dd MMM yyyy');

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Tambah Kontrak Cicilan',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            TextField(
              controller: _titleCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: _dec('Nama Cicilan (contoh: Motor, KPR, SPayLater)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                ThousandsSeparatorFormatter(),
              ],
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              decoration: _dec('Nominal per Bulan (Rp)').copyWith(
                prefixText: 'Rp ',
                prefixStyle: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _tenorCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(3),
                    ],
                    decoration: _dec('Tenor (Bulan)'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _dueDayCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(2),
                    ],
                    decoration: _dec('Tgl Jatuh Tempo (1-31)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [3, 6, 12, 24].map((t) {
                final active = tenor == t;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: t == 24 ? 0 : 8),
                    child: InkWell(
                      onTap: () => setState(() => _tenorCtrl.text = '$t'),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.primary.withValues(alpha: 0.2)
                              : AppColors.surfaceLight,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: active ? AppColors.primary : AppColors.border,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${t}x Bln',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: active ? AppColors.primary : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('TOTAL AKUMULASI TENOR',
                          style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8)),
                      const SizedBox(height: 3),
                      Text(
                        CurrencyFormatter.format(totalCommitment),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('MULAI JATUH TEMPO',
                          style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8)),
                      const SizedBox(height: 3),
                      Text(
                        dateFmt.format(firstDueDate),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (_errorMsg != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.danger),
                ),
                child: Text(
                  _errorMsg!,
                  style: const TextStyle(color: AppColors.danger, fontSize: 12),
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.background,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _saving ? null : _submit,
                child: Text(_saving ? 'Menyimpan...' : 'Buat Jadwal Cicilan',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _dec(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppColors.surfaceLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
      );
}