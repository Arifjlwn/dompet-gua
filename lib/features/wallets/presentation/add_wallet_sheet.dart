import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/utils/nfc_card_reader.dart';
import '../../../core/widgets/app_svg_icon.dart';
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
  bool _scanningNfc = false;
  String? _errorMsg;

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
    if (_scanningNfc) {
      NfcCardReader.stopScan();
    }
    _nameCtrl.dispose();
    _balCtrl.dispose();
    super.dispose();
  }

  Future<void> _scanNfc() async {
    setState(() {
      _scanningNfc = true;
      _errorMsg = null;
    });
    await NfcCardReader.startScan(
      onSuccess: (res) {
        if (!mounted) return;
        setState(() {
          _scanningNfc = false;
          _balCtrl.text = '${res.balance}';
          if (_nameCtrl.text.trim().isEmpty) {
            _nameCtrl.text = res.cardType;
          }
        });
      },
      onError: (msg) {
        if (!mounted) return;
        setState(() {
          _scanningNfc = false;
          _errorMsg = msg;
        });
      },
    );
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _errorMsg = 'Nama dompet tidak boleh kosong.');
      return;
    }
    setState(() {
      _saving = true;
      _errorMsg = null;
    });
    final cleanBal = _balCtrl.text.replaceAll(RegExp(r'[^0-9\-]'), '');
    final bal = int.tryParse(cleanBal) ?? 0;

    try {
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
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorMsg = 'Error database dompet: $e';
      });
    }
  }

  Future<void> _delete() async {
    if (!_isEdit) return;
    setState(() {
      _saving = true;
      _errorMsg = null;
    });
    try {
      await ref.read(walletsProvider.notifier).deleteWallet(widget.wallet!.id);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorMsg = 'Error hapus dompet: $e';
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    _isEdit ? 'Edit / Koreksi Dompet' : 'Tambah Dompet / Kartu',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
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
              isExpanded: true,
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
            if (_type == 'nfc_card') ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _scanningNfc ? null : _scanNfc,
                  icon: const AppSvgIcon(AppIcons.nfc, size: 18, color: AppColors.primary),
                  label: Text(
                    _scanningNfc
                        ? 'Tempelkan Kartu ke Belakang HP...'
                        : 'Scan Saldo Kartu via NFC',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _balCtrl,
              keyboardType: TextInputType.number,
              decoration: _dec(_isEdit ? 'Koreksi Saldo (Rp)' : 'Saldo Awal (Rp)'),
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
                child: Text(
                  _saving ? 'Menyimpan...' : (_isEdit ? 'Simpan Perubahan' : 'Simpan Dompet'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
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