import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/providers/user_prefs_provider.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../installments/models/installment_model.dart';
import '../../installments/presentation/debt_payoff_planner_screen.dart';
import '../../installments/providers/installment_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../transactions/models/transaction_model.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../wallets/models/wallet_model.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../models/analytics_summary_model.dart';
import 'widgets/cashflow_overview_card.dart';
import 'widgets/cashflow_trend_card.dart';
import 'widgets/category_breakdown_card.dart';
import 'widgets/financial_health_card.dart';
import 'widgets/financial_simulator_card.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  bool _cycleOnly = true;
  AnalyticsSummaryModel? _cachedSummary;
  String? _lastComputeSignature;
  int _computeTicket = 0;

  void _scheduleCompute({
    required List<TransactionModel> allTx,
    required List<WalletModel> wallets,
    required List<InstallmentScheduleModel> installments,
    required int paydayDate,
  }) {
    final sig =
        '$_cycleOnly|$paydayDate|${allTx.length}|${wallets.length}|${installments.length}|${allTx.isNotEmpty ? allTx.first.id : ''}|${allTx.isNotEmpty ? allTx.first.amount : 0}';
    if (_lastComputeSignature == sig && _cachedSummary != null) return;
    _lastComputeSignature = sig;

    final ticket = ++_computeTicket;
    AnalyticsSummaryModel.computeAsync(
      allTransactions: allTx,
      wallets: wallets,
      installments: installments,
      paydayDate: paydayDate,
      cycleOnly: _cycleOnly,
    ).then((result) {
      if (!mounted || ticket != _computeTicket) return;
      setState(() => _cachedSummary = result);
    });
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final txAsync = ref.watch(transactionsProvider);
    final settings = ref.watch(settingsProvider).valueOrNull;
    final wallets = ref.watch(walletsProvider).valueOrNull ?? [];
    final installments = ref.watch(installmentsProvider).valueOrNull ?? [];
    final isOjolEnabled = ref.watch(userPrefsProvider).isOjolEnabled;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final paydayDate = settings?.paydayDate ?? 28;

    return txAsync.when(
      loading: () => const AnalyticsSkeletonLoader(),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (allTx) {
        _scheduleCompute(
          allTx: allTx,
          wallets: wallets,
          installments: installments,
          paydayDate: paydayDate,
        );

        final summary = _cachedSummary;
        if (summary == null) {
          return const AnalyticsSkeletonLoader();
        }

        return RefreshIndicator(
          onRefresh: () async {
            HapticFeedback.mediumImpact();
            _lastComputeSignature = null;
            ref.invalidate(transactionsProvider);
            ref.invalidate(walletsProvider);
            ref.invalidate(installmentsProvider);
          },
          child: ListView(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 96 + bottomInset),
            children: [
              Row(
                children: [
                  _periodChip(true, tr.cycleOnlyTab),
                  const SizedBox(width: 8),
                  _periodChip(false, tr.allHistoryTab),
                ],
              ),
              const SizedBox(height: 14),
              CashflowOverviewCard(
                summary: summary,
                showOjolBar: isOjolEnabled,
              ),
              const SizedBox(height: 16),
              CashflowTrendCard(summary: summary),
              const SizedBox(height: 16),
              FinancialHealthCard(summary: summary),
              const SizedBox(height: 12),
              InkWell(
                onTap: () {
                  HapticFeedback.lightImpact();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DebtPayoffPlannerScreen(),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: pal.surface,
                    borderRadius: BorderRadius.circular(18),
                    border:
                        Border.all(color: pal.primary.withValues(alpha: 0.45)),
                    boxShadow: pal.cardShadow,
                  ),
                  child: Row(
                    children: [
                      Icon(Iconsax.chart_21, size: 20, color: pal.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Perencana Pelunasan Utang (DTI)',
                              style: TextStyle(
                                color: pal.textPrimary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Simulasi lunas lebih cepat & cek rasio cicilan terhadap gaji',
                              style: TextStyle(
                                color: pal.textSecondary,
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Iconsax.arrow_right_3_copy,
                          size: 16, color: pal.primary),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              CategoryBreakdownCard(
                categories: summary.topCategories,
                totalExpense: summary.totalExpense,
              ),
              const SizedBox(height: 16),
              FinancialSimulatorCard(
                totalWealth: summary.totalLiquidAssets,
                totalDebt: summary.totalUnpaidDebt,
                monthlyExpense: summary.totalExpense,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _periodChip(bool isCycle, String label) {
    final pal = context.colors;
    final active = _cycleOnly == isCycle;
    return Expanded(
      child: InkWell(
        onTap: () {
          if (_cycleOnly == isCycle) return;
          HapticFeedback.selectionClick();
          setState(() {
            _cycleOnly = isCycle;
            _lastComputeSignature = null;
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? pal.primary.withValues(alpha: 0.18) : pal.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: active ? pal.primary : pal.border),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: active ? pal.primary : pal.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}