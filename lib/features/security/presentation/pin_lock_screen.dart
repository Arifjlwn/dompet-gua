import 'dart:async';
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
import 'widgets/pin_keypad_widget.dart';

class PinLockScreen extends ConsumerStatefulWidget {
  const PinLockScreen({super.key});

  @override
  ConsumerState<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends ConsumerState<PinLockScreen> {
  String _pin = '';
  bool _hasError = false;
  String? _statusText;
  Timer? _tickTimer;

  @override
  void initState() {
    super.initState();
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
    super.dispose();
  }

  Future<void> _onDigit(String digit, AppStrings tr) async {
    if (_pin.length >= 6) return;
    setState(() {
      _pin += digit;
      _hasError = false;
      _statusText = null;
    });

    if (_pin.length == 6) {
      final ok =
          await ref.read(pinLockProvider.notifier).verifyAndUnlock(_pin);
      if (!mounted) return;
      if (!ok) {
        final lockState = ref.read(pinLockProvider);
        setState(() {
          _pin = '';
          _hasError = true;
          _statusText = lockState.isLockedOut
              ? '${lockState.remainingLockSeconds}s'
              : '${tr.wrongPinError} (${5 - lockState.failedAttempts}x)';
        });
      }
    }
  }

  void _onBackspace() {
    if (_pin.isEmpty) return;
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
        title: Text(tr.forgotPinBtn,
            style: TextStyle(
                color: pal.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w800)),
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
            child: Text(tr.resetBtn,
                style: const TextStyle(fontWeight: FontWeight.w800)),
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
    final userName = ref.watch(userPrefsProvider).fullName;
    final lockedOut = lockState.isLockedOut;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            children: [
              const Align(
                  alignment: Alignment.centerLeft, child: DompetGuaLogo()),
              const Spacer(),
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: pal.primary.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.lock_outline_rounded,
                    color: pal.primary, size: 28),
              ),
              const SizedBox(height: 14),
              Text(
                userName.isNotEmpty ? userName : tr.enterPinTitle,
                style: TextStyle(
                  color: pal.textPrimary,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                lockState.isBiometricEnabled
                    ? tr.enterPinBioSub
                    : tr.enterPinSub,
                style: TextStyle(color: pal.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 24),
              PinDotsIndicator(
                filledCount: _pin.length,
                hasError: _hasError || lockedOut,
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 20,
                child: Text(
                  lockedOut
                      ? '${lockState.remainingLockSeconds}s'
                      : (_statusText ?? ''),
                  style: TextStyle(
                    color: pal.danger,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              PinKeypadWidget(
                disabled: lockedOut,
                onDigitTap: (d) => _onDigit(d, tr),
                onBackspaceTap: _onBackspace,
                onBiometricTap: lockState.isBiometricEnabled
                    ? () => ref
                        .read(pinLockProvider.notifier)
                        .unlockWithBiometric()
                    : null,
              ),
              TextButton(
                onPressed: () => _confirmForgotPin(tr),
                child: Text(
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
  }
}