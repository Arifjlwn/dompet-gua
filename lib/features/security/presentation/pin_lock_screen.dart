import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/providers/user_prefs_provider.dart';
import '../../../core/widgets/dompet_gua_logo.dart';
import '../../auth/providers/auth_provider.dart';
import '../../installments/providers/installment_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../providers/pin_lock_provider.dart';

class PinLockScreen extends ConsumerStatefulWidget {
  const PinLockScreen({super.key});

  @override
  ConsumerState<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends ConsumerState<PinLockScreen>
    with SingleTickerProviderStateMixin {
  String _pin = '';
  bool _hasError = false;
  bool _verifying = false;
  String? _statusText;
  Timer? _tickTimer;
  late final AnimationController _shakeCtrl;

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && ref.read(pinLockProvider).isLockedOut) {
        setState(() {});
      }
    });
    Future.microtask(() {
      if (ref.read(pinLockProvider).isBiometricEnabled) {
        ref.read(pinLockProvider.notifier).unlockWithBiometric();
      }
    });
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    _shakeCtrl.dispose();
    super.dispose();
  }

  Future<void> _onDigit(String digit, AppStrings tr) async {
    if (_pin.length >= 6 || _verifying) return;
    HapticFeedback.lightImpact();

    setState(() {
      _pin += digit;
      _hasError = false;
      _statusText = null;
    });

    if (_pin.length == 6) {
      setState(() => _verifying = true);
      final ok =
          await ref.read(pinLockProvider.notifier).verifyAndUnlock(_pin);
      if (!mounted) return;
      if (!ok) {
        HapticFeedback.heavyImpact();
        _shakeCtrl.forward(from: 0);
        final lockState = ref.read(pinLockProvider);
        final remainingTries = 5 - (lockState.failedAttempts % 5);
        setState(() {
          _pin = '';
          _verifying = false;
          _hasError = true;
          _statusText = lockState.isLockedOut
              ? (tr.isEn
                  ? 'Too many attempts • ${lockState.remainingLockSeconds}s'
                  : 'Terlalu banyak percobaan • ${lockState.remainingLockSeconds}s')
              : '${tr.wrongPinError} (${remainingTries}x)';
        });
      }
    }
  }

  void _onBackspace() {
    if (_pin.isEmpty || _verifying) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _hasError = false;
    });
  }

  Future<void> _confirmForgotPin(AppStrings tr) async {
    final pal = context.colors;
    final reset = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          tr.forgotPinBtn,
          style: TextStyle(
            color: pal.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          tr.signOutGuestBtn,
          style: TextStyle(color: pal.textSecondary, fontSize: 12),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: pal.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              tr.resetBtn,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );

    if (reset != true) return;
    await ref.read(pinLockProvider.notifier).disablePin();
    await ref.read(authRepositoryProvider).signOut();
    await ref.read(userPrefsProvider.notifier).resetOnSignOut();
    ref.invalidate(walletsProvider);
    ref.invalidate(transactionsProvider);
    ref.invalidate(installmentsProvider);
    ref.invalidate(settingsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final lockState = ref.watch(pinLockProvider);
    final userName = ref.watch(userPrefsProvider).fullName.trim();
    final lockedOut = lockState.isLockedOut;
    final isAlert = _hasError || lockedOut;
    final accentColor = isAlert ? pal.danger : pal.primary;

    return Scaffold(
      backgroundColor: pal.background,
      body: Stack(
        children: [
          // Ambient Aurora Glow atas
          Positioned(
            top: -110,
            left: -60,
            right: -60,
            child: IgnorePointer(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                height: 340,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      accentColor.withValues(alpha: pal.isDark ? 0.18 : 0.12),
                      accentColor.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Ambient Glow sekunder bawah
          Positioned(
            bottom: -140,
            right: -90,
            child: IgnorePointer(
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      pal.secondary.withValues(alpha: pal.isDark ? 0.12 : 0.08),
                      pal.secondary.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 28,
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        children: [
                          // Top Header Bar
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const DompetGuaLogo(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: pal.surface.withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: accentColor.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      lockedOut
                                          ? Icons.timer_outlined
                                          : Icons.verified_user_rounded,
                                      size: 13,
                                      color: accentColor,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      lockedOut
                                          ? (tr.isEn ? 'LOCKED' : 'TERKUNCI')
                                          : 'PIN GUARD',
                                      style: TextStyle(
                                        color: accentColor,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const Spacer(flex: 2),
                          // 3D Bezel Lock Emblem
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 280),
                            width: 72,
                            height: 72,
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  accentColor.withValues(alpha: 0.75),
                                  pal.secondary.withValues(alpha: 0.25),
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: accentColor.withValues(alpha: 0.24),
                                  blurRadius: 24,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                color: pal.surface,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                lockedOut
                                    ? Icons.lock_clock_rounded
                                    : (_hasError
                                        ? Icons.gpp_bad_rounded
                                        : Icons.lock_rounded),
                                color: accentColor,
                                size: 30,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            userName.isNotEmpty
                                ? userName.toUpperCase()
                                : tr.enterPinTitle,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: pal.textPrimary,
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            lockState.isBiometricEnabled
                                ? tr.enterPinBioSub
                                : tr.enterPinSub,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: pal.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 22),
                          // Frosted Capsule 6-Dot Indicator + Shake Animation
                          AnimatedBuilder(
                            animation: _shakeCtrl,
                            builder: (context, child) {
                              final t = _shakeCtrl.value;
                              final dx =
                                  math.sin(t * math.pi * 4) * 11 * (1 - t);
                              return Transform.translate(
                                offset: Offset(dx, 0),
                                child: child,
                              );
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 22,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: pal.surface.withValues(alpha: 0.8),
                                borderRadius: BorderRadius.circular(28),
                                border: Border.all(
                                  color: isAlert
                                      ? pal.danger.withValues(alpha: 0.6)
                                      : (_pin.isNotEmpty
                                          ? pal.primary.withValues(alpha: 0.45)
                                          : pal.border),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: List.generate(6, (i) {
                                  final filled = i < _pin.length;
                                  final dotColor = isAlert
                                      ? pal.danger
                                      : (filled ? pal.primary : pal.border);
                                  return AnimatedContainer(
                                    duration:
                                        const Duration(milliseconds: 160),
                                    curve: Curves.easeOutBack,
                                    margin: EdgeInsets.only(
                                      right: i == 5 ? 0 : 14,
                                    ),
                                    width: filled ? 14 : 11,
                                    height: filled ? 14 : 11,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: filled
                                          ? dotColor
                                          : Colors.transparent,
                                      border: Border.all(
                                        color: dotColor,
                                        width: 1.8,
                                      ),
                                      boxShadow: filled
                                          ? [
                                              BoxShadow(
                                                color: dotColor.withValues(
                                                    alpha: 0.55),
                                                blurRadius: 10,
                                              ),
                                            ]
                                          : const [],
                                    ),
                                  );
                                }),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          // Status / Lockout Pill
                          SizedBox(
                            height: 30,
                            child: Center(
                              child: (lockedOut || _statusText != null)
                                  ? Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            pal.danger.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: pal.danger
                                              .withValues(alpha: 0.45),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            lockedOut
                                                ? Icons.hourglass_bottom_rounded
                                                : Icons.error_outline_rounded,
                                            size: 13,
                                            color: pal.danger,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            lockedOut
                                                ? (tr.isEn
                                                    ? 'Try again in ${lockState.remainingLockSeconds}s'
                                                    : 'Coba lagi dalam ${lockState.remainingLockSeconds}s')
                                                : _statusText!,
                                            style: TextStyle(
                                              color: pal.danger,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ),
                          const Spacer(flex: 2),
                          // Neobank Circular Dial Keypad
                          _buildKeypad(pal, tr, lockState, lockedOut),
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: () => _confirmForgotPin(tr),
                            icon: Icon(
                              Icons.help_outline_rounded,
                              size: 14,
                              color: pal.textSecondary,
                            ),
                            label: Text(
                              tr.forgotPinBtn,
                              style: TextStyle(
                                color: pal.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKeypad(
    AppPalette pal,
    AppStrings tr,
    PinLockState lockState,
    bool lockedOut,
  ) {
    Widget dialRow(List<String> digits) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: digits.asMap().entries.map((entry) {
            final idx = entry.key;
            final d = entry.value;
            return Padding(
              padding: EdgeInsets.only(right: idx == digits.length - 1 ? 0 : 22),
              child: _NeobankDialButton(
                disabled: lockedOut || _verifying,
                onTap: () => _onDigit(d, tr),
                child: Text(
                  d,
                  style: TextStyle(
                    color: lockedOut ? pal.textSecondary : pal.textPrimary,
                    fontSize: 25,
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
            if (lockState.isBiometricEnabled)
              _NeobankDialButton(
                disabled: lockedOut || _verifying,
                accent: true,
                onTap: () {
                  HapticFeedback.lightImpact();
                  ref.read(pinLockProvider.notifier).unlockWithBiometric();
                },
                child: Icon(
                  Icons.fingerprint_rounded,
                  size: 28,
                  color: lockedOut ? pal.textSecondary : pal.primary,
                ),
              )
            else
              const SizedBox(width: 74, height: 74),
            const SizedBox(width: 22),
            _NeobankDialButton(
              disabled: lockedOut || _verifying,
              onTap: () => _onDigit('0', tr),
              child: Text(
                '0',
                style: TextStyle(
                  color: lockedOut ? pal.textSecondary : pal.textPrimary,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 22),
            _NeobankDialButton(
              disabled: lockedOut || _verifying || _pin.isEmpty,
              subtle: true,
              onTap: _onBackspace,
              child: Icon(
                Icons.backspace_outlined,
                size: 22,
                color: (_pin.isEmpty || lockedOut)
                    ? pal.textSecondary.withValues(alpha: 0.45)
                    : pal.textPrimary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _NeobankDialButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final bool disabled;
  final bool accent;
  final bool subtle;

  const _NeobankDialButton({
    required this.child,
    required this.onTap,
    this.disabled = false,
    this.accent = false,
    this.subtle = false,
  });

  @override
  State<_NeobankDialButton> createState() => _NeobankDialButtonState();
}

class _NeobankDialButtonState extends State<_NeobankDialButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final bgColor = widget.accent
        ? pal.primary.withValues(alpha: _pressed ? 0.28 : 0.14)
        : (widget.subtle
            ? Colors.transparent
            : (_pressed
                ? pal.primary.withValues(alpha: 0.18)
                : pal.surface.withValues(alpha: 0.9)));

    final borderColor = _pressed
        ? pal.primary.withValues(alpha: 0.7)
        : (widget.accent
            ? pal.primary.withValues(alpha: 0.45)
            : (widget.subtle ? Colors.transparent : pal.border));

    return GestureDetector(
      onTapDown: widget.disabled ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.disabled
          ? null
          : (_) {
              setState(() => _pressed = false);
              widget.onTap();
            },
      onTapCancel: () {
        if (_pressed) setState(() => _pressed = false);
      },
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: 74,
          height: 74,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: bgColor,
            border: Border.all(color: borderColor, width: 1.2),
            boxShadow: (widget.subtle || !pal.isDark)
                ? const []
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.28),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          alignment: Alignment.center,
          child: widget.child,
        ),
      ),
    );
  }
}