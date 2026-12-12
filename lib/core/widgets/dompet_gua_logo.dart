import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';

class DompetGuaLogo extends StatelessWidget {
  final double iconSize;
  final double fontSize;
  final bool showBadge;

  const DompetGuaLogo({
    super.key,
    this.iconSize = 30,
    this.fontSize = 18,
    this.showBadge = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(iconSize * 0.28),
          child: Image.asset(
            'assets/icon/app_icon.png',
            width: iconSize,
            height: iconSize,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              width: iconSize,
              height: iconSize,
              color: AppColors.primary,
              child: const Icon(Icons.account_balance_wallet_rounded,
                  size: 18, color: AppColors.background),
            ),
          ),
        ),
        SizedBox(width: iconSize * 0.32),
        RichText(
          text: TextSpan(
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
            ),
            children: const [
              TextSpan(
                text: 'Dompet',
                style: TextStyle(color: Colors.white),
              ),
              TextSpan(
                text: 'Gua',
                style: TextStyle(color: AppColors.primary),
              ),
            ],
          ),
        ),
        if (showBadge) ...[
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.45),
              ),
            ),
            child: const Text(
              'PRO',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 8.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.6,
              ),
            ),
          ),
        ],
      ],
    );
  }
}