import 'package:material_ui/material_ui.dart';

class BrandLogoBadge extends StatelessWidget {
  final String walletName;
  final String walletType;
  final double height;

  const BrandLogoBadge({
    super.key,
    required this.walletName,
    required this.walletType,
    this.height = 24,
  });

  @override
  Widget build(BuildContext context) {
    final lower = walletName.toLowerCase();

    if (lower.contains('flazz')) {
      return _pillBrand(
        bg: const Color(0xFF0052A5),
        border: const Color(0xFF38BDF8),
        icon: CustomPaint(
          size: Size(height * 0.72, height * 0.72),
          painter: _BcaGlobePainter(),
        ),
        label: 'flazz',
        italic: true,
        accentText: 'BCA',
      );
    }

    if (lower.contains('bca')) {
      return _pillBrand(
        bg: Colors.white.withValues(alpha: 0.14),
        border: Colors.white.withValues(alpha: 0.25),
        icon: CustomPaint(
          size: Size(height * 0.75, height * 0.75),
          painter: _BcaGlobePainter(),
        ),
        label: 'BCA',
        letterSpacing: 1.0,
      );
    }

    if (lower.contains('seabank') || lower.contains('shopee')) {
      return _pillBrand(
        bg: Colors.white.withValues(alpha: 0.14),
        border: const Color(0xFFFDBA74).withValues(alpha: 0.4),
        icon: Container(
          width: height * 0.72,
          height: height * 0.72,
          decoration: BoxDecoration(
            color: const Color(0xFFFF5722),
            borderRadius: BorderRadius.circular(6),
          ),
          alignment: Alignment.center,
          child: Text(
            'S',
            style: TextStyle(
              color: Colors.white,
              fontSize: height * 0.48,
              fontWeight: FontWeight.w900,
              height: 1.0,
            ),
          ),
        ),
        label: lower.contains('shopeepay') ? 'ShopeePay' : 'SeaBank',
      );
    }

    if (lower.contains('emoney') || lower.contains('e-money')) {
      return _pillBrand(
        bg: const Color(0xFF003D79).withValues(alpha: 0.75),
        border: const Color(0xFFFACC15).withValues(alpha: 0.5),
        icon: CustomPaint(
          size: Size(height * 0.85, height * 0.65),
          painter: _MandiriWavePainter(),
        ),
        label: 'e-money',
        italic: true,
      );
    }

    if (lower.contains('mandiri')) {
      return _pillBrand(
        bg: Colors.white.withValues(alpha: 0.14),
        border: const Color(0xFFFACC15).withValues(alpha: 0.45),
        icon: CustomPaint(
          size: Size(height * 0.85, height * 0.65),
          painter: _MandiriWavePainter(),
        ),
        label: 'mandiri',
        lowercase: true,
      );
    }

    if (lower.contains('tapcash')) {
      return _pillBrand(
        bg: Colors.white.withValues(alpha: 0.14),
        border: const Color(0xFFFB923C).withValues(alpha: 0.45),
        icon: _monogramBox('46', const Color(0xFFEA580C), height),
        label: 'TapCash',
      );
    }

    if (lower.contains('bni')) {
      return _pillBrand(
        bg: Colors.white.withValues(alpha: 0.14),
        border: const Color(0xFFFB923C).withValues(alpha: 0.45),
        icon: _monogramBox('46', const Color(0xFFEA580C), height),
        label: 'BNI',
        letterSpacing: 1.0,
      );
    }

    if (lower.contains('brizzi') || lower.contains('bri')) {
      return _pillBrand(
        bg: Colors.white.withValues(alpha: 0.14),
        border: const Color(0xFF60A5FA).withValues(alpha: 0.45),
        icon: _monogramBox('B', const Color(0xFF1D4ED8), height),
        label: lower.contains('brizzi') ? 'BRIZZI' : 'BRI',
        letterSpacing: 1.0,
      );
    }

    if (lower.contains('jago')) {
      return _pillBrand(
        bg: Colors.white.withValues(alpha: 0.14),
        border: const Color(0xFFFACC15).withValues(alpha: 0.5),
        icon: Container(
          width: height * 0.72,
          height: height * 0.72,
          decoration: const BoxDecoration(
            color: Color(0xFFFACC15),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            'J',
            style: TextStyle(
              color: const Color(0xFF3B0764),
              fontSize: height * 0.46,
              fontWeight: FontWeight.w900,
              height: 1.0,
            ),
          ),
        ),
        label: 'Jago',
      );
    }

    if (lower.contains('ovo')) {
      return _pillBrand(
        bg: Colors.white.withValues(alpha: 0.14),
        border: const Color(0xFFC084FC).withValues(alpha: 0.5),
        icon: Container(
          width: height * 0.72,
          height: height * 0.72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFE9D5FF), width: 2.4),
          ),
        ),
        label: 'OVO',
        letterSpacing: 1.2,
      );
    }

    if (lower.contains('gopay')) {
      return _pillBrand(
        bg: Colors.white.withValues(alpha: 0.14),
        border: const Color(0xFF5EEAD4).withValues(alpha: 0.45),
        icon: Container(
          width: height * 0.72,
          height: height * 0.72,
          decoration: const BoxDecoration(
            color: Color(0xFF00AED6),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Container(
              width: height * 0.28,
              height: height * 0.28,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
        label: 'gopay',
        lowercase: true,
      );
    }

    if (lower.contains('dana')) {
      return _pillBrand(
        bg: Colors.white.withValues(alpha: 0.14),
        border: const Color(0xFF38BDF8).withValues(alpha: 0.45),
        icon: _monogramBox('D', const Color(0xFF0284C7), height),
        label: 'DANA',
        letterSpacing: 1.0,
      );
    }

    if (lower.contains('blu')) {
      return _pillBrand(
        bg: Colors.white.withValues(alpha: 0.14),
        border: const Color(0xFF38BDF8).withValues(alpha: 0.45),
        icon: _monogramBox('blu', const Color(0xFF0284C7), height),
        label: 'by BCA',
      );
    }

    if (lower.contains('bsi')) {
      return _pillBrand(
        bg: Colors.white.withValues(alpha: 0.14),
        border: const Color(0xFF2DD4BF).withValues(alpha: 0.45),
        icon: _monogramBox('BSI', const Color(0xFF0D9488), height),
        label: 'SYARIAH',
      );
    }

    final fallbackText = walletType == 'nfc_card'
        ? 'NFC CARD'
        : (walletType == 'ewallet'
            ? 'E-WALLET'
            : (walletType == 'cash' ? 'TUNAI' : 'BANK'));
    final fallbackIcon = walletType == 'nfc_card'
        ? Icons.contactless_rounded
        : (walletType == 'ewallet'
            ? Icons.account_balance_wallet_rounded
            : (walletType == 'cash'
                ? Icons.payments_rounded
                : Icons.account_balance_rounded));

    return _pillBrand(
      bg: Colors.black.withValues(alpha: 0.30),
      border: Colors.white.withValues(alpha: 0.14),
      icon: Icon(fallbackIcon, size: height * 0.62, color: Colors.white),
      label: fallbackText,
    );
  }

  Widget _monogramBox(String text, Color bg, double h) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      height: h * 0.72,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(5),
      ),
      alignment: Alignment.center,
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white,
          fontSize: h * 0.38,
          fontWeight: FontWeight.w900,
          height: 1.0,
        ),
      ),
    );
  }

  Widget _pillBrand({
    required Color bg,
    required Color border,
    required Widget icon,
    required String label,
    String? accentText,
    bool italic = false,
    bool lowercase = false,
    double letterSpacing = 0.3,
  }) {
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border, width: 0.9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(width: 6),
          Text(
            lowercase ? label : label,
            style: TextStyle(
              color: Colors.white,
              fontSize: height * 0.46,
              fontWeight: FontWeight.w900,
              fontStyle: italic ? FontStyle.italic : FontStyle.normal,
              letterSpacing: letterSpacing,
              height: 1.0,
            ),
          ),
          if (accentText != null) ...[
            const SizedBox(width: 4),
            Text(
              accentText,
              style: TextStyle(
                color: const Color(0xFF7DD3FC),
                fontSize: height * 0.36,
                fontWeight: FontWeight.w800,
                height: 1.0,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BcaGlobePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF60A5FA)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.44;
    canvas.drawCircle(c, r, p);
    canvas.drawOval(Rect.fromCenter(center: c, width: r * 2, height: r * 0.9), p);
    canvas.drawOval(Rect.fromCenter(center: c, width: r * 0.9, height: r * 2), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MandiriWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFFFACC15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    final path1 = Path()
      ..moveTo(1, size.height * 0.65)
      ..quadraticBezierTo(
        size.width * 0.45,
        size.height * 0.15,
        size.width - 1,
        size.height * 0.45,
      );
    final path2 = Path()
      ..moveTo(2, size.height * 0.88)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * 0.42,
        size.width - 2,
        size.height * 0.72,
      );
    canvas.drawPath(path1, p);
    canvas.drawPath(path2, p..color = const Color(0xFF38BDF8));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}