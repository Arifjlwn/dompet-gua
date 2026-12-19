import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/user_prefs_provider.dart';
import '../models/pro_license_model.dart';
import '../repositories/pro_license_repository.dart';

class ProLicenseNotifierState {
  final ProLicenseState license;
  final bool isLoaded;
  final bool isBusy;
  final String? lastRevokedReason;

  const ProLicenseNotifierState({
    this.license = const ProLicenseState.empty(),
    this.isLoaded = false,
    this.isBusy = false,
    this.lastRevokedReason,
  });

  ProLicenseNotifierState copyWith({
    ProLicenseState? license,
    bool? isLoaded,
    bool? isBusy,
    String? lastRevokedReason,
    bool clearRevokedReason = false,
  }) {
    return ProLicenseNotifierState(
      license: license ?? this.license,
      isLoaded: isLoaded ?? this.isLoaded,
      isBusy: isBusy ?? this.isBusy,
      lastRevokedReason: clearRevokedReason
          ? null
          : (lastRevokedReason ?? this.lastRevokedReason),
    );
  }
}

final proLicenseRepositoryProvider = Provider<ProLicenseRepository>(
  (ref) => ProLicenseRepository(),
);

final proLicenseProvider =
    StateNotifierProvider<ProLicenseNotifier, ProLicenseNotifierState>(
      (ref) => ProLicenseNotifier(ref, ref.watch(proLicenseRepositoryProvider)),
    );

class ProLicenseNotifier extends StateNotifier<ProLicenseNotifierState> {
  final Ref _ref;
  final ProLicenseRepository _repo;

  ProLicenseNotifier(this._ref, this._repo)
    : super(const ProLicenseNotifierState()) {
    _bootstrap();
  }

  void _syncToUserPrefs(ProLicenseState lic) {
    _ref
        .read(userPrefsProvider.notifier)
        .applyLicenseOverride(
          active: lic.isActive,
          expiresAt: lic.isLifetime ? null : lic.expiresAt,
        );
  }

  Future<void> _bootstrap() async {
    final cached = await _repo.loadCachedLicense();
    if (!mounted) return;
    state = state.copyWith(license: cached, isLoaded: true);
    _syncToUserPrefs(cached);

    if (cached.hasCode) {
      await verifyCurrent();
    }
  }

  Future<ProLicenseActionResult> activate(String rawCode) async {
    state = state.copyWith(isBusy: true, clearRevokedReason: true);
    final res = await _repo.activateLicense(rawCode);
    if (!mounted) return res.result;

    final nextLicense = res.state ?? state.license;
    state = state.copyWith(license: nextLicense, isBusy: false);
    if (res.state != null) {
      _syncToUserPrefs(nextLicense);
    }
    return res.result;
  }

  Future<ProLicenseActionResult> deactivate() async {
    final code = state.license.code;
    if (code == null || code.isEmpty) {
      return const ProLicenseActionResult(
        success: false,
        message: 'Tidak ada lisensi aktif di perangkat ini.',
      );
    }

    state = state.copyWith(isBusy: true);
    final res = await _repo.deactivateLicense(code);
    if (!mounted) return res;

    final nextLicense = res.success
        ? const ProLicenseState.empty()
        : state.license;
    state = state.copyWith(
      license: nextLicense,
      isBusy: false,
      clearRevokedReason: res.success,
    );
    if (res.success) {
      _syncToUserPrefs(nextLicense);
    }
    return res;
  }

  Future<void> verifyCurrent() async {
    final current = state.license;
    if (!current.hasCode) return;

    final check = await _repo.verifyLicense(current);
    if (!mounted) return;

    if (check.shouldClear) {
      const empty = ProLicenseState.empty();
      state = state.copyWith(license: empty, lastRevokedReason: check.reason);
      _syncToUserPrefs(empty);
    } else if (check.state != null) {
      state = state.copyWith(license: check.state, clearRevokedReason: true);
      _syncToUserPrefs(check.state!);
    }
  }
}
