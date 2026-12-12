import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class UserPrefsState {
  final bool loaded;
  final bool isGuestMode;
  final bool isSetupDone;
  final String fullName;
  final bool isOjolEnabled;
  final bool isAdmin;

  const UserPrefsState({
    this.loaded = false,
    this.isGuestMode = false,
    this.isSetupDone = false,
    this.fullName = '',
    this.isOjolEnabled = true,
    this.isAdmin = false,
  });

  UserPrefsState copyWith({
    bool? loaded,
    bool? isGuestMode,
    bool? isSetupDone,
    String? fullName,
    bool? isOjolEnabled,
    bool? isAdmin,
  }) {
    return UserPrefsState(
      loaded: loaded ?? this.loaded,
      isGuestMode: isGuestMode ?? this.isGuestMode,
      isSetupDone: isSetupDone ?? this.isSetupDone,
      fullName: fullName ?? this.fullName,
      isOjolEnabled: isOjolEnabled ?? this.isOjolEnabled,
      isAdmin: isAdmin ?? this.isAdmin,
    );
  }
}

class UserPrefsNotifier extends StateNotifier<UserPrefsState> {
  static const _kGuest = 'dg_pref_guest_v1';
  static const _kSetup = 'dg_pref_setup_v1';
  static const _kName = 'dg_pref_name_v1';
  static const _kOjol = 'dg_pref_ojol_v1';
  static const _kAdmin = 'dg_pref_admin_v1';

  UserPrefsNotifier() : super(const UserPrefsState()) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    state = UserPrefsState(
      loaded: true,
      isGuestMode: prefs.getBool(_kGuest) ?? false,
      isSetupDone: prefs.getBool(_kSetup) ?? false,
      fullName: prefs.getString(_kName) ?? '',
      isOjolEnabled: prefs.getBool(_kOjol) ?? true,
      isAdmin: prefs.getBool(_kAdmin) ?? false,
    );
  }

  Future<void> enterGuestMode() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kGuest, true);
    if (mounted) {
      state = state.copyWith(isGuestMode: true);
    }
  }

  Future<void> exitGuestForLogin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kGuest);
    await prefs.remove(_kSetup);
    await prefs.remove(_kName);
    await prefs.remove(_kOjol);
    await prefs.remove(_kAdmin);
    if (mounted) {
      state = const UserPrefsState(loaded: true);
    }
  }

  Future<void> completeSetup({
    required String fullName,
    required bool isOjol,
  }) async {
    final cleanName = fullName.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kSetup, true);
    await prefs.setString(_kName, cleanName);
    await prefs.setBool(_kOjol, isOjol);
    if (mounted) {
      state = state.copyWith(
        isSetupDone: true,
        fullName: cleanName,
        isOjolEnabled: isOjol,
      );
    }
    await syncCloudProfile(forceOverwriteRemote: true);
  }

  Future<void> updateProfile({
    required String fullName,
    required bool isOjol,
  }) async {
    final cleanName = fullName.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kName, cleanName);
    await prefs.setBool(_kOjol, isOjol);
    if (mounted) {
      state = state.copyWith(
        fullName: cleanName,
        isOjolEnabled: isOjol,
      );
    }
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

      // Jika di cloud sudah ada profil dan bukan penyimpanan manual dari Pengaturan,
      // selalu gunakan nama & preferensi asli dari Cloud agar tidak tertimpa sisa akun testing
      if (!forceOverwriteRemote && cloudName.isNotEmpty) {
        final cloudOjol = existing?['is_ojol'] as bool? ?? true;
        await prefs.setBool(_kSetup, true);
        await prefs.setString(_kName, cloudName);
        await prefs.setBool(_kOjol, cloudOjol);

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
      final resolvedOjol = state.isOjolEnabled;
      final tzName = DateTime.now().timeZoneName;
      final cityGuess = tzName.contains('WITA')
          ? 'Makassar / Bali'
          : (tzName.contains('WIT') ? 'Jayapura / Ambon' : 'Jakarta / Jawa');

      await client.from('user_profiles').upsert({
        'user_id': user.id,
        'email': user.email ?? '',
        'full_name': resolvedName,
        'is_ojol': resolvedOjol,
        'city': existing?['city'] ?? cityGuess,
        'country': existing?['country'] ?? 'Indonesia',
        'timezone': tzName,
        'app_version': '1.0.0',
        'last_active_at': DateTime.now().toUtc().toIso8601String(),
      });

      await prefs.setBool(_kSetup, true);
      await prefs.setString(_kName, resolvedName);
      await prefs.setBool(_kOjol, resolvedOjol);

      if (mounted) {
        state = state.copyWith(
          isGuestMode: false,
          isAdmin: isAdmin,
          isSetupDone: true,
          fullName: resolvedName,
          isOjolEnabled: resolvedOjol,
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
      state = const UserPrefsState(loaded: true);
    }
  }
}

final userPrefsProvider =
    StateNotifierProvider<UserPrefsNotifier, UserPrefsState>(
  (_) => UserPrefsNotifier(),
);