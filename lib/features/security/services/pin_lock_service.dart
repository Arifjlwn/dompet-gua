import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class PinLockService {
  static const _kPinEnabled = 'dg_sec_pin_enabled_v1';
  static const _kPinHash = 'dg_sec_pin_hash_v1';
  static const _salt = 'DompetGua::SecuritySalt::2026';

  static String hashPin(String pin) {
    final bytes = utf8.encode('$_salt::$pin');
    int h1 = 0x811c9dc5;
    int h2 = 0x01000193;
    for (final b in bytes) {
      h1 ^= b;
      h1 = (h1 * 0x01000193) & 0xFFFFFFFF;
      h2 = ((h2 << 5) + h2 + b) & 0xFFFFFFFF;
    }
    final part1 = h1.toRadixString(16).padLeft(8, '0');
    final part2 = h2.toRadixString(16).padLeft(8, '0');
    return '$part1$part2';
  }

  static Future<bool> isPinEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kPinEnabled) ?? false;
  }

  static Future<void> savePin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPinHash, hashPin(pin));
    await prefs.setBool(_kPinEnabled, true);
  }

  static Future<bool> verifyPin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_kPinHash);
    if (stored == null || stored.isEmpty) return false;
    return stored == hashPin(pin);
  }

  static Future<void> clearPin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kPinHash);
    await prefs.setBool(_kPinEnabled, false);
  }
}