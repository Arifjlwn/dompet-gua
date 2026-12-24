import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';

class InstallmentsHeroCard extends ConsumerWidget {
  final int totalRemainingDebt;
  final int paidCount;
  final int totalCount;
  final double progress;
  final String cycleBillTitle;
  final String cycleRangeLabel;
  final int dueThisCycle;
  final int overdueBeforeCycle;
  final bool isOjolEnabled;
  final bool isFullOjol;
  final double ojolPct;
  final int salaryPortionAmount;
  final int ojolSubsidyAmount;
  final int cycleOffset;
  final bool canGoNext;
  final int selectedCycleBillCount;
  final String? upcomingCycleTitle;
  final String? upcomingCycleRange;
  final int upcomingCycleAmount;
  final int upcomingCycleBillCount;
  final VoidCallback? onPrevCycle;
  final VoidCallback? onNextCycle;
  final VoidCallback? onResetCycle;
  final VoidCallback? onTapUpcoming;
  final VoidCallback? onViewCycleBills;

  const InstallmentsHeroCard({
    super.key,
    required this.totalRemainingDebt,
    required this.paidCount,
    required this.totalCount,
    required this.progress,
    required this.cycleBillTitle,
    required this.cycleRangeLabel,
    required this.dueThisCycle,
    required this.overdueBeforeCycle,
    required this.isOjolEnabled,
    required this.isFullOjol,
    required this.ojolPct,
    required this.salaryPortionAmount,
    required this.ojolSubsidyAmount,
    this.cycleOffset = 0,
    this.canGoNext = false,
    this.selectedCycleBillCount = 0,
    this.upcomingCycleTitle,
    this.upcomingCycleRange,
    this.upcomingCycleAmount = 0,
    this.upcomingCycleBillCount = 0,
    this.onPrevCycle,
    this.onNextCycle,
    this.onResetCycle,
    this.onTapUpcoming,
    this.onViewCycleBills,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = ref.watch(appStringsProvider);
    final isViewingFuture = cycleOffset > 0;
    final canGoPrev = isViewingFuture && onPrevCycle != null;
    final canStepNext = canGoNext && onNextCycle != null;
    final showUpcomingPeek =
        !isViewingFuture &&
        upcomingCycleAmount > 0 &&
        upcomingCycleRange != null;
    final accentColor = isViewingFuture ? AppColors.primary : AppColors.warning;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E1B4B), Color(0xFF0F292E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Iconsax.receipt_item,
                        size: 13,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        tr.totalActiveDebt,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$paidCount/$totalCount ${tr.paidLabel}',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              CurrencyFormatter.format(totalRemainingDebt),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 27,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.4,
              ),
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Colors.white.withValues(alpha: 0.12),
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.32),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: accentColor.withValues(alpha: 0.32)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        cycleBillTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: accentColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (isViewingFuture && onResetCycle != null)
                      InkWell(
                        onTap: onResetCycle,
                        borderRadius: BorderRadius.circular(7),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.refresh_rounded,
                                size: 11,
                                color: Colors.white70,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                tr.isEn ? 'Current' : 'Balik',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (selectedCycleBillCount > 0)
                      Text(
                        tr.isEn
                            ? '$selectedCycleBillCount bill(s)'
                            : '$selectedCycleBillCount tagihan',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      _stepButton(
                        icon: Icons.chevron_left_rounded,
                        enabled: canGoPrev,
                        onTap: onPrevCycle,
                      ),
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Iconsax.calendar_1_copy,
                              size: 11,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  cycleRangeLabel,
                                  maxLines: 1,
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      _stepButton(
                        icon: Icons.chevron_right_rounded,
                        enabled: canStepNext,
                        onTap: onNextCycle,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              CurrencyFormatter.format(dueThisCycle),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (isViewingFuture &&
                              selectedCycleBillCount > 0) ...[
                            const SizedBox(height: 2),
                            Text(
                              tr.isEn
                                  ? '$selectedCycleBillCount due in this period'
                                  : '$selectedCycleBillCount tagihan di periode ini',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 10,
                              ),
                            ),
                          ] else if (dueThisCycle == 0) ...[
                            const SizedBox(height: 2),
                            Text(
                              tr.isEn
                                  ? 'No bills due in this period'
                                  : 'Tidak ada jatuh tempo di periode ini',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (selectedCycleBillCount > 0 &&
                        onViewCycleBills != null) ...[
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: onViewCycleBills,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.38),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                tr.isEn
                                    ? 'Details ($selectedCycleBillCount)'
                                    : 'Rincian',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(width: 2),
                              const Icon(
                                Icons.chevron_right_rounded,
                                size: 14,
                                color: AppColors.primary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (!isViewingFuture && overdueBeforeCycle > 0) ...[
                  const SizedBox(height: 6),
                  Text(
                    tr.isEn
                        ? 'Overdue from previous cycle: ${CurrencyFormatter.format(overdueBeforeCycle)}'
                        : 'Tunggakan siklus lalu: ${CurrencyFormatter.format(overdueBeforeCycle)}',
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                if (isOjolEnabled && dueThisCycle > 0 && ojolPct > 0) ...[
                  Divider(
                    color: Colors.white.withValues(alpha: 0.1),
                    height: 18,
                  ),
                  Row(
                    children: [
                      if (!isFullOjol) ...[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Iconsax.wallet_3,
                                    size: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      tr.isEn
                                          ? 'Fixed Salary Portion'
                                          : 'Porsi Gaji Tetap',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                CurrencyFormatter.format(salaryPortionAmount),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 24,
                          margin: const EdgeInsets.symmetric(horizontal: 10),
                          color: Colors.white.withValues(alpha: 0.12),
                        ),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  LucideIcons.bike,
                                  size: 11,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    tr.isEn
                                        ? 'Ojol Subsidy (${ojolPct.toStringAsFixed(0)}%)'
                                        : 'Target Ojol (${ojolPct.toStringAsFixed(0)}%)',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              CurrencyFormatter.format(ojolSubsidyAmount),
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
                if (showUpcomingPeek) ...[
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: onTapUpcoming,
                    borderRadius: BorderRadius.circular(11),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.30),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${upcomingCycleTitle ?? (tr.isEn ? 'Next' : 'Berikutnya')} • $upcomingCycleRange',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          CurrencyFormatter.format(
                                            upcomingCycleAmount,
                                          ),
                                          style: const TextStyle(
                                            color: AppColors.primary,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (upcomingCycleBillCount > 0) ...[
                                      const SizedBox(width: 6),
                                      Text(
                                        '($upcomingCycleBillCount)',
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                tr.isEn ? 'Peek' : 'Lihat',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                size: 15,
                                color: AppColors.primary,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepButton({
    required IconData icon,
    required bool enabled,
    required VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icon(
          icon,
          size: 18,
          color: enabled ? Colors.white : Colors.white.withValues(alpha: 0.22),
        ),
      ),
    );
  }
}
