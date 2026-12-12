import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/providers/custom_presets_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/cycle_date_helper.dart';
import '../../../core/utils/thousands_formatter.dart';
import '../../../core/widgets/app_svg_icon.dart';
import '../../installments/providers/installment_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../transactions/presentation/widgets/edit_transaction_sheet.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../models/ojol_shift_model.dart';
import 'widgets/ojol_finish_shift_sheet.dart';
import 'widgets/ojol_shift_dialogs.dart';

class OjolScreen extends ConsumerStatefulWidget {
  const OjolScreen({super.key});

  @override
  ConsumerState<OjolScreen> createState() => _OjolScreenState();
}

class _OjolScreenState extends ConsumerState<OjolScreen> {
  final _avgOrderCtrl = TextEditingController(text: '15.000');

  bool _isShiftActive = false;
  bool _cycleHistoryOnly = true;
  DateTime? _shiftStart;
  int _modalAwal = 0;
  List<String> _activePlatforms = [];
  final List<ShiftExpense> _shiftExpenses = [];

  @override
  void dispose() {
    _avgOrderCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleStartShift() async {
    final presets = ref.read(customPresetsProvider);
    final res = await showStartShiftDialog(
      context,
      customPlatforms: presets.ojolPlatforms,
      onAddCustomPlatform: (name) =>
          ref.read(customPresetsProvider.notifier).addOjolPlatform(name),
    );
    if (res == null) return;
    setState(() {
      _isShiftActive = true;
      _shiftStart = res.startTime;
      _modalAwal = res.modalAwal;
      _activePlatforms = res.activePlatforms;
      _shiftExpenses.clear();
    });
  }

  Future<void> _handleAddExpense(String category) async {
    final exp = await showAddExpenseDialog(context, category);
    if (exp == null) return;
    setState(() => _shiftExpenses.add(exp));
  }

  void _handleFinishShift() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      constraints: const BoxConstraints(maxWidth: 430),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => OjolFinishShiftSheet(
        shiftStart: _shiftStart ?? DateTime.now(),
        modalAwal: _modalAwal,
        activePlatforms: _activePlatforms,
        expenses: _shiftExpenses,
        onSaved: () {
          setState(() {
            _isShiftActive = false;
            _shiftStart = null;
            _modalAwal = 0;
            _activePlatforms = [];
            _shiftExpenses.clear();
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final txAsync = ref.watch(transactionsProvider);
    final settings = ref.watch(settingsProvider).valueOrNull;
    final installments = ref.watch(installmentsProvider).valueOrNull ?? [];
    final wallets = ref.watch(walletsProvider).valueOrNull ?? [];
    final walletMap = {for (final w in wallets) w.id: w};
    final dateFmt = DateFormat('dd MMM, HH:mm');

    final cycle = CycleDateHelper.getCycle(payday: settings?.paydayDate ?? 28);
    final limitDate = DateTime.now().add(const Duration(days: 30));
    final monthlyInstallment = installments
        .where((e) => e.status == 'unpaid' && e.dueDate.isBefore(limitDate))
        .fold<int>(0, (sum, e) => sum + e.amountDue);

    return txAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Gagal memuat data ojol: $e')),
      data: (allTx) {
        final allOjolList =
            allTx.where((t) => t.type == 'side_income').toList();
        final cycleOjolList = allOjolList.where((t) {
          final d = t.createdAt.toLocal();
          return !d.isBefore(cycle.start) &&
              d.isBefore(cycle.end.add(const Duration(days: 1)));
        }).toList();

        final displayedList =
            _cycleHistoryOnly ? cycleOjolList : allOjolList;
        final cycleTotalOjol =
            cycleOjolList.fold<int>(0, (sum, t) => sum + t.amount);

        final divider = settings?.weeklyDivider ?? 4;
        final pct = settings?.sideIncomeTargetPct ?? 30;

        final monthlyTarget = ((monthlyInstallment * pct) / 100).round();
        final weeklyTarget =
            divider > 0 ? (monthlyTarget / divider).round() : monthlyTarget;
        final remaining = (monthlyTarget - cycleTotalOjol).clamp(0, 999999999);
        final progress = monthlyTarget > 0
            ? (cycleTotalOjol / monthlyTarget).clamp(0.0, 1.0)
            : 1.0;

        final avgPerOrder =
            ThousandsSeparatorFormatter.parseNumber(_avgOrderCtrl.text)
                .clamp(1000, 1000000);
        final estOrdersNeeded = (remaining / avgPerOrder).ceil();

        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(transactionsProvider);
            ref.invalidate(installmentsProvider);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              // 1. Hero Card Pendapatan Ojol Periode Aktif
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF064E3B), Color(0xFF0F172A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            AppSvgIcon(AppIcons.bike,
                                size: 18, color: AppColors.primary),
                            SizedBox(width: 8),
                            Text('OJOL PERIODE INI',
                                style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.1)),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${(progress * 100).toStringAsFixed(0)}% Target',
                            style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        CurrencyFormatter.format(cycleTotalOjol),
                        style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                        backgroundColor: Colors.black.withValues(alpha: 0.4),
                        valueColor:
                            const AlwaysStoppedAnimation(AppColors.primary),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _miniStat(
                              'Target (${pct.toStringAsFixed(0)}% Cicilan)',
                              CurrencyFormatter.format(monthlyTarget)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _miniStat('Target / Minggu',
                              CurrencyFormatter.format(weeklyTarget)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 2. Panel Mode Shift Narik Multi-Akun
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _isShiftActive
                        ? AppColors.primary
                        : AppColors.border,
                  ),
                ),
                child: !_isShiftActive
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('MODE SHIFT NARIK (MULTI-AKUN)',
                              style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.0)),
                          const SizedBox(height: 6),
                          const Text(
                            'Bisa nyalain GoCar + GrabCar sekaligus! Catat modal awal, bensin, tol, parkir & e-Money (rembes/tidak), lalu setor profit bersih otomatis.',
                            style: TextStyle(
                                color: AppColors.textSecondary, fontSize: 12),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            height: 46,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.background,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14)),
                              ),
                              onPressed: _handleStartShift,
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: const Text('Mulai Shift Narik Sekarang',
                                  style:
                                      TextStyle(fontWeight: FontWeight.w800)),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  'AKTIF: ${_activePlatforms.join(' + ')} • ${DateFormat('dd MMM, HH:mm').format(_shiftStart!)}',
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Text(
                                'Modal: ${CurrencyFormatter.format(_modalAwal)}',
                                style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _quickExpenseBtn(
                                  'Bensin', Icons.local_gas_station_rounded),
                              _quickExpenseBtn('Tol', Icons.add_road_rounded),
                              _quickExpenseBtn(
                                  'e-Money', Icons.contactless_rounded),
                              _quickExpenseBtn(
                                  'Parkir', Icons.local_parking_rounded),
                            ],
                          ),
                          if (_shiftExpenses.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            ..._shiftExpenses.asMap().entries.map((entry) {
                              final idx = entry.key;
                              final item = entry.value;
                              return Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 8),
                                decoration: BoxDecoration(
                                  color: AppColors.background,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${item.category} • ${DateFormat('HH:mm').format(item.time)}',
                                        style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                    if (item.reimbursed)
                                      Container(
                                        margin: const EdgeInsets.only(right: 8),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppColors.secondary
                                              .withValues(alpha: 0.2),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: const Text('REMBES',
                                            style: TextStyle(
                                                color: AppColors.secondary,
                                                fontSize: 9,
                                                fontWeight: FontWeight.w800)),
                                      ),
                                    Text(
                                      CurrencyFormatter.format(item.amount),
                                      style: TextStyle(
                                        color: item.reimbursed
                                            ? AppColors.secondary
                                            : AppColors.danger,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    InkWell(
                                      onTap: () => setState(
                                          () => _shiftExpenses.removeAt(idx)),
                                      child: const Icon(Icons.close_rounded,
                                          size: 16,
                                          color: AppColors.textSecondary),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.danger,
                                    side: const BorderSide(
                                        color: AppColors.danger),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(12)),
                                  ),
                                  onPressed: () => setState(() {
                                    _isShiftActive = false;
                                    _shiftExpenses.clear();
                                  }),
                                  child: const Text('Batal'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 2,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: AppColors.background,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(12)),
                                  ),
                                  onPressed: _handleFinishShift,
                                  icon: const Icon(Icons.stop_circle_rounded,
                                      size: 18),
                                  label: const Text('Stop & Tutup Shift',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w800)),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 16),

              // 3. Kalkulator Kejar Setoran
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('KALKULATOR KEJAR SETORAN',
                        style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0)),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _avgOrderCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        ThousandsSeparatorFormatter(),
                      ],
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Rata-rata Ongkos / Order (Rp)',
                        prefixText: 'Rp ',
                        prefixStyle: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800),
                        isDense: true,
                        filled: true,
                        fillColor: AppColors.surfaceLight,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        remaining == 0
                            ? 'Target ojol periode ini sudah tercapai 100%!'
                            : 'Kurang ${CurrencyFormatter.format(remaining)} lagi -> butuh sekitar $estOrdersNeeded orderan lagi.',
                        style: TextStyle(
                          color: remaining == 0
                              ? AppColors.primary
                              : AppColors.warning,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 4. Riwayat Tarikan / Shift
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('RIWAYAT TARIKAN (${displayedList.length}x)',
                      style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0)),
                  Row(
                    children: [
                      _historyScopeChip('Periode Ini', true),
                      const SizedBox(width: 6),
                      _historyScopeChip('Semua', false),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (displayedList.isEmpty)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Text(
                    'Belum ada catatan ojol. Mulai Shift Narik di atas atau tekan tombol + di bawah lalu pilih tab Ojol.',
                    style:
                        TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                )
              else
                ...displayedList.map((t) => InkWell(
                      onTap: wallets.isEmpty
                          ? null
                          : () => EditTransactionSheet.show(
                                context,
                                transaction: t,
                                wallets: wallets,
                                walletMap: walletMap,
                              ),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.note.isEmpty ? 'Tarikan Ojol' : t.note,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${walletMap[t.walletId]?.name ?? 'Dompet'} • ${dateFmt.format(t.createdAt.toLocal())}',
                                    style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              '+ ${CurrencyFormatter.format(t.amount)}',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )),
            ],
          ),
        );
      },
    );
  }

  Widget _historyScopeChip(String label, bool cycleOnly) {
    final active = _cycleHistoryOnly == cycleOnly;
    return InkWell(
      onTap: () => setState(() => _cycleHistoryOnly = cycleOnly),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active
              ? AppColors.primary.withValues(alpha: 0.2)
              : AppColors.surface,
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

  Widget _quickExpenseBtn(String label, IconData icon) => InkWell(
        onTap: () => _handleAddExpense(label),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: AppColors.primary),
              const SizedBox(width: 6),
              Text(
                '+ $label',
                style:
                    const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      );

  Widget _miniStat(String label, String value) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.28),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 10)),
            const SizedBox(height: 3),
            Text(value,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800)),
          ],
        ),
      );
}