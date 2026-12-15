import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/card_brand_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../wallets/models/wallet_model.dart';

class WalletCardItem extends ConsumerWidget {
  final WalletModel wallet;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onMoreTap;
  final double? width;
  final double? height;

  const WalletCardItem({
    super.key,
    required this.wallet,
    required this.isSelected,
    required this.onTap,
    required this.onMoreTap,
    this.width = 230,
    this.height,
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
  Widget build(BuildContext context, WidgetRef ref) {
    final designMap = ref.watch(cardDesignProvider);
    final config = CardBrandConfig.resolveWithDesign(
      walletName: wallet.name,
      walletType: wallet.walletType,
      walletId: wallet.id,
      designMap: designMap,
    );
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
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        width: width,
        height: height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: config.gradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : Colors.white.withValues(alpha: 0.28),
            width: isSelected ? 2.0 : 1.1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.42),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
            if (isSelected)
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.28),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(23),
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: CardWatermarkPainter(config: config),
                ),
              ),
              if (config.realImageAsset != null)
                Positioned.fill(
                  child: Image.asset(
                    config.realImageAsset!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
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
                          Colors.black.withValues(alpha: 0.22),
                        ],
                        stops: const [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        BrandLogoBadge(config: config, height: 24),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            config.tierLabel ?? wallet.name.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: onMoreTap,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.30),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.14),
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
                            width: 30,
                            height: 21,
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
                          const SizedBox(width: 7),
                          Icon(
                            wallet.walletType == 'nfc_card'
                                ? LucideIcons.nfc
                                : LucideIcons.wifi,
                            size: 16,
                            color: Colors.white.withValues(alpha: 0.82),
                          ),
                        ] else
                          Icon(
                            _fallbackTypeIcon(wallet.walletType),
                            size: 18,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        if (wallet.isCredit) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.38),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'TEMPO TGL ${wallet.dueDay}',
                              style: const TextStyle(
                                color: Color(0xFFFDE047),
                                fontSize: 8.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                        const Spacer(),
                        if (isSelected)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'FILTER AKTIF',
                              style: TextStyle(
                                color: AppColors.background,
                                fontSize: 8,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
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
                                  color: Colors.white.withValues(alpha: 0.90),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (wallet.isCredit && maxLimit > 0)
                              Text(
                                '$pctLeft%',
                                style: const TextStyle(
                                  color: Color(0xFFFDE047),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              )
                            else if (config.networkBadge != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.30),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  config.networkBadge!,
                                  style: TextStyle(
                                    color:
                                        Colors.white.withValues(alpha: 0.85),
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: wallet.isCredit && maxLimit > 0
                              ? Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Text(
                                      CurrencyFormatter.format(wallet.balance),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 21,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -0.4,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '/ Limit ${CurrencyFormatter.format(maxLimit)}',
                                      style: TextStyle(
                                        color: Colors.white
                                            .withValues(alpha: 0.82),
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                )
                              : Text(
                                  CurrencyFormatter.format(wallet.balance),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.4,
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
    );
  }
}