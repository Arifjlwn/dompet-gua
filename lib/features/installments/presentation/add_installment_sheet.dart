import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/thousands_formatter.dart';
import '../../wallets/models/wallet_model.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../providers/installment_provider.dart';

class AddInstallmentSheet extends ConsumerStatefulWidget {
  const AddInstallmentSheet({super.key});

  @override
  ConsumerState<AddInstallmentSheet> createState() => _AddInstallmentSheetState();
}

class _AddInstallmentSheetState extends ConsumerState<AddInstallmentSheet> {
  final _titleCtrl = TextEditingController();
  final _subNoteCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _disbursedCtrl = TextEditingController();
  final _tenorCtrl = TextEditingController(text: '3');
  final _dueDayCtrl = TextEditingController(text: '29');

  String _entryMode = 'installment'; // installment | loan
  bool _variableMonthly = false;
  bool _startNextMonth = false;
  int _variableMonths = 3;
  final List<TextEditingController> _monthCtrls = [];

  String? _targetWalletId;
  bool _deductCreditLimit = false;
  String? _creditWalletId;

  bool _saving = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _amountCtrl.addListener(_onInputChanged);
    _disbursedCtrl.addListener(_onInputChanged);
    _tenorCtrl.addListener(_onInputChanged);
    _dueDayCtrl.addListener(_onInputChanged);
    _syncMonthControllers(3);
  }

  void _syncMonthControllers(int count) {
    while (_monthCtrls.length < count) {
      final c = TextEditingController();
      c.addListener(_onInputChanged);
      _monthCtrls.add(c);
    }
    while (_monthCtrls.length > count) {
      final removed = _monthCtrls.removeLast();
      removed.removeListener(_onInputChanged);
      removed.dispose();
    }
  }

  void _onInputChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _amountCtrl.removeListener(_onInputChanged);
    _disbursedCtrl.removeListener(_onInputChanged);
    _tenorCtrl.removeListener(_onInputChanged);
    _dueDayCtrl.removeListener(_onInputChanged);
    _titleCtrl.dispose();
    _subNoteCtrl.dispose();
    _amountCtrl.dispose();
    _disbursedCtrl.dispose();
    _tenorCtrl.dispose();
    _dueDayCtrl.dispose();
    for (final c in _monthCtrls) {
      c.removeListener(_onInputChanged);
      c.dispose();
    }
    super.dispose();
  }

  void _selectCreditProvider(WalletModel w) {
    setState(() {
      _titleCtrl.text = w.name;
      _dueDayCtrl.text = '${w.dueDay}';
      _creditWalletId = w.id;
      if (_entryMode == 'loan') {
        _deductCreditLimit = true;
      }
    });
  }

  List<int> _resolveMonthlyAmounts() {
    if (_variableMonthly) {
      return _monthCtrls
          .map((c) => ThousandsSeparatorFormatter.parseNumber(c.text))
          .toList();
    }
    final monthly = ThousandsSeparatorFormatter.parseNumber(_amountCtrl.text);
    final tenor = (int.tryParse(_tenorCtrl.text.trim()) ?? 0).clamp(1, 240);
    return List<int>.filled(tenor, monthly);
  }

  Future<void> _submit() async {
    final providerTitle = _titleCtrl.text.trim();
    final subNote = _subNoteCtrl.text.trim();
    final fullTitle =
        subNote.isEmpty ? providerTitle : '$providerTitle - $subNote';
    final dueDay = (int.tryParse(_dueDayCtrl.text.trim()) ?? 0).clamp(1, 31);
    final amounts = _resolveMonthlyAmounts();

    if (providerTitle.isEmpty) {
      setState(() => _errorMsg = 'Nama penyedia / tagihan wajib diisi.');
      return;
    }
    if (amounts.isEmpty || amounts.any((a) => a <= 0)) {
      setState(() => _errorMsg = _variableMonthly
          ? 'Semua nominal angsuran tiap bulan wajib lebih dari 0.'
          : 'Nominal per bulan wajib lebih dari 0.');
      return;
    }

    final allWallets = ref.read(walletsProvider).valueOrNull ?? [];
    final cashWallets = allWallets.where((w) => !w.isCredit).toList();
    final creditWallets = allWallets.where((w) => w.isCredit).toList();

    final disbursed =
        ThousandsSeparatorFormatter.parseNumber(_disbursedCtrl.text);
    if (_entryMode == 'loan') {
      if (cashWallets.isEmpty) {
        setState(() => _errorMsg =
            'Buat minimal 1 rekening bank / e-wallet penerima dana.');
        return;
      }
      if (disbursed <= 0) {
        setState(
            () => _errorMsg = 'Isi nominal dana cair yang masuk ke rekening.');
        return;
      }
    }

    setState(() {
      _saving = true;
      _errorMsg = null;
    });

    try {
      if (_entryMode == 'loan') {
        final targetId = _targetWalletId ?? cashWallets.first.id;
        final targetWallet = cashWallets.firstWhere((w) => w.id == targetId);
        final creditWallet = (_deductCreditLimit && creditWallets.isNotEmpty)
            ? creditWallets.firstWhere(
                (w) => w.id == (_creditWalletId ?? creditWallets.first.id),
              )
            : null;

        await ref.read(installmentsProvider.notifier).disburseLoan(
              title: fullTitle,
              disbursedAmount: disbursed,
              targetWallet: targetWallet,
              monthlyAmounts: amounts,
              dueDay: dueDay,
              startNextMonth: _startNextMonth,
              creditLimitWallet: creditWallet,
              limitUsedAmount: disbursed,
            );
      } else {
        await ref.read(installmentsProvider.notifier).addCustomInstallment(
              title: fullTitle,
              monthlyAmounts: amounts,
              dueDay: dueDay,
              startNextMonth: _startNextMonth,
            );
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorMsg = 'Error database: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final allWallets = ref.watch(walletsProvider).valueOrNull ?? [];
    final cashWallets = allWallets.where((w) => !w.isCredit).toList();
    final creditWallets = allWallets.where((w) => w.isCredit).toList();

    final activeTargetId = _targetWalletId ??
        (cashWallets.isNotEmpty ? cashWallets.first.id : null);
    final activeCreditId = _creditWalletId ??
        (creditWallets.isNotEmpty ? creditWallets.first.id : null);

    final amounts = _resolveMonthlyAmounts();
    final totalCommitment = amounts.fold<int>(0, (s, a) => s + a);
    final dueDay = (int.tryParse(_dueDayCtrl.text.trim()) ?? 29).clamp(1, 31);

    final now = DateTime.now();
    final offset = _startNextMonth ? 1 : 0;
    final firstMonth = DateTime(now.year, now.month + offset, 1);
    final maxDay = DateTime(firstMonth.year, firstMonth.month + 1, 0).day;
    final firstDueDate = DateTime(
        firstMonth.year, firstMonth.month, dueDay > maxDay ? maxDay : dueDay);
    final dateFmt = DateFormat('dd MMM yyyy');
    final monthNameFmt = DateFormat('MMM yyyy');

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
            const Text('Tambah Cicilan / Pinjaman',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),

            Row(
              children: [
                _modePill(
                  label: 'Cicilan / PayLater',
                  active: _entryMode == 'installment',
                  onTap: () => setState(() {
                    _entryMode = 'installment';
                    _startNextMonth = false;
                  }),
                ),
                const SizedBox(width: 8),
                _modePill(
                  label: 'Pinjaman Cair',
                  active: _entryMode == 'loan',
                  onTap: () => setState(() {
                    _entryMode = 'loan';
                    _startNextMonth = true;
                  }),
                ),
              ],
            ),

            if (creditWallets.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'PILIH PENYEDIA (OTOMATIS GABUNG TAGIHAN BULANAN)',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: creditWallets.map((w) {
                  final active = _titleCtrl.text.trim().toLowerCase() ==
                      w.name.trim().toLowerCase();
                  return InkWell(
                    onTap: () => _selectCreditProvider(w),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: active
                            ? AppColors.primary.withValues(alpha: 0.2)
                            : AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: active ? AppColors.primary : AppColors.border,
                        ),
                      ),
                      child: Text(
                        '${w.name} (Tgl ${w.dueDay})',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: active ? AppColors.primary : Colors.white,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],

            const SizedBox(height: 12),
            TextField(
              controller: _titleCtrl,
              onChanged: (_) => setState(() {}),
              textCapitalization: TextCapitalization.words,
              decoration: _dec('Nama Penyedia / Akun (contoh: SeaBank Pinjam, Spaylater)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _subNoteCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: _dec('Keterangan Sub-Kontrak (opsional, contoh: Cair 08 Des)'),
            ),

            if (_entryMode == 'loan') ...[
              const SizedBox(height: 12),
              TextField(
                controller: _disbursedCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  ThousandsSeparatorFormatter(),
                ],
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                decoration:
                    _dec('Dana Cair Bersih Masuk Rekening (Rp)').copyWith(
                  prefixText: 'Rp ',
                  prefixStyle: const TextStyle(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (cashWallets.isEmpty)
                const Text('Buat rekening bank / e-wallet dulu di Beranda.',
                    style: TextStyle(color: AppColors.danger, fontSize: 12))
              else
                DropdownButtonFormField<String>(
                  initialValue: activeTargetId,
                  isExpanded: true,
                  dropdownColor: AppColors.surface,
                  decoration: _dec('Masuk ke Rekening / E-Wallet'),
                  items: cashWallets
                      .map((w) => DropdownMenuItem(
                            value: w.id,
                            child: Text(
                              '${w.name} (${CurrencyFormatter.format(w.balance)})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _targetWalletId = v),
                ),
              if (creditWallets.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Potong Limit Kartu Pinjaman',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                    Switch(
                      activeThumbColor: AppColors.primary,
                      value: _deductCreditLimit,
                      onChanged: (v) =>
                          setState(() => _deductCreditLimit = v),
                    ),
                  ],
                ),
                if (_deductCreditLimit)
                  DropdownButtonFormField<String>(
                    initialValue: activeCreditId,
                    isExpanded: true,
                    dropdownColor: AppColors.surface,
                    decoration: _dec('Akun Limit Pinjaman'),
                    items: creditWallets
                        .map((w) => DropdownMenuItem(
                              value: w.id,
                              child: Text(
                                '${w.name} (Sisa: ${CurrencyFormatter.format(w.balance)})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _creditWalletId = v),
                  ),
              ],
            ],

            const SizedBox(height: 14),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'SKEMA ANGSURAN',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                  ),
                ),
                Row(
                  children: [
                    _miniToggle(
                      label: 'Nominal Sama',
                      active: !_variableMonthly,
                      onTap: () => setState(() => _variableMonthly = false),
                    ),
                    const SizedBox(width: 6),
                    _miniToggle(
                      label: 'Beda per Bulan',
                      active: _variableMonthly,
                      onTap: () => setState(() => _variableMonthly = true),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),

            if (!_variableMonthly) ...[
              TextField(
                controller: _amountCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  ThousandsSeparatorFormatter(),
                ],
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                decoration: _dec('Nominal Tagihan per Bulan (Rp)').copyWith(
                  prefixText: 'Rp ',
                  prefixStyle: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _tenorCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(3),
                      ],
                      decoration: _dec('Tenor (Bulan)'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _dueDayCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(2),
                      ],
                      decoration: _dec('Tgl Jatuh Tempo (1-31)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [1, 3, 6, 12].map((t) {
                  final currentTenor =
                      int.tryParse(_tenorCtrl.text.trim()) ?? 0;
                  final active = currentTenor == t;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: t == 12 ? 0 : 8),
                      child: InkWell(
                        onTap: () => setState(() => _tenorCtrl.text = '$t'),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.primary.withValues(alpha: 0.2)
                                : AppColors.surfaceLight,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color:
                                  active ? AppColors.primary : AppColors.border,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${t}x Bln',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: active
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Jumlah Bulan:',
                              style: TextStyle(fontSize: 12)),
                          Row(
                            children: [
                              InkWell(
                                onTap: _variableMonths > 1
                                    ? () => setState(() {
                                          _variableMonths--;
                                          _syncMonthControllers(
                                              _variableMonths);
                                        })
                                    : null,
                                child: const Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(Icons.remove_circle_outline,
                                      size: 20, color: AppColors.primary),
                                ),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                child: Text(
                                  '$_variableMonths',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14),
                                ),
                              ),
                              InkWell(
                                onTap: _variableMonths < 12
                                    ? () => setState(() {
                                          _variableMonths++;
                                          _syncMonthControllers(
                                              _variableMonths);
                                        })
                                    : null,
                                child: const Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(Icons.add_circle_outline,
                                      size: 20, color: AppColors.primary),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 110,
                    child: TextField(
                      controller: _dueDayCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(2),
                      ],
                      decoration: _dec('Tgl Tempo'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ...List.generate(_variableMonths, (i) {
                final mDate = DateTime(now.year, now.month + offset + i, 1);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextField(
                    controller: _monthCtrls[i],
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      ThousandsSeparatorFormatter(),
                    ],
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700),
                    decoration: _dec(
                            'Bulan ke-${i + 1} (${monthNameFmt.format(mDate)})')
                        .copyWith(prefixText: 'Rp '),
                  ),
                );
              }),
            ],

            const SizedBox(height: 12),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'MULAI TAGIHAN PERTAMA',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                  ),
                ),
                Row(
                  children: [
                    _miniToggle(
                      label: 'Bulan Ini',
                      active: !_startNextMonth,
                      onTap: () => setState(() => _startNextMonth = false),
                    ),
                    const SizedBox(width: 6),
                    _miniToggle(
                      label: 'Bulan Depan',
                      active: _startNextMonth,
                      onTap: () => setState(() => _startNextMonth = true),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('TOTAL KEWAJIBAN BAYAR',
                          style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8)),
                      const SizedBox(height: 3),
                      Text(
                        CurrencyFormatter.format(totalCommitment),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('JATUH TEMPO KE-1',
                          style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8)),
                      const SizedBox(height: 3),
                      Text(
                        dateFmt.format(firstDueDate),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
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
                onPressed: _saving ? null : _submit,
                child: Text(
                  _saving
                      ? 'Menyimpan...'
                      : (_entryMode == 'loan'
                          ? 'Cairkan ke Saldo & Buat Jadwal'
                          : 'Buat Jadwal Cicilan'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _modePill({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: active
                ? AppColors.primary.withValues(alpha: 0.2)
                : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: active ? AppColors.primary : AppColors.border,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: active ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _miniToggle({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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