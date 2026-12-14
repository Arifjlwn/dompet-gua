import 'package:iconsax_flutter/iconsax_flutter.dart';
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
import '../../../installments/providers/installment_provider.dart';
import '../../../wallets/providers/wallet_provider.dart';
import '../../providers/transaction_provider.dart';
import '../widgets/category_chip_selector.dart';
import '../widgets/paylater_installment_fields.dart';
import '../widgets/tx_datetime_selector.dart';

class AddTransactionSheet extends ConsumerStatefulWidget {
  final bool ojolQuickMode;

  const AddTransactionSheet({super.key, this.ojolQuickMode = false});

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
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    if (widget.ojolQuickMode) {
      _type = 'side_income';
    }
    _amountCtrl.addListener(_onInputChanged);
    _customMonthlyCtrl.addListener(_onInputChanged);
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
                            config:
                                CardBrandConfig.resolve(w.name, w.walletType),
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
                              config:
                                  CardBrandConfig.resolve(w.name, w.walletType),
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
              AmountCalculatorField(controller: _amountCtrl),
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
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: pal.primary,
                    foregroundColor: const Color(0xFF090D16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: (_saving ||
                          wallets.isEmpty ||
                          isInsufficient ||
                          (_type == 'transfer' && otherWallets.isEmpty))
                      ? null
                      : _submit,
                  icon: const Icon(Iconsax.tick_circle, size: 18),
                  label: Text(
                    _saving ? tr.savingText : tr.saveTxBtn,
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