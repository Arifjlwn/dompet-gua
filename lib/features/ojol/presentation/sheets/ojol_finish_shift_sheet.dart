import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_formatter.dart';
import '../../../../core/widgets/smooth_motion.dart';
import '../../../transactions/presentation/widgets/tx_datetime_selector.dart';
import '../../../transactions/providers/transaction_provider.dart';
import '../../../wallets/models/wallet_model.dart';
import '../../../wallets/providers/wallet_provider.dart';
import '../../controllers/ojol_shift_controller.dart';
import '../../models/ojol_shift_model.dart';
import '../widgets/ojol_deposit_split_section.dart';
import '../widgets/ojol_shift_recap_card.dart';
import 'ojol_add_expense_sheet.dart';

class OjolFinishShiftSheet extends ConsumerStatefulWidget {
  final DateTime shiftStart;
  final int modalTunai;
  final int modalAplikasi;
  final List<String> activePlatforms;
  final Future<void> Function() onSaved;

  const OjolFinishShiftSheet({
    super.key,
    required this.shiftStart,
    required this.modalTunai,
    required this.modalAplikasi,
    required this.activePlatforms,
    required this.onSaved,
  });

  @override
  ConsumerState<OjolFinishShiftSheet> createState() =>
      _OjolFinishShiftSheetState();
}

