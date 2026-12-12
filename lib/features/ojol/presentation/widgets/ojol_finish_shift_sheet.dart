import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_formatter.dart';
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
    if (diff.isNegative) return '0 menit';
    final h = diff.inHours;
    final m = diff.inMinutes.remainder(60);
    if (h <= 0) return '${m < 1 ? 1 : m} menit';
    return '${h}j ${m}m';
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
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_endDateTime),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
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
    final allWallets = ref.watch(walletsProvider).valueOrNull ?? [];
    final cashWallets = allWallets.where((w) => !w.isCredit).toList();
    final activeWalletId = _selectedWalletId ??
        (cashWallets.isNotEmpty ? cashWallets.first.id : null);

    final dtFmt = DateFormat('dd MMM, HH:mm');
    final isInvalidRange = _endDateTime.isBefore(widget.shiftStart);
    final durationText = _formatDuration(widget.shiftStart, _endDateTime);
    final diffMinutes = _endDateTime.difference(widget.shiftStart).inMinutes;
    final durationHours = (diffMinutes <= 0 ? 1 : diffMinutes) / 60.0;

    final gross = _totalGross;
    final netProfit = (gross - _opsCost).clamp(0, 999999999);
    final perHour = (netProfit / durationHours).round();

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
            const Text('Tutup Shift & Setor Hasil',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isInvalidRange ? AppColors.danger : AppColors.border,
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
                      color:
                          isInvalidRange ? AppColors.danger : AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: AppColors.border),
                            padding: const EdgeInsets.symmetric(vertical: 6),
                          ),
                          onPressed: _pickEndDate,
                          icon: const Icon(Icons.calendar_today_rounded,
                              size: 13),
                          label: const Text('Ubah Tgl Stop',
                              style: TextStyle(fontSize: 11)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: AppColors.border),
                            padding: const EdgeInsets.symmetric(vertical: 6),
                          ),
                          onPressed: _pickEndTime,
                          icon:
                              const Icon(Icons.access_time_rounded, size: 13),
                          label: const Text('Ubah Jam Stop',
                              style: TextStyle(fontSize: 11)),
                        ),
                      ),
                    ],
                  ),
                  if (isInvalidRange) ...[
                    const SizedBox(height: 6),
                    const Text(
                      'Waktu stop lebih awal dari waktu mulai. Perbaiki tanggal/jam stop.',
                      style: TextStyle(color: AppColors.danger, fontSize: 11),
                    ),
                  ],
                  const Divider(color: AppColors.border, height: 18),
                  _rekapRow(
                      'Modal Awal', CurrencyFormatter.format(widget.modalAwal)),
                  _rekapRow('Biaya Operasional (Non-Rembes)',
                      '- ${CurrencyFormatter.format(_opsCost)}',
                      valueColor: AppColors.danger),
                  _rekapRow('Dirembes Konsumen (Aman)',
                      CurrencyFormatter.format(_reimbursedTotal),
                      valueColor: AppColors.secondary),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Text('PENDAPATAN KOTOR PER AKUN',
                style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8)),
            const SizedBox(height: 8),
            ...widget.activePlatforms.map((platform) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TextField(
                    controller: _platformCtrls[platform],
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      ThousandsSeparatorFormatter(),
                    ],
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800),
                    decoration: InputDecoration(
                      labelText: 'Pendapatan Kotor $platform (Rp)',
                      prefixText: 'Rp ',
                      prefixStyle: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800),
                      filled: true,
                      fillColor: AppColors.surfaceLight,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                )),
            if (cashWallets.isEmpty)
              const Text('Buat minimal 1 rekening / e-wallet / tunai di Beranda.',
                  style: TextStyle(color: AppColors.danger, fontSize: 12))
            else
              DropdownButtonFormField<String>(
                initialValue: activeWalletId,
                isExpanded: true,
                dropdownColor: AppColors.surfaceLight,
                decoration: InputDecoration(
                  labelText: 'Setor Profit Bersih ke Dompet',
                  filled: true,
                  fillColor: AppColors.surfaceLight,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
                items: cashWallets
                    .map((w) => DropdownMenuItem(
                          value: w.id,
                          child: Text(
                            '${w.name} (${CurrencyFormatter.format(w.balance)})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _selectedWalletId = v),
              ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
                border:
                    Border.all(color: AppColors.primary.withValues(alpha: 0.5)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('PROFIT BERSIH (NETTO)',
                          style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 10,
                              fontWeight: FontWeight.w700)),
                      Text(
                        CurrencyFormatter.format(netProfit),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('RATA-RATA / JAM',
                          style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 10,
                              fontWeight: FontWeight.w700)),
                      Text(
                        '${CurrencyFormatter.format(perHour)}/jam',
                        style: const TextStyle(
                          color: Colors.white,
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
                  style: const TextStyle(color: AppColors.danger, fontSize: 12)),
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
                                final v = ThousandsSeparatorFormatter.parseNumber(
                                    _platformCtrls[p]!.text);
                                return '$p: ${CurrencyFormatter.format(v)}';
                              })
                              .join(', ');
                          final note =
                              '[${widget.activePlatforms.join('+')} • $timeRange • $durationText] Kotor: ${CurrencyFormatter.format(gross)} ($breakdown) | Ops: ${CurrencyFormatter.format(_opsCost)} | Rembes: ${CurrencyFormatter.format(_reimbursedTotal)}';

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
                            _errorMsg = 'Gagal menyimpan shift: $e';
                          });
                        }
                      },
                child: Text(
                  _saving ? 'Menyimpan...' : 'Simpan & Setor Profit Bersih',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rekapRow(String label, String value, {Color? valueColor}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 12)),
            Text(value,
                style: TextStyle(
                    color: valueColor ?? Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700)),
          ],
        ),
      );
}