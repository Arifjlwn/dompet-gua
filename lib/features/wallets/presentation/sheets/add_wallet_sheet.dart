import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/nfc_card_reader.dart';
import '../../../../core/utils/thousands_formatter.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/smooth_motion.dart';
import '../../models/wallet_model.dart';
import '../../providers/wallet_provider.dart';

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
      final w = widget.existing!;
      _nameCtrl.text = w.name;
      _balanceCtrl.text = ThousandsSeparatorFormatter.formatNumber(w.balance);
      _type = w.walletType;
      _maxLimitCtrl.text =
          ThousandsSeparatorFormatter.formatNumber(w.effectiveMaxLimit);
      _dueDayCtrl.text = '${w.dueDay}';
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
      _nfcStatus = null;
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
              ThousandsSeparatorFormatter.formatNumber(res.balance);
          _nfcStatus =
              '${res.cardType}: ${CurrencyFormatter.format(res.balance)}';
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
    final balance = ThousandsSeparatorFormatter.parseNumber(_balanceCtrl.text);
    final rawMax = ThousandsSeparatorFormatter.parseNumber(_maxLimitCtrl.text);
    final maxLimit =
        _type == 'credit' ? ((rawMax < balance ? balance : rawMax)) : 0;
    final dueDay = (int.tryParse(_dueDayCtrl.text.trim()) ?? 10).clamp(1, 31);

    if (name.isEmpty) {
      setState(() => _errorMsg = 'Required');
      return;
    }

    setState(() {
      _saving = true;
      _errorMsg = null;
    });

    try {
      if (widget.existing == null) {
        await ref.read(walletsProvider.notifier).addWallet(
              name: name,
              type: _type,
              balance: balance,
              creditLimit: maxLimit,
              dueDay: dueDay,
            );
      } else {
        await ref.read(walletsProvider.notifier).editWallet(
              id: widget.existing!.id,
              name: name,
              type: _type,
              balance: balance,
              creditLimit: maxLimit,
              dueDay: dueDay,
            );
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorMsg = 'Error: $e';
      });
    }
  }

  Widget _typeIcon(AppPalette pal, IconData icon) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: pal.primary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 17, color: pal.primary),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final isEdit = widget.existing != null;
    final isCredit = _type == 'credit';

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SheetDragHandle(),
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: pal.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Iconsax.wallet_3,
                    size: 17,
                    color: pal.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isEdit ? tr.editWalletTitle : tr.addWalletTitle,
                    style: TextStyle(
                      color: pal.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            AppDropdownField<String>(
              label: tr.accountTypeLabel,
              value: _type,
              options: [
                AppDropdownOption(
                  value: 'bank',
                  label: tr.isEn ? 'Bank Account' : 'Rekening Bank',
                  subtitle: 'BCA, Mandiri, Jago, SeaBank, dll.',
                  leading: _typeIcon(pal, LucideIcons.landmark),
                ),
                AppDropdownOption(
                  value: 'ewallet',
                  label: 'E-Wallet',
                  subtitle: 'GoPay, OVO, DANA, ShopeePay, dll.',
                  leading: _typeIcon(pal, Iconsax.wallet_2),
                ),
                AppDropdownOption(
                  value: 'nfc_card',
                  label: tr.isEn ? 'NFC Card' : 'Kartu NFC / Uang Elektronik',
                  subtitle: 'e-Money, Flazz, TapCash, Brizzi, dll.',
                  leading: _typeIcon(pal, LucideIcons.nfc),
                ),
                AppDropdownOption(
                  value: 'credit',
                  label: tr.isEn
                      ? 'Credit, PayLater & Loans'
                      : 'Kredit, PayLater & Pinjaman',
                  subtitle: 'SPayLater, SPinjam, YUP, Kredivo, dll.',
                  leading: _typeIcon(pal, Iconsax.card_tick),
                ),
                AppDropdownOption(
                  value: 'cash',
                  label: tr.isEn ? 'Cash' : 'Uang Tunai / Cash',
                  subtitle: tr.isEn ? 'Physical wallet cash' : 'Dompet fisik',
                  leading: _typeIcon(pal, Iconsax.money_4),
                ),
              ],
              onChanged: (v) => setState(() => _type = v),
            ),
            if (_type == 'nfc_card') ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: pal.primary,
                    side: BorderSide(color: pal.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _scanningNfc ? null : _scanNfc,
                  icon: Icon(
                    _scanningNfc ? LucideIcons.radio : LucideIcons.nfc,
                    size: 19,
                  ),
                  label: Text(
                    _scanningNfc ? tr.scanningNfcBtn : tr.scanNfcBtn,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              if (_nfcStatus != null) ...[
                const SizedBox(height: 8),
                Text(
                  _nfcStatus!,
                  style: TextStyle(
                    color: pal.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              style: TextStyle(color: pal.textPrimary),
              decoration: InputDecoration(
                labelText:
                    isCredit ? tr.creditNameLabel : tr.walletNameLabel,
                hintText: isCredit
                    ? (tr.isEn
                        ? 'e.g. SPayLater, SPinjam, Kredivo'
                        : 'Contoh: SPayLater, SPinjam, Kredivo')
                    : (tr.isEn
                        ? 'e.g. BCA, GoPay, SeaBank'
                        : 'Contoh: BCA, GoPay, SeaBank'),
              ),
            ),
            const SizedBox(height: 12),
            if (isCredit) ...[
              TextField(
                controller: _maxLimitCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  ThousandsSeparatorFormatter(),
                ],
                style: TextStyle(
                  color: pal.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
                decoration: InputDecoration(
                  labelText: tr.maxLimitLabel,
                  prefixText: CurrencyFormatter.symbol,
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _balanceCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                ThousandsSeparatorFormatter(),
              ],
              style: TextStyle(
                color: pal.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
              decoration: InputDecoration(
                labelText: isCredit
                    ? tr.availLimitLabel
                    : (isEdit ? tr.currentBalanceLabel : tr.initialBalanceLabel),
                prefixText: CurrencyFormatter.symbol,
                prefixStyle: TextStyle(
                  color: pal.primary,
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
                style: TextStyle(color: pal.textPrimary),
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(2),
                ],
                decoration: InputDecoration(labelText: tr.dueDayLabel),
              ),
            ],
            if (_errorMsg != null) ...[
              const SizedBox(height: 10),
              Text(_errorMsg!,
                  style: TextStyle(color: pal.danger, fontSize: 12)),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: pal.primary,
                  foregroundColor: const Color(0xFF090D16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _saving ? null : _submit,
                icon: const Icon(Iconsax.tick_circle, size: 18),
                label: Text(
                  _saving
                      ? tr.savingText
                      : (isEdit ? tr.saveChangesBtn : tr.saveWalletBtn),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}