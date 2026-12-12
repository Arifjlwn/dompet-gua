import 'package:material_ui/material_ui.dart';
import '../../../../core/constants/app_colors.dart';

class PinDotsIndicator extends StatelessWidget {
  final int filledCount;
  final int length;
  final bool hasError;

  const PinDotsIndicator({
    super.key,
    required this.filledCount,
    this.length = 6,
    this.hasError = false,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(length, (i) {
        final active = i < filledCount;
        final color = hasError
            ? pal.danger
            : (active ? pal.primary : pal.border);
        return AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          margin: const EdgeInsets.symmetric(horizontal: 7),
          width: active ? 15 : 13,
          height: active ? 15 : 13,
          decoration: BoxDecoration(
            color: active ? color : Colors.transparent,
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 1.8),
          ),
        );
      }),
    );
  }
}

class PinKeypadWidget extends StatelessWidget {
  final ValueChanged<String> onDigitTap;
  final VoidCallback onBackspaceTap;
  final VoidCallback? onBiometricTap;
  final bool disabled;

  const PinKeypadWidget({
    super.key,
    required this.onDigitTap,
    required this.onBackspaceTap,
    this.onBiometricTap,
    this.disabled = false,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      [onBiometricTap != null ? 'bio' : '', '0', 'del'],
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: rows.map((row) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: row.map((key) {
              if (key.isEmpty) {
                return const SizedBox(width: 96, height: 58);
              }
              if (key == 'bio') {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: InkWell(
                    onTap: disabled ? null : onBiometricTap,
                    borderRadius: BorderRadius.circular(30),
                    child: Container(
                      width: 76,
                      height: 58,
                      decoration: BoxDecoration(
                        color: pal.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(29),
                        border: Border.all(
                            color: pal.primary.withValues(alpha: 0.45)),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.fingerprint_rounded,
                        color: pal.primary,
                        size: 28,
                      ),
                    ),
                  ),
                );
              }
              if (key == 'del') {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: InkWell(
                    onTap: disabled ? null : onBackspaceTap,
                    borderRadius: BorderRadius.circular(30),
                    child: Container(
                      width: 76,
                      height: 58,
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.backspace_outlined,
                        color: pal.textSecondary,
                        size: 22,
                      ),
                    ),
                  ),
                );
              }
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: InkWell(
                  onTap: disabled ? null : () => onDigitTap(key),
                  borderRadius: BorderRadius.circular(30),
                  child: Container(
                    width: 76,
                    height: 58,
                    decoration: BoxDecoration(
                      color: pal.surfaceLight,
                      borderRadius: BorderRadius.circular(29),
                      border: Border.all(color: pal.border),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      key,
                      style: TextStyle(
                        color: pal.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }
}