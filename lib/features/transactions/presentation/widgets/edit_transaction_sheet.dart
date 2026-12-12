import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_formatter.dart';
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
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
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

  Future<void> _confirmDelete() async {
    final wallet = widget.walletMap[widget.transaction.walletId];
    if (wallet == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Hapus Transaksi?'),
        content: Text(
          'Hapus "${widget.transaction.note}" (${CurrencyFormatter.format(widget.transaction.amount)})? Saldo dompet akan dikembalikan otomatis.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus & Kembalikan'),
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
            _errorMsg = 'Gagal menghapus: $e';
          });
        }
      }
    }
  }

  Future<void> _save() async {
    final cleanAmt = ThousandsSeparatorFormatter.parseNumber(_amountCtrl.text);
    if (cleanAmt <= 0) {
      setState(() => _errorMsg = 'Nominal harus lebih dari 0.');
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
          _errorMsg = 'Gagal menyimpan: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('dd MMM yyyy');
    final timeFmt = DateFormat('HH:mm');

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Edit Transaksi',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  IconButton(
                    onPressed: _saving ? null : _confirmDelete,
                    tooltip: 'Hapus Transaksi',
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: AppColors.danger),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _typeChip('Keluar', 'expense', AppColors.danger),
                  const SizedBox(width: 8),
                  _typeChip('Masuk', 'income', AppColors.secondary),
                  const SizedBox(width: 8),
                  _typeChip('Ojol', 'side_income', AppColors.primary),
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
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                decoration: InputDecoration(
                  labelText: 'Nominal (Rp)',
                  prefixText: 'Rp ',
                  prefixStyle: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                  filled: true,
                  fillColor: AppColors.surfaceLight,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _noteCtrl,
                decoration: InputDecoration(
                  labelText: 'Catatan Tambahan (opsional)',
                  filled: true,
                  fillColor: AppColors.surfaceLight,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedWalletId,
                isExpanded: true,
                dropdownColor: AppColors.surface,
                decoration: InputDecoration(
                  labelText: 'Dompet / Kartu',
                  filled: true,
                  fillColor: AppColors.surfaceLight,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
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
                    style:
                        const TextStyle(color: AppColors.danger, fontSize: 12)),
              ],
              const SizedBox(height: 16),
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
                  onPressed: _saving ? null : _save,
                  child: Text(
                    _saving ? 'Menyimpan...' : 'Simpan Perubahan',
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

  Widget _typeChip(String label, String value, Color activeColor) {
    final active = _selectedType == value;
    return Expanded(
      child: InkWell(
        onTap: () => _changeType(value),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active
                ? activeColor.withValues(alpha: 0.2)
                : AppColors.background,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active ? activeColor : AppColors.border,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: active ? activeColor : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}