import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../models/wallet_model.dart';
import '../providers/wallet_provider.dart';

class AddWalletSheet extends ConsumerStatefulWidget {
  final WalletModel? wallet;
  const AddWalletSheet({super.key, this.wallet});

  @override
  ConsumerState<AddWalletSheet> createState() => _AddWalletSheetState();
}

class _AddWalletSheetState extends ConsumerState<AddWalletSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _balCtrl;
  late String _type;
  bool _saving = false;

  bool get _isEdit => widget.wallet != null;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.wallet?.name ?? '');
    _balCtrl = TextEditingController(text: '${widget.wallet?.balance ?? 0}');
    _type = widget.wallet?.walletType ?? 'bank';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _balCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() => _saving = true);
    final bal = int.tryParse(_balCtrl.text.trim()) ?? 0;

    if (_isEdit) {
      await ref.read(walletsProvider.notifier).editWallet(
            id: widget.wallet!.id,
            name: name,
            type: _type,
            balance: bal,
          );
    } else {
      await ref.read(walletsProvider.notifier).addWallet(
            name: name,
            type: _type,
            balance: bal,
          );
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    if (!_isEdit) return;
    setState(() => _saving = true);
    await ref.read(walletsProvider.notifier).deleteWallet(widget.wallet!.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _isEdit ? 'Edit / Koreksi Dompet' : 'Tambah Dompet / Kartu',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              if (_isEdit)
                TextButton(
                  onPressed: _saving ? null : _delete,
                  child: const Text('Hapus', style: TextStyle(color: AppColors.danger)),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameCtrl,
            decoration: _dec('Nama (contoh: BCA, SeaBank, Flazz)'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _type,
            decoration: _dec('Tipe Dompet'),
            dropdownColor: AppColors.surface,
            items: const [
              DropdownMenuItem(value: 'bank', child: Text('Rekening Bank')),
              DropdownMenuItem(value: 'ewallet', child: Text('E-Wallet')),
              DropdownMenuItem(value: 'nfc_card', child: Text('Kartu NFC (Flazz / e-Money)')),
              DropdownMenuItem(value: 'cash', child: Text('Uang Tunai')),
            ],
            onChanged: (v) => setState(() => _type = v ?? 'bank'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _balCtrl,
            keyboardType: TextInputType.number,
            decoration: _dec(_isEdit ? 'Koreksi Saldo (Rp)' : 'Saldo Awal (Rp)'),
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
              onPressed: _saving ? null : _submit,
              child: Text(
                _saving ? 'Menyimpan...' : (_isEdit ? 'Simpan Perubahan' : 'Simpan Dompet'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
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