import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/card_brand_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_formatter.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/smooth_motion.dart';
import '../../../transactions/presentation/widgets/tx_datetime_selector.dart';
import '../../../transactions/providers/transaction_provider.dart';
import '../../../wallets/providers/wallet_provider.dart';
import '../../models/ojol_shift_model.dart';

class OjolFinishShiftSheet extends ConsumerStatefulWidget {
  final DateTime shiftStart;
  final int modalAwal;
  final List<String> activePlatforms;
  final List<ShiftExpense> expenses;
  final VoidCallback onSaved;

  const OjolFinishShiftSheet({
    super.key,
    required this.shiftStart,
    required this.modalAwal,
    required this.activePlatforms,
    required this.expenses,
    required this.onSaved,
  });

  @override
  ConsumerState<OjolFinishShiftSheet> createState() =>
      _OjolFinishShiftSheetState();
}

class _OjolFinishShiftSheetState extends ConsumerState<OjolFinishShiftSheet> {
  final Map<String, TextEditingController> _platformCtrls = {};
  late DateTime _endDateTime;
  String? _selectedWalletId;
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
    super.dispose();
  }

  int get _opsCost => widget.expenses
      .where((e) => !e.reimbursed)
      .fold<int>(0, (s, e) => s + e.amount);

  int get _reimbursedTotal => widget.expenses
      .where((e) => e.reimbursed)
      .fold<int>(0, (s, e) => s + e.amount);

  int get _totalGross => _platformCtrls.values.fold<int>(
        0,
        (sum, c) => sum + ThousandsSeparatorFormatter.parseNumber(c.text),
      );

  String _formatDuration(DateTime start, DateTime end) {
    final diff = end.difference(start);
    if (diff.isNegative) return '0m';
    final h = diff.inHours;
    final m = diff.inMinutes.remainder(60);
    if (h <= 0) return '${m < 1 ? 1 : m}m';
    return '${h}h ${m}m';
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
    final picked =
        await TxDateTimeSelector.pickTime24h(context, _endDateTime);
    if (picked != null) {
      setState(() {
        var candidate = DateTime(
          _endDateTime.year,
          _endDateTime.month,
          _endDateTime.day,
          picked.hour,
          picked.minute,
        );
        final sameDayAsStart = candidate.year == widget.shiftStart.year &&
            candidate.month == widget.shiftStart.month &&
            candidate.day == widget.shiftStart.day;
        if (sameDayAsStart && candidate.isBefore(widget.shiftStart)) {
          candidate = candidate.add(const Duration(days: 1));
        }
        _endDateTime = candidate;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final allWallets = ref.watch(walletsProvider).valueOrNull ?? [];
    final cashWallets = allWallets
        .where((w) => !w.isCredit && w.walletType != 'nfc_card')
        .toList();
    final activeWalletId = _selectedWalletId ??
        (cashWallets.isNotEmpty ? cashWallets.first.id : null);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    final dtFmt = DateFormat('dd MMM, HH:mm');
    final isInvalidRange = _endDateTime.isBefore(widget.shiftStart);
    final durationText = _formatDuration(widget.shiftStart, _endDateTime);
    final diffMinutes = _endDateTime.difference(widget.shiftStart).inMinutes;
    final durationHours = (diffMinutes <= 0 ? 1 : diffMinutes) / 60.0;

    final gross = _totalGross;
    final netProfit = (gross - _opsCost).clamp(0, 999999999);
    final perHour = (netProfit / durationHours).round();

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
              Text(tr.closeShiftTitle,
                  style: TextStyle(
                      color: pal.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: pal.surfaceLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isInvalidRange ? pal.danger : pal.border,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${dtFmt.format(widget.shiftStart)} – ${dtFmt.format(_endDateTime)} ($durationText)',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        color: isInvalidRange ? pal.danger : pal.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: pal.textPrimary,
                              side: BorderSide(color: pal.border),
                              padding: const EdgeInsets.symmetric(vertical: 6),
                            ),
                            onPressed: _pickEndDate,
                            icon: const Icon(Icons.calendar_today_rounded,
                                size: 13),
                            label: Text(tr.changeDateBtn,
                                style: const TextStyle(fontSize: 11)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: pal.textPrimary,
                              side: BorderSide(color: pal.border),
                              padding: const EdgeInsets.symmetric(vertical: 6),
                            ),
                            onPressed: _pickEndTime,
                            icon:
                                const Icon(Icons.access_time_rounded, size: 13),
                            label: Text(tr.changeTimeBtn,
                                style: const TextStyle(fontSize: 11)),
                          ),
                        ),
                      ],
                    ),
                    if (isInvalidRange) ...[
                      const SizedBox(height: 6),
                      Text(
                        tr.invalidTimeRangeMsg,
                        style: TextStyle(color: pal.danger, fontSize: 11),
                      ),
                    ],
                    Divider(color: pal.border, height: 18),
                    _rekapRow(pal, tr.startingCapitalLabel,
                        CurrencyFormatter.format(widget.modalAwal)),
                    _rekapRow(pal, tr.opsCostLabel,
                        '- ${CurrencyFormatter.format(_opsCost)}',
                        valueColor: pal.danger),
                    _rekapRow(pal, tr.reimbursedLabel,
                        CurrencyFormatter.format(_reimbursedTotal),
                        valueColor: pal.secondary),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(tr.grossIncomeHeader,
                  style: TextStyle(
                      color: pal.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8)),
              const SizedBox(height: 8),
              ...widget.activePlatforms.map((platform) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextField(
                      controller: _platformCtrls[platform],
                      scrollPadding: const EdgeInsets.only(bottom: 140),
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        ThousandsSeparatorFormatter(),
                      ],
                      style: TextStyle(
                          color: pal.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w800),
                      decoration: InputDecoration(
                        labelText: platform,
                        prefixText: CurrencyFormatter.symbol,
                        prefixStyle: TextStyle(
                            color: pal.primary, fontWeight: FontWeight.w800),
                      ),
                    ),
                  )),
              if (cashWallets.isEmpty)
                Text(tr.emptyWallets,
                    style: TextStyle(color: pal.danger, fontSize: 12))
              else
                AppDropdownField<String>(
                  label: tr.depositToWalletLabel,
                  value: activeWalletId,
                  options: cashWallets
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
                  onChanged: (v) => setState(() => _selectedWalletId = v),
                ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: pal.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: pal.primary.withValues(alpha: 0.5)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr.netProfitHeader,
                            style: TextStyle(
                                color: pal.textSecondary,
                                fontSize: 10,
                                fontWeight: FontWeight.w700)),
                        Text(
                          CurrencyFormatter.format(netProfit),
                          style: TextStyle(
                            color: pal.primary,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(tr.avgPerHourHeader,
                            style: TextStyle(
                                color: pal.textSecondary,
                                fontSize: 10,
                                fontWeight: FontWeight.w700)),
                        Text(
                          '${CurrencyFormatter.format(perHour)}/h',
                          style: TextStyle(
                            color: pal.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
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
                  onPressed: (_saving ||
                          isInvalidRange ||
                          cashWallets.isEmpty ||
                          activeWalletId == null ||
                          netProfit <= 0)
                      ? null
                      : () async {
                          setState(() {
                            _saving = true;
                            _errorMsg = null;
                          });
                          try {
                            final wallet = cashWallets
                                .firstWhere((w) => w.id == activeWalletId);
                            final timeRange =
                                '${dtFmt.format(widget.shiftStart)} – ${dtFmt.format(_endDateTime)}';
                            final breakdown = widget.activePlatforms
                                .map((p) {
                                  final v =
                                      ThousandsSeparatorFormatter.parseNumber(
                                          _platformCtrls[p]!.text);
                                  return '$p: ${CurrencyFormatter.format(v)}';
                                })
                                .join(', ');
                            final note =
                                '[${widget.activePlatforms.join('+')} • $timeRange • $durationText] ${CurrencyFormatter.format(gross)} ($breakdown) | Ops: ${CurrencyFormatter.format(_opsCost)}';

                            await ref
                                .read(transactionsProvider.notifier)
                                .addTransaction(
                                  walletId: wallet.id,
                                  currentWalletBalance: wallet.balance,
                                  type: 'side_income',
                                  amount: netProfit,
                                  note: note,
                                  createdAt: _endDateTime,
                                );
                            widget.onSaved();
                            if (context.mounted) Navigator.pop(context);
                          } catch (e) {
                            setState(() {
                              _saving = false;
                              _errorMsg = 'Error: $e';
                            });
                          }
                        },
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

  Widget _rekapRow(AppPalette pal, String label, String value,
          {Color? valueColor}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: TextStyle(color: pal.textSecondary, fontSize: 12)),
            Text(value,
                style: TextStyle(
                    color: valueColor ?? pal.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700)),
          ],
        ),
      );
}