import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

enum CardBrand {
  bca,
  flazz,
  blu,
  mandiri,
  emoney,
  seabank,
  shopeepay,
  spaylater,
  spinjam,
  seabankPinjam,
  bni,
  tapcash,
  bri,
  brizzi,
  jago,
  ovo,
  gopay,
  dana,
  bsi,
  cimb,
  kredivo,
  akulaku,
  visa,
  mastercard,
  nfcGeneric,
  cashGeneric,
  creditGeneric,
  defaultCard,
}

class CardBrandConfig {
  final CardBrand brand;
  final List<Color> gradient;
  final Color accentGlow;
  final String displayTag;
  final String? svgAsset;
  final bool lightPill;

  const CardBrandConfig({
    required this.brand,
    required this.gradient,
    required this.accentGlow,
    required this.displayTag,
    this.svgAsset,
    this.lightPill = true,
  });

  static CardBrandConfig resolve(String walletName, String walletType) {
    final lower = walletName.toLowerCase();

    if (lower.contains('flazz')) {
      return const CardBrandConfig(
        brand: CardBrand.flazz,
        gradient: [Color(0xFF0052A5), Color(0xFF0284C7), Color(0xFF071936)],
        accentGlow: Color(0xFF38BDF8),
        displayTag: 'flazz BCA',
        svgAsset: 'assets/logos/flazz.svg',
      );
    }
    if (lower.contains('blu')) {
      return const CardBrandConfig(
        brand: CardBrand.blu,
        gradient: [Color(0xFF0284C7), Color(0xFF0369A1), Color(0xFF081B2E)],
        accentGlow: Color(0xFF7DD3FC),
        displayTag: 'blu by BCA',
        svgAsset: 'assets/logos/blu.svg',
      );
    }
    if (lower.contains('bca')) {
      return const CardBrandConfig(
        brand: CardBrand.bca,
        gradient: [Color(0xFF0052A5), Color(0xFF0A2E6D), Color(0xFF061539)],
        accentGlow: Color(0xFF38BDF8),
        displayTag: 'BCA',
        svgAsset: 'assets/logos/bca.svg',
      );
    }
    if (lower.contains('emoney') || lower.contains('e-money')) {
      return const CardBrandConfig(
        brand: CardBrand.emoney,
        gradient: [Color(0xFF003D79), Color(0xFF0B4F8A), Color(0xFF172033)],
        accentGlow: Color(0xFFFACC15),
        displayTag: 'e-money',
        svgAsset: 'assets/logos/emoney.svg',
      );
    }
    if (lower.contains('mandiri')) {
      return const CardBrandConfig(
        brand: CardBrand.mandiri,
        gradient: [Color(0xFF003D79), Color(0xFF08274F), Color(0xFF1A2639)],
        accentGlow: Color(0xFFFACC15),
        displayTag: 'mandiri',
        svgAsset: 'assets/logos/mandiri.svg',
      );
    }
    if (lower.contains('spaylater') || lower.contains('shopee paylater')) {
      return const CardBrandConfig(
        brand: CardBrand.spaylater,
        gradient: [Color(0xFFEE4D2D), Color(0xFFB45309), Color(0xFF1C130D)],
        accentGlow: Color(0xFFFDE047),
        displayTag: 'SPayLater',
        svgAsset: 'assets/logos/spaylater.svg',
      );
    }
    if (lower.contains('shopeepay')) {
      return const CardBrandConfig(
        brand: CardBrand.shopeepay,
        gradient: [Color(0xFFEE4D2D), Color(0xFF9A3412), Color(0xFF1E130C)],
        accentGlow: Color(0xFFFDBA74),
        displayTag: 'ShopeePay',
        svgAsset: 'assets/logos/shopeepay.svg',
      );
    }
    if (lower.contains('spinjam') || lower.contains('shopee pinjam')) {
      return const CardBrandConfig(
        brand: CardBrand.spinjam,
        gradient: [Color(0xFFF97316), Color(0xFFB45309), Color(0xFF1C130D)],
        accentGlow: Color(0xFFFDE047),
        displayTag: 'SPinjam',
        svgAsset: 'assets/logos/spinjam.svg',
      );
    }
    if (lower.contains('seabank pinjam') ||
        (lower.contains('seabank') && lower.contains('pinjam'))) {
      return const CardBrandConfig(
        brand: CardBrand.seabankPinjam,
        gradient: [Color(0xFFEA580C), Color(0xFF9A3412), Color(0xFF1E130C)],
        accentGlow: Color(0xFFFDE047),
        displayTag: 'SeaBank Pinjam',
        svgAsset: 'assets/logos/seabank_pinjam.svg',
      );
    }
    if (lower.contains('seabank') || lower.contains('shopee')) {
      return const CardBrandConfig(
        brand: CardBrand.seabank,
        gradient: [Color(0xFFEA580C), Color(0xFF9A3412), Color(0xFF1E130C)],
        accentGlow: Color(0xFFFB923C),
        displayTag: 'SeaBank',
        svgAsset: 'assets/logos/seabank.svg',
      );
    }
    if (lower.contains('tapcash')) {
      return const CardBrandConfig(
        brand: CardBrand.tapcash,
        gradient: [Color(0xFF006677), Color(0xFFD9531E), Color(0xFF131C24)],
        accentGlow: Color(0xFFFB923C),
        displayTag: 'TapCash',
        svgAsset: 'assets/logos/tapcash.svg',
      );
    }
    if (lower.contains('bni')) {
      return const CardBrandConfig(
        brand: CardBrand.bni,
        gradient: [Color(0xFF006677), Color(0xFF0F4C5C), Color(0xFF131C24)],
        accentGlow: Color(0xFFFB923C),
        displayTag: 'BNI',
        svgAsset: 'assets/logos/bni.svg',
      );
    }
    if (lower.contains('brizzi')) {
      return const CardBrandConfig(
        brand: CardBrand.brizzi,
        gradient: [Color(0xFF00529C), Color(0xFF1E3A8A), Color(0xFF0B1530)],
        accentGlow: Color(0xFF60A5FA),
        displayTag: 'BRIZZI',
        svgAsset: 'assets/logos/brizzi.svg',
      );
    }
    if (lower.contains('bri')) {
      return const CardBrandConfig(
        brand: CardBrand.bri,
        gradient: [Color(0xFF00529C), Color(0xFF1E3A8A), Color(0xFF0B1530)],
        accentGlow: Color(0xFF60A5FA),
        displayTag: 'BRI',
        svgAsset: 'assets/logos/bri.svg',
      );
    }
    if (lower.contains('jago')) {
      return const CardBrandConfig(
        brand: CardBrand.jago,
        gradient: [Color(0xFFF59E0B), Color(0xFF7C3AED), Color(0xFF170F2E)],
        accentGlow: Color(0xFFFACC15),
        displayTag: 'Bank Jago',
        svgAsset: 'assets/logos/jago.svg',
      );
    }
    if (lower.contains('ovo')) {
      return const CardBrandConfig(
        brand: CardBrand.ovo,
        gradient: [Color(0xFF5B21B6), Color(0xFF3B0764), Color(0xFF130724)],
        accentGlow: Color(0xFFC084FC),
        displayTag: 'OVO',
        svgAsset: 'assets/logos/ovo.svg',
      );
    }
    if (lower.contains('gopay')) {
      return const CardBrandConfig(
        brand: CardBrand.gopay,
        gradient: [Color(0xFF00AA5B), Color(0xFF007A78), Color(0xFF071E22)],
        accentGlow: Color(0xFF5EEAD4),
        displayTag: 'gopay',
        svgAsset: 'assets/logos/gopay.svg',
      );
    }
    if (lower.contains('dana')) {
      return const CardBrandConfig(
        brand: CardBrand.dana,
        gradient: [Color(0xFF118EEA), Color(0xFF0369A1), Color(0xFF071B2E)],
        accentGlow: Color(0xFF38BDF8),
        displayTag: 'DANA',
        svgAsset: 'assets/logos/dana.svg',
      );
    }
    if (lower.contains('bsi')) {
      return const CardBrandConfig(
        brand: CardBrand.bsi,
        gradient: [Color(0xFF00A39D), Color(0xFF0F766E), Color(0xFF071F1E)],
        accentGlow: Color(0xFF2DD4BF),
        displayTag: 'BSI',
        svgAsset: 'assets/logos/bsi.svg',
      );
    }
    if (lower.contains('cimb')) {
      return const CardBrandConfig(
        brand: CardBrand.cimb,
        gradient: [Color(0xFFDC2626), Color(0xFF7F1D1D), Color(0xFF1C0D0D)],
        accentGlow: Color(0xFFFCA5A5),
        displayTag: 'CIMB Niaga',
        svgAsset: 'assets/logos/cimb.svg',
      );
    }
    if (lower.contains('kredivo')) {
      return const CardBrandConfig(
        brand: CardBrand.kredivo,
        gradient: [Color(0xFF0284C7), Color(0xFFEA580C), Color(0xFF131B29)],
        accentGlow: Color(0xFF38BDF8),
        displayTag: 'Kredivo',
        svgAsset: 'assets/logos/kredivo.svg',
      );
    }
    if (lower.contains('akulaku')) {
      return const CardBrandConfig(
        brand: CardBrand.akulaku,
        gradient: [Color(0xFFE11D48), Color(0xFF881337), Color(0xFF1C0C12)],
        accentGlow: Color(0xFFFB7185),
        displayTag: 'Akulaku',
        svgAsset: 'assets/logos/akulaku.svg',
      );
    }
    if (lower.contains('mastercard')) {
      return const CardBrandConfig(
        brand: CardBrand.mastercard,
        gradient: [Color(0xFF334155), Color(0xFF1E293B), Color(0xFF090D16)],
        accentGlow: Color(0xFFF59E0B),
        displayTag: 'Mastercard',
        svgAsset: 'assets/logos/mastercard.svg',
      );
    }
    if (lower.contains('visa')) {
      return const CardBrandConfig(
        brand: CardBrand.visa,
        gradient: [Color(0xFF1E3A8A), Color(0xFF172554), Color(0xFF090D16)],
        accentGlow: Color(0xFFFACC15),
        displayTag: 'VISA',
        svgAsset: 'assets/logos/visa.svg',
      );
    }
    if (walletType == 'credit' || walletType == 'paylater') {
      return const CardBrandConfig(
        brand: CardBrand.creditGeneric,
        gradient: [Color(0xFF6D28D9), Color(0xFF3B0764), Color(0xFF120A21)],
        accentGlow: Color(0xFFC084FC),
        displayTag: 'PAYLATER / CC',
        lightPill: false,
      );
    }
    if (walletType == 'nfc_card') {
      return const CardBrandConfig(
        brand: CardBrand.nfcGeneric,
        gradient: [Color(0xFFD97706), Color(0xFF78350F), Color(0xFF14110F)],
        accentGlow: Color(0xFFFACC15),
        displayTag: 'KARTU NFC',
        lightPill: false,
      );
    }
    if (walletType == 'cash') {
      return const CardBrandConfig(
        brand: CardBrand.cashGeneric,
        gradient: [Color(0xFF15803D), Color(0xFF14532D), Color(0xFF0A1C12)],
        accentGlow: Color(0xFF4ADE80),
        displayTag: 'TUNAI',
        lightPill: false,
      );
    }
    return const CardBrandConfig(
      brand: CardBrand.defaultCard,
      gradient: [Color(0xFF0D9488), Color(0xFF115E59), Color(0xFF0B1520)],
      accentGlow: Color(0xFF2DD4BF),
      displayTag: 'DOMPET',
      lightPill: false,
    );
  }
}

