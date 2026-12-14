import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/thousands_formatter.dart';
import '../../../core/widgets/smooth_motion.dart';
import '../../wallets/models/wallet_model.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../providers/installment_provider.dart';
import 'widgets/loan_disbursement_fields.dart';
import 'widgets/ongoing_installment_fields.dart';
import 'widgets/variable_installment_fields.dart';

class AddInstallmentSheet extends ConsumerStatefulWidget {
  const AddInstallmentSheet({super.key});

  @override
  ConsumerState<AddInstallmentSheet> createState() =>
      _AddInstallmentSheetState();
}

class _AddInstallmentSheetState extends ConsumerState<AddInstallmentSheet> {
  final _titleCtrl = TextEditingController();
  final _subNoteCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _disbursedCtrl = TextEditingController();
  final _tenorCtrl = TextEditingController(text: '3');
  final _dueDayCtrl = TextEditingController(text: '29');
  final _startNoCtrl = TextEditingController(text: '2');
  final _contractTotalTenorCtrl = TextEditingController(text: '6');

  String _entryMode = 'installment';
  bool _isOngoing = false;
  bool _variableMonthly = false;
  bool _startNextMonth = false;
  int _variableMonths = 3;
  final List<TextEditingController> _monthCtrls = [];

  String? _targetWalletId;
  bool _deductCreditLimit = true;
  String? _creditWalletId;

  bool _saving = false;
  String? _errorMsg;

  bool get _isNewDisbursement => _entryMode == 'loan' && !_isOngoing;

