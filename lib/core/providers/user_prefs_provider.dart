import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/monetization/providers/pro_license_provider.dart';
import '../services/device_session_service.dart';
import '../services/offline_sync_service.dart';
import '../utils/currency_formatter.dart';

class UserPrefsState {
  final bool loaded;
  final bool isGuestMode;
  final bool isSetupDone;
  final String fullName;
  final bool isOjolEnabled;
  final bool isFullTimeOjol;
  final bool isAdmin;
  final String languageCode; // 'id' | 'en'
  final String currencyCode; // 'IDR' | 'USD' | 'SGD' | 'MYR'
  final String planTier; // 'free' | 'pro'
  final DateTime? proExpiresAt;
  final bool hasActiveLicense;
  final DateTime? licenseExpiresAt;
  final bool simulateFreePreview;
  final String themeMode; // 'dark' | 'light' | 'system'
  final String? kickedByDeviceName;

  const UserPrefsState({
    this.loaded = false,
    this.isGuestMode = false,
    this.isSetupDone = false,
    this.fullName = '',
    this.isOjolEnabled = true,
    this.isFullTimeOjol = false,
    this.isAdmin = false,
    this.languageCode = 'id',
    this.currencyCode = 'IDR',
    this.planTier = 'free',
    this.proExpiresAt,
    this.hasActiveLicense = false,
    this.licenseExpiresAt,
    this.simulateFreePreview = false,
    this.themeMode = 'dark',
    this.kickedByDeviceName,
  });

  bool get isSubscriptionExpired =>
      proExpiresAt != null &&
      !proExpiresAt!.toUtc().isAfter(DateTime.now().toUtc());

  bool get isLicenseExpired =>
      licenseExpiresAt != null &&
      !licenseExpiresAt!.toUtc().isAfter(DateTime.now().toUtc());

  bool get isPro {
    if (simulateFreePreview) return false;
    if (isAdmin) return true;
    if (hasActiveLicense && !isLicenseExpired) return true;
    return planTier == 'pro' && !isSubscriptionExpired;
  }

  /// Aktif hanya jika menu Ojol menyala DAN pengguna memilih mode Full-Time Ojol (tanpa gaji tetap).
  bool get effectiveFullTimeOjol => isOjolEnabled && isFullTimeOjol;

  ThemeMode get flutterThemeMode {
    switch (themeMode) {
      case 'light':
        return ThemeMode.light;
      case 'system':
        return ThemeMode.system;
      default:
        return ThemeMode.dark;
    }
  }

  UserPrefsState copyWith({
    bool? loaded,
    bool? isGuestMode,
    bool? isSetupDone,
    String? fullName,
    bool? isOjolEnabled,
    bool? isFullTimeOjol,
    bool? isAdmin,
    String? languageCode,
    String? currencyCode,
    String? planTier,
    DateTime? proExpiresAt,
    bool clearProExpires = false,
    bool? hasActiveLicense,
    DateTime? licenseExpiresAt,
    bool clearLicenseExpires = false,
    bool? simulateFreePreview,
    String? themeMode,
    String? kickedByDeviceName,
    bool clearKicked = false,
  }) {
    return UserPrefsState(
      loaded: loaded ?? this.loaded,
      isGuestMode: isGuestMode ?? this.isGuestMode,
      isSetupDone: isSetupDone ?? this.isSetupDone,
      fullName: fullName ?? this.fullName,
      isOjolEnabled: isOjolEnabled ?? this.isOjolEnabled,
      isFullTimeOjol: isFullTimeOjol ?? this.isFullTimeOjol,
      isAdmin: isAdmin ?? this.isAdmin,
      languageCode: languageCode ?? this.languageCode,
      currencyCode: currencyCode ?? this.currencyCode,
      planTier: planTier ?? this.planTier,
      proExpiresAt: clearProExpires
          ? null
          : (proExpiresAt ?? this.proExpiresAt),
      hasActiveLicense: hasActiveLicense ?? this.hasActiveLicense,
      licenseExpiresAt: clearLicenseExpires
          ? null
          : (licenseExpiresAt ?? this.licenseExpiresAt),
      simulateFreePreview: simulateFreePreview ?? this.simulateFreePreview,
      themeMode: themeMode ?? this.themeMode,
      kickedByDeviceName: clearKicked
          ? null
          : (kickedByDeviceName ?? this.kickedByDeviceName),
    );
  }
}

