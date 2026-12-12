import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/providers/credit_limit_provider.dart';
import '../../../core/utils/nfc_card_reader.dart';
import '../models/wallet_model.dart';
import '../providers/wallet_provider.dart';

class _ThousandsSeparatorFormatter extends TextInputFormatter {
  static final _fmt = NumberFormat.decimalPattern('id_ID');

  static String formatNumber(int value) => value == 0 ? '0' : _fmt.format(value);

  static int parseNumber(String text) {
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits) ?? 0;
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }
    final number = int.tryParse(digits) ?? 0;
    final formatted = _fmt.format(number);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class AddWalletSheet extends ConsumerStatefulWidget {
  final WalletModel? existing;
  const AddWalletSheet({super.key, this.existing});

  @override
  ConsumerState<AddWalletSheet> createState() => _AddWalletSheetState();
}

class _AddWalletSheetState extends ConsumerState<AddWalletSheet> {
  final _nameCtrl = TextEditingController();
  final _balanceCtrl = TextEditingController();
  final _maxLimitCtrl = TextEditingController();
  final _dueDayCtrl = TextEditingController(text: '10');
  String _type = 'bank';
  bool _saving = false;
  bool _scanningNfc = false;
  String? _nfcStatus;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      _nameCtrl.text = widget.existing!.name;
      _balanceCtrl.text =
          _ThousandsSeparatorFormatter.formatNumber(widget.existing!.balance);
      _type = widget.existing!.walletType;
      final meta = ref.read(creditLimitProvider)[widget.existing!.id];
      final maxLim = meta?.maxLimit ?? widget.existing!.balance;
      _maxLimitCtrl.text = _ThousandsSeparatorFormatter.formatNumber(maxLim);
      _dueDayCtrl.text = '${meta?.dueDay ?? 10}';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _balanceCtrl.dispose();
    _maxLimitCtrl.dispose();
    _dueDayCtrl.dispose();
    super.dispose();
  }

  Future<void> _scanNfc() async {
    setState(() {
      _scanningNfc = true;
      _nfcStatus = 'Tempelkan kartu e-Money / Flazz ke bagian belakang HP...';
      _errorMsg = null;
    });

    await NfcCardReader.startScan(
      onSuccess: (res) {
        if (!mounted) return;
        setState(() {
          _scanningNfc = false;
          if (_nameCtrl.text.trim().isEmpty) {
            _nameCtrl.text = res.cardType;
          }
          _balanceCtrl.text =
              _ThousandsSeparatorFormatter.formatNumber(res.balance);
          _nfcStatus =
              'Berhasil membaca ${res.cardType}: Rp ${_ThousandsSeparatorFormatter.formatNumber(res.balance)}';
        });
      },
      onError: (msg) {
        if (!mounted) return;
        setState(() {
          _scanningNfc = false;
          _nfcStatus = null;
          _errorMsg = msg;
        });
      },
    );
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    final balance = _ThousandsSeparatorFormatter.parseNumber(_balanceCtrl.text);
    final rawMax = _ThousandsSeparatorFormatter.parseNumber(_maxLimitCtrl.text);
    final maxLimit = rawMax > 0 ? rawMax : balance;
    final dueDay = (int.tryParse(_dueDayCtrl.text.trim()) ?? 10).clamp(1, 31);

    if (name.isEmpty) {
      setState(() => _errorMsg = 'Nama dompet atau kartu wajib diisi.');
      return;
    }

    setState(() {
      _saving = true;
      _errorMsg = null;
    });

    try {
      String walletId;
      if (widget.existing == null) {
        walletId = await ref.read(walletsProvider.notifier).addWallet(
              name: name,
              type: _type,
              balance: balance,
            );
      } else {
        walletId = widget.existing!.id;
        await ref.read(walletsProvider.notifier).editWallet(
              id: walletId,
              name: name,
              type: _type,
              balance: balance,
            );
      }

      if (_type == 'credit') {
        await ref.read(creditLimitProvider.notifier).setMeta(
              walletId,
              CreditCardMeta(
                maxLimit: maxLimit < balance ? balance : maxLimit,
                dueDay: dueDay,
              ),
            );
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorMsg = 'Gagal menyimpan dompet: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final isCredit = _type == 'credit';

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isEdit ? 'Edit Dompet / Kartu' : 'Tambah Dompet / Kartu',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _type,
              isExpanded: true,
              dropdownColor: AppColors.surface,
              decoration: _dec('Jenis Akun / Kartu'),
              items: const [
                DropdownMenuItem(
                    value: 'bank',
                    child: Text('Rekening Bank (BCA, Mandiri, Jago, dll)')),
                DropdownMenuItem(
                    value: 'ewallet',
                    child: Text('E-Wallet (GoPay, OVO, DANA, ShopeePay)')),
                DropdownMenuItem(
                    value: 'nfc_card',
                    child: Text('Kartu NFC (e-Money, Flazz, TapCash, Brizzi)')),
                DropdownMenuItem(
                    value: 'credit',
                    child: Text('Kartu Kredit & PayLater (SPayLater, Kredivo, Visa)')),
                DropdownMenuItem(
                    value: 'cash', child: Text('Uang Tunai / Cash')),
              ],
              onChanged: (v) => setState(() => _type = v ?? 'bank'),
            ),
            if (_type == 'nfc_card') ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _scanningNfc ? null : _scanNfc,
                  icon: Icon(
                    _scanningNfc
                        ? Icons.wifi_tethering_rounded
                        : Icons.nfc_rounded,
                    size: 20,
                  ),
                  label: Text(
                    _scanningNfc
                        ? 'Menunggu Tap Kartu NFC...'
                        : 'Scan Saldo Kartu via NFC',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              if (_nfcStatus != null) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.primary),
                  ),
                  child: Text(
                    _nfcStatus!,
                    style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: _dec(isCredit
                  ? 'Nama Kartu / PayLater (contoh: SPayLater, Kredivo, BCA Visa)'
                  : 'Nama Dompet / Kartu (contoh: BCA Utama, e-Money)'),
            ),
            const SizedBox(height: 12),
            if (isCredit) ...[
              TextField(
                controller: _maxLimitCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  _ThousandsSeparatorFormatter(),
                ],
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                decoration: _dec('Total Plafon / Limit (Rp)').copyWith(
                  prefixText: 'Rp ',
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _balanceCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                _ThousandsSeparatorFormatter(),
              ],
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
              decoration: _dec(isCredit
                      ? 'Sisa Limit Tersedia Saat Ini (Rp)'
                      : (isEdit ? 'Saldo Saat Ini (Rp)' : 'Saldo Awal (Rp)'))
                  .copyWith(
                prefixText: 'Rp ',
                prefixStyle: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
            ),
            if (isCredit) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _dueDayCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(2),
                ],
                decoration: _dec('Tanggal Jatuh Tempo Bulanan (1 - 31)'),
              ),
            ],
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
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _saving ? null : _submit,
                child: Text(
                  _saving
                      ? 'Menyimpan...'
                      : (isEdit ? 'Simpan Perubahan' : 'Simpan Dompet'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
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