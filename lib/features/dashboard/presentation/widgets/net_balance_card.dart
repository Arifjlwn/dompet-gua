import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/motion_widgets.dart';

class NetBalanceCard extends ConsumerStatefulWidget {
  final int totalBalance;
  final int unpaidInstallments;
  final int weeklyDivider;
  final int daysUntilPayday;
  final String? cycleBillLabel;
  final String? countdownLabel;

  const NetBalanceCard({
    super.key,
    required this.totalBalance,
    required this.unpaidInstallments,
    required this.weeklyDivider,
    this.daysUntilPayday = 15,
    this.cycleBillLabel,
    this.countdownLabel,
  });

  @override
  ConsumerState<NetBalanceCard> createState() => _NetBalanceCardState();
}

class _NetBalanceCardState extends ConsumerState<NetBalanceCard> {
  bool _hideBalance = false;

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(appStringsProvider);
    final safe = widget.totalBalance - widget.unpaidInstallments;
    final daysLeft = widget.daysUntilPayday.clamp(1, 31);
    final dailySafe = safe > 0 ? (safe ~/ daysLeft) : 0;
    final weeklySafe =
        safe > 0 ? (safe ~/ widget.weeklyDivider.clamp(1, 10)) : 0;
    final billTitle = widget.cycleBillLabel ?? tr.bills30Days;
    final countdownText =
        widget.countdownLabel ?? '$daysLeft ${tr.daysToPayday}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(1.3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary.withValues(alpha: 0.55),
            Colors.white.withValues(alpha: 0.14),
            AppColors.secondary.withValues(alpha: 0.25),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.16),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26.7),
        child: Stack(
          children: [
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFF0F292E),
                      Color(0xFF132238),
                      Color(0xFF0A101D),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
            ),
            Positioned(
              top: -45,
              right: -35,
              child: IgnorePointer(
                child: Container(
                  width: 170,
                  height: 170,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.primary.withValues(alpha: 0.22),
                        AppColors.primary.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(21),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            tr.netWorth,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                      InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _hideBalance = !_hideBalance);
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.1),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _hideBalance
                                    ? Iconsax.eye_slash
                                    : Iconsax.eye,
                                size: 14,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _hideBalance ? tr.show : tr.hide,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: RollingCurrencyText(
                      amount: widget.totalBalance,
                      hidden: _hideBalance,
                      hiddenMask: '${CurrencyFormatter.symbol}••••••••',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 33,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _statBox(
                          icon: Icon(
                            Iconsax.shield_tick,
                            size: 13,
                            color:
                                safe >= 0 ? AppColors.primary : AppColors.danger,
                          ),
                          label: tr.safeRemaining,
                          amount: safe,
                          hidden: _hideBalance,
                          hiddenMask: '•••••',
                          valueColor:
                              safe >= 0 ? AppColors.primary : AppColors.danger,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _statBox(
                          icon: const Icon(
                            Iconsax.clock,
                            size: 13,
                            color: Color(0xFF38BDF8),
                          ),
                          label: tr.dailyLimit,
                          amount: dailySafe,
                          hidden: _hideBalance,
                          hiddenMask: '••••',
                          valueColor: const Color(0xFF38BDF8),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _statBox(
                          icon: const Icon(
                            Iconsax.wallet_3,
                            size: 13,
                            color: Color(0xFFFBBF24),
                          ),
                          label: tr.weeklyLimit,
                          amount: weeklySafe,
                          hidden: _hideBalance,
                          hiddenMask: '••••',
                          valueColor: const Color(0xFFFBBF24),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '$billTitle: ${_hideBalance ? '••••' : CurrencyFormatter.format(widget.unpaidInstallments)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          countdownText,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statBox({
    Widget? icon,
    required String label,
    required int amount,
    required bool hidden,
    required String hiddenMask,
    required Color valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[icon, const SizedBox(width: 4)],
              Expanded(
                child: Text(
                  label,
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
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: RollingCurrencyText(
              amount: amount,
              hidden: hidden,
              hiddenMask: hiddenMask,
              duration: const Duration(milliseconds: 460),
              style: TextStyle(
                color: valueColor,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}