class UserPrefsNotifier extends StateNotifier<UserPrefsState> {
  static const _kGuest = 'dg_pref_guest_v1';
  static const _kSetup = 'dg_pref_setup_v1';
  static const _kName = 'dg_pref_name_v1';
  static const _kOjol = 'dg_pref_ojol_v1';
  static const _kFullOjol = 'dg_pref_full_ojol_v1';
  static const _kAdmin = 'dg_pref_admin_v1';
  static const _kLang = 'dg_pref_lang_v1';
  static const _kCurr = 'dg_pref_curr_v1';
  static const _kPlan = 'dg_pref_plan_v1';
  static const _kProExpires = 'dg_pref_pro_expires_v1';
  static const _kTheme = 'dg_pref_theme_v1';

  final Ref? _ref;
  bool _isEnforcingKick = false;

  UserPrefsNotifier([this._ref]) : super(const UserPrefsState()) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final curr = prefs.getString(_kCurr) ?? 'IDR';
    CurrencyFormatter.currencyCode = curr;
    if (!mounted) return;
    state = UserPrefsState(
      loaded: true,
      isGuestMode: prefs.getBool(_kGuest) ?? false,
      isSetupDone: prefs.getBool(_kSetup) ?? false,
      fullName: prefs.getString(_kName) ?? '',
      isOjolEnabled: prefs.getBool(_kOjol) ?? true,
      isFullTimeOjol: prefs.getBool(_kFullOjol) ?? false,
      isAdmin: prefs.getBool(_kAdmin) ?? false,
      languageCode: prefs.getString(_kLang) ?? 'id',
      currencyCode: curr,
      planTier: prefs.getString(_kPlan) ?? 'free',
      proExpiresAt: DateTime.tryParse(prefs.getString(_kProExpires) ?? ''),
      themeMode: prefs.getString(_kTheme) ?? 'dark',
    );
    // Picu bootstrap & verifikasi diam-diam lisensi perangkat saat app dibuka.
    _ref?.read(proLicenseProvider);
  }

  void applyLicenseOverride({required bool active, DateTime? expiresAt}) {
    if (!mounted) return;
    state = state.copyWith(
      hasActiveLicense: active,
      licenseExpiresAt: active ? expiresAt : null,
      clearLicenseExpires: !active || expiresAt == null,
    );
  }

  void clearKickedNotice() {
    if (mounted && state.kickedByDeviceName != null) {
      state = state.copyWith(clearKicked: true);
    }
  }

  Future<void> setThemeMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTheme, mode);
    if (mounted) state = state.copyWith(themeMode: mode);
  }

  Future<void> setFullTimeOjol(bool val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kFullOjol, val);
    if (mounted) state = state.copyWith(isFullTimeOjol: val);
  }

  Future<void> setLanguageImmediate(String lang) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLang, lang);
    if (mounted) state = state.copyWith(languageCode: lang);
  }

  Future<void> setCurrencyImmediate(String curr) async {
    CurrencyFormatter.currencyCode = curr;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kCurr, curr);
    if (mounted) state = state.copyWith(currencyCode: curr);
  }

  Future<void> enterGuestMode() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kGuest, true);
    if (mounted) {
      state = state.copyWith(isGuestMode: true, clearKicked: true);
    }
  }

  Future<void> exitGuestForLogin() async {
    await DeviceSessionService.markPendingDeviceClaim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kGuest);
    await prefs.remove(_kSetup);
    await prefs.remove(_kName);
    await prefs.remove(_kOjol);
    await prefs.remove(_kAdmin);
    await prefs.remove(_kPlan);
    await prefs.remove(_kProExpires);
    if (mounted) {
      state = UserPrefsState(
        loaded: true,
        languageCode: state.languageCode,
        currencyCode: state.currencyCode,
        themeMode: state.themeMode,
        hasActiveLicense: state.hasActiveLicense,
        licenseExpiresAt: state.licenseExpiresAt,
      );
    }
  }

  Future<void> handleRemoteDeviceTakeover(
    String remoteDeviceId,
    String remoteDeviceName,
  ) async {
    if (_isEnforcingKick) return;
    final myDeviceId = await DeviceSessionService.getOrCreateDeviceId();
    if (remoteDeviceId.isEmpty || remoteDeviceId == myDeviceId) return;

    _isEnforcingKick = true;
    try {
      await OfflineSyncService.clearAllUserCaches();
      await Supabase.instance.client.auth.signOut();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kGuest);
      await prefs.remove(_kSetup);
      await prefs.remove(_kName);
      await prefs.remove(_kOjol);
      await prefs.remove(_kAdmin);
      await prefs.remove(_kPlan);
      await prefs.remove(_kProExpires);
      if (mounted) {
        state = UserPrefsState(
          loaded: true,
          languageCode: state.languageCode,
          currencyCode: state.currencyCode,
          themeMode: state.themeMode,
          hasActiveLicense: state.hasActiveLicense,
          licenseExpiresAt: state.licenseExpiresAt,
          kickedByDeviceName: remoteDeviceName.isNotEmpty
              ? remoteDeviceName
              : 'Perangkat Lain',
        );
      }
    } finally {
      _isEnforcingKick = false;
    }
  }

  Future<void> completeSetup({
    required String fullName,
    required bool isOjol,
    String? languageCode,
    String? currencyCode,
    String? themeMode,
  }) async {
    final cleanName = fullName.trim();
    final lang = languageCode ?? state.languageCode;
    final curr = currencyCode ?? state.currencyCode;
    final theme = themeMode ?? state.themeMode;
    CurrencyFormatter.currencyCode = curr;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kSetup, true);
    await prefs.setString(_kName, cleanName);
    await prefs.setBool(_kOjol, isOjol);
    await prefs.setString(_kLang, lang);
    await prefs.setString(_kCurr, curr);
    await prefs.setString(_kTheme, theme);

    if (mounted) {
      state = state.copyWith(
        isSetupDone: true,
        fullName: cleanName,
        isOjolEnabled: isOjol,
        languageCode: lang,
        currencyCode: curr,
        themeMode: theme,
        clearKicked: true,
      );
    }
    await syncCloudProfile(forceOverwriteRemote: true, claimDevice: true);
  }

  Future<void> updateProfile({
    required String fullName,
    required bool isOjol,
    bool? isFullTimeOjol,
    String? languageCode,
    String? currencyCode,
    String? themeMode,
  }) async {
    final cleanName = fullName.trim();
    final lang = languageCode ?? state.languageCode;
    final curr = currencyCode ?? state.currencyCode;
    final theme = themeMode ?? state.themeMode;
    final fullOjol = isFullTimeOjol ?? state.isFullTimeOjol;
    CurrencyFormatter.currencyCode = curr;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kName, cleanName);
    await prefs.setBool(_kOjol, isOjol);
    await prefs.setBool(_kFullOjol, fullOjol);
    await prefs.setString(_kLang, lang);
    await prefs.setString(_kCurr, curr);
    await prefs.setString(_kTheme, theme);

    if (mounted) {
      state = state.copyWith(
        fullName: cleanName,
        isOjolEnabled: isOjol,
        isFullTimeOjol: fullOjol,
        languageCode: lang,
        currencyCode: curr,
        themeMode: theme,
      );
    }
    await syncCloudProfile(forceOverwriteRemote: true);
  }

  Future<void> setPlanTier(String tier) async {
    if (!state.isAdmin) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPlan, tier);
    if (mounted) state = state.copyWith(planTier: tier);
    await syncCloudProfile(forceOverwriteRemote: true);
  }

  void setSimulateFreePreview(bool enabled) {
    if (!state.isAdmin) return;
    if (mounted) state = state.copyWith(simulateFreePreview: enabled);
  }

  Future<void> syncCloudProfile({
    bool forceOverwriteRemote = false,
    bool claimDevice = false,
  }) async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;

    try {
      final myDeviceId = await DeviceSessionService.getOrCreateDeviceId();
      final myDeviceLabel = DeviceSessionService.getDeviceLabel();
      final pendingClaim =
          claimDevice || await DeviceSessionService.consumePendingDeviceClaim();

      final existing = await client
          .from('user_profiles')
          .select()
          .eq('user_id', user.id)
          .maybeSingle();

      final remoteDeviceId =
          (existing?['active_device_id'] as String?)?.trim() ?? '';
      final remoteDeviceName =
          (existing?['active_device_name'] as String?)?.trim() ?? '';

      if (!pendingClaim &&
          remoteDeviceId.isNotEmpty &&
          remoteDeviceId != myDeviceId) {
        await handleRemoteDeviceTakeover(remoteDeviceId, remoteDeviceName);
        return;
      }

      final cloudName = (existing?['full_name'] as String?)?.trim() ?? '';
      final isAdmin = existing?['is_admin'] == true;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kGuest, false);
      await prefs.setBool(_kAdmin, isAdmin);

      if (!forceOverwriteRemote && cloudName.isNotEmpty) {
        final cloudOjol = existing?['is_ojol'] as bool? ?? true;
        final cloudLang =
            (existing?['language'] as String?) ?? state.languageCode;
        final cloudCurr =
            (existing?['currency'] as String?) ?? state.currencyCode;
        final cloudPlan = (existing?['plan_tier'] as String?) ?? 'free';
        final cloudExpires = DateTime.tryParse(
          (existing?['pro_expires_at'] as String?) ?? '',
        );
        CurrencyFormatter.currencyCode = cloudCurr;

        await prefs.setBool(_kSetup, true);
        await prefs.setString(_kName, cloudName);
        await prefs.setBool(_kOjol, cloudOjol);
        await prefs.setString(_kLang, cloudLang);
        await prefs.setString(_kCurr, cloudCurr);
        await prefs.setString(_kPlan, cloudPlan);
        if (cloudExpires != null) {
          await prefs.setString(
            _kProExpires,
            cloudExpires.toUtc().toIso8601String(),
          );
        } else {
          await prefs.remove(_kProExpires);
        }

        final updateMap = <String, dynamic>{
          'email': user.email ?? '',
          'app_version': '1.0.0',
          'last_active_at': DateTime.now().toUtc().toIso8601String(),
        };
        if (pendingClaim || remoteDeviceId.isEmpty) {
          updateMap['active_device_id'] = myDeviceId;
          updateMap['active_device_name'] = myDeviceLabel;
          updateMap['device_updated_at'] = DateTime.now()
              .toUtc()
              .toIso8601String();
        }
        await client
            .from('user_profiles')
            .update(updateMap)
            .eq('user_id', user.id);

        if (mounted) {
          state = state.copyWith(
            isGuestMode: false,
            isAdmin: isAdmin,
            isSetupDone: true,
            fullName: cloudName,
            isOjolEnabled: cloudOjol,
            languageCode: cloudLang,
            currencyCode: cloudCurr,
            planTier: cloudPlan,
            proExpiresAt: cloudExpires,
            clearProExpires: cloudExpires == null,
            clearKicked: true,
          );
        }
        return;
      }

      final hasCompletedOnboarding = state.isSetupDone || cloudName.isNotEmpty;
      if (!hasCompletedOnboarding) {
        if (pendingClaim || remoteDeviceId.isEmpty) {
          await client.from('user_profiles').upsert({
            'user_id': user.id,
            'email': user.email ?? '',
            'active_device_id': myDeviceId,
            'active_device_name': myDeviceLabel,
            'device_updated_at': DateTime.now().toUtc().toIso8601String(),
            'last_active_at': DateTime.now().toUtc().toIso8601String(),
          });
        }
        if (mounted) {
          state = state.copyWith(
            isGuestMode: false,
            isAdmin: isAdmin,
            isSetupDone: false,
          );
        }
        return;
      }

      final resolvedName = state.fullName.isNotEmpty
          ? state.fullName
          : cloudName;
      final tzName = DateTime.now().timeZoneName;
      final cityGuess = tzName.contains('WITA')
          ? 'Makassar / Bali'
          : (tzName.contains('WIT') ? 'Jayapura / Ambon' : 'Jakarta / Jawa');

      await client.from('user_profiles').upsert({
        'user_id': user.id,
        'email': user.email ?? '',
        'full_name': resolvedName,
        'is_ojol': state.isOjolEnabled,
        'language': state.languageCode,
        'currency': state.currencyCode,
        if (existing == null || isAdmin)
          'plan_tier': isAdmin ? state.planTier : 'free',
        'city': existing?['city'] ?? cityGuess,
        'country': existing?['country'] ?? 'Indonesia',
        'timezone': tzName,
        'app_version': '1.0.0',
        'active_device_id': myDeviceId,
        'active_device_name': myDeviceLabel,
        'device_updated_at': DateTime.now().toUtc().toIso8601String(),
        'last_active_at': DateTime.now().toUtc().toIso8601String(),
      });

      await prefs.setBool(_kSetup, true);
      await prefs.setString(_kName, resolvedName);
      await prefs.setBool(_kOjol, state.isOjolEnabled);

      if (mounted) {
        state = state.copyWith(
          isGuestMode: false,
          isAdmin: isAdmin,
          isSetupDone: true,
          fullName: resolvedName,
          clearKicked: true,
        );
      }
    } catch (_) {}
  }

  Future<void> resetOnSignOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kGuest);
    await prefs.remove(_kSetup);
    await prefs.remove(_kName);
    await prefs.remove(_kOjol);
    await prefs.remove(_kFullOjol);
    await prefs.remove(_kAdmin);
    await prefs.remove(_kPlan);
    await prefs.remove(_kProExpires);
    if (mounted) {
      state = UserPrefsState(
        loaded: true,
        languageCode: state.languageCode,
        currencyCode: state.currencyCode,
        themeMode: state.themeMode,
        hasActiveLicense: state.hasActiveLicense,
        licenseExpiresAt: state.licenseExpiresAt,
      );
    }
  }
}

final userPrefsProvider =
    StateNotifierProvider<UserPrefsNotifier, UserPrefsState>(
      (ref) => UserPrefsNotifier(ref),
    );
