import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/pin_lock_service.dart';

class PinLockState {
  final bool loaded;
  final bool isPinEnabled;
  final bool isBiometricEnabled;
  final bool isBiometricSupported;
  final bool isUnlocked;
  final int failedAttempts;
  final DateTime? lockoutUntil;

  const PinLockState({
    this.loaded = false,
    this.isPinEnabled = false,
    this.isBiometricEnabled = false,
    this.isBiometricSupported = false,
    this.isUnlocked = true,
    this.failedAttempts = 0,
    this.lockoutUntil,
  });

  bool get isLockedOut =>
      lockoutUntil != null && DateTime.now().isBefore(lockoutUntil!);

  int get remainingLockSeconds {
    if (!isLockedOut) return 0;
    return lockoutUntil!.difference(DateTime.now()).inSeconds.clamp(1, 300);
  }

  PinLockState copyWith({
    bool? loaded,
    bool? isPinEnabled,
    bool? isBiometricEnabled,
    bool? isBiometricSupported,
    bool? isUnlocked,
    int? failedAttempts,
    DateTime? lockoutUntil,
    bool clearLockout = false,
  }) {
    return PinLockState(
      loaded: loaded ?? this.loaded,
      isPinEnabled: isPinEnabled ?? this.isPinEnabled,
      isBiometricEnabled: isBiometricEnabled ?? this.isBiometricEnabled,
      isBiometricSupported: isBiometricSupported ?? this.isBiometricSupported,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      failedAttempts: failedAttempts ?? this.failedAttempts,
      lockoutUntil:
          clearLockout ? null : (lockoutUntil ?? this.lockoutUntil),
    );
  }
}

class PinLockNotifier extends StateNotifier<PinLockState> {
  PinLockNotifier() : super(const PinLockState()) {
    _init();
  }

  Future<void> _init() async {
    final enabled = await PinLockService.isPinEnabled();
    final bioSupported = await PinLockService.isBiometricAvailable();
    final bioEnabled =
        bioSupported ? await PinLockService.isBiometricEnabled() : false;
    final lockout = await PinLockService.getLockoutState();
    if (!mounted) return;
    state = PinLockState(
      loaded: true,
      isPinEnabled: enabled,
      isBiometricEnabled: bioEnabled,
      isBiometricSupported: bioSupported,
      isUnlocked: !enabled,
      failedAttempts: lockout.failedAttempts,
      lockoutUntil: lockout.lockoutUntil,
    );
  }

  Future<bool> unlockWithBiometric() async {
    if (!state.isBiometricEnabled || state.isLockedOut) return false;
    final ok = await PinLockService.authenticateBiometric();
    if (ok) {
      await PinLockService.resetFailedAttempts();
      if (mounted) {
        state = state.copyWith(
          isUnlocked: true,
          failedAttempts: 0,
          clearLockout: true,
        );
      }
    }
    return ok;
  }

  Future<bool> toggleBiometric(bool enable) async {
    if (enable) {
      final ok = await PinLockService.authenticateBiometric();
      if (!ok) return false;
    }
    await PinLockService.setBiometricEnabled(enable);
    if (mounted) {
      state = state.copyWith(isBiometricEnabled: enable);
    }
    return true;
  }

  Future<bool> verifyAndUnlock(String pin) async {
    if (state.isLockedOut) return false;

    final ok = await PinLockService.verifyPin(pin);
    if (ok) {
      await PinLockService.resetFailedAttempts();
      if (mounted) {
        state = state.copyWith(
          isUnlocked: true,
          failedAttempts: 0,
          clearLockout: true,
        );
      }
      return true;
    }

    final recorded = await PinLockService.recordFailedAttempt();
    if (mounted) {
      state = state.copyWith(
        failedAttempts: recorded.failedAttempts,
        lockoutUntil: recorded.lockoutUntil,
        clearLockout: recorded.lockoutUntil == null,
      );
    }
    return false;
  }

  Future<void> enableOrUpdatePin(String newPin) async {
    await PinLockService.savePin(newPin);
    if (!mounted) return;
    state = state.copyWith(
      loaded: true,
      isPinEnabled: true,
      isUnlocked: true,
      failedAttempts: 0,
      clearLockout: true,
    );
  }

  Future<void> disablePin() async {
    await PinLockService.clearPin();
    if (!mounted) return;
    state = PinLockState(
      loaded: true,
      isPinEnabled: false,
      isBiometricEnabled: false,
      isBiometricSupported: state.isBiometricSupported,
      isUnlocked: true,
    );
  }

  void lockNow() {
    if (state.isPinEnabled && state.isUnlocked) {
      state = state.copyWith(isUnlocked: false);
    }
  }
}

final pinLockProvider = StateNotifierProvider<PinLockNotifier, PinLockState>(
  (_) => PinLockNotifier(),
);