  @override
  void initState() {
    super.initState();
    _amountCtrl.addListener(_onInputChanged);
    _disbursedCtrl.addListener(_onInputChanged);
    _tenorCtrl.addListener(_onInputChanged);
    _dueDayCtrl.addListener(_onInputChanged);
    _startNoCtrl.addListener(_onOngoingChanged);
    _contractTotalTenorCtrl.addListener(_onOngoingChanged);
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

  void _fillAllVariableFromFirst() {
    if (_monthCtrls.length <= 1) return;
    final template = _monthCtrls.first.text.trim();
    if (template.isEmpty) return;
    for (int i = 1; i < _monthCtrls.length; i++) {
      _monthCtrls[i].text = template;
    }
    setState(() {});
  }

  void _onInputChanged() {
    if (mounted) setState(() {});
  }

  void _onOngoingChanged() {
    if (!mounted) return;
    if (_isOngoing && _variableMonthly) {
      _variableMonths = _ongoingRemainingCount.clamp(1, 240);
      _syncMonthControllers(_variableMonths);
    }
    setState(() {});
  }

  @override
  void dispose() {
    _amountCtrl.removeListener(_onInputChanged);
    _disbursedCtrl.removeListener(_onInputChanged);
    _tenorCtrl.removeListener(_onInputChanged);
    _dueDayCtrl.removeListener(_onInputChanged);
    _startNoCtrl.removeListener(_onOngoingChanged);
    _contractTotalTenorCtrl.removeListener(_onOngoingChanged);
    _titleCtrl.dispose();
    _subNoteCtrl.dispose();
    _amountCtrl.dispose();
    _disbursedCtrl.dispose();
    _tenorCtrl.dispose();
    _dueDayCtrl.dispose();
    _startNoCtrl.dispose();
    _contractTotalTenorCtrl.dispose();
    for (final c in _monthCtrls) {
      c.removeListener(_onInputChanged);
      c.dispose();
    }
    super.dispose();
  }

  bool _isLoanProviderName(String name) {
    final lower = name.toLowerCase();
    return lower.contains('pinjam') ||
        lower.contains('loan') ||
        lower.contains('kta') ||
        lower.contains('tunai');
  }

  int get _ongoingRemainingCount {
    final startNo = (int.tryParse(_startNoCtrl.text.trim()) ?? 1).clamp(1, 240);
    final total =
        (int.tryParse(_contractTotalTenorCtrl.text.trim()) ?? startNo)
            .clamp(startNo, 240);
    return (total - startNo + 1).clamp(1, 240);
  }

  void _selectCreditProvider(WalletModel w) {
    setState(() {
      _titleCtrl.text = w.name;
      _dueDayCtrl.text = '${w.dueDay}';
      _creditWalletId = w.id;
      if (_isNewDisbursement) _deductCreditLimit = true;
    });
  }

  List<int> _resolveMonthlyAmounts() {
    if (_variableMonthly) {
      return _monthCtrls
          .map((c) => ThousandsSeparatorFormatter.parseNumber(c.text))
          .toList();
    }
    final monthly = ThousandsSeparatorFormatter.parseNumber(_amountCtrl.text);
    final count = _isOngoing
        ? _ongoingRemainingCount
        : (int.tryParse(_tenorCtrl.text.trim()) ?? 0).clamp(1, 240);
    return List<int>.filled(count, monthly);
  }

  Future<void> _submit() async {
    final providerTitle = _titleCtrl.text.trim();
    final subNote = _subNoteCtrl.text.trim();
    final needsLoanTag =
        _entryMode == 'loan' && !_isLoanProviderName(providerTitle);
    final taggedProvider =
        needsLoanTag ? '[Pinjaman] $providerTitle' : providerTitle;
    final fullTitle =
        subNote.isEmpty ? taggedProvider : '$taggedProvider - $subNote';

    final dueDay = (int.tryParse(_dueDayCtrl.text.trim()) ?? 0).clamp(1, 31);
    final amounts = _resolveMonthlyAmounts();

    if (providerTitle.isEmpty ||
        amounts.isEmpty ||
        amounts.any((a) => a <= 0)) {
      setState(() => _errorMsg = 'Invalid input');
      return;
    }

    final allWallets = ref.read(walletsProvider).valueOrNull ?? [];
    final cashWallets = allWallets.where((w) => !w.isCredit).toList();
    final creditWallets = allWallets.where((w) => w.isCredit).toList();

    final disbursed =
        ThousandsSeparatorFormatter.parseNumber(_disbursedCtrl.text);
    if (_isNewDisbursement && (cashWallets.isEmpty || disbursed <= 0)) {
      setState(() => _errorMsg = 'Invalid disbursement');
      return;
    }

    final startNo = _isOngoing
        ? (int.tryParse(_startNoCtrl.text.trim()) ?? 1).clamp(1, 240)
        : 1;
    final totalOverride = _isOngoing
        ? (int.tryParse(_contractTotalTenorCtrl.text.trim()) ?? startNo)
            .clamp(startNo, 240)
        : null;

    setState(() {
      _saving = true;
      _errorMsg = null;
    });

    try {
      if (_isNewDisbursement) {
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
              startInstallmentNo: startNo,
              totalTenorOverride: totalOverride,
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

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final allWallets = ref.watch(walletsProvider).valueOrNull ?? [];
    final cashWallets = allWallets.where((w) => !w.isCredit).toList();
    final creditWallets = allWallets.where((w) => w.isCredit).toList();

    final filteredProviders = creditWallets.where((w) {
      final isLoanWallet = _isLoanProviderName(w.name);
      return _entryMode == 'loan' ? isLoanWallet : !isLoanWallet;
    }).toList();
    final providerChips =
        filteredProviders.isNotEmpty ? filteredProviders : creditWallets;

    final activeTargetId = _targetWalletId ??
        (cashWallets.isNotEmpty ? cashWallets.first.id : null);
    final activeCreditId = _creditWalletId ??
        (providerChips.isNotEmpty
            ? providerChips.first.id
            : (creditWallets.isNotEmpty ? creditWallets.first.id : null));

    final amounts = _resolveMonthlyAmounts();
    final totalCommitment = amounts.fold<int>(0, (s, a) => s + a);
    final dueDay = (int.tryParse(_dueDayCtrl.text.trim()) ?? 29).clamp(1, 31);

    final startNo = _isOngoing
        ? (int.tryParse(_startNoCtrl.text.trim()) ?? 1).clamp(1, 240)
        : 1;
    final totalTenorOverride = _isOngoing
        ? (int.tryParse(_contractTotalTenorCtrl.text.trim()) ?? startNo)
            .clamp(startNo, 240)
        : null;

    final now = DateTime.now();
    final offset = _startNextMonth ? 1 : 0;
    final firstMonth = DateTime(now.year, now.month + offset, 1);
    final maxDay = DateTime(firstMonth.year, firstMonth.month + 1, 0).day;
    final firstDueDate = DateTime(
        firstMonth.year, firstMonth.month, dueDay > maxDay ? maxDay : dueDay);
    final dateFmt = DateFormat('dd MMM yyyy');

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
            Text(
              _entryMode == 'loan'
                  ? tr.addLoanSheetTitle
                  : tr.addBillSheetTitle,
              style: TextStyle(
                  color: pal.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _modePill(
                  pal: pal,
                  label: tr.kindPaylater,
                  active: _entryMode == 'installment',
                  onTap: () => setState(() {
                    _entryMode = 'installment';
                    _startNextMonth = false;
                  }),
                ),
                const SizedBox(width: 8),
                _modePill(
                  pal: pal,
                  label: tr.kindLoan,
                  active: _entryMode == 'loan',
                  onTap: () => setState(() {
                    _entryMode = 'loan';
                    _startNextMonth = !_isOngoing;
                  }),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _modePill(
                  pal: pal,
                  label: _entryMode == 'loan' ? tr.newLoanTab : tr.newBillTab,
                  active: !_isOngoing,
                  onTap: () => setState(() {
                    _isOngoing = false;
                    if (_entryMode == 'loan') _startNextMonth = true;
                  }),
                ),
                const SizedBox(width: 8),
                _modePill(
                  pal: pal,
                  label: tr.ongoingTab,
                  active: _isOngoing,
                  onTap: () => setState(() {
                    _isOngoing = true;
                    _startNextMonth = false;
                    if (_variableMonthly) {
                      _variableMonths = _ongoingRemainingCount.clamp(1, 240);
                      _syncMonthControllers(_variableMonths);
                    }
                  }),
                ),
              ],
            ),
            if (providerChips.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: providerChips.map((w) {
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
                            ? pal.primary.withValues(alpha: 0.18)
                            : pal.surfaceLight,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: active ? pal.primary : pal.border),
                      ),
                      child: Text(
                        '${w.name} (${w.dueDay})',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: active ? pal.primary : pal.textPrimary,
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
              style: TextStyle(color: pal.textPrimary),
              decoration: InputDecoration(
                labelText: tr.providerNameLabel,
                hintText: _entryMode == 'loan' ? 'SeaBank Pinjam' : 'SPayLater',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _subNoteCtrl,
              textCapitalization: TextCapitalization.words,
              style: TextStyle(color: pal.textPrimary),
              decoration: InputDecoration(labelText: tr.subNoteLabel),
            ),
            if (_isOngoing) ...[
              const SizedBox(height: 12),
              OngoingInstallmentFields(
                startNoController: _startNoCtrl,
                totalTenorController: _contractTotalTenorCtrl,
                remainingMonths: _ongoingRemainingCount,
              ),
            ] else if (_entryMode == 'loan') ...[
              const SizedBox(height: 12),
              LoanDisbursementFields(
                disbursedController: _disbursedCtrl,
                cashWallets: cashWallets,
                creditWallets: creditWallets,
                selectedTargetWalletId: activeTargetId,
                onTargetWalletChanged: (v) =>
                    setState(() => _targetWalletId = v),
                deductCreditLimit: _deductCreditLimit,
                onDeductCreditChanged: (v) =>
                    setState(() => _deductCreditLimit = v),
                selectedCreditWalletId: activeCreditId,
                onCreditWalletChanged: (v) =>
                    setState(() => _creditWalletId = v),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tr.scheduleSchemeHeader,
                  style: TextStyle(
                    color: pal.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                  ),
                ),
                Row(
                  children: [
                    _miniToggle(
                      pal: pal,
                      label: tr.fixedMonthlyLabel,
                      active: !_variableMonthly,
                      onTap: () => setState(() => _variableMonthly = false),
                    ),
                    const SizedBox(width: 6),
                    _miniToggle(
                      pal: pal,
                      label: tr.variableMonthlyLabel,
                      active: _variableMonthly,
                      onTap: () => setState(() {
                        _variableMonthly = true;
                        if (_isOngoing) {
                          _variableMonths =
                              _ongoingRemainingCount.clamp(1, 240);
                        } else {
                          final typedTenor =
                              (int.tryParse(_tenorCtrl.text.trim()) ??
                                      _variableMonths)
                                  .clamp(1, 240);
                          _variableMonths = typedTenor;
                        }
                        _syncMonthControllers(_variableMonths);
                      }),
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
                style: TextStyle(
                    color: pal.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800),
                decoration: InputDecoration(
                  labelText: tr.monthlyBillLabel,
                  prefixText: CurrencyFormatter.symbol,
                  prefixStyle: TextStyle(
                    color: pal.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (_isOngoing)
                TextField(
                  controller: _dueDayCtrl,
                  keyboardType: TextInputType.number,
                  style: TextStyle(color: pal.textPrimary),
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(2),
                  ],
                  decoration: InputDecoration(labelText: tr.dueDayLabel),
                )
              else ...[
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _tenorCtrl,
                        keyboardType: TextInputType.number,
                        style: TextStyle(color: pal.textPrimary),
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(3),
                        ],
                        decoration:
                            InputDecoration(labelText: tr.tenorMonthsLabel),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _dueDayCtrl,
                        keyboardType: TextInputType.number,
                        style: TextStyle(color: pal.textPrimary),
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(2),
                        ],
                        decoration: InputDecoration(labelText: tr.dueDayLabel),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [1, 3, 6, 12, 24, 30].map((t) {
                    final currentTenor =
                        int.tryParse(_tenorCtrl.text.trim()) ?? 0;
                    final active = currentTenor == t;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: t == 30 ? 0 : 6),
                        child: InkWell(
                          onTap: () => setState(() => _tenorCtrl.text = '$t'),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            decoration: BoxDecoration(
                              color: active
                                  ? pal.primary.withValues(alpha: 0.18)
                                  : pal.surfaceLight,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: active ? pal.primary : pal.border),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${t}x',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: active ? pal.primary : pal.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ] else
              VariableInstallmentFields(
                monthCount: _variableMonths,
                monthOffset: offset,
                startInstallmentNo: startNo,
                totalTenorDisplay: totalTenorOverride,
                isOngoing: _isOngoing,
                monthControllers: _monthCtrls,
                dueDayController: _dueDayCtrl,
                onDecrementMonths: () => setState(() {
                  _variableMonths--;
                  _syncMonthControllers(_variableMonths);
                }),
                onIncrementMonths: () => setState(() {
                  _variableMonths++;
                  _syncMonthControllers(_variableMonths);
                }),
                onFillAllFromFirst: _fillAllVariableFromFirst,
              ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tr.firstBillStartHeader,
                  style: TextStyle(
                    color: pal.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                  ),
                ),
                Row(
                  children: [
                    _miniToggle(
                      pal: pal,
                      label: tr.thisMonthLabel,
                      active: !_startNextMonth,
                      onTap: () => setState(() => _startNextMonth = false),
                    ),
                    const SizedBox(width: 6),
                    _miniToggle(
                      pal: pal,
                      label: tr.nextMonthLabel,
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
                color: pal.surfaceLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: pal.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr.totalCommitmentHeader,
                          style: TextStyle(
                              color: pal.textSecondary,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8)),
                      const SizedBox(height: 3),
                      Text(
                        CurrencyFormatter.format(totalCommitment),
                        style: TextStyle(
                          color: pal.primary,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(tr.nearestDueHeader,
                          style: TextStyle(
                              color: pal.textSecondary,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8)),
                      const SizedBox(height: 3),
                      Text(
                        dateFmt.format(firstDueDate),
                        style: TextStyle(
                          color: pal.textPrimary,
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
                onPressed: _saving ? null : _submit,
                child: Text(
                  _saving
                      ? tr.savingText
                      : (_isNewDisbursement
                          ? tr.disburseAndCreateBtn
                          : (_isOngoing
                              ? tr.saveOngoingBtn
                              : tr.createScheduleBtn)),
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
    required AppPalette pal,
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
            color:
                active ? pal.primary.withValues(alpha: 0.18) : pal.surfaceLight,
            borderRadius: BorderRadius.circular(12),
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
      ),
    );
  }

  Widget _miniToggle({
    required AppPalette pal,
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
          color:
              active ? pal.primary.withValues(alpha: 0.18) : pal.surfaceLight,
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
}