import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/providers/custom_presets_provider.dart';
import '../../../../core/theme/card_brand_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_formatter.dart';
import '../../../../core/widgets/amount_calculator_field.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/smooth_motion.dart';
import '../../../auto_capture/models/captured_tx_candidate.dart';
import '../../../auto_capture/services/receipt_ocr_service.dart';
import '../../../installments/providers/installment_provider.dart';
import '../../../wallets/providers/wallet_provider.dart';
import '../../providers/transaction_provider.dart';
import '../widgets/category_chip_selector.dart';
import '../widgets/paylater_installment_fields.dart';
import '../widgets/tx_datetime_selector.dart';

class AddTransactionSheet extends ConsumerStatefulWidget {
  final bool ojolQuickMode;
  final CapturedTxCandidate? initialCandidate;
  final VoidCallback? onCandidateSaved;
  final bool autoTriggerScan;

  const AddTransactionSheet({
    super.key,
    this.ojolQuickMode = false,
    this.initialCandidate,
    this.onCandidateSaved,
    this.autoTriggerScan = false,
  });

  @override
  ConsumerState<AddTransactionSheet> createState() =>
      _AddTransactionSheetState();
}

class _AddTransactionSheetState extends ConsumerState<AddTransactionSheet> {
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _customMonthlyCtrl = TextEditingController();
  String _type = 'expense';
  String _selectedCategory = 'Makan & Minum';
  bool _syncedInitialCategory = false;
  String? _walletId;
  String? _toWalletId;
  int _creditTenor = 1;
  bool _startNextMonth = true;
  DateTime _selectedDateTime = DateTime.now();
  bool _isCustomDateTime = false;
  bool _saving = false;
  bool _scanningOcr = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    if (widget.ojolQuickMode) {
      _type = 'side_income';
    }
    if (widget.initialCandidate != null) {
      _applyCandidate(widget.initialCandidate!, fromInit: true);
    }
    if (widget.autoTriggerScan) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scanReceipt(ImageSource.gallery);
      });
    }
    _amountCtrl.addListener(_onInputChanged);
    _customMonthlyCtrl.addListener(_onInputChanged);
  }

  void _applyCandidate(CapturedTxCandidate c, {bool fromInit = false}) {
    _type = c.type;
    _selectedCategory = c.suggestedCategory;
    _syncedInitialCategory = true;
    _walletId = c.matchedWalletId;
    _amountCtrl.text = ThousandsSeparatorFormatter.formatNumber(c.amount);
    _noteCtrl.text = c.merchantOrTitle;
    _selectedDateTime = c.capturedAt;
    _isCustomDateTime = true;
    if (!fromInit && mounted) {
      setState(() {});
    }
  }

  void _onInputChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _amountCtrl.removeListener(_onInputChanged);
    _customMonthlyCtrl.removeListener(_onInputChanged);
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    _customMonthlyCtrl.dispose();
    super.dispose();
  }

  String _firstAvailableCategory(String type, CustomPresetsState presets) {
    final defaults = CategoryChipSelector.defaultCategories[type] ?? const [];
    for (final item in defaults) {
      final lbl = item['label'] as String;
      if (!presets.isHidden(type, lbl)) return lbl;
    }
    final custom = presets.categoriesFor(type);
    return custom.isNotEmpty ? custom.first : '';
  }

  void _changeType(String newType) {
    final presets = ref.read(customPresetsProvider);
    setState(() {
      _type = newType;
      _selectedCategory = _firstAvailableCategory(newType, presets);
    });
  }

  Future<void> _scanReceipt(ImageSource source) async {
    HapticFeedback.lightImpact();
    setState(() {
      _scanningOcr = true;
      _errorMsg = null;
    });

    final wallets = ref.read(walletsProvider).valueOrNull ?? [];
    final presets = ref.read(customPresetsProvider);
    final availableCats = <String>[];
    for (final t in ['expense', 'income']) {
      final defaults = CategoryChipSelector.defaultCategories[t] ?? const [];
      for (final d in defaults) {
        final lbl = d['label'] as String;
        if (!presets.isHidden(t, lbl)) availableCats.add(lbl);
      }
      availableCats.addAll(presets.categoriesFor(t));
    }

    final res = await ReceiptOcrService.pickAndParse(
      source: source,
      wallets: wallets,
      availableCategories: availableCats,
    );

    if (!mounted) return;
    setState(() {
      _scanningOcr = false;
      if (res.candidate != null) {
        _applyCandidate(res.candidate!);
      } else if (res.errorMessage != null) {
        _errorMsg = res.errorMessage;
      }
    });
  }

  void _showOcrSourcePicker() {
    HapticFeedback.selectionClick();
    final pal = context.colors;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: pal.surface,
      constraints: const BoxConstraints(maxWidth: 430),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Scan Struk / Bukti Transfer QRIS',
                style: TextStyle(
                  color: pal.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Nominal, nama toko/tujuan, dan kategori akan terisi otomatis.',
                style: TextStyle(color: pal.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(LucideIcons.image, color: pal.primary),
                title: Text(
                  'Pilih Screenshot / Gambar dari Galeri',
                  style: TextStyle(
                    color: pal.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _scanReceipt(ImageSource.gallery);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(LucideIcons.camera, color: pal.primary),
                title: Text(
                  'Foto Struk Belanja dengan Kamera',
                  style: TextStyle(
                    color: pal.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _scanReceipt(ImageSource.camera);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDateTime,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDateTime = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _selectedDateTime.hour,
          _selectedDateTime.minute,
        );
        _isCustomDateTime = true;
      });
    }
  }

  Future<void> _pickTime() async {
    final picked =
        await TxDateTimeSelector.pickTime24h(context, _selectedDateTime);
    if (picked != null && mounted) {
      setState(() {
        _selectedDateTime = DateTime(
          _selectedDateTime.year,
          _selectedDateTime.month,
          _selectedDateTime.day,
          picked.hour,
          picked.minute,
        );
        _isCustomDateTime = true;
      });
    }
  }

  Future<void> _submit() async {
    final allWallets = ref.read(walletsProvider).valueOrNull ?? [];
    final wallets = _type == 'expense'
        ? allWallets.where((w) => !w.isCashLoan).toList()
        : allWallets.where((w) => !w.isCredit).toList();

    final amount = AmountCalculatorField.resolveAmount(_amountCtrl.text);
    if (wallets.isEmpty || amount <= 0) {
      setState(() => _errorMsg = 'Nominal > 0');
      return;
    }

    final selectedId =
        (_walletId != null && wallets.any((w) => w.id == _walletId))
            ? _walletId!
            : wallets.first.id;
    final fromWallet = wallets.firstWhere((w) => w.id == selectedId);
    final customTimestamp = _isCustomDateTime ? _selectedDateTime : null;

    setState(() {
      _saving = true;
      _errorMsg = null;
    });

    try {
      if (_type == 'transfer') {
        if (wallets.length < 2) {
          setState(() {
            _saving = false;
            _errorMsg = 'Min 2 wallets';
          });
          return;
        }
        final fallbackTo = wallets.firstWhere((w) => w.id != fromWallet.id).id;
        final targetId = (_toWalletId != null &&
                _toWalletId != fromWallet.id &&
                wallets.any((w) => w.id == _toWalletId))
            ? _toWalletId!
            : fallbackTo;
        final toWallet = wallets.firstWhere((w) => w.id == targetId);

        await ref.read(transactionsProvider.notifier).transferBetweenWallets(
              fromWallet: fromWallet,
              toWallet: toWallet,
              amount: amount,
              note: _noteCtrl.text.trim(),
              createdAt: customTimestamp,
            );
      } else {
        final rawNote = _noteCtrl.text.trim();
        final isPayLaterExpense =
            fromWallet.isPayLater && _type == 'expense';
        final tenorSuffix = isPayLaterExpense ? ' • ${_creditTenor}x' : '';
        final cleanCat = _selectedCategory.trim();
        final catPrefix = cleanCat.isNotEmpty
            ? '[$cleanCat$tenorSuffix]'
            : (tenorSuffix.isNotEmpty ? '[PayLater$tenorSuffix]' : '');

        final formattedNote = catPrefix.isEmpty
            ? rawNote
            : (rawNote.isEmpty ? catPrefix : '$catPrefix $rawNote');

        await ref.read(transactionsProvider.notifier).addTransaction(
              walletId: fromWallet.id,
              currentWalletBalance: fromWallet.balance,
              type: _type,
              amount: amount,
              note: formattedNote,
              createdAt: customTimestamp,
            );

        if (isPayLaterExpense) {
          final customMonthly =
              ThousandsSeparatorFormatter.parseNumber(_customMonthlyCtrl.text);
          final monthly = customMonthly > 0
              ? customMonthly
              : (amount / _creditTenor).ceil();
          final totalCommitment = monthly * _creditTenor;

          if (totalCommitment > amount) {
            final adjustedLimit =
                (fromWallet.balance - totalCommitment).clamp(0, 1 << 60);
            await ref
                .read(walletsProvider.notifier)
                .adjustBalance(fromWallet.id, adjustedLimit);
          }

          final contractTitle = rawNote.isEmpty
              ? '${fromWallet.name} (${cleanCat.isNotEmpty ? cleanCat : 'PayLater'})'
              : '${fromWallet.name} - $rawNote';

          await ref.read(installmentsProvider.notifier).addInstallment(
                title: contractTitle,
                monthlyAmount: monthly,
                tenor: _creditTenor,
                dueDay: fromWallet.dueDay,
                startNextMonth: _startNextMonth,
              );
        }
      }
      widget.onCandidateSaved?.call();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorMsg = 'Error: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final presets = ref.watch(customPresetsProvider);
    final designMap = ref.watch(cardDesignProvider);
    final allWallets = ref.watch(walletsProvider).valueOrNull ?? [];
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    if (!_syncedInitialCategory) {
      _syncedInitialCategory = true;
      _selectedCategory = _firstAvailableCategory(_type, presets);
    }

    final wallets = _type == 'expense'
        ? allWallets.where((w) => !w.isCashLoan).toList()
        : allWallets.where((w) => !w.isCredit).toList();

    final activeWalletId =
        (_walletId != null && wallets.any((w) => w.id == _walletId))
            ? _walletId
            : (wallets.isNotEmpty ? wallets.first.id : null);
    final activeWallet = activeWalletId != null
        ? wallets.firstWhere((w) => w.id == activeWalletId)
        : null;

    final otherWallets = wallets.where((w) => w.id != activeWalletId).toList();
    final activeToId = (_toWalletId != null &&
            _toWalletId != activeWalletId &&
            otherWallets.any((w) => w.id == _toWalletId))
        ? _toWalletId
        : (otherWallets.isNotEmpty ? otherWallets.first.id : null);

    final resolvedAmount = AmountCalculatorField.resolveAmount(_amountCtrl.text);
    final isPayLaterExpense =
        _type == 'expense' && activeWallet != null && activeWallet.isPayLater;

    final customMonthly =
        ThousandsSeparatorFormatter.parseNumber(_customMonthlyCtrl.text);
    final autoMonthly =
        resolvedAmount > 0 ? (resolvedAmount / _creditTenor).ceil() : 0;
    final effectiveMonthly =
        customMonthly > 0 ? customMonthly : autoMonthly;
    final requiredBalance = isPayLaterExpense
        ? (effectiveMonthly * _creditTenor)
        : resolvedAmount;

    final isOutgoing = _type == 'expense' || _type == 'transfer';
    final isInsufficient = isOutgoing &&
        activeWallet != null &&
        requiredBalance > activeWallet.balance;

    final canSubmit = !_saving &&
        wallets.isNotEmpty &&
        resolvedAmount > 0 &&
        !isInsufficient &&
        (_type != 'transfer' || otherWallets.isNotEmpty);

    final headerTitle = widget.ojolQuickMode
        ? (tr.isEn
            ? 'Quick Ojol Bonus / Tips'
            : 'Catat Insentif / Tips Ojol')
        : tr.recordTxTitle;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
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
                      widget.ojolQuickMode
                          ? LucideIcons.bike
                          : Iconsax.receipt_item,
                      size: 17,
                      color: pal.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      headerTitle,
                      style: TextStyle(
                        color: pal.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (!widget.ojolQuickMode)
                    InkWell(
                      onTap: _scanningOcr ? null : _showOcrSourcePicker,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: pal.primary.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: pal.primary.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              LucideIcons.scanLine,
                              size: 14,
                              color: pal.primary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _scanningOcr ? 'Scan...' : 'Scan Struk',
                              style: TextStyle(
                                color: pal.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              if (!widget.ojolQuickMode) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    _typeChip(
                      'expense',
                      tr.filterOut,
                      pal.danger,
                      LucideIcons.arrowUpRight,
                    ),
                    const SizedBox(width: 8),
                    _typeChip(
                      'income',
                      tr.filterIn,
                      pal.secondary,
                      LucideIcons.arrowDownLeft,
                    ),
                    const SizedBox(width: 8),
                    _typeChip(
                      'transfer',
                      'Transfer',
                      const Color(0xFFA855F7),
                      LucideIcons.arrowLeftRight,
                    ),
                  ],
                ),
              ],
              if (_type != 'transfer') ...[
                const SizedBox(height: 14),
                CategoryChipSelector(
                  transactionType: _type,
                  selectedCategory: _selectedCategory,
                  onSelected: (cat) => setState(() => _selectedCategory = cat),
                ),
              ],
              const SizedBox(height: 14),
              if (wallets.isEmpty)
                Text(tr.emptyWallets,
                    style: TextStyle(color: pal.danger, fontSize: 13))
              else ...[
                AppDropdownField<String>(
                  label: _type == 'transfer'
                      ? tr.fromWalletLabel
                      : tr.selectWalletLabel,
                  value: activeWalletId,
                  options: wallets
                      .map(
                        (w) => AppDropdownOption<String>(
                          value: w.id,
                          label: w.name,
                          subtitle: w.isPayLater
                              ? 'Limit ${CurrencyFormatter.format(w.balance)}'
                              : CurrencyFormatter.format(w.balance),
                          leading: BrandLogoBadge(
                            config: CardBrandConfig.resolveWithDesign(
                              walletName: w.name,
                              walletType: w.walletType,
                              walletId: w.id,
                              designMap: designMap,
                            ),
                            height: 22,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _walletId = v),
                ),
                if (_type == 'transfer' && otherWallets.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  AppDropdownField<String>(
                    label: tr.toWalletLabel,
                    value: activeToId,
                    options: otherWallets
                        .map(
                          (w) => AppDropdownOption<String>(
                            value: w.id,
                            label: w.name,
                            subtitle: CurrencyFormatter.format(w.balance),
                            leading: BrandLogoBadge(
                              config: CardBrandConfig.resolveWithDesign(
                                walletName: w.name,
                                walletType: w.walletType,
                                walletId: w.id,
                                designMap: designMap,
                              ),
                              height: 22,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _toWalletId = v),
                  ),
                ],
              ],
              const SizedBox(height: 12),
              AmountCalculatorField(
                controller: _amountCtrl,
                onSave: _submit,
                saveLabel: tr.isEn ? 'Save' : 'Simpan',
                canSave: canSubmit,
                saving: _saving,
              ),
              if (isPayLaterExpense) ...[
                const SizedBox(height: 12),
                PayLaterInstallmentFields(
                  wallet: activeWallet,
                  totalAmount: resolvedAmount,
                  selectedTenor: _creditTenor,
                  onTenorChanged: (t) => setState(() => _creditTenor = t),
                  startNextMonth: _startNextMonth,
                  onStartNextMonthChanged: (v) =>
                      setState(() => _startNextMonth = v),
                  customMonthlyController: _customMonthlyCtrl,
                ),
              ],
              if (isInsufficient) ...[
                const SizedBox(height: 10),
                Text(
                  '${activeWallet.name}: ${CurrencyFormatter.format(activeWallet.balance)}',
                  style: TextStyle(
                    color: pal.danger,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: _noteCtrl,
                scrollPadding: const EdgeInsets.only(bottom: 140),
                style: TextStyle(color: pal.textPrimary),
                decoration: InputDecoration(labelText: tr.optionalNoteLabel),
              ),
              const SizedBox(height: 12),
              TxDateTimeSelector(
                selectedDateTime: _selectedDateTime,
                isCustomDateTime: _isCustomDateTime,
                onSelectNow: () => setState(() {
                  _selectedDateTime = DateTime.now();
                  _isCustomDateTime = false;
                }),
                onSelectYesterday: () => setState(() {
                  _selectedDateTime =
                      DateTime.now().subtract(const Duration(days: 1));
                  _isCustomDateTime = true;
                }),
                onPickDate: _pickDate,
                onPickTime: _pickTime,
              ),
              if (_errorMsg != null) ...[
                const SizedBox(height: 10),
                Text(_errorMsg!,
                    style: TextStyle(color: pal.danger, fontSize: 12)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _typeChip(String value, String label, Color color, IconData icon) {
    final pal = context.colors;
    final selected = _type == value;
    return Expanded(
      child: InkWell(
        onTap: () => _changeType(value),
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.2) : pal.surfaceLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? color : pal.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: selected ? color : pal.textSecondary,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? color : pal.textSecondary,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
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