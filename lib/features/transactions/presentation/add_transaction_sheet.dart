import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/amount_calculator_field.dart';
import '../../../core/widgets/smooth_motion.dart';
import '../../installments/providers/installment_provider.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../providers/transaction_provider.dart';
import 'widgets/category_chip_selector.dart';

class AddTransactionSheet extends ConsumerStatefulWidget {
  const AddTransactionSheet({super.key});

  @override
  ConsumerState<AddTransactionSheet> createState() =>
      _AddTransactionSheetState();
}

class _AddTransactionSheetState extends ConsumerState<AddTransactionSheet> {
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  String _type = 'expense';
  String _selectedCategory = 'Makan & Minum';
  String? _walletId;
  String? _toWalletId;
  int _creditTenor = 1;
  DateTime _selectedDateTime = DateTime.now();
  bool _isCustomDateTime = false;
  bool _saving = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _amountCtrl.addListener(_onAmountChanged);
  }

  void _onAmountChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _amountCtrl.removeListener(_onAmountChanged);
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _changeType(String newType) {
    setState(() {
      _type = newType;
      final list = CategoryChipSelector.defaultCategories[newType];
      if (list != null && list.isNotEmpty) {
        _selectedCategory = list.first['label'] as String;
      }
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
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDateTime),
    );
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
    final wallets = ref.read(walletsProvider).valueOrNull ?? [];
    final amount = AmountCalculatorField.resolveAmount(_amountCtrl.text);
    if (wallets.isEmpty || amount <= 0) {
      setState(() => _errorMsg = 'Nominal > 0');
      return;
    }

    final selectedId = _walletId ?? wallets.first.id;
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
        final targetId = (_toWalletId != null && _toWalletId != fromWallet.id)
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
        final tenorSuffix = (fromWallet.isCredit && _type == 'expense')
            ? ' • ${_creditTenor}x'
            : '';
        final formattedNote = rawNote.isEmpty
            ? '[$_selectedCategory$tenorSuffix]'
            : '[$_selectedCategory$tenorSuffix] $rawNote';

        await ref.read(transactionsProvider.notifier).addTransaction(
              walletId: fromWallet.id,
              currentWalletBalance: fromWallet.balance,
              type: _type,
              amount: amount,
              note: formattedNote,
              createdAt: customTimestamp,
            );

        if (fromWallet.isCredit && _type == 'expense') {
          final monthly = (amount / _creditTenor).ceil();
          final contractTitle = rawNote.isEmpty
              ? '${fromWallet.name} ($_selectedCategory)'
              : '${fromWallet.name} - $rawNote';

          await ref.read(installmentsProvider.notifier).addInstallment(
                title: contractTitle,
                monthlyAmount: monthly,
                tenor: _creditTenor,
                dueDay: fromWallet.dueDay,
                startNextMonth: true,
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
    final wallets = ref.watch(walletsProvider).valueOrNull ?? [];
    final activeWalletId =
        _walletId ?? (wallets.isNotEmpty ? wallets.first.id : null);
    final activeWallet = activeWalletId != null
        ? wallets.firstWhere((w) => w.id == activeWalletId)
        : null;

    final otherWallets = wallets.where((w) => w.id != activeWalletId).toList();
    final activeToId = (_toWalletId != null && _toWalletId != activeWalletId)
        ? _toWalletId
        : (otherWallets.isNotEmpty ? otherWallets.first.id : null);

    final resolvedAmount = AmountCalculatorField.resolveAmount(_amountCtrl.text);
    final isOutgoing = _type == 'expense' || _type == 'transfer';
    final isInsufficient = isOutgoing &&
        activeWallet != null &&
        resolvedAmount > activeWallet.balance;
    final isCreditExpense =
        _type == 'expense' && activeWallet != null && activeWallet.isCredit;

    final dateFmt = DateFormat('dd MMM yyyy');
    final timeFmt = DateFormat('HH:mm');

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
            Text(tr.recordTxTitle,
                style: TextStyle(
                    color: pal.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            Row(
              children: [
                _typeChip('expense', tr.filterOut, pal.danger),
                const SizedBox(width: 6),
                _typeChip('income', tr.filterIn, pal.secondary),
                const SizedBox(width: 6),
                _typeChip('side_income', tr.filterOjol, pal.primary),
                const SizedBox(width: 6),
                _typeChip('transfer', 'Transfer', const Color(0xFFA855F7)),
              ],
            ),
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
              DropdownButtonFormField<String>(
                initialValue: activeWalletId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: _type == 'transfer'
                      ? tr.fromWalletLabel
                      : tr.selectWalletLabel,
                ),
                dropdownColor: pal.surface,
                style: TextStyle(color: pal.textPrimary),
                items: wallets
                    .map((w) => DropdownMenuItem(
                          value: w.id,
                          child: Text(
                            '${w.name} (${CurrencyFormatter.format(w.balance)})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _walletId = v),
              ),
              if (_type == 'transfer' && otherWallets.isNotEmpty) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: activeToId,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: tr.toWalletLabel),
                  dropdownColor: pal.surface,
                  style: TextStyle(color: pal.textPrimary),
                  items: otherWallets
                      .map((w) => DropdownMenuItem(
                            value: w.id,
                            child: Text(
                              '${w.name} (${CurrencyFormatter.format(w.balance)})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _toWalletId = v),
                ),
              ],
            ],
            if (isCreditExpense) ...[
              const SizedBox(height: 12),
              Row(
                children: [1, 3, 6, 12].map((t) {
                  final active = _creditTenor == t;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: t == 12 ? 0 : 6),
                      child: InkWell(
                        onTap: () => setState(() => _creditTenor = t),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: active
                                ? pal.warning.withValues(alpha: 0.2)
                                : pal.surfaceLight,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: active ? pal.warning : pal.border),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${t}x',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: active ? pal.warning : pal.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 12),
            AmountCalculatorField(controller: _amountCtrl),
            if (isInsufficient) ...[
              const SizedBox(height: 10),
              Text(
                '${activeWallet.name}: ${CurrencyFormatter.format(activeWallet.balance)}',
                style: TextStyle(
                    color: pal.danger,
                    fontSize: 11,
                    fontWeight: FontWeight.w600),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _noteCtrl,
              style: TextStyle(color: pal.textPrimary),
              decoration: InputDecoration(labelText: tr.optionalNoteLabel),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tr.txTimeHeader,
                  style: TextStyle(
                    color: pal.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),
                Row(
                  children: [
                    _quickTimeTag(pal, tr.nowLabel, !_isCustomDateTime, () {
                      setState(() {
                        _selectedDateTime = DateTime.now();
                        _isCustomDateTime = false;
                      });
                    }),
                    const SizedBox(width: 6),
                    _quickTimeTag(pal, tr.yesterdayLabel, false, () {
                      setState(() {
                        _selectedDateTime =
                            DateTime.now().subtract(const Duration(days: 1));
                        _isCustomDateTime = true;
                      });
                    }),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today_rounded, size: 15),
                    label: Text(dateFmt.format(_selectedDateTime),
                        style: const TextStyle(fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    onPressed: _pickTime,
                    icon: const Icon(Icons.access_time_rounded, size: 15),
                    label: Text(timeFmt.format(_selectedDateTime),
                        style: const TextStyle(fontSize: 12)),
                  ),
                ),
              ],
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
              child: ElevatedButton(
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
                child: Text(
                  _saving ? tr.savingText : tr.saveTxBtn,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickTimeTag(
      AppPalette pal, String label, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: active ? pal.primary.withValues(alpha: 0.18) : pal.surfaceLight,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? pal.primary : pal.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: active ? pal.primary : pal.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _typeChip(String value, String label, Color color) {
    final pal = context.colors;
    final selected = _type == value;
    return Expanded(
      child: InkWell(
        onTap: () => _changeType(value),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? color.withValues(alpha: 0.2)
                : pal.surfaceLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? color : pal.border),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: selected ? color : pal.textSecondary,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}