import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/constants/app_colors.dart';

class PinDotsCapsule extends StatelessWidget {
  final int filledCount;
  final Color accentColor;
  final bool hasError;
  final Animation<double>? shakeAnimation;
  final double dotSize;
  final double dotSpacing;

  const PinDotsCapsule({
    super.key,
    required this.filledCount,
    required this.accentColor,
    required this.hasError,
    this.shakeAnimation,
    this.dotSize = 13,
    this.dotSpacing = 13,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final capsule = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
      decoration: BoxDecoration(
        color: pal.surfaceLight,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: hasError
              ? pal.danger.withValues(alpha: 0.6)
              : (filledCount > 0
                  ? accentColor.withValues(alpha: 0.5)
                  : pal.border),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(6, (i) {
          final filled = i < filledCount;
          final dotColor =
              hasError ? pal.danger : (filled ? accentColor : pal.border);
          final size = filled ? dotSize : (dotSize - 3);
          return AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOutCubic,
            margin: EdgeInsets.only(right: i == 5 ? 0 : dotSpacing),
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled ? dotColor : dotColor.withValues(alpha: 0.0),
              border: Border.all(color: dotColor, width: 1.7),
              boxShadow: [
                BoxShadow(
                  color: dotColor.withValues(alpha: filled ? 0.5 : 0.0),
                  blurRadius: filled ? 9 : 0,
                ),
              ],
            ),
          );
        }),
      ),
    );

    final anim = shakeAnimation;
    if (anim == null) return capsule;

    return AnimatedBuilder(
      animation: anim,
      builder: (context, child) {
        final t = anim.value;
        final dx = math.sin(t * math.pi * 4) * 10 * (1 - t);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: capsule,
    );
  }
}

class PinDialPad extends StatelessWidget {
  final ValueChanged<String> onDigitTap;
  final VoidCallback onBackspaceTap;
  final bool disabled;
  final bool backspaceDisabled;
  final bool showBiometric;
  final VoidCallback? onBiometricTap;
  final double buttonSize;
  final double spacing;

  const PinDialPad({
    super.key,
    required this.onDigitTap,
    required this.onBackspaceTap,
    this.disabled = false,
    this.backspaceDisabled = false,
    this.showBiometric = false,
    this.onBiometricTap,
    this.buttonSize = 70,
    this.spacing = 20,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;

    Widget dialRow(List<String> digits) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: digits.asMap().entries.map((entry) {
            final idx = entry.key;
            final d = entry.value;
            return Padding(
              padding: EdgeInsets.only(
                right: idx == digits.length - 1 ? 0 : spacing,
              ),
              child: _PinDialButton(
                size: buttonSize,
                disabled: disabled,
                onTap: () => onDigitTap(d),
                child: Text(
                  d,
                  style: TextStyle(
                    color: disabled ? pal.textSecondary : pal.textPrimary,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        dialRow(['1', '2', '3']),
        dialRow(['4', '5', '6']),
        dialRow(['7', '8', '9']),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (showBiometric)
              _PinDialButton(
                size: buttonSize,
                disabled: disabled,
                accent: true,
                onTap: () {
                  HapticFeedback.lightImpact();
                  onBiometricTap?.call();
                },
                child: Icon(
                  Icons.fingerprint_rounded,
                  size: 27,
                  color: disabled ? pal.textSecondary : pal.primary,
                ),
              )
            else
              SizedBox(width: buttonSize, height: buttonSize),
            SizedBox(width: spacing),
            _PinDialButton(
              size: buttonSize,
              disabled: disabled,
              onTap: () => onDigitTap('0'),
              child: Text(
                '0',
                style: TextStyle(
                  color: disabled ? pal.textSecondary : pal.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            SizedBox(width: spacing),
            _PinDialButton(
              size: buttonSize,
              disabled: disabled || backspaceDisabled,
              subtle: true,
              onTap: onBackspaceTap,
              child: Icon(
                Icons.backspace_outlined,
                size: 21,
                color: (disabled || backspaceDisabled)
                    ? pal.textSecondary.withValues(alpha: 0.4)
                    : pal.textPrimary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PinDialButton extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  final double size;
  final bool disabled;
  final bool accent;
  final bool subtle;

  const _PinDialButton({
    required this.child,
    required this.onTap,
    required this.size,
    this.disabled = false,
    this.accent = false,
    this.subtle = false,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final bgColor = accent
        ? pal.primary.withValues(alpha: 0.14)
        : (subtle
            ? pal.surfaceLight.withValues(alpha: 0.0)
            : pal.surfaceLight);

    final borderSide = subtle
        ? BorderSide.none
        : BorderSide(
            color: accent ? pal.primary.withValues(alpha: 0.45) : pal.border,
            width: 1.2,
          );

    return Material(
      color: bgColor,
      shape: CircleBorder(side: borderSide),
      child: InkWell(
        customBorder: const CircleBorder(),
        splashColor: pal.primary.withValues(alpha: 0.22),
        highlightColor: pal.primary.withValues(alpha: 0.14),
        onTap: disabled ? null : onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Center(child: child),
        ),
      ),
    );
  }
}