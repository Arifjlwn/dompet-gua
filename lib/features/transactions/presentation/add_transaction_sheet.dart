import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/providers/credit_limit_provider.dart';
import '../../../core/providers/custom_presets_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/amount_calculator_field.dart';
import '../../installments/providers/installment_provider.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../providers/transaction_provider.dart';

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

  static const Map _categoriesByType = {
    'expense': [
      {'label': 'Makan & Minum', 'icon': Icons.restaurant_rounded},
      {'label': 'Bensin & Parkir', 'icon': Icons.local_gas_station_rounded},
      {'label': 'Tagihan & Listrik', 'icon': Icons.receipt_long_rounded},
      {'label': 'Belanja', 'icon': Icons.shopping_bag_rounded},
      {'label': 'Kopi & Jajan', 'icon': Icons.local_cafe_rounded},
      {'label': 'Servis & Oli', 'icon': Icons.build_rounded},
    ],
    'income': [
      {'label': 'Gaji Bulanan', 'icon': Icons.payments_rounded},
      {'label': 'Bonus / THR', 'icon': Icons.card_giftcard_rounded},
      {'label': 'Cashback / Bunga', 'icon': Icons.savings_rounded},
      {'label': 'Lainnya', 'icon': Icons.add_circle_outline_rounded},
    ],
    'side_income': [
      {'label': 'Tarikan Reguler', 'icon': Icons.two_wheeler_rounded},
      {'label': 'Order Food / Express', 'icon': Icons.delivery_dining_rounded},
      {'label': 'Insentif / Bonus Poin', 'icon': Icons.bolt_rounded},
      {'label': 'Tips Pelanggan', 'icon': Icons.volunteer_activism_rounded},
    ],
  };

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
      final list = _categoriesByType[newType] as List?;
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
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: AppColors.primary,
            onPrimary: AppColors.background,
            surface: AppColors.surface,
            onSurface: Colors.white,
          ),
        ),
        child: child!,
      ),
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
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: AppColors.primary,
            onPrimary: AppColors.background,
            surface: AppColors.surface,
            onSurface: Colors.white,
          ),
        ),
        child: child!,
      ),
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

  Future<void> _openAddCategoryDialog() async {
    final ctrl = TextEditingController();
    final added = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Tambah Kategori Cepat',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: _dec('Contoh: Skincare, Kucing, Arisan'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.background,
            ),
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text(
              'Simpan',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
    ctrl.dispose();

    if (added != null && added.isNotEmpty) {
      await ref.read(customPresetsProvider.notifier).addCategory(_type, added);
      if (mounted) {
        setState(() => _selectedCategory = added);
      }
    }
  }

  Future<void> _submit() async {
    final wallets = ref.read(walletsProvider).valueOrNull ?? [];
    final amount = AmountCalculatorField.resolveAmount(_amountCtrl.text);
    if (wallets.isEmpty || amount <= 0) {
      setState(() => _errorMsg = 'Pilih dompet dan isi nominal lebih dari 0.');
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
            _errorMsg = 'Butuh minimal 2 dompet untuk transfer.';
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
        final tenorSuffix =
            (fromWallet.isCredit && _type == 'expense') ? ' • ${_creditTenor}x' : '';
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
          final meta = ref.read(creditLimitProvider)[fromWallet.id];
          final monthly = (amount / _creditTenor).ceil();
          final contractTitle = rawNote.isEmpty
              ? '${fromWallet.name} ($_selectedCategory)'
              : '${fromWallet.name} - $rawNote';

          await ref.read(installmentsProvider.notifier).addInstallment(
                title: contractTitle,
                monthlyAmount: monthly,
                tenor: _creditTenor,
                dueDay: meta?.dueDay ?? 10,
                startNextMonth: true,
              );
        }
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorMsg = 'Error database transaksi: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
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

    final categories = (_categoriesByType[_type] as List?) ?? [];
    final customCats = ref.watch(customPresetsProvider).categoriesFor(_type);
    final allCategories = [
      ...categories,
      ...customCats
          .map((c) => {'label': c, 'icon': Icons.label_outline_rounded}),
    ];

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
          20,
          20,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Catat Transaksi',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            Row(
              children: [
                _typeChip('expense', 'Keluar', AppColors.danger),
                const SizedBox(width: 6),
                _typeChip('income', 'Masuk', AppColors.secondary),
                const SizedBox(width: 6),
                _typeChip('side_income', 'Ojol', AppColors.primary),
                const SizedBox(width: 6),
                _typeChip('transfer', 'Transfer', const Color(0xFFA855F7)),
              ],
            ),
            if (allCategories.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text('KATEGORI CEPAT',
                  style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ...allCategories.map((cat) {
                    final label = cat['label'] as String;
                    final icon = cat['icon'] as IconData;
                    final active = _selectedCategory == label;
                    return InkWell(
                      onTap: () => setState(() => _selectedCategory = label),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.primary.withValues(alpha: 0.2)
                              : AppColors.surfaceLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color:
                                  active ? AppColors.primary : AppColors.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(icon,
                                size: 14,
                                color: active
                                    ? AppColors.primary
                                    : AppColors.textSecondary),
                            const SizedBox(width: 6),
                            Text(
                              label,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: active ? AppColors.primary : Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  InkWell(
                    onTap: _openAddCategoryDialog,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.primary),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add_rounded,
                              size: 14, color: AppColors.primary),
                          SizedBox(width: 4),
                          Text(
                            'Kategori',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            if (wallets.isEmpty)
              const Text('Buat minimal 1 dompet dulu di Beranda.',
                  style: TextStyle(color: AppColors.danger, fontSize: 13))
            else ...[
              DropdownButtonFormField<String>(
                initialValue: activeWalletId,
                isExpanded: true,
                decoration:
                    _dec(_type == 'transfer' ? 'Dari Dompet' : 'Pilih Dompet / Kartu'),
                dropdownColor: AppColors.surface,
                items: wallets
                    .map((w) => DropdownMenuItem(
                          value: w.id,
                          child: Text(
                            w.isCredit
                                ? '${w.name} (Sisa Limit: ${CurrencyFormatter.format(w.balance)})'
                                : '${w.name} (${CurrencyFormatter.format(w.balance)})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _walletId = v),
              ),
              if (_type == 'transfer') ...[
                const SizedBox(height: 12),
                if (otherWallets.isEmpty)
                  const Text('Butuh minimal 2 dompet untuk melakukan transfer.',
                      style: TextStyle(color: AppColors.warning, fontSize: 12))
                else
                  DropdownButtonFormField<String>(
                    initialValue: activeToId,
                    isExpanded: true,
                    decoration: _dec('Ke Dompet Tujuan'),
                    dropdownColor: AppColors.surface,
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
              const Text(
                'TENOR CICILAN / PAYLATER (OTOMATIS MASUK TAB CICILAN)',
                style: TextStyle(
                  color: Color(0xFFFDE047),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 8),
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
                                ? const Color(0xFFFACC15).withValues(alpha: 0.2)
                                : AppColors.surfaceLight,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: active
                                  ? const Color(0xFFFACC15)
                                  : AppColors.border,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            t == 1 ? '1x Bln Dpn' : '${t}x Bln',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: active
                                  ? const Color(0xFFFDE047)
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              if (resolvedAmount > 0) ...[
                const SizedBox(height: 6),
                Text(
                  'Estimasi tagihan: ${CurrencyFormatter.format((resolvedAmount / _creditTenor).ceil())} / bulan × $_creditTenor',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ],
            const SizedBox(height: 12),
            AmountCalculatorField(controller: _amountCtrl),
            if (isInsufficient) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.danger),
                ),
                child: Text(
                  activeWallet.isCredit
                      ? 'Sisa limit ${activeWallet.name} tidak cukup (${CurrencyFormatter.format(activeWallet.balance)}).'
                      : 'Saldo ${activeWallet.name} tidak cukup (${CurrencyFormatter.format(activeWallet.balance)}).',
                  style: const TextStyle(
                      color: AppColors.danger,
                      fontSize: 11,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _noteCtrl,
              decoration: _dec(_type == 'transfer'
                  ? 'Catatan Transfer (contoh: Topup Flazz, Tabungan)'
                  : 'Detail Tambahan (opsional, contoh: Checkout Shopee)'),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'WAKTU TRANSAKSI',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),
                Row(
                  children: [
                    _quickTimeTag(
                      label: 'Sekarang',
                      active: !_isCustomDateTime,
                      onTap: () => setState(() {
                        _selectedDateTime = DateTime.now();
                        _isCustomDateTime = false;
                      }),
                    ),
                    const SizedBox(width: 6),
                    _quickTimeTag(
                      label: 'Kemarin',
                      active: false,
                      onTap: () => setState(() {
                        _selectedDateTime =
                            DateTime.now().subtract(const Duration(days: 1));
                        _isCustomDateTime = true;
                      }),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 11),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _isCustomDateTime
                              ? AppColors.primary
                              : AppColors.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 15,
                            color: _isCustomDateTime
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _isCustomDateTime
                                  ? dateFmt.format(_selectedDateTime)
                                  : 'Hari ini (${dateFmt.format(_selectedDateTime)})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _isCustomDateTime
                                    ? AppColors.primary
                                    : Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: InkWell(
                    onTap: _pickTime,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 11),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _isCustomDateTime
                              ? AppColors.primary
                              : AppColors.border,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.access_time_rounded,
                            size: 15,
                            color: _isCustomDateTime
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            timeFmt.format(_selectedDateTime),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _isCustomDateTime
                                  ? AppColors.primary
                                  : Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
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
                  _saving
                      ? 'Memproses...'
                      : (_type == 'transfer'
                          ? 'Kirim Transfer'
                          : (isCreditExpense
                              ? 'Catat & Buat Jadwal Cicilan'
                              : 'Simpan Transaksi')),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickTimeTag({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: active
              ? AppColors.primary.withValues(alpha: 0.18)
              : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: active ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _typeChip(String value, String label, Color color) {
    final selected = _type == value;
    return Expanded(
      child: InkWell(
        onTap: () => _changeType(value),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? color.withValues(alpha: 0.22)
                : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? color : AppColors.border),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: selected ? color : AppColors.textSecondary,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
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