import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/providers/user_prefs_provider.dart';
import '../../../core/utils/cycle_date_helper.dart';
import '../../installments/providers/installment_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../transactions/providers/transaction_provider.dart';
import 'widgets/ojol_shift_control_card.dart';
import 'widgets/ojol_target_hero_card.dart';
import 'widgets/ojol_trip_history_section.dart';

class OjolScreen extends ConsumerWidget {
  const OjolScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txAsync = ref.watch(transactionsProvider);
    final settings = ref.watch(settingsProvider).valueOrNull;
    final prefs = ref.watch(userPrefsProvider);
    final installments = ref.watch(installmentsProvider).valueOrNull ?? [];
    final shortFmt = DateFormat('dd MMM');
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    final payday = settings?.paydayDate ?? 28;
    final isFullOjol = prefs.effectiveFullTimeOjol;
    final cycle = CycleDateHelper.getCycle(
      payday: payday,
      isCalendarMonth: isFullOjol,
    );
    final cycleLabel =
        '${shortFmt.format(cycle.start)} – ${shortFmt.format(cycle.displayEnd)}';
    final daysRemaining = CycleDateHelper.daysLeft(
      payday: payday,
      isCalendarMonth: isFullOjol,
    );

    final cycleInstallment = installments
        .where((e) =>
            e.status == 'unpaid' &&
            CycleDateHelper.isInCycle(
              e.dueDate,
              payday: payday,
              isCalendarMonth: isFullOjol,
            ))
        .fold<int>(0, (sum, e) => sum + e.amountDue);

    return txAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (allTx) {
        final cycleTotalOjol = allTx
            .where((t) =>
                t.type == 'side_income' &&
                CycleDateHelper.isInCycle(
                  t.createdAt.toLocal(),
                  payday: payday,
                  isCalendarMonth: isFullOjol,
                ))
            .fold<int>(0, (sum, t) => sum + t.amount);

        final divider = settings?.weeklyDivider ?? 4;
        final pct = settings?.sideIncomeTargetPct ?? 30;
        final monthlyTarget = ((cycleInstallment * pct) / 100).round();
        final weeklyTarget =
            divider > 0 ? (monthlyTarget / divider).round() : monthlyTarget;
        final remaining = (monthlyTarget - cycleTotalOjol).clamp(0, 999999999);
        final dailyTargetLeft =
            daysRemaining > 0 ? (remaining / daysRemaining).ceil() : remaining;
        final progress = monthlyTarget > 0
            ? (cycleTotalOjol / monthlyTarget).clamp(0.0, 1.0)
            : 1.0;

        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(transactionsProvider);
            ref.invalidate(installmentsProvider);
          },
          child: ListView(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 116 + bottomInset),
            children: [
              OjolTargetHeroCard(
                cycleTotalOjol: cycleTotalOjol,
                monthlyTarget: monthlyTarget,
                weeklyTarget: weeklyTarget,
                dailyTargetLeft: dailyTargetLeft,
                progress: progress,
                cycleLabel: cycleLabel,
              ),
              const SizedBox(height: 16),
              const OjolShiftControlCard(),
              const SizedBox(height: 16),
              OjolTripHistorySection(
                remainingTarget: remaining,
                payday: payday,
                isFullOjol: isFullOjol,
              ),
            ],
          ),
        );
      },
    );
  }
}