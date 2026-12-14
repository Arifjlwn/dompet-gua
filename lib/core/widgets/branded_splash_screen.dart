import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

class BrandedSplashScreen extends StatefulWidget {
  final VoidCallback? onCompleted;

  const BrandedSplashScreen({super.key, this.onCompleted});

  @override
  State<BrandedSplashScreen> createState() => _BrandedSplashScreenState();
}

class _BrandedSplashScreenState extends State<BrandedSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _progress;
  bool _notified = false;

  static const String _appVersion = String.fromEnvironment(
    'APP_VERSION_NAME',
    defaultValue: '1.4.0',
  );

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    );
    _progress = CurvedAnimation(
      parent: _ctrl,
      curve: Curves.easeInOutCubic,
    );
    _ctrl.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_notified) {
        _notified = true;
        widget.onCompleted?.call();
      }
    });
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  String _statusLabel(double v) {
    if (v < 0.35) return 'Memverifikasi sesi aman...';
    if (v < 0.75) return 'Menyiapkan workspace...';
    if (v < 0.98) return 'Sinkronisasi dompet & cloud...';
    return 'Siap digunakan';
  }

  @override
  Widget build(BuildContext context) {
    const emerald = Color(0xFF10E898);
    const teal = Color(0xFF06B6D4);

    return Scaffold(
      backgroundColor: const Color(0xFF070B14),
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _SplashBackdropPainter(),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
              child: Column(
                children: [
                  const Spacer(flex: 3),
                  SizedBox(
                    width: 148,
                    height: 158,
                    child: CustomPaint(
                      painter: _ShieldWalletPainter(),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'DompetGua',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.6,
                      shadows: [
                        Shadow(
                          color: emerald.withValues(alpha: 0.42),
                          blurRadius: 24,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: emerald.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: emerald.withValues(alpha: 0.55),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: emerald.withValues(alpha: 0.18),
                          blurRadius: 16,
                        ),
                      ],
                    ),
                    child: const Text(
                      'SMART PERSONAL FINTECH',
                      style: TextStyle(
                        color: emerald,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Arus Kas  •  Cicilan  •  Target Harian  •  Ojol Shift',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(flex: 3),
                  AnimatedBuilder(
                    animation: _progress,
                    builder: (context, _) {
                      final val = _progress.value.clamp(0.0, 1.0);
                      final pct = (val * 100).round();
                      return Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _statusLabel(val),
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.88),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '$pct%',
                                style: const TextStyle(
                                  color: emerald,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            height: 7,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.09),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: val.clamp(0.04, 1.0),
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(99),
                                    gradient: const LinearGradient(
                                      colors: [teal, emerald],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: emerald.withValues(alpha: 0.55),
                                        blurRadius: 10,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Sinkronisasi Google Cloud  •  Proteksi Biometrik Aktif',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.52),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(flex: 2),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 13,
                        color: Colors.white.withValues(alpha: 0.65),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Proteksi 1 Perangkat  •  Enkripsi Cloud End-to-End',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'v$_appVersion  •  DompetGua',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Powered by Arifjlwn',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.45),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SplashBackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, -0.35),
        radius: 0.95,
        colors: [
          Color(0xFF0E262A),
          Color(0xFF09111E),
          Color(0xFF060A12),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bgPaint);

    final gridPaint = Paint()
      ..color = const Color(0xFF10E898).withValues(alpha: 0.045)
      ..strokeWidth = 1;

    const step = 38.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height * 0.55), gridPaint);
    }
    for (double y = 0; y < size.height * 0.55; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final baseY = size.height * 0.30;
    for (int i = 0; i < 6; i++) {
      final path = Path();
      final amp = 22.0 + (i * 4.5);
      final phase = i * 0.32;
      for (double x = 0; x <= size.width; x += 6) {
        final norm = x / size.width;
        final y = baseY +
            math.sin((norm * math.pi * 2.1) + phase) * amp +
            (i - 2.5) * 6;
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      final wavePaint = Paint()
        ..color = const Color(0xFF10E898).withValues(alpha: 0.14 - i * 0.015)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      canvas.drawPath(path, wavePaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ShieldWalletPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final glowPaint = Paint()
      ..color = const Color(0xFF10E898).withValues(alpha: 0.24)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26);
    canvas.drawCircle(Offset(w * 0.5, h * 0.48), w * 0.42, glowPaint);

    final shield = Path()
      ..moveTo(w * 0.50, h * 0.06)
      ..lineTo(w * 0.88, h * 0.20)
      ..lineTo(w * 0.88, h * 0.50)
      ..quadraticBezierTo(w * 0.88, h * 0.80, w * 0.50, h * 0.94)
      ..quadraticBezierTo(w * 0.12, h * 0.80, w * 0.12, h * 0.50)
      ..lineTo(w * 0.12, h * 0.20)
      ..close();

    final shieldFill = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF174B45),
          Color(0xFF0D2833),
        ],
      ).createShader(Offset.zero & size);

    final shieldBorder = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF53FFC0),
          Color(0xFF0EA5E9),
        ],
      ).createShader(Offset.zero & size)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2;

    canvas.drawPath(shield, shieldFill);
    canvas.drawPath(shield, shieldBorder);

    final cardRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.30, h * 0.27, w * 0.38, h * 0.16),
      const Radius.circular(8),
    );
    canvas.drawRRect(
      cardRect,
      Paint()..color = const Color(0xFF28B598).withValues(alpha: 0.55),
    );

    final walletRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.25, h * 0.36, w * 0.50, h * 0.34),
      const Radius.circular(14),
    );
    canvas.drawRRect(
      walletRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF22D3A6), Color(0xFF0D7A75)],
        ).createShader(walletRect.outerRect),
    );
    canvas.drawRRect(
      walletRect,
      Paint()
        ..color = const Color(0xFF7CFFD0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    final claspRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.59, h * 0.48, w * 0.18, h * 0.12),
      const Radius.circular(8),
    );
    canvas.drawRRect(
      claspRect,
      Paint()..color = const Color(0xFF0B252C),
    );
    canvas.drawCircle(
      Offset(w * 0.65, h * 0.54),
      3.5,
      Paint()..color = const Color(0xFF53FFC0),
    );

    final chartPath = Path()
      ..moveTo(w * 0.24, h * 0.63)
      ..lineTo(w * 0.39, h * 0.48)
      ..lineTo(w * 0.49, h * 0.56)
      ..lineTo(w * 0.77, h * 0.28);

    canvas.drawPath(
      chartPath,
      Paint()
        ..color = const Color(0xFF8CFFD6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final arrowHead = Path()
      ..moveTo(w * 0.79, h * 0.26)
      ..lineTo(w * 0.67, h * 0.27)
      ..lineTo(w * 0.77, h * 0.37)
      ..close();
    canvas.drawPath(arrowHead, Paint()..color = const Color(0xFF8CFFD6));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}