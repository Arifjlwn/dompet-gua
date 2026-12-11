import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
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
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _tenorCtrl.dispose();
    _dueDayCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _titleCtrl.text.trim();
    final rawAmount = _amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    final amount = int.tryParse(rawAmount) ?? 0;
    final tenor = (int.tryParse(_tenorCtrl.text.trim()) ?? 1).clamp(1, 240);
    final dueDay = (int.tryParse(_dueDayCtrl.text.trim()) ?? 10).clamp(1, 31);

    if (title.isEmpty || amount <= 0) {
      setState(() => _errorMsg = 'Isi nama cicilan dan nominal lebih dari 0.');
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
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 14),
            TextField(
              controller: _titleCtrl,
              decoration: _dec('Nama Cicilan (contoh: Motor, KPR, SPayLater)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              decoration: _dec('Nominal per Bulan (Rp)'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _tenorCtrl,
                    keyboardType: TextInputType.number,
                    decoration: _dec('Tenor (Bulan)'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _dueDayCtrl,
                    keyboardType: TextInputType.number,
                    decoration: _dec('Jatuh Tempo (1-31)'),
                  ),
                ),
              ],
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
                    style: const TextStyle(fontWeight: FontWeight.w700)),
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