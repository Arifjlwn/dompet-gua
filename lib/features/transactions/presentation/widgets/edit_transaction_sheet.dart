import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_formatter.dart';
import '../../../../core/widgets/smooth_motion.dart';
import '../../../wallets/models/wallet_model.dart';
import '../../models/transaction_model.dart';
import '../../providers/transaction_provider.dart';
import 'category_chip_selector.dart';

class EditTransactionSheet extends ConsumerStatefulWidget {
  final TransactionModel transaction;
  final List<WalletModel> wallets;
  final Map<String, WalletModel> walletMap;

  const EditTransactionSheet({
    super.key,
    required this.transaction,
    required this.wallets,
    required this.walletMap,
  });

  static Future<void> show(
    BuildContext context, {
    required TransactionModel transaction,
    required List<WalletModel> wallets,
    required Map<String, WalletModel> walletMap,
  }) {
    final pal = context.colors;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: pal.surface,
      constraints: const BoxConstraints(maxWidth: 430),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => EditTransactionSheet(
        transaction: transaction,
        wallets: wallets,
        walletMap: walletMap,
      ),
    );
  }

  @override
  ConsumerState<EditTransactionSheet> createState() =>
      _EditTransactionSheetState();
}

class _EditTransactionSheetState extends ConsumerState<EditTransactionSheet> {
  late final TextEditingController _amountCtrl = TextEditingController(
    text: ThousandsSeparatorFormatter.formatNumber(widget.transaction.amount),
  );
  late final TextEditingController _noteCtrl = TextEditingController(
    text: widget.transaction.parsedCleanNote,
  );
  late String _selectedType = widget.transaction.type;
  late String _selectedCategory = widget.transaction.parsedCategory;
  late String _selectedWalletId =
      widget.walletMap.containsKey(widget.transaction.walletId)
          ? widget.transaction.walletId
          : widget.wallets.first.id;
  late DateTime _selectedDateTime = widget.transaction.createdAt.toLocal();

  bool _saving = false;
  String? _errorMsg;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _changeType(String newType) {
    setState(() {
      _selectedType = newType;
      final list = CategoryChipSelector.defaultCategories[newType];
      if (list != null && list.isNotEmpty) {
        _selectedCategory = list.first['label'] as String;
      }
    });
  }

  Future<void> _confirmDelete(AppStrings tr) async {
    final pal = context.colors;
    final wallet = widget.walletMap[widget.transaction.walletId];
    if (wallet == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        title: Text(tr.deleteTxTitle,
            style: TextStyle(color: pal.textPrimary)),
        content: Text(
          '${widget.transaction.note} (${CurrencyFormatter.format(widget.transaction.amount)})\n${tr.deleteTxConfirm}',
          style: TextStyle(color: pal.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: pal.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr.deleteAndRefundBtn),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _saving = true);
      try {
        await ref
            .read(transactionsProvider.notifier)
            .deleteTransaction(widget.transaction, wallet.balance);
        if (mounted) Navigator.pop(context);
      } catch (e) {
        if (mounted) {
          setState(() {
            _saving = false;
            _errorMsg = 'Error: $e';
          });
        }
      }
    }
  }

  Future<void> _save() async {
    final cleanAmt = ThousandsSeparatorFormatter.parseNumber(_amountCtrl.text);
    if (cleanAmt <= 0) {
      setState(() => _errorMsg = 'Nominal > 0');
      return;
    }
    setState(() {
      _saving = true;
      _errorMsg = null;
    });
    try {
      final combinedNote =
          TransactionModel.composeNote(_selectedCategory, _noteCtrl.text);
      await ref.read(transactionsProvider.notifier).updateTransaction(
            oldTx: widget.transaction,
            newWalletId: _selectedWalletId,
            newType: _selectedType,
            newAmount: cleanAmt,
            newNote: combinedNote,
            newCreatedAt: _selectedDateTime,
            walletMap: widget.walletMap,
          );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _errorMsg = 'Error: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final dateFmt = DateFormat('dd MMM yyyy');
    final timeFmt = DateFormat('HH:mm');

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SheetDragHandle(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    tr.editTxTitle,
                    style: TextStyle(
                        color: pal.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w800),
                  ),
                  IconButton(
                    onPressed: _saving ? null : () => _confirmDelete(tr),
                    icon: Icon(Icons.delete_outline_rounded, color: pal.danger),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _typeChip(pal, tr.filterOut, 'expense', pal.danger),
                  const SizedBox(width: 8),
                  _typeChip(pal, tr.filterIn, 'income', pal.secondary),
                  const SizedBox(width: 8),
                  _typeChip(pal, tr.filterOjol, 'side_income', pal.primary),
                ],
              ),
              const SizedBox(height: 14),
              CategoryChipSelector(
                transactionType: _selectedType,
                selectedCategory: _selectedCategory,
                onSelected: (cat) => setState(() => _selectedCategory = cat),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _amountCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  ThousandsSeparatorFormatter(),
                ],
                style: TextStyle(
                    color: pal.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800),
                decoration: InputDecoration(
                  labelText: tr.amountLabel,
                  prefixText: CurrencyFormatter.symbol,
                  prefixStyle: TextStyle(
                    color: pal.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _noteCtrl,
                style: TextStyle(color: pal.textPrimary),
                decoration: InputDecoration(labelText: tr.optionalNoteLabel),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedWalletId,
                isExpanded: true,
                dropdownColor: pal.surface,
                style: TextStyle(color: pal.textPrimary),
                decoration: InputDecoration(labelText: tr.selectWalletLabel),
                items: widget.wallets
                    .map(
                      (w) => DropdownMenuItem(
                        value: w.id,
                        child: Text(
                          '${w.name} (${CurrencyFormatter.format(w.balance)})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _selectedWalletId = v);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final d = await showDatePicker(
                          context: context,
                          initialDate: _selectedDateTime,
                          firstDate: DateTime(2020),
                          lastDate:
                              DateTime.now().add(const Duration(days: 365)),
                        );
                        if (d != null) {
                          setState(() {
                            _selectedDateTime = DateTime(
                              d.year,
                              d.month,
                              d.day,
                              _selectedDateTime.hour,
                              _selectedDateTime.minute,
                            );
                          });
                        }
                      },
                      icon: const Icon(Icons.calendar_today_rounded, size: 15),
                      label: Text(dateFmt.format(_selectedDateTime),
                          style: const TextStyle(fontSize: 12)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final t = await showTimePicker(
                          context: context,
                          initialTime:
                              TimeOfDay.fromDateTime(_selectedDateTime),
                        );
                        if (t != null) {
                          setState(() {
                            _selectedDateTime = DateTime(
                              _selectedDateTime.year,
                              _selectedDateTime.month,
                              _selectedDateTime.day,
                              t.hour,
                              t.minute,
                            );
                          });
                        }
                      },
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
              const SizedBox(height: 16),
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
                  onPressed: _saving ? null : _save,
                  child: Text(
                    _saving ? tr.savingText : tr.saveChangesBtn,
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

  Widget _typeChip(
      AppPalette pal, String label, String value, Color activeColor) {
    final active = _selectedType == value;
    return Expanded(
      child: InkWell(
        onTap: () => _changeType(value),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active
                ? activeColor.withValues(alpha: 0.18)
                : pal.surfaceLight,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: active ? activeColor : pal.border),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: active ? activeColor : pal.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}