import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../utils/currency_formatter.dart';

class UserPrefsState {
  final bool loaded;
  final bool isGuestMode;
  final bool isSetupDone;
  final String fullName;
  final bool isOjolEnabled;
  final bool isAdmin;
  final String languageCode; // 'id' | 'en'
  final String currencyCode; // 'IDR' | 'USD' | 'SGD' | 'MYR'
  final String planTier; // 'free' | 'pro'
  final String themeMode; // 'dark' | 'light' | 'system'

  const UserPrefsState({
    this.loaded = false,
    this.isGuestMode = false,
    this.isSetupDone = false,
    this.fullName = '',
    this.isOjolEnabled = true,
    this.isAdmin = false,
    this.languageCode = 'id',
    this.currencyCode = 'IDR',
    this.planTier = 'pro',
    this.themeMode = 'dark',
  });

  bool get isPro => planTier == 'pro' || isAdmin;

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
    bool? isAdmin,
    String? languageCode,
    String? currencyCode,
    String? planTier,
    String? themeMode,
  }) {
    return UserPrefsState(
      loaded: loaded ?? this.loaded,
      isGuestMode: isGuestMode ?? this.isGuestMode,
      isSetupDone: isSetupDone ?? this.isSetupDone,
      fullName: fullName ?? this.fullName,
      isOjolEnabled: isOjolEnabled ?? this.isOjolEnabled,
      isAdmin: isAdmin ?? this.isAdmin,
      languageCode: languageCode ?? this.languageCode,
      currencyCode: currencyCode ?? this.currencyCode,
      planTier: planTier ?? this.planTier,
      themeMode: themeMode ?? this.themeMode,
    );
  }
}

class UserPrefsNotifier extends StateNotifier<UserPrefsState> {
  static const _kGuest = 'dg_pref_guest_v1';
  static const _kSetup = 'dg_pref_setup_v1';
  static const _kName = 'dg_pref_name_v1';
  static const _kOjol = 'dg_pref_ojol_v1';
  static const _kAdmin = 'dg_pref_admin_v1';
  static const _kLang = 'dg_pref_lang_v1';
  static const _kCurr = 'dg_pref_curr_v1';
  static const _kPlan = 'dg_pref_plan_v1';
  static const _kTheme = 'dg_pref_theme_v1';

  UserPrefsNotifier() : super(const UserPrefsState()) {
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
      isAdmin: prefs.getBool(_kAdmin) ?? false,
      languageCode: prefs.getString(_kLang) ?? 'id',
      currencyCode: curr,
      planTier: prefs.getString(_kPlan) ?? 'pro',
      themeMode: prefs.getString(_kTheme) ?? 'dark',
    );
  }

  Future<void> setThemeMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTheme, mode);
    if (mounted) state = state.copyWith(themeMode: mode);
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
    if (mounted) state = state.copyWith(isGuestMode: true);
  }

  Future<void> exitGuestForLogin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kGuest);
    await prefs.remove(_kSetup);
    await prefs.remove(_kName);
    await prefs.remove(_kOjol);
    await prefs.remove(_kAdmin);
    if (mounted) {
      state = UserPrefsState(
        loaded: true,
        languageCode: state.languageCode,
        currencyCode: state.currencyCode,
        themeMode: state.themeMode,
      );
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
      );
    }
    await syncCloudProfile(forceOverwriteRemote: true);
  }

  Future<void> updateProfile({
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
    await prefs.setString(_kName, cleanName);
    await prefs.setBool(_kOjol, isOjol);
    await prefs.setString(_kLang, lang);
    await prefs.setString(_kCurr, curr);
    await prefs.setString(_kTheme, theme);

    if (mounted) {
      state = state.copyWith(
        fullName: cleanName,
        isOjolEnabled: isOjol,
        languageCode: lang,
        currencyCode: curr,
        themeMode: theme,
      );
    }
    await syncCloudProfile(forceOverwriteRemote: true);
  }

  Future<void> setPlanTier(String tier) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPlan, tier);
    if (mounted) state = state.copyWith(planTier: tier);
    await syncCloudProfile(forceOverwriteRemote: true);
  }

  Future<void> syncCloudProfile({bool forceOverwriteRemote = false}) async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;

    try {
      final existing = await client
          .from('user_profiles')
          .select()
          .eq('user_id', user.id)
          .maybeSingle();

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
        final cloudPlan = (existing?['plan_tier'] as String?) ?? 'pro';
        CurrencyFormatter.currencyCode = cloudCurr;

        await prefs.setBool(_kSetup, true);
        await prefs.setString(_kName, cloudName);
        await prefs.setBool(_kOjol, cloudOjol);
        await prefs.setString(_kLang, cloudLang);
        await prefs.setString(_kCurr, cloudCurr);
        await prefs.setString(_kPlan, cloudPlan);

        await client.from('user_profiles').update({
          'email': user.email ?? '',
          'app_version': '1.0.0',
          'last_active_at': DateTime.now().toUtc().toIso8601String(),
        }).eq('user_id', user.id);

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
          );
        }
        return;
      }

      final hasCompletedOnboarding = state.isSetupDone || cloudName.isNotEmpty;
      if (!hasCompletedOnboarding) {
        if (mounted) {
          state = state.copyWith(
            isGuestMode: false,
            isAdmin: isAdmin,
            isSetupDone: false,
          );
        }
        return;
      }

      final resolvedName =
          state.fullName.isNotEmpty ? state.fullName : cloudName;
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
        'plan_tier': state.planTier,
        'city': existing?['city'] ?? cityGuess,
        'country': existing?['country'] ?? 'Indonesia',
        'timezone': tzName,
        'app_version': '1.0.0',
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
    await prefs.remove(_kAdmin);
    if (mounted) {
      state = UserPrefsState(
        loaded: true,
        languageCode: state.languageCode,
        currencyCode: state.currencyCode,
        themeMode: state.themeMode,
      );
    }
  }
}

final userPrefsProvider =
    StateNotifierProvider<UserPrefsNotifier, UserPrefsState>(
  (_) => UserPrefsNotifier(),
);