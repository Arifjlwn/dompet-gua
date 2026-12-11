import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/amount_calculator_field.dart';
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
  String? _toWalletId;
  bool _saving = false;
  String? _errorMsg;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final wallets = ref.read(walletsProvider).valueOrNull ?? [];
    final amount = int.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (wallets.isEmpty || amount <= 0) {
      setState(() => _errorMsg = 'Pilih dompet dan isi nominal lebih dari 0.');
      return;
    }

    final selectedId = _walletId ?? wallets.first.id;
    final fromWallet = wallets.firstWhere((w) => w.id == selectedId);

    setState(() {
      _saving = true;
      _errorMsg = null;
    });

    try {
      if (_type == 'transfer') {
        if (wallets.length < 2) {
          setState(() {
            _saving = false;
            _errorMsg = 'Butuh minimal 2 dompet untuk transfer.';
          });
          return;
        }
        final fallbackTo = wallets.firstWhere((w) => w.id != fromWallet.id).id;
        final targetId = (_toWalletId != null && _toWalletId != fromWallet.id)
            ? _toWalletId!
            : fallbackTo;
        final toWallet = wallets.firstWhere((w) => w.id == targetId);

        await ref.read(transactionsProvider.notifier).transferBetweenWallets(
              fromWallet: fromWallet,
              toWallet: toWallet,
              amount: amount,
              note: _noteCtrl.text.trim(),
            );
      } else {
        await ref.read(transactionsProvider.notifier).addTransaction(
              walletId: fromWallet.id,
              currentWalletBalance: fromWallet.balance,
              type: _type,
              amount: amount,
              note: _noteCtrl.text.trim().isEmpty
                  ? _labelFor(_type)
                  : _noteCtrl.text.trim(),
            );
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorMsg = 'Error database transaksi: $e';
      });
    }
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
    final otherWallets = wallets.where((w) => w.id != activeWalletId).toList();
    final activeToId = (_toWalletId != null && _toWalletId != activeWalletId)
        ? _toWalletId
        : (otherWallets.isNotEmpty ? otherWallets.first.id : null);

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
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            Row(
              children: [
                _typeChip('expense', 'Keluar', AppColors.danger),
                const SizedBox(width: 6),
                _typeChip('income', 'Masuk', AppColors.secondary),
                const SizedBox(width: 6),
                _typeChip('side_income', 'Ojol', AppColors.primary),
                const SizedBox(width: 6),
                _typeChip('transfer', 'Transfer', const Color(0xFFA855F7)),
              ],
            ),
            const SizedBox(height: 14),
            if (wallets.isEmpty)
              const Text('Buat minimal 1 dompet dulu di Beranda.',
                  style: TextStyle(color: AppColors.danger, fontSize: 13))
            else ...[
              DropdownButtonFormField<String>(
                initialValue: activeWalletId,
                isExpanded: true,
                decoration: _dec(_type == 'transfer' ? 'Dari Dompet' : 'Pilih Dompet'),
                dropdownColor: AppColors.surface,
                items: wallets
                    .map((w) => DropdownMenuItem(
                          value: w.id,
                          child: Text(w.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _walletId = v),
              ),
              if (_type == 'transfer') ...[
                const SizedBox(height: 12),
                if (otherWallets.isEmpty)
                  const Text('Butuh minimal 2 dompet untuk melakukan transfer.',
                      style: TextStyle(color: AppColors.warning, fontSize: 12))
                else
                  DropdownButtonFormField<String>(
                    initialValue: activeToId,
                    isExpanded: true,
                    decoration: _dec('Ke Dompet Tujuan'),
                    dropdownColor: AppColors.surface,
                    items: otherWallets
                        .map((w) => DropdownMenuItem(
                              value: w.id,
                              child: Text(w.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _toWalletId = v),
                  ),
              ],
            ],
            const SizedBox(height: 12),
            AmountCalculatorField(controller: _amountCtrl),
            const SizedBox(height: 12),
            TextField(
              controller: _noteCtrl,
              decoration: _dec(_type == 'transfer'
                  ? 'Catatan Transfer (contoh: Topup Flazz, Tabungan)'
                  : 'Catatan (contoh: Bensin, Tarikan Sore, Belanja)'),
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
                onPressed: (_saving ||
                        wallets.isEmpty ||
                        (_type == 'transfer' && otherWallets.isEmpty))
                    ? null
                    : _submit,
                child: Text(
                  _saving
                      ? 'Memproses...'
                      : (_type == 'transfer' ? 'Kirim Transfer' : 'Simpan Transaksi'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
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
            color: selected ? color.withValues(alpha: 0.22) : AppColors.surfaceLight,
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
              fontSize: 12,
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