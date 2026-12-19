import 'dart:io';
import 'dart:math';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class DeviceIdentityService {
  static const String _kDeviceIdKey = 'dg_license_device_id_v1';

  final FlutterSecureStorage _storage;
  final DeviceInfoPlugin _deviceInfo;

  DeviceIdentityService({
    FlutterSecureStorage? storage,
    DeviceInfoPlugin? deviceInfo,
  }) : _storage = storage ?? const FlutterSecureStorage(),
       _deviceInfo = deviceInfo ?? DeviceInfoPlugin();

  Future<String> getOrCreateDeviceId() async {
    try {
      final existing = await _storage.read(key: _kDeviceIdKey);
      if (existing != null && existing.trim().length >= 8) {
        return existing.trim();
      }
    } catch (_) {
      try {
        await _storage.delete(key: _kDeviceIdKey);
      } catch (_) {}
    }

    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    final hex = bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join()
        .toUpperCase();
    final generated = 'DG-$hex';
    try {
      await _storage.write(key: _kDeviceIdKey, value: generated);
    } catch (_) {}
    return generated;
  }

  Future<String> getDeviceName() async {
    try {
      if (kIsWeb) return 'Web Browser';
      if (Platform.isAndroid) {
        final info = await _deviceInfo.androidInfo;
        final brand = info.brand.trim();
        final model = info.model.trim();
        final combined = [
          if (brand.isNotEmpty) brand,
          if (model.isNotEmpty &&
              !model.toLowerCase().startsWith(brand.toLowerCase()))
            model,
        ].join(' ').trim();
        return combined.isEmpty ? 'Android Device' : combined;
      }
      if (Platform.isIOS) {
        final info = await _deviceInfo.iosInfo;
        final name = info.name.trim();
        return name.isEmpty ? info.utsname.machine : name;
      }
    } catch (_) {}
    return 'Perangkat DompetGua';
  }
}