class BrandLogoBadge extends StatelessWidget {
  final CardBrandConfig config;
  final double height;

  const BrandLogoBadge({
    super.key,
    required this.config,
    this.height = 26,
  });

  @override
  Widget build(BuildContext context) {
    final hasSvg = config.svgAsset != null;
    final bgColor = hasSvg && config.lightPill
        ? Colors.white.withValues(alpha: 0.94)
        : Colors.black.withValues(alpha: 0.30);
    final textColor = hasSvg && config.lightPill
        ? const Color(0xFF0F172A)
        : Colors.white;

    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasSvg)
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: SvgPicture.asset(
                config.svgAsset!,
                width: height * 0.72,
                height: height * 0.72,
              ),
            )
          else
            Icon(
              config.brand == CardBrand.nfcGeneric
                  ? Icons.contactless_rounded
                  : (config.brand == CardBrand.cashGeneric
                      ? Icons.payments_rounded
                      : (config.brand == CardBrand.creditGeneric
                          ? Icons.credit_score_rounded
                          : Icons.account_balance_wallet_rounded)),
              size: height * 0.62,
              color: Colors.white,
            ),
          const SizedBox(width: 6),
          Text(
            config.displayTag,
            style: TextStyle(
              color: textColor,
              fontSize: height * 0.44,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.3,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

class CardWatermarkPainter extends CustomPainter {
  final CardBrandConfig config;

  const CardWatermarkPainter({required this.config});

  @override
  void paint(Canvas canvas, Size size) {
    final sheenPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.white.withValues(alpha: 0.14),
          Colors.white.withValues(alpha: 0.0),
        ],
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawCircle(
      Offset(size.width * 0.92, size.height * 0.12),
      size.width * 0.55,
      sheenPaint,
    );

    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = Colors.white.withValues(alpha: 0.09);

    final fillPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = config.accentGlow.withValues(alpha: 0.13);

    final center = Offset(size.width * 0.84, size.height * 0.62);

    switch (config.brand) {
      case CardBrand.bca:
      case CardBrand.flazz:
      case CardBrand.blu:
      case CardBrand.bri:
      case CardBrand.brizzi:
      case CardBrand.dana:
        for (int i = 1; i <= 4; i++) {
          canvas.drawCircle(center, 18.0 * i, strokePaint);
        }
        canvas.drawOval(Rect.fromCenter(center: center, width: 96, height: 48), strokePaint);
        canvas.drawOval(Rect.fromCenter(center: center, width: 48, height: 96), strokePaint);
        break;
      case CardBrand.mandiri:
      case CardBrand.emoney:
      case CardBrand.spinjam:
      case CardBrand.seabankPinjam:
      case CardBrand.seabank:
      case CardBrand.shopeepay:
      case CardBrand.spaylater:
      case CardBrand.bni:
      case CardBrand.tapcash:
        final wave1 = Path()
          ..moveTo(0, size.height * 0.72)
          ..quadraticBezierTo(size.width * 0.45, size.height * 0.35, size.width, size.height * 0.55)
          ..lineTo(size.width, size.height)
          ..lineTo(0, size.height)
          ..close();
        canvas.drawPath(wave1, fillPaint);

        final wave2 = Path()
          ..moveTo(size.width * 0.15, size.height)
          ..quadraticBezierTo(size.width * 0.6, size.height * 0.42, size.width, size.height * 0.25);
        canvas.drawPath(wave2, strokePaint..strokeWidth = 3.0);
        break;
      default:
        canvas.drawCircle(center, 54, fillPaint);
        canvas.drawCircle(center, 36, strokePaint..strokeWidth = 3.5);
        canvas.drawCircle(center, 66, strokePaint..strokeWidth = 1.5);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant CardWatermarkPainter oldDelegate) =>
      oldDelegate.config.brand != config.brand;
}