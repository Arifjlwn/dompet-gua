import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/card_brand_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_formatter.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/smooth_motion.dart';
import '../../../wallets/models/wallet_model.dart';
import '../../../wallets/providers/wallet_provider.dart';
import '../../models/ojol_shift_model.dart';

Future<ShiftExpense?> showAddShiftExpenseSheet(
  BuildContext context,
  String initialCategory,
) async {
  final pal = context.colors;
  return showModalBottomSheet<ShiftExpense>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: pal.surface,
    constraints: const BoxConstraints(maxWidth: 430),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _AddShiftExpenseSheet(initialCategory: initialCategory),
  );
}

class _AddShiftExpenseSheet extends ConsumerStatefulWidget {
  final String initialCategory;
  const _AddShiftExpenseSheet({required this.initialCategory});

  @override
  ConsumerState<_AddShiftExpenseSheet> createState() =>
      _AddShiftExpenseSheetState();
}

class _AddShiftExpenseSheetState extends ConsumerState<_AddShiftExpenseSheet> {
  final _amountCtrl = TextEditingController();
  late String _category;
  bool _reimbursed = false;
  bool _useWallet = false;
  String? _selectedWalletId;
  bool _deductWalletBalance = true;
  bool _initializedWalletDefaults = false;

  static const _categories = [
    ('Bensin', 'Bensin', LucideIcons.fuel),
    ('Tol', 'Tol', LucideIcons.nfc),
    ('Parkir', 'Parkir', Icons.local_parking_rounded),
    ('Makan / Minum', 'Makan', LucideIcons.utensils),
    ('Lainnya', 'Lainnya', LucideIcons.receipt),
  ];

