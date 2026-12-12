import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/providers/credit_limit_provider.dart';
import '../../../../core/theme/card_brand_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../wallets/models/wallet_model.dart';

class WalletCardItem extends ConsumerWidget {
  final WalletModel wallet;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onMoreTap;

  const WalletCardItem({
    super.key,
    required this.wallet,
    required this.isSelected,
    required this.onTap,
    required this.onMoreTap,
  });

  IconData _fallbackTypeIcon(String type) {
    switch (type) {
      case 'ewallet':
        return Icons.account_balance_wallet_rounded;
      case 'cash':
        return Icons.payments_rounded;
      case 'credit':
        return Icons.credit_score_rounded;
      default:
        return Icons.credit_card_rounded;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = CardBrandConfig.resolve(wallet.name, wallet.walletType);
    final showChip = wallet.walletType == 'bank' ||
        wallet.walletType == 'nfc_card' ||
        wallet.isCredit;
    final meta =
        wallet.isCredit ? ref.watch(creditLimitProvider)[wallet.id] : null;
    final maxLimit = meta?.maxLimit ?? wallet.balance;
    final ratio = (wallet.isCredit && maxLimit > 0)
        ? (wallet.balance / maxLimit).clamp(0.0, 1.0)
        : 1.0;

    return GestureDetector(
      onTap: onTap,
      onLongPress: onMoreTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 226,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: config.gradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : Colors.white.withValues(alpha: 0.22),
            width: isSelected ? 2.0 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: (isSelected ? AppColors.primary : config.gradient.first)
                  .withValues(alpha: 0.28),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(21),
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: CardWatermarkPainter(config: config),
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
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.28),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.more_horiz_rounded,
                              color: Colors.white,
                              size: 16,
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
                                colors: [Color(0xFFFDE68A), Color(0xFFD97706)],
                              ),
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.4),
                                width: 0.6,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.wifi_rounded,
                            size: 15,
                            color: Colors.white.withValues(alpha: 0.65),
                          ),
                        ] else
                          Icon(
                            _fallbackTypeIcon(wallet.walletType),
                            size: 18,
                            color: Colors.white.withValues(alpha: 0.72),
                          ),
                        if (wallet.isCredit) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'TEMPO TGL ${meta?.dueDay ?? 10}',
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
                                horizontal: 6, vertical: 2),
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
                        Text(
                          wallet.isCredit
                              ? '${wallet.name} • Sisa Limit'
                              : wallet.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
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
                              fontWeight: FontWeight.w800,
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
                                  Color(0xFFFDE047)),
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