class _OjolFinishShiftSheetState extends ConsumerState<OjolFinishShiftSheet> {
  final Map<String, TextEditingController> _platformCtrls = {};
  final _cashSetorCtrl = TextEditingController();
  late DateTime _endDateTime;
  String? _selectedWalletId;
  String? _cashWalletId;
  bool _grossIncludesReimbursement = true;
  bool _splitCashDeposit = false;
  bool _saving = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _endDateTime = now.isBefore(widget.shiftStart) ? widget.shiftStart : now;
    for (final p in widget.activePlatforms) {
      _platformCtrls[p] = TextEditingController();
    }
  }

  @override
  void dispose() {
    for (final c in _platformCtrls.values) {
      c.dispose();
    }
    _cashSetorCtrl.dispose();
    super.dispose();
  }

  int get _totalGross => _platformCtrls.values.fold<int>(
        0,
        (sum, c) => sum + ThousandsSeparatorFormatter.parseNumber(c.text),
      );

  String _formatDuration(DateTime start, DateTime end) {
    final diff = end.difference(start);
    if (diff.isNegative) return '0m';
    final h = diff.inHours;
    final m = diff.inMinutes.remainder(60);
    return h <= 0 ? '${m < 1 ? 1 : m}m' : '${h}h ${m}m';
  }

  Future<void> _pickEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDateTime,
      firstDate: widget.shiftStart.subtract(const Duration(days: 7)),
      lastDate: DateTime.now().add(const Duration(days: 2)),
    );
    if (picked != null) {
      setState(() {
        _endDateTime = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _endDateTime.hour,
          _endDateTime.minute,
        );
      });
    }
  }

  Future<void> _pickEndTime() async {
    final picked = await TxDateTimeSelector.pickTime24h(context, _endDateTime);
    if (picked != null) {
      setState(() {
        var candidate = DateTime(
          _endDateTime.year,
          _endDateTime.month,
          _endDateTime.day,
          picked.hour,
          picked.minute,
        );
        final sameDay = candidate.year == widget.shiftStart.year &&
            candidate.month == widget.shiftStart.month &&
            candidate.day == widget.shiftStart.day;
        if (sameDay && candidate.isBefore(widget.shiftStart)) {
          candidate = candidate.add(const Duration(days: 1));
        }
        _endDateTime = candidate;
      });
    }
  }

  Future<void> _addExpenseInCloseSheet() async {
    final exp = await showAddShiftExpenseSheet(context, 'Tol');
    if (exp == null) return;
    HapticFeedback.selectionClick();
    await ref.read(ojolShiftProvider.notifier).addExpense(exp);
  }

  Future<void> _submitSettlement({
    required List<WalletModel> allWallets,
    required List<ShiftExpense> expenses,
    required String activeWalletId,
    required String? activeCashWalletId,
    required int gross,
    required int opsCost,
    required int primaryPart,
    required int cashPart,
    required int orderCount,
    required String durationText,
  }) async {
    setState(() {
      _saving = true;
      _errorMsg = null;
    });

    try {
      final dtFmt = DateFormat('dd MMM, HH:mm');
      final runningBalances = <String, int>{
        for (final w in allWallets) w.id: w.balance,
      };
      final timeRange =
          '${dtFmt.format(widget.shiftStart)} – ${dtFmt.format(_endDateTime)}';
      final orderTag = orderCount > 0 ? ' • ${orderCount}x' : '';
      final breakdown = widget.activePlatforms.map((p) {
        final v =
            ThousandsSeparatorFormatter.parseNumber(_platformCtrls[p]!.text);
        return '$p: ${CurrencyFormatter.format(v)}';
      }).join(', ');
      final modalTag =
          'Modal Tunai: ${CurrencyFormatter.format(widget.modalTunai)}, App: ${CurrencyFormatter.format(widget.modalAplikasi)}';
      final note =
          '[${widget.activePlatforms.join('+')} • $timeRange • $durationText$orderTag] ${CurrencyFormatter.format(gross)} ($breakdown) | $modalTag | Ops: ${CurrencyFormatter.format(opsCost)}';

      final txNotifier = ref.read(transactionsProvider.notifier);

      if (primaryPart > 0) {
        final targetBal = runningBalances[activeWalletId] ?? 0;
        await txNotifier.addTransaction(
          walletId: activeWalletId,
          currentWalletBalance: targetBal,
          type: 'side_income',
          amount: primaryPart,
          note: _splitCashDeposit ? '$note [Non-Tunai]' : note,
          createdAt: _endDateTime,
        );
        runningBalances[activeWalletId] = targetBal + primaryPart;
      }

      if (_splitCashDeposit && cashPart > 0 && activeCashWalletId != null) {
        final cashBal = runningBalances[activeCashWalletId] ?? 0;
        await txNotifier.addTransaction(
          walletId: activeCashWalletId,
          currentWalletBalance: cashBal,
          type: 'side_income',
          amount: cashPart,
          note: '$note [Tunai]',
          createdAt: _endDateTime,
        );
        runningBalances[activeCashWalletId] = cashBal + cashPart;
      }

      for (final exp in expenses) {
        final wId = exp.walletId;
        if (!exp.deductWallet ||
            wId == null ||
            !runningBalances.containsKey(wId)) {
          continue;
        }
        final curBal = runningBalances[wId]!;
        await txNotifier.addTransaction(
          walletId: wId,
          currentWalletBalance: curBal,
          type: 'expense',
          amount: exp.amount,
          note:
              '[Ojol Ops • ${exp.category}${exp.reimbursed ? ' (Rembes)' : ''}]',
          createdAt: exp.time,
        );
        runningBalances[wId] = curBal - exp.amount;
      }

      await widget.onSaved();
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
    final shift = ref.watch(ojolShiftProvider);
    final shiftCtrl = ref.read(ojolShiftProvider.notifier);
    final expenses = shift.expenses;
    final orderCount = shift.orderCount;

    final allWallets = ref.watch(walletsProvider).valueOrNull ?? [];
    final cashWallets = allWallets
        .where((w) => !w.isCredit && w.walletType != 'nfc_card')
        .toList();
    final physicalCash =
        cashWallets.where((w) => w.walletType == 'cash').toList();

    final activeWalletId = _selectedWalletId ??
        (cashWallets.isNotEmpty ? cashWallets.first.id : null);
    final activeCashWalletId = _cashWalletId ??
        (physicalCash.isNotEmpty
            ? physicalCash.first.id
            : (cashWallets.isNotEmpty ? cashWallets.first.id : null));

    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final isInvalidRange = _endDateTime.isBefore(widget.shiftStart);
    final durationText = _formatDuration(widget.shiftStart, _endDateTime);
    final diffMinutes = _endDateTime.difference(widget.shiftStart).inMinutes;
    final durationHours = (diffMinutes <= 0 ? 1 : diffMinutes) / 60.0;

    final opsCost = expenses
        .where((e) => !e.reimbursed)
        .fold<int>(0, (s, e) => s + e.amount);
    final reimbursedTotal =
        expenses.where((e) => e.reimbursed).fold<int>(0, (s, e) => s + e.amount);
    final cashSpent = expenses
        .where((e) => e.walletId == null)
        .fold<int>(0, (s, e) => s + e.amount);
    final remainingFloat = (widget.modalTunai - cashSpent).clamp(0, 999999999);

    final gross = _totalGross;
    final reimbursementDeduction =
        _grossIncludesReimbursement ? reimbursedTotal : 0;
    final netProfit =
        (gross - reimbursementDeduction - opsCost).clamp(0, 999999999);
    final perHour = (netProfit / durationHours).round();
    final perOrder = orderCount > 0 ? (netProfit / orderCount).round() : 0;

    final cashPart = _splitCashDeposit
        ? ThousandsSeparatorFormatter.parseNumber(_cashSetorCtrl.text)
            .clamp(0, netProfit)
        : 0;
    final primaryPart = (netProfit - cashPart).clamp(0, netProfit);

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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      tr.closeShiftTitle,
                      style: TextStyle(
                        color: pal.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: pal.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: pal.primary.withValues(alpha: 0.38),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          onTap: orderCount > 0
                              ? () {
                                  HapticFeedback.selectionClick();
                                  shiftCtrl.decrementOrder();
                                }
                              : null,
                          child: Icon(
                            Icons.remove_rounded,
                            size: 16,
                            color: orderCount > 0
                                ? pal.primary
                                : pal.textSecondary,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            '$orderCount Order',
                            style: TextStyle(
                              color: pal.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            shiftCtrl.incrementOrder();
                          },
                          child: Icon(
                            Icons.add_rounded,
                            size: 16,
                            color: pal.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              OjolShiftRecapCard(
                shiftStart: widget.shiftStart,
                endDateTime: _endDateTime,
                durationText: durationText,
                isInvalidRange: isInvalidRange,
                modalTunai: widget.modalTunai,
                modalAplikasi: widget.modalAplikasi,
                remainingFloat: remainingFloat,
                opsCost: opsCost,
                reimbursedTotal: reimbursedTotal,
                expenses: expenses,
                onPickEndDate: _pickEndDate,
                onPickEndTime: _pickEndTime,
                onAddExpense: _addExpenseInCloseSheet,
                onRemoveExpense: (idx) => shiftCtrl.removeExpenseAt(idx),
              ),
              const SizedBox(height: 14),
              OjolDepositSplitSection(
                activePlatforms: widget.activePlatforms,
                platformCtrls: _platformCtrls,
                reimbursedTotal: reimbursedTotal,
                grossIncludesReimbursement: _grossIncludesReimbursement,
                onGrossIncludesReimbursementChanged: (v) =>
                    setState(() => _grossIncludesReimbursement = v),
                cashWallets: cashWallets,
                activeWalletId: activeWalletId,
                onPrimaryWalletChanged: (v) =>
                    setState(() => _selectedWalletId = v),
                splitCashDeposit: _splitCashDeposit,
                onSplitCashDepositChanged: (v) =>
                    setState(() => _splitCashDeposit = v),
                cashSetorCtrl: _cashSetorCtrl,
                activeCashWalletId: activeCashWalletId,
                onCashWalletChanged: (v) =>
                    setState(() => _cashWalletId = v),
                gross: gross,
                reimbursementDeduction: reimbursementDeduction,
                opsCost: opsCost,
                netProfit: netProfit,
                primaryPart: primaryPart,
                perHour: perHour,
                orderCount: orderCount,
                perOrder: perOrder,
                onInputChanged: () => setState(() {}),
              ),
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
                  onPressed: (_saving ||
                          isInvalidRange ||
                          cashWallets.isEmpty ||
                          activeWalletId == null ||
                          netProfit <= 0)
                      ? null
                      : () => _submitSettlement(
                            allWallets: allWallets,
                            expenses: expenses,
                            activeWalletId: activeWalletId,
                            activeCashWalletId: activeCashWalletId,
                            gross: gross,
                            opsCost: opsCost,
                            primaryPart: primaryPart,
                            cashPart: cashPart,
                            orderCount: orderCount,
                            durationText: durationText,
                          ),
                  child: Text(
                    _saving ? tr.savingText : tr.saveAndDepositBtn,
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