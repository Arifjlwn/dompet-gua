import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/providers/user_prefs_provider.dart';
import '../../../core/utils/thousands_formatter.dart';
import '../../settings/providers/settings_provider.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../models/debt_payoff_plan_model.dart';
import '../providers/installment_provider.dart';
import 'widgets/debt_extra_and_priority_section.dart';
import 'widgets/debt_projection_chart_card.dart';
import 'widgets/dti_gauge_card.dart';

class DebtPayoffPlannerScreen extends ConsumerStatefulWidget {
  const DebtPayoffPlannerScreen({super.key});

  @override
  ConsumerState<DebtPayoffPlannerScreen> createState() =>
      _DebtPayoffPlannerScreenState();
}

class _DebtPayoffPlannerScreenState
    extends ConsumerState<DebtPayoffPlannerScreen> {
  double _extraMonthly = 500000;
  DebtSortMode _sortMode = DebtSortMode.nearestDueDate;
  int? _overrideMonthlyIncome;

  Future<void> _editMonthlyIncomeDialog(int currentIncome) async {
    final pal = context.colors;
    final ctrl = TextEditingController(
      text: ThousandsSeparatorFormatter.formatNumber(currentIncome),
    );
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Atur Pemasukan Bulanan',
          style: TextStyle(
            color: pal.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                ThousandsSeparatorFormatter(),
              ],
              style: TextStyle(
                color: pal.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
              decoration: const InputDecoration(
                prefixText: 'Rp ',
                labelText: 'Gaji / pemasukan per bulan',
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [4000000, 6000000, 8000000, 10000000].map((val) {
                return InkWell(
                  onTap: () {
                    final formatted =
                        ThousandsSeparatorFormatter.formatNumber(val);
                    ctrl.value = TextEditingValue(
                      text: formatted,
                      selection:
                          TextSelection.collapsed(offset: formatted.length),
                    );
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: pal.surfaceLight,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: pal.border),
                    ),
                    child: Text(
                      'Rp ${val ~/ 1000000} Jt',
                      style: TextStyle(
                        color: pal.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: pal.primary,
              foregroundColor: const Color(0xFF090D16),
            ),
            onPressed: () {
              final parsed = ThousandsSeparatorFormatter.parseNumber(ctrl.text);
              final v = parsed > 0 ? parsed : currentIncome;
              Navigator.pop(ctx, v.clamp(500000, 1000000000));
            },
            child: const Text(
              'Terapkan',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (result != null && mounted) {
      setState(() => _overrideMonthlyIncome = result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final schedules = ref.watch(installmentsProvider).valueOrNull ?? [];
    final wallets = ref.watch(walletsProvider).valueOrNull ?? [];
    final txs = ref.watch(transactionsProvider).valueOrNull ?? [];
    final settings = ref.watch(settingsProvider).valueOrNull;
    final prefs = ref.watch(userPrefsProvider);

    final plan = DebtPayoffPlanModel.calculate(
      schedules: schedules,
      wallets: wallets,
      transactions: txs,
      paydayDate: settings?.paydayDate ?? 28,
      isCalendarMonth: prefs.effectiveFullTimeOjol,
      extraMonthly: _extraMonthly.round(),
      sortMode: _sortMode,
      overrideMonthlyIncome: _overrideMonthlyIncome,
    );

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr.isEn ? 'Debt Payoff Planner' : 'Simulasi Pelunasan Cicilan',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            Text(
              'Cek porsi cicilan & target tanggal bebas utang',
              style: TextStyle(
                color: pal.textSecondary,
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 44),
            children: [
              DtiGaugeCard(
                plan: plan,
                onEditIncomeTap: () =>
                    _editMonthlyIncomeDialog(plan.estimatedIncome),
              ),
              const SizedBox(height: 14),
              DebtProjectionChartCard(
                plan: plan,
                extraMonthly: _extraMonthly.round(),
              ),
              const SizedBox(height: 14),
              DebtExtraAndPrioritySection(
                extraMonthly: _extraMonthly,
                onExtraChanged: (v) => setState(() => _extraMonthly = v),
                sortMode: _sortMode,
                onToggleSortMode: () => setState(
                  () => _sortMode = _sortMode == DebtSortMode.nearestDueDate
                      ? DebtSortMode.smallestBalance
                      : DebtSortMode.nearestDueDate,
                ),
                accounts: plan.accounts,
              ),
            ],
          ),
        ),
      ),
    );
  }
}