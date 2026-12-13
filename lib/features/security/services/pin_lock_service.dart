import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PinLockService {
  static const _kPinEnabled = 'dg_sec_pin_enabled_v1';
  static const _kPinHash = 'dg_sec_pin_hash_v1';
  static const _kBioEnabled = 'dg_sec_bio_enabled_v1';
  static const _kFailedAttempts = 'dg_sec_pin_fails_v1';
  static const _kLockoutUntilMs = 'dg_sec_pin_lockout_ms_v1';
  static const _legacySalt = 'DompetGua::SecuritySalt::2026';
  static const _hashRounds = 12000;

  static final LocalAuthentication _auth = LocalAuthentication();
  static final Random _rng = Random.secure();

  static String _generateSaltHex([int byteLength = 16]) {
    return List.generate(
      byteLength,
      (_) => _rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  static int _rotl32(int value, int shift) {
    final v = value & 0xFFFFFFFF;
    return ((v << shift) | (v >>> (32 - shift))) & 0xFFFFFFFF;
  }

  static String _deriveDigestHex(String pin, String saltHex) {
    final lanes = <int>[
      0x811c9dc5,
      0x01000193,
      0x6a09e667,
      0xbb67ae85,
      0x3c6ef372,
      0xa54ff53a,
      0x510e527f,
      0x9b05688c,
    ];
    final seedBytes = utf8.encode('$saltHex::$pin::DompetGuaV2');

    for (int round = 0; round < _hashRounds; round++) {
      final rLow = round & 0xFF;
      final rHigh = (round >> 8) & 0xFF;
      for (int i = 0; i < seedBytes.length; i++) {
        final b = seedBytes[i] ^ ((i + rLow) & 0xFF);
        final idx = (i + rHigh) & 7;
        final next = (idx + 1) & 7;
        lanes[idx] = ((lanes[idx] ^ b) * 0x01000193) & 0xFFFFFFFF;
        lanes[next] =
            (_rotl32(lanes[next] + lanes[idx], (i % 13) + 3) ^ rLow) &
                0xFFFFFFFF;
      }
    }

    return lanes.map((v) => v.toRadixString(16).padLeft(8, '0')).join();
  }

  static String _legacyHashPin(String pin) {
    final bytes = utf8.encode('$_legacySalt::$pin');
    int h1 = 0x811c9dc5;
    int h2 = 0x01000193;
    for (final b in bytes) {
      h1 ^= b;
      h1 = (h1 * 0x01000193) & 0xFFFFFFFF;
      h2 = ((h2 << 5) + h2 + b) & 0xFFFFFFFF;
    }
    return '${h1.toRadixString(16).padLeft(8, '0')}${h2.toRadixString(16).padLeft(8, '0')}';
  }

  static String hashPin(String pin, {String? customSaltHex}) {
    final salt = customSaltHex ?? _generateSaltHex();
    final digest = _deriveDigestHex(pin, salt);
    return 'v2:$salt:$digest';
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    int diff = 0;
    for (int i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  static Future<bool> isPinEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kPinEnabled) ?? false;
  }

  static Future<bool> isBiometricEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kBioEnabled) ?? false;
  }

  static Future<void> setBiometricEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kBioEnabled, enabled);
  }

  static Future<bool> isBiometricAvailable() async {
    if (kIsWeb) return false;
    try {
      final canCheck = await _auth.canCheckBiometrics;
      final isSupported = await _auth.isDeviceSupported();
      return canCheck && isSupported;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> authenticateBiometric() async {
    if (kIsWeb) return false;
    try {
      return await _auth.authenticate(
        localizedReason:
            'Verifikasi sidik jari atau wajah untuk membuka DompetGua',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );
    } catch (_) {
      return false;
    }
  }

  static Future<void> savePin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPinHash, hashPin(pin));
    await prefs.setBool(_kPinEnabled, true);
    await prefs.remove(_kFailedAttempts);
    await prefs.remove(_kLockoutUntilMs);
  }

  static Future<bool> verifyPin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_kPinHash);
    if (stored == null || stored.isEmpty) return false;

    if (stored.startsWith('v2:')) {
      final parts = stored.split(':');
      if (parts.length != 3) return false;
      final expected = 'v2:${parts[1]}:${_deriveDigestHex(pin, parts[1])}';
      return _constantTimeEquals(stored, expected);
    }

    // Kompatibilitas hash v1 lama -> otomatis upgrade ke v2 saat berhasil login
    final legacyOk = _constantTimeEquals(stored, _legacyHashPin(pin));
    if (legacyOk) {
      await prefs.setString(_kPinHash, hashPin(pin));
    }
    return legacyOk;
  }

  static Future<({int failedAttempts, DateTime? lockoutUntil})>
      getLockoutState() async {
    final prefs = await SharedPreferences.getInstance();
    final fails = prefs.getInt(_kFailedAttempts) ?? 0;
    final untilMs = prefs.getInt(_kLockoutUntilMs);
    if (untilMs == null) {
      return (failedAttempts: fails, lockoutUntil: null);
    }
    final until = DateTime.fromMillisecondsSinceEpoch(untilMs);
    if (DateTime.now().isAfter(until)) {
      await prefs.remove(_kLockoutUntilMs);
      return (failedAttempts: fails, lockoutUntil: null);
    }
    return (failedAttempts: fails, lockoutUntil: until);
  }

  static Future<({int failedAttempts, DateTime? lockoutUntil})>
      recordFailedAttempt() async {
    final prefs = await SharedPreferences.getInstance();
    final nextFails = (prefs.getInt(_kFailedAttempts) ?? 0) + 1;
    await prefs.setInt(_kFailedAttempts, nextFails);

    DateTime? lockoutUntil;
    if (nextFails >= 5 && nextFails % 5 == 0) {
      final multiplier = (nextFails ~/ 5).clamp(1, 10);
      final lockSeconds = 30 * multiplier;
      lockoutUntil = DateTime.now().add(Duration(seconds: lockSeconds));
      await prefs.setInt(_kLockoutUntilMs, lockoutUntil.millisecondsSinceEpoch);
    }
    return (failedAttempts: nextFails, lockoutUntil: lockoutUntil);
  }

  static Future<void> resetFailedAttempts() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kFailedAttempts);
    await prefs.remove(_kLockoutUntilMs);
  }

  static Future<void> clearPin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kPinHash);
    await prefs.remove(_kFailedAttempts);
    await prefs.remove(_kLockoutUntilMs);
    await prefs.setBool(_kPinEnabled, false);
    await prefs.setBool(_kBioEnabled, false);
  }
}