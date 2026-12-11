import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../providers/transaction_provider.dart';

class AddTransactionSheet extends ConsumerStatefulWidget {
  const AddTransactionSheet({super.key});

  @override
  ConsumerState<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends ConsumerState<AddTransactionSheet> {
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  String _type = 'expense';
  String? _walletId;
  bool _saving = false;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final wallets = ref.read(walletsProvider).valueOrNull ?? [];
    final amount = int.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (wallets.isEmpty || amount <= 0) return;

    final selectedId = _walletId ?? wallets.first.id;
    final wallet = wallets.firstWhere((w) => w.id == selectedId);

    setState(() => _saving = true);
    await ref.read(transactionsProvider.notifier).addTransaction(
          walletId: wallet.id,
          currentWalletBalance: wallet.balance,
          type: _type,
          amount: amount,
          note: _noteCtrl.text.trim().isEmpty ? _labelFor(_type) : _noteCtrl.text.trim(),
        );
    if (mounted) Navigator.pop(context);
  }

  String _labelFor(String type) {
    if (type == 'side_income') return 'Pendapatan Ojol';
    if (type == 'income') return 'Pemasukan';
    return 'Pengeluaran';
  }

  @override
  Widget build(BuildContext context) {
    final wallets = ref.watch(walletsProvider).valueOrNull ?? [];
    final activeWalletId = _walletId ?? (wallets.isNotEmpty ? wallets.first.id : null);

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Catat Transaksi',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 14),
            Row(
              children: [
                _typeChip('expense', 'Keluar', AppColors.danger),
                const SizedBox(width: 8),
                _typeChip('income', 'Masuk', AppColors.secondary),
                const SizedBox(width: 8),
                _typeChip('side_income', 'Ojol', AppColors.primary),
              ],
            ),
            const SizedBox(height: 14),
            if (wallets.isEmpty)
              const Text('Buat minimal 1 dompet dulu di Beranda.',
                  style: TextStyle(color: AppColors.danger, fontSize: 13))
            else
              DropdownButtonFormField<String>(
                initialValue: activeWalletId,
                isExpanded: true,
                decoration: _dec('Pilih Dompet'),
                dropdownColor: AppColors.surface,
                items: wallets
                    .map((w) => DropdownMenuItem(
                          value: w.id,
                          child: Text(w.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _walletId = v),
              ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              decoration: _dec('Nominal (Rp)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteCtrl,
              decoration: _dec('Catatan (contoh: Bensin, Tarikan Sore, Belanja)'),
            ),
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
                onPressed: (_saving || wallets.isEmpty) ? null : _submit,
                child: Text(_saving ? 'Menyimpan...' : 'Simpan Transaksi',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _typeChip(String value, String label, Color color) {
    final selected = _type == value;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _type = value),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.2) : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? color : AppColors.border),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: selected ? color : AppColors.textSecondary,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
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