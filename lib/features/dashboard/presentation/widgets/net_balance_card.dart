import 'package:material_ui/material_ui.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_svg_icon.dart';

class NetBalanceCard extends StatefulWidget {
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
  State<NetBalanceCard> createState() => _NetBalanceCardState();
}

class _NetBalanceCardState extends State<NetBalanceCard> {
  bool _hideBalance = false;

  @override
  Widget build(BuildContext context) {
    final safe = widget.totalBalance - widget.unpaidInstallments;
    final daysLeft = widget.daysUntilPayday.clamp(1, 31);
    final dailySafe = safe > 0 ? (safe ~/ daysLeft) : 0;
    final weeklySafe = safe > 0 ? (safe ~/ widget.weeklyDivider.clamp(1, 10)) : 0;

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
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.35), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'TOTAL KEKAYAAN BERSIH',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.3,
                ),
              ),
              InkWell(
                onTap: () => setState(() => _hideBalance = !_hideBalance),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _hideBalance ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _hideBalance ? 'Tampilkan' : 'Sembunyikan',
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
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
            child: Text(
              _hideBalance ? 'Rp ••••••••' : CurrencyFormatter.format(widget.totalBalance),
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
                  label: 'Sisa Aman',
                  value: _hideBalance ? 'Rp •••••' : CurrencyFormatter.format(safe),
                  valueColor: safe >= 0 ? AppColors.primary : AppColors.danger,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _statBox(
                  label: 'Limit / Hari',
                  value: _hideBalance ? 'Rp ••••' : '${CurrencyFormatter.format(dailySafe)}/hr',
                  valueColor: const Color(0xFF38BDF8),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _statBox(
                  label: 'Limit / Minggu',
                  value: _hideBalance ? 'Rp ••••' : '${CurrencyFormatter.format(weeklySafe)}/mg',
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
                'Cicilan 30 hari: ${_hideBalance ? '••••' : CurrencyFormatter.format(widget.unpaidInstallments)}',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
              ),
              Text(
                '$daysLeft hari ke gajian',
                style: const TextStyle(
                    color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w700),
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
    required String value,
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
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 10),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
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