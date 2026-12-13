import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';
import '../utils/currency_formatter.dart';

/// Angka nominal uang yang berputar halus (rolling counter) saat nilai berubah.
class RollingCurrencyText extends StatelessWidget {
  final int amount;
  final bool hidden;
  final String hiddenMask;
  final TextStyle style;
  final Duration duration;

  const RollingCurrencyText({
    super.key,
    required this.amount,
    required this.style,
    this.hidden = false,
    this.hiddenMask = '••••••••',
    this.duration = const Duration(milliseconds: 520),
  });

  @override
  Widget build(BuildContext context) {
    if (hidden) {
      return Text(hiddenMask, style: style);
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: amount.toDouble()),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return Text(
          CurrencyFormatter.format(value.round()),
          style: style,
        );
      },
    );
  }
}

/// Kotak placeholder dengan efek kilau diagonal halus (60-120fps GPU friendly).
class ShimmerBox extends StatefulWidget {
  final double? width;
  final double height;
  final double borderRadius;

  const ShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 14,
  });

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final base = pal.surfaceLight;
    final highlight = pal.isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.white.withValues(alpha: 0.75);

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final slide = (_ctrl.value * 2.4) - 1.2;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              begin: Alignment(slide - 0.8, -0.3),
              end: Alignment(slide + 0.8, 0.3),
              colors: [base, highlight, base],
              stops: const [0.1, 0.5, 0.9],
            ),
          ),
        );
      },
    );
  }
}

/// Skeleton loading untuk halaman Beranda.
class DashboardSkeletonLoader extends StatelessWidget {
  const DashboardSkeletonLoader({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        const ShimmerBox(height: 196, borderRadius: 26),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: const [
            ShimmerBox(width: 140, height: 14, borderRadius: 8),
            ShimmerBox(width: 74, height: 24, borderRadius: 20),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: const [
            ShimmerBox(width: 72, height: 30, borderRadius: 10),
            SizedBox(width: 8),
            ShimmerBox(width: 96, height: 30, borderRadius: 10),
            SizedBox(width: 8),
            ShimmerBox(width: 82, height: 30, borderRadius: 10),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 156,
          child: Row(
            children: const [
              Expanded(child: ShimmerBox(height: 156, borderRadius: 22)),
              SizedBox(width: 12),
              ShimmerBox(width: 96, height: 156, borderRadius: 22),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const ShimmerBox(width: 130, height: 14, borderRadius: 8),
        const SizedBox(height: 12),
        const ShimmerBox(height: 68, borderRadius: 16),
        const SizedBox(height: 10),
        const ShimmerBox(height: 68, borderRadius: 16),
        const SizedBox(height: 10),
        const ShimmerBox(height: 68, borderRadius: 16),
      ],
    );
  }
}

/// Skeleton loading untuk halaman Analisa.
class AnalyticsSkeletonLoader extends StatelessWidget {
  const AnalyticsSkeletonLoader({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Row(
          children: const [
            Expanded(child: ShimmerBox(height: 36, borderRadius: 12)),
            SizedBox(width: 8),
            Expanded(child: ShimmerBox(height: 36, borderRadius: 12)),
          ],
        ),
        const SizedBox(height: 14),
        const ShimmerBox(height: 185, borderRadius: 22),
        const SizedBox(height: 16),
        const ShimmerBox(height: 150, borderRadius: 22),
        const SizedBox(height: 16),
        const ShimmerBox(height: 210, borderRadius: 22),
      ],
    );
  }
}