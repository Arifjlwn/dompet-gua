import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/card_brand_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../wallets/models/wallet_model.dart';

class WalletCardItem extends StatelessWidget {
  final WalletModel wallet;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onMoreTap;
  final double? width;

  const WalletCardItem({
    super.key,
    required this.wallet,
    required this.isSelected,
    required this.onTap,
    required this.onMoreTap,
    this.width = 230,
  });

  IconData _fallbackTypeIcon(String type) {
    switch (type) {
      case 'ewallet':
        return Iconsax.wallet_2;
      case 'cash':
        return Iconsax.money_4;
      case 'credit':
        return Iconsax.card_tick;
      default:
        return Iconsax.card;
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = CardBrandConfig.resolve(wallet.name, wallet.walletType);
    final showChip = wallet.walletType == 'bank' ||
        wallet.walletType == 'nfc_card' ||
        wallet.isCredit;
    final maxLimit = wallet.effectiveMaxLimit;
    final ratio = (wallet.isCredit && maxLimit > 0)
        ? (wallet.balance / maxLimit).clamp(0.0, 1.0)
        : 1.0;
    final pctLeft = (ratio * 100).round();

    return GestureDetector(
      onTap: onTap,
      onLongPress: onMoreTap,
      child: AnimatedScale(
        scale: isSelected ? 1.02 : 1.0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: width,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: config.gradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(23),
            border: Border.all(
              color: isSelected
                  ? AppColors.primary
                  : Colors.white.withValues(alpha: 0.26),
              width: isSelected ? 2.0 : 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: (isSelected ? AppColors.primary : config.gradient.first)
                    .withValues(alpha: isSelected ? 0.36 : 0.26),
                blurRadius: isSelected ? 18 : 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: CardWatermarkPainter(config: config),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.white.withValues(alpha: 0.16),
                            Colors.white.withValues(alpha: 0.03),
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.42, 0.85],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: BrandLogoBadge(config: config, height: 24),
                          ),
                          const SizedBox(width: 6),
                          InkWell(
                            onTap: onMoreTap,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.28),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.12),
                                ),
                              ),
                              child: const Icon(
                                Iconsax.more_copy,
                                color: Colors.white,
                                size: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          if (showChip) ...[
                            Container(
                              width: 28,
                              height: 20,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFFDE68A),
                                    Color(0xFFD97706),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.45),
                                  width: 0.6,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              wallet.walletType == 'nfc_card'
                                  ? LucideIcons.nfc
                                  : LucideIcons.wifi,
                              size: 15,
                              color: Colors.white.withValues(alpha: 0.76),
                            ),
                          ] else
                            Icon(
                              _fallbackTypeIcon(wallet.walletType),
                              size: 18,
                              color: Colors.white.withValues(alpha: 0.82),
                            ),
                          if (wallet.isCredit) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.36),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'TEMPO TGL ${wallet.dueDay}',
                                style: const TextStyle(
                                  color: Color(0xFFFDE047),
                                  fontSize: 8,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                          if (isSelected) ...[
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'AKTIF',
                                style: TextStyle(
                                  color: AppColors.background,
                                  fontSize: 8,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  wallet.isCredit
                                      ? '${wallet.name} • Sisa Limit'
                                      : wallet.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.88),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (wallet.isCredit && maxLimit > 0)
                                Text(
                                  '$pctLeft%',
                                  style: const TextStyle(
                                    color: Color(0xFFFDE047),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              CurrencyFormatter.format(wallet.balance),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                          if (wallet.isCredit && maxLimit > 0) ...[
                            const SizedBox(height: 5),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 4,
                                backgroundColor:
                                    Colors.black.withValues(alpha: 0.35),
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  Color(0xFFFDE047),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}