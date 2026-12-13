import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_svg_icon.dart';
import '../../../../core/widgets/motion_widgets.dart';

class NetBalanceCard extends ConsumerStatefulWidget {
  final int totalBalance;
  final int unpaidInstallments;
  final int weeklyDivider;
  final int daysUntilPayday;

  const NetBalanceCard({
    super.key,
    required this.totalBalance,
    required this.unpaidInstallments,
    required this.weeklyDivider,
    this.daysUntilPayday = 15,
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

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F292E), Color(0xFF132238), Color(0xFF0B1220)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.35),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.14),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                tr.netWorth,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _hideBalance = !_hideBalance);
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _hideBalance
                            ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _hideBalance ? tr.show : tr.hide,
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: RollingCurrencyText(
              amount: widget.totalBalance,
              hidden: _hideBalance,
              hiddenMask: '${CurrencyFormatter.symbol}••••••••',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _statBox(
                  icon: AppSvgIcon(
                    AppIcons.shield,
                    size: 13,
                    color: safe >= 0 ? AppColors.primary : AppColors.danger,
                  ),
                  label: tr.safeRemaining,
                  amount: safe,
                  hidden: _hideBalance,
                  hiddenMask: '•••••',
                  valueColor: safe >= 0 ? AppColors.primary : AppColors.danger,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _statBox(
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
              Text(
                '${tr.bills30Days}: ${_hideBalance ? '••••' : CurrencyFormatter.format(widget.unpaidInstallments)}',
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 11),
              ),
              Text(
                '$daysLeft ${tr.daysToPayday}',
                style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ],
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
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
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
                      color: AppColors.textSecondary, fontSize: 10),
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