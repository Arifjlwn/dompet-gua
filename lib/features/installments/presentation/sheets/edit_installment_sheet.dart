import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_formatter.dart';
import '../../../../core/widgets/smooth_motion.dart';
import '../../models/installment_model.dart';
import '../../providers/installment_provider.dart';

class EditInstallmentSheet extends ConsumerStatefulWidget {
  final ScheduleList contractSchedules;

  const EditInstallmentSheet({super.key, required this.contractSchedules});

  @override
  ConsumerState<EditInstallmentSheet> createState() =>
      _EditInstallmentSheetState();
}

class _EditInstallmentSheetState extends ConsumerState<EditInstallmentSheet> {
  late final InstallmentScheduleModel _first;
  late final ScheduleList _unpaid;
  late final int _paidCount;

  late final TextEditingController _providerCtrl;
  late final TextEditingController _subNoteCtrl;
  late final TextEditingController _dueDayCtrl;
  late final TextEditingController _fixedAmountCtrl;
  final List<TextEditingController> _rowCtrls = [];

  late bool _isLoan;
  late bool _variableMonthly;
  int _monthShift = 0;
  bool _saving = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    final sorted = List<InstallmentScheduleModel>.from(widget.contractSchedules)
      ..sort((a, b) {
        final cmp = a.dueDate.compareTo(b.dueDate);
        if (cmp != 0) return cmp;
        return a.installmentNo.compareTo(b.installmentNo);
      });

    _first = sorted.first;
    _unpaid = sorted.where((s) => s.status != 'paid').toList();
    _paidCount = sorted.length - _unpaid.length;

    _providerCtrl = TextEditingController(text: _first.providerName);
    _subNoteCtrl = TextEditingController(text: _first.subLabel ?? '');
    _isLoan = _first.isLoan;

    final maxDueDay = _unpaid.isNotEmpty
        ? _unpaid.map((s) => s.dueDate.day).reduce((a, b) => a > b ? a : b)
        : _first.dueDate.day;
    _dueDayCtrl = TextEditingController(text: '${maxDueDay.clamp(1, 31)}');

    final allSame =
        _unpaid.isEmpty ||
        _unpaid.every((s) => s.amountDue == _unpaid.first.amountDue);
    _variableMonthly = !allSame;

    _fixedAmountCtrl = TextEditingController(
      text: _unpaid.isNotEmpty
          ? ThousandsSeparatorFormatter.formatNumber(_unpaid.first.amountDue)
          : '',
    );

    for (final s in _unpaid) {
      final c = TextEditingController(
        text: ThousandsSeparatorFormatter.formatNumber(s.amountDue),
      );
      c.addListener(_onChanged);
      _rowCtrls.add(c);
    }

    _providerCtrl.addListener(_onChanged);
    _dueDayCtrl.addListener(_onChanged);
    _fixedAmountCtrl.addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _providerCtrl.removeListener(_onChanged);
    _dueDayCtrl.removeListener(_onChanged);
    _fixedAmountCtrl.removeListener(_onChanged);
    _providerCtrl.dispose();
    _subNoteCtrl.dispose();
    _dueDayCtrl.dispose();
    _fixedAmountCtrl.dispose();
    for (final c in _rowCtrls) {
      c.removeListener(_onChanged);
      c.dispose();
    }
    super.dispose();
  }

  OutlineInputBorder _calmBorder(Color color, {double width = 1.0}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  bool _isLoanProviderName(String name) {
    final lower = name.toLowerCase();
    return lower.contains('pinjam') ||
        lower.contains('loan') ||
        lower.contains('kta') ||
        lower.contains('tunai');
  }

  DateTime _shiftedDate(DateTime original, int dueDay, int monthShift) {
    final targetMonth = DateTime(original.year, original.month + monthShift, 1);
    final maxDay = DateTime(targetMonth.year, targetMonth.month + 1, 0).day;
    final clampedDay = dueDay.clamp(1, maxDay);
    return DateTime(targetMonth.year, targetMonth.month, clampedDay);
  }

  void _fillFromIndex(int startIndex) {
    if (startIndex < 0 || startIndex >= _rowCtrls.length - 1) return;
    final template = _rowCtrls[startIndex].text.trim();
    if (ThousandsSeparatorFormatter.parseNumber(template) <= 0) return;
    HapticFeedback.selectionClick();
    for (int i = startIndex + 1; i < _rowCtrls.length; i++) {
      _rowCtrls[i].value = TextEditingValue(
        text: template,
        selection: TextSelection.collapsed(offset: template.length),
      );
    }
    setState(() {});
  }

  List<int> _resolveAmounts() {
    if (_unpaid.isEmpty) return [];
    if (_variableMonthly) {
      return _rowCtrls
          .map((c) => ThousandsSeparatorFormatter.parseNumber(c.text))
          .toList();
    }
    final fixed = ThousandsSeparatorFormatter.parseNumber(
      _fixedAmountCtrl.text,
    );
    return List<int>.filled(_unpaid.length, fixed);
  }

  Future<void> _submit() async {
    final tr = ref.read(appStringsProvider);
    final providerTitle = _providerCtrl.text.trim();
    final subNote = _subNoteCtrl.text.trim();

    if (providerTitle.isEmpty) {
      setState(
        () => _errorMsg = tr.isEn
            ? 'Provider name cannot be empty.'
            : 'Nama penyedia / akun wajib diisi.',
      );
      return;
    }

    final amounts = _resolveAmounts();
    if (_unpaid.isNotEmpty && amounts.any((a) => a <= 0)) {
      setState(
        () => _errorMsg = tr.isEn
            ? 'Every unpaid installment must be greater than 0.'
            : 'Semua nominal termin yang belum lunas harus lebih dari 0.',
      );
      return;
    }

    final forceLoanByName = _isLoanProviderName(providerTitle);
    final effectiveIsLoan = _isLoan || forceLoanByName;
    final needsLoanTag = effectiveIsLoan && !forceLoanByName;
    final taggedProvider = needsLoanTag
        ? '[Pinjaman] $providerTitle'
        : providerTitle;
    final fullTitle = subNote.isEmpty
        ? taggedProvider
        : '$taggedProvider - $subNote';

    final dueDay = (int.tryParse(_dueDayCtrl.text.trim()) ?? 0).clamp(1, 31);
    final unpaidUpdates = <({String id, int amountDue, DateTime dueDate})>[
      for (int i = 0; i < _unpaid.length; i++)
        (
          id: _unpaid[i].id,
          amountDue: amounts[i],
          dueDate: _shiftedDate(_unpaid[i].dueDate, dueDay, _monthShift),
        ),
    ];

    setState(() {
      _saving = true;
      _errorMsg = null;
    });

    try {
      await ref
          .read(installmentsProvider.notifier)
          .updateContract(
            contractId: _first.contractId,
            title: fullTitle,
            dueDay: dueDay,
            unpaidUpdates: unpaidUpdates,
            fallbackMonthlyAmount: _first.amountDue,
          );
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
    final fmt = DateFormat('dd MMM yyyy');
    final monthFmt = DateFormat('MMM yyyy');

    final forceLoanByName = _isLoanProviderName(_providerCtrl.text.trim());
    final activeIsLoan = _isLoan || forceLoanByName;
    final dueDay =
        (int.tryParse(_dueDayCtrl.text.trim()) ??
                (_unpaid.isNotEmpty
                    ? _unpaid.first.dueDate.day
                    : _first.dueDate.day))
            .clamp(1, 31);

    final amounts = _resolveAmounts();
    final totalRemaining = amounts.fold<int>(0, (s, a) => s + a);
    final hasAmountBelowPrincipal =
        _unpaid.isNotEmpty &&
        List.generate(_unpaid.length, (i) {
          final p = _unpaid[i].principalAmount;
          return p != null && amounts[i] > 0 && amounts[i] < p;
        }).any((flag) => flag);

    final previewFirstDue = _unpaid.isNotEmpty
        ? _shiftedDate(_unpaid.first.dueDate, dueDay, _monthShift)
        : _first.dueDate;
    final shiftTag = _monthShift == 0
        ? (tr.isEn ? 'Same month' : 'Tetap')
        : (_monthShift > 0
              ? (tr.isEn ? '+$_monthShift mo' : '+$_monthShift bln')
              : (tr.isEn ? '$_monthShift mo' : '$_monthShift bln'));

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr.isEn ? 'Edit Contract' : 'Edit Kontrak Cicilan',
                        style: TextStyle(
                          color: pal.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$_paidCount/${_first.totalTenor}x ${tr.paidLabel.toLowerCase()}',
                        style: TextStyle(
                          color: pal.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: _saving ? null : () => Navigator.pop(context),
                  icon: Icon(Icons.close_rounded, color: pal.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _typePill(
                  pal: pal,
                  label: tr.kindPaylater,
                  accent: pal.primary,
                  active: !activeIsLoan,
                  disabled: forceLoanByName,
                  onTap: () {
                    if (forceLoanByName) return;
                    HapticFeedback.selectionClick();
                    setState(() => _isLoan = false);
                  },
                ),
                const SizedBox(width: 8),
                _typePill(
                  pal: pal,
                  label: tr.kindLoan,
                  accent: pal.secondary,
                  active: activeIsLoan,
                  disabled: false,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _isLoan = true);
                  },
                ),
              ],
            ),
            if (forceLoanByName) ...[
              const SizedBox(height: 5),
              Text(
                tr.isEn
                    ? 'Name containing pinjam/loan/kta/tunai is always grouped as Loan.'
                    : 'Nama berunsur pinjam/loan/kta/tunai otomatis masuk Pinjaman.',
                style: TextStyle(color: pal.textSecondary, fontSize: 10),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _providerCtrl,
              textCapitalization: TextCapitalization.words,
              style: TextStyle(color: pal.textPrimary),
              decoration: InputDecoration(
                labelText: tr.providerNameLabel,
                filled: true,
                fillColor: pal.surfaceLight,
                enabledBorder: _calmBorder(pal.border),
                focusedBorder: _calmBorder(pal.primary, width: 1.5),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _subNoteCtrl,
              textCapitalization: TextCapitalization.words,
              style: TextStyle(color: pal.textPrimary),
              decoration: InputDecoration(
                labelText: tr.subNoteLabel,
                filled: true,
                fillColor: pal.surfaceLight,
                enabledBorder: _calmBorder(pal.border),
                focusedBorder: _calmBorder(pal.primary, width: 1.5),
              ),
            ),
            if (_paidCount > 0) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: pal.surfaceLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: pal.border),
                ),
                child: Text(
                  tr.isEn
                      ? '$_paidCount paid schedule(s) are locked and will not change.'
                      : '$_paidCount termin sudah lunas dikunci & tidak ikut berubah.',
                  style: TextStyle(
                    color: pal.textSecondary,
                    fontSize: 10.5,
                    height: 1.3,
                  ),
                ),
              ),
            ],
            if (_unpaid.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                tr.isEn
                    ? 'DUE DATE (UNPAID SCHEDULES)'
                    : 'JATUH TEMPO (TERMIN BELUM LUNAS)',
                style: TextStyle(
                  color: pal.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.9,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  SizedBox(
                    width: 92,
                    child: TextField(
                      controller: _dueDayCtrl,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: pal.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(2),
                      ],
                      decoration: InputDecoration(
                        labelText: tr.isEn ? 'Due Day' : 'Tempo Tgl',
                        filled: true,
                        fillColor: pal.surfaceLight,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 13,
                        ),
                        enabledBorder: _calmBorder(pal.border),
                        focusedBorder: _calmBorder(pal.primary, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: pal.surfaceLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _monthShift != 0
                              ? pal.primary.withValues(alpha: 0.5)
                              : pal.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          InkWell(
                            onTap: _monthShift > -12
                                ? () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _monthShift--);
                                  }
                                : null,
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Icon(
                                Icons.chevron_left_rounded,
                                size: 20,
                                color: _monthShift > -12
                                    ? pal.textPrimary
                                    : pal.textSecondary.withValues(alpha: 0.3),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    fmt.format(previewFirstDue),
                                    style: TextStyle(
                                      color: pal.textPrimary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                Text(
                                  tr.isEn
                                      ? 'Shift: $shiftTag'
                                      : 'Geser: $shiftTag',
                                  style: TextStyle(
                                    color: _monthShift != 0
                                        ? pal.primary
                                        : pal.textSecondary,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          InkWell(
                            onTap: _monthShift < 12
                                ? () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _monthShift++);
                                  }
                                : null,
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Icon(
                                Icons.chevron_right_rounded,
                                size: 20,
                                color: _monthShift < 12
                                    ? pal.textPrimary
                                    : pal.textSecondary.withValues(alpha: 0.3),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    tr.isEn
                        ? 'AMOUNT (${_unpaid.length} LEFT)'
                        : 'NOMINAL (${_unpaid.length} SISA)',
                    style: TextStyle(
                      color: pal.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.9,
                    ),
                  ),
                  if (_unpaid.length > 1)
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: pal.surfaceLight,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: pal.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _segChip(
                            pal: pal,
                            label: tr.fixedMonthlyLabel,
                            active: !_variableMonthly,
                            onTap: () =>
                                setState(() => _variableMonthly = false),
                          ),
                          _segChip(
                            pal: pal,
                            label: tr.variableMonthlyLabel,
                            active: _variableMonthly,
                            onTap: () =>
                                setState(() => _variableMonthly = true),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (!_variableMonthly || _unpaid.length == 1)
                TextField(
                  controller: _variableMonthly
                      ? _rowCtrls.first
                      : _fixedAmountCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    ThousandsSeparatorFormatter(),
                  ],
                  style: TextStyle(
                    color: pal.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                  decoration: InputDecoration(
                    labelText: _unpaid.length == 1
                        ? '#${_unpaid.first.installmentNo}/${_first.totalTenor} (${monthFmt.format(previewFirstDue)})'
                        : tr.monthlyBillLabel,
                    filled: true,
                    fillColor: pal.surfaceLight,
                    prefixText: CurrencyFormatter.symbol,
                    prefixStyle: TextStyle(
                      color: pal.textSecondary,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                    enabledBorder: _calmBorder(pal.border),
                    focusedBorder: _calmBorder(pal.primary, width: 1.5),
                  ),
                )
              else ...[
                Align(
                  alignment: Alignment.centerRight,
                  child: InkWell(
                    onTap: () => _fillFromIndex(0),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: pal.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: pal.primary.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        tr.isEn
                            ? 'Copy #${_unpaid.first.installmentNo} to all'
                            : 'Samakan Semua dari #${_unpaid.first.installmentNo}',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: pal.primary,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                ...List.generate(_unpaid.length, (i) {
                  final s = _unpaid[i];
                  final shifted = _shiftedDate(s.dueDate, dueDay, _monthShift);
                  final canCopyDown =
                      i < _unpaid.length - 1 &&
                      ThousandsSeparatorFormatter.parseNumber(
                            _rowCtrls[i].text,
                          ) >
                          0;
                  final endNo = _unpaid.last.installmentNo;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TextField(
                      controller: _rowCtrls[i],
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        ThousandsSeparatorFormatter(),
                      ],
                      style: TextStyle(
                        color: pal.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: InputDecoration(
                        labelText:
                            '#${s.installmentNo}/${_first.totalTenor} (${monthFmt.format(shifted)})',
                        filled: true,
                        fillColor: pal.surfaceLight,
                        prefixText: CurrencyFormatter.symbol,
                        prefixStyle: TextStyle(
                          color: pal.textSecondary,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                        suffixIcon: canCopyDown
                            ? Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: InkWell(
                                  onTap: () => _fillFromIndex(i),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: pal.primary.withValues(
                                        alpha: 0.14,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: pal.primary.withValues(
                                          alpha: 0.4,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.arrow_downward_rounded,
                                          size: 12,
                                          color: pal.primary,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          tr.isEn
                                              ? 'to #$endNo'
                                              : 's/d #$endNo',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            color: pal.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              )
                            : null,
                        suffixIconConstraints: const BoxConstraints(
                          minWidth: 0,
                          minHeight: 0,
                        ),
                        enabledBorder: _calmBorder(pal.border),
                        focusedBorder: _calmBorder(pal.primary, width: 1.5),
                      ),
                    ),
                  );
                }),
              ],
              if (hasAmountBelowPrincipal) ...[
                const SizedBox(height: 6),
                Text(
                  tr.isEn
                      ? 'Note: one or more bills are below stored principal.'
                      : 'Catatan: ada nominal tagihan yang lebih kecil dari porsi pokok termin.',
                  style: TextStyle(
                    color: pal.warning,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: pal.surfaceLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: pal.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr.isEn ? 'UPDATED REMAINING' : 'SISA SETELAH EDIT',
                          style: TextStyle(
                            color: pal.textSecondary,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          CurrencyFormatter.format(totalRemaining),
                          style: TextStyle(
                            color: pal.primary,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          tr.isEn ? 'FIRST DUE' : 'TEMPO TERDEKAT',
                          style: TextStyle(
                            color: pal.textSecondary,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          fmt.format(previewFirstDue),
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
              const SizedBox(height: 8),
              Text(
                tr.isEn
                    ? 'Principal/limit & total tenor stay unchanged to keep wallet limits synced. Renaming does not edit past transactions.'
                    : 'Pokok/limit & total tenor tidak berubah agar limit dompet tetap sinkron. Ganti nama tidak mengubah riwayat mutasi lama.',
                style: TextStyle(
                  color: pal.textSecondary,
                  fontSize: 10,
                  height: 1.3,
                ),
              ),
            ],
            if (_errorMsg != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorMsg!,
                style: TextStyle(color: pal.danger, fontSize: 12),
              ),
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
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _saving ? null : _submit,
                child: Text(
                  _saving
                      ? tr.savingText
                      : (tr.isEn ? 'Save Changes' : 'Simpan Perubahan'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _typePill({
    required AppPalette pal,
    required String label,
    required Color accent,
    required bool active,
    required bool disabled,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: disabled ? null : onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: active ? accent.withValues(alpha: 0.14) : pal.surfaceLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: active ? accent.withValues(alpha: 0.65) : pal.border,
              width: active ? 1.2 : 1,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: disabled
                  ? pal.textSecondary.withValues(alpha: 0.4)
                  : (active ? accent : pal.textSecondary),
            ),
          ),
        ),
      ),
    );
  }

  Widget _segChip({
    required AppPalette pal,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: active ? pal.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: active ? FontWeight.w800 : FontWeight.w600,
            color: active ? pal.textPrimary : pal.textSecondary,
          ),
        ),
      ),
    );
  }
}