  @override
  void initState() {
    super.initState();
    final valid = _categories.map((e) => e.$1).toSet();
    _category =
        valid.contains(widget.initialCategory) ? widget.initialCategory : 'Tol';
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final allWallets = ref.watch(walletsProvider).valueOrNull ?? [];
    final payableWallets = allWallets.where((w) => !w.isCredit).toList();
    final nfcWallets =
        payableWallets.where((w) => w.walletType == 'nfc_card').toList();

    if (!_initializedWalletDefaults) {
      _initializedWalletDefaults = true;
      if (_category == 'Tol' && nfcWallets.isNotEmpty) {
        _useWallet = true;
        _selectedWalletId = nfcWallets.first.id;
      } else if (payableWallets.isNotEmpty) {
        _selectedWalletId = payableWallets.first.id;
      }
    }

    WalletModel? selectedWallet;
    if (_useWallet && _selectedWalletId != null) {
      for (final w in payableWallets) {
        if (w.id == _selectedWalletId) {
          selectedWallet = w;
          break;
        }
      }
    }
    final isNfcCard = selectedWallet?.walletType == 'nfc_card';
    final amountVal = ThousandsSeparatorFormatter.parseNumber(_amountCtrl.text);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    const quickAmounts = [
      ('5rb', '5.000'),
      ('10rb', '10.000'),
      ('20rb', '20.000'),
      ('50rb', '50.000'),
      ('100rb', '100.000'),
    ];

    return AnimatedPadding(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SheetDragHandle(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    tr.logExpenseTitle,
                    style: TextStyle(
                      color: pal.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(
                      LucideIcons.x,
                      color: pal.textSecondary,
                      size: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: _categories.map((cat) {
                  final active = _category == cat.$1;
                  return InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _category = cat.$1;
                        if (cat.$1 == 'Tol' && nfcWallets.isNotEmpty) {
                          _useWallet = true;
                          _selectedWalletId = nfcWallets.first.id;
                        }
                      });
                    },
                    borderRadius: BorderRadius.circular(11),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: active
                            ? pal.primary.withValues(alpha: 0.16)
                            : pal.surfaceLight,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: active ? pal.primary : pal.border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            cat.$3,
                            size: 14,
                            color: active ? pal.primary : pal.textSecondary,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            cat.$2,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: active ? pal.primary : pal.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: pal.surfaceLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: pal.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr.amountLabel.toUpperCase(),
                      style: TextStyle(
                        color: pal.textSecondary,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          CurrencyFormatter.symbol,
                          style: TextStyle(
                            color: pal.primary,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: TextField(
                            controller: _amountCtrl,
                            autofocus: true,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              ThousandsSeparatorFormatter(),
                            ],
                            style: TextStyle(
                              color: pal.textPrimary,
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                            ),
                            decoration: const InputDecoration(
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              hintText: '0',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: quickAmounts.map((q) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: InkWell(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                _amountCtrl.text = q.$2;
                                setState(() {});
                              },
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: pal.surface,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: pal.border),
                                ),
                                child: Text(
                                  q.$1,
                                  style: TextStyle(
                                    color: pal.textSecondary,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
              if (payableWallets.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  tr.isEn ? 'PAYMENT SOURCE' : 'SUMBER DANA / ALAT BAYAR',
                  style: TextStyle(
                    color: pal.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: _SourcePill(
                        active: !_useWallet,
                        label: tr.isEn ? 'Cash in Hand' : 'Tunai di Tangan',
                        onTap: () => setState(() => _useWallet = false),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SourcePill(
                        active: _useWallet,
                        label:
                            tr.isEn ? 'Wallet / e-Money' : 'Dompet / e-Money',
                        onTap: () => setState(() {
                          _useWallet = true;
                          _selectedWalletId ??= payableWallets.first.id;
                        }),
                      ),
                    ),
                  ],
                ),
                if (_useWallet) ...[
                  const SizedBox(height: 10),
                  AppDropdownField<String>(
                    label: tr.isEn
                        ? 'Select Wallet / Card'
                        : 'Pilih Dompet / Kartu',
                    value: _selectedWalletId,
                    options: payableWallets
                        .map(
                          (w) => AppDropdownOption<String>(
                            value: w.id,
                            label: w.name,
                            subtitle: CurrencyFormatter.format(w.balance),
                            leading: BrandLogoBadge(
                              config: CardBrandConfig.resolve(
                                w.name,
                                w.walletType,
                              ),
                              height: 22,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _selectedWalletId = v),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: pal.surfaceLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: pal.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tr.isEn
                                    ? 'Deduct wallet balance on close'
                                    : 'Potong saldo saat Tutup Shift',
                                style: TextStyle(
                                  color: pal.textPrimary,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                isNfcCard
                                    ? (tr.isEn
                                        ? 'Turn off if already scanned via NFC'
                                        : 'Matikan jika kartu sudah di-scan NFC (anti 2x potong)')
                                    : (tr.isEn
                                        ? 'Logs expense automatically on close'
                                        : 'Otomatis catat mutasi keluar saat tutup shift'),
                                style: TextStyle(
                                  color: pal.textSecondary,
                                  fontSize: 9.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          activeThumbColor: pal.primary,
                          value: _deductWalletBalance,
                          onChanged: (v) =>
                              setState(() => _deductWalletBalance = v),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: pal.surfaceLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: pal.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr.reimbursedSwitchTitle,
                            style: TextStyle(
                              color: pal.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            tr.reimbursedSwitchSub,
                            style: TextStyle(
                              fontSize: 10,
                              color: pal.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      activeThumbColor: pal.secondary,
                      value: _reimbursed,
                      onChanged: (v) => setState(() => _reimbursed = v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: pal.primary,
                    foregroundColor: const Color(0xFF090D16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: amountVal <= 0
                      ? null
                      : () {
                          Navigator.pop(
                            context,
                            ShiftExpense(
                              category: _category,
                              amount: amountVal,
                              reimbursed: _reimbursed,
                              time: DateTime.now(),
                              walletId: _useWallet ? selectedWallet?.id : null,
                              walletName:
                                  _useWallet ? selectedWallet?.name : null,
                              deductWallet: _useWallet &&
                                  selectedWallet != null &&
                                  _deductWalletBalance,
                            ),
                          );
                        },
                  child: Text(
                    tr.addExpenseBtn,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SourcePill extends StatelessWidget {
  final bool active;
  final String label;
  final VoidCallback onTap;

  const _SourcePill({
    required this.active,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
        decoration: BoxDecoration(
          color: active ? pal.primary.withValues(alpha: 0.16) : pal.surfaceLight,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: active ? pal.primary : pal.border),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: active ? pal.primary : pal.textSecondary,
          ),
        ),
      ),
    );
  }
}