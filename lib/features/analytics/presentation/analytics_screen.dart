import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/providers/user_prefs_provider.dart';
import '../../installments/providers/installment_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../models/analytics_summary_model.dart';
import 'widgets/cashflow_overview_card.dart';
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

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(appStringsProvider);
    final txAsync = ref.watch(transactionsProvider);
    final settings = ref.watch(settingsProvider).valueOrNull;
    final wallets = ref.watch(walletsProvider).valueOrNull ?? [];
    final installments = ref.watch(installmentsProvider).valueOrNull ?? [];
    final isOjolEnabled = ref.watch(userPrefsProvider).isOjolEnabled;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return txAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (allTx) {
        final summary = AnalyticsSummaryModel.compute(
          allTransactions: allTx,
          wallets: wallets,
          installments: installments,
          paydayDate: settings?.paydayDate ?? 28,
          cycleOnly: _cycleOnly,
        );

        return RefreshIndicator(
          onRefresh: () async {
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
              FinancialHealthCard(summary: summary),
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
        onTap: () => setState(() => _cycleOnly = isCycle),
        borderRadius: BorderRadius.circular(12),
        child: Container(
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