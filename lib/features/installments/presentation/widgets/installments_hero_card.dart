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
  final int paidThisCycle;
  final int totalCycleAmount;
  final int overdueBeforeCycle;
  final bool isOjolEnabled;
  final bool isFullOjol;
  final double ojolPct;
  final double? effectiveOjolPct;
  final int salaryPortionAmount;
  final int ojolSubsidyAmount;
  final bool isSalaryCapped;
  final int? salaryCapAmount;
  final bool isSalaryCapEstimated;
  final int cycleOffset;
  final bool canGoPrev;
  final bool canGoNext;
  final int unpaidCycleBillCount;
  final int paidCycleBillCount;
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
    this.paidThisCycle = 0,
    this.totalCycleAmount = 0,
    required this.overdueBeforeCycle,
    required this.isOjolEnabled,
    required this.isFullOjol,
    required this.ojolPct,
    this.effectiveOjolPct,
    required this.salaryPortionAmount,
    required this.ojolSubsidyAmount,
    this.isSalaryCapped = false,
    this.salaryCapAmount,
    this.isSalaryCapEstimated = false,
    this.cycleOffset = 0,
    this.canGoPrev = false,
    this.canGoNext = false,
    this.unpaidCycleBillCount = 0,
    this.paidCycleBillCount = 0,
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
    final cap = salaryCapAmount;
    final isViewingFuture = cycleOffset > 0;
    final isViewingPast = cycleOffset < 0;
    final isViewingOffset = cycleOffset != 0;
    final allowPrev = canGoPrev && onPrevCycle != null;
    final allowNext = canGoNext && onNextCycle != null;

    final effectiveTotal = totalCycleAmount > 0
        ? totalCycleAmount
        : (dueThisCycle + paidThisCycle);
    final totalBillCount = unpaidCycleBillCount + paidCycleBillCount;
    final showCycleProgress = paidThisCycle > 0 && effectiveTotal > 0;
    final cycleProgress = effectiveTotal > 0
        ? (paidThisCycle / effectiveTotal).clamp(0.0, 1.0)
        : 0.0;
    final allPaidInCycle = dueThisCycle == 0 && paidThisCycle > 0;

    final showUpcomingPeek =
        !isViewingOffset &&
        upcomingCycleAmount > 0 &&
        upcomingCycleRange != null;
    final accentColor = isViewingFuture
        ? AppColors.primary
        : (isViewingPast ? AppColors.textSecondary : AppColors.warning);

    final shownOjolPct = effectiveOjolPct ?? ojolPct;
    final showOjolSplit =
        isOjolEnabled &&
        effectiveTotal > 0 &&
        (shownOjolPct > 0 || ojolSubsidyAmount > 0);

    final String topRightCountLabel;
    if (paidCycleBillCount > 0 && unpaidCycleBillCount > 0) {
      topRightCountLabel = tr.isEn
          ? '$unpaidCycleBillCount left • $paidCycleBillCount paid'
          : '$unpaidCycleBillCount sisa • $paidCycleBillCount lunas';
    } else if (allPaidInCycle) {
      topRightCountLabel = tr.isEn
          ? '$paidCycleBillCount paid'
          : '$paidCycleBillCount lunas';
    } else if (unpaidCycleBillCount > 0) {
      topRightCountLabel = tr.isEn
          ? '$unpaidCycleBillCount bill(s)'
          : '$unpaidCycleBillCount tagihan';
    } else {
      topRightCountLabel = '';
    }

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
              border: Border.all(
                color: (allPaidInCycle ? AppColors.primary : accentColor)
                    .withValues(alpha: 0.32),
              ),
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
                          color: allPaidInCycle
                              ? AppColors.primary
                              : accentColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (isViewingOffset && onResetCycle != null)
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
                    else if (topRightCountLabel.isNotEmpty)
                      Text(
                        topRightCountLabel,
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
                        enabled: allowPrev,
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
                        enabled: allowNext,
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
                          if (showCycleProgress && !allPaidInCycle)
                            Text(
                              tr.isEn
                                  ? 'Remaining Unpaid'
                                  : 'Sisa Belum Dibayar',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              CurrencyFormatter.format(dueThisCycle),
                              style: TextStyle(
                                color: allPaidInCycle
                                    ? AppColors.primary
                                    : Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (allPaidInCycle) ...[
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                const Icon(
                                  Iconsax.tick_circle,
                                  size: 11,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    tr.isEn
                                        ? 'All bills in this period are paid'
                                        : 'Semua tagihan siklus ini sudah lunas',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ] else if (isViewingOffset && totalBillCount > 0) ...[
                            const SizedBox(height: 2),
                            Text(
                              topRightCountLabel.isNotEmpty
                                  ? topRightCountLabel
                                  : (tr.isEn
                                        ? '$totalBillCount due in this period'
                                        : '$totalBillCount tagihan di periode ini'),
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 10,
                              ),
                            ),
                          ] else if (effectiveTotal == 0) ...[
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
                    if (totalBillCount > 0 && onViewCycleBills != null) ...[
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
                                tr.isEn ? 'Details' : 'Rincian',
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
                if (showCycleProgress) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: cycleProgress,
                            minHeight: 5,
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.10,
                            ),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${(cycleProgress * 100).round()}% ${tr.paidLabel.toLowerCase()}',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    tr.isEn
                        ? 'Paid ${CurrencyFormatter.format(paidThisCycle)}  •  Cycle total ${CurrencyFormatter.format(effectiveTotal)}'
                        : 'Terbayar ${CurrencyFormatter.format(paidThisCycle)}  •  Total siklus ${CurrencyFormatter.format(effectiveTotal)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (!isViewingOffset && overdueBeforeCycle > 0) ...[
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
                if (showOjolSplit) ...[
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
                                      isSalaryCapped
                                          ? (tr.isEn
                                                ? 'Salary Portion (max)'
                                                : 'Porsi Gaji (maks)')
                                          : (tr.isEn
                                                ? 'Fixed Salary Portion'
                                                : 'Porsi Gaji Tetap'),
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
                                        ? 'Ojol Target (${shownOjolPct.toStringAsFixed(0)}%)'
                                        : 'Target Ojol (${shownOjolPct.toStringAsFixed(0)}%)',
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
                  if (isSalaryCapped && cap != null) ...[
                    const SizedBox(height: 5),
                    Text(
                      isSalaryCapEstimated
                          ? (tr.isEn
                                ? 'Est. salary cap ${CurrencyFormatter.format(cap)} (from current cycle); shortfall moved to Ojol.'
                                : 'Estimasi batas gaji ${CurrencyFormatter.format(cap)} (dari siklus ini); sisa dialihkan ke Ojol.')
                          : (tr.isEn
                                ? 'Salary capped at ${CurrencyFormatter.format(cap)}; shortfall moved to Ojol target.'
                                : 'Dibatasi gaji ${CurrencyFormatter.format(cap)}; sisa kekurangan dialihkan ke Ojol.'),
                      style: const TextStyle(
                        color: AppColors.warning,
                        fontSize: 9.8,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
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
