import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/pro_license_model.dart';
import '../services/device_identity_service.dart';

class ProLicenseRepository {
  static const String _kLicenseStateKey = 'dg_pro_license_state_v1';

  final FlutterSecureStorage _storage;
  final DeviceIdentityService _deviceIdentity;
  final SupabaseClient? _injectedClient;

  ProLicenseRepository({
    FlutterSecureStorage? storage,
    DeviceIdentityService? deviceIdentity,
    SupabaseClient? client,
  }) : _storage = storage ?? const FlutterSecureStorage(),
       _deviceIdentity = deviceIdentity ?? DeviceIdentityService(),
       _injectedClient = client;

  SupabaseClient get _client => _injectedClient ?? Supabase.instance.client;

  Future<ProLicenseState> loadCachedLicense() async {
    try {
      final raw = await _storage.read(key: _kLicenseStateKey);
      if (raw == null || raw.isEmpty) return const ProLicenseState.empty();
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return ProLicenseState.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return const ProLicenseState.empty();
  }

  Future<void> saveCachedLicense(ProLicenseState state) async {
    try {
      await _storage.write(
        key: _kLicenseStateKey,
        value: jsonEncode(state.toJson()),
      );
    } catch (_) {}
  }

  Future<void> clearCachedLicense() async {
    try {
      await _storage.delete(key: _kLicenseStateKey);
    } catch (_) {}
  }

  Future<({ProLicenseState? state, ProLicenseActionResult result})>
  activateLicense(String rawCode) async {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) {
      return (
        state: null,
        result: const ProLicenseActionResult(
          success: false,
          errorCode: 'EMPTY_CODE',
          message: 'Masukkan kode lisensi terlebih dahulu.',
        ),
      );
    }

    try {
      final deviceId = await _deviceIdentity.getOrCreateDeviceId();
      final deviceName = await _deviceIdentity.getDeviceName();

      final rawRes = await _client.rpc(
        'activate_pro_license',
        params: {
          'p_code': code,
          'p_device_id': deviceId,
          'p_device_name': deviceName,
        },
      );

      if (rawRes is! Map) {
        return (
          state: null,
          result: const ProLicenseActionResult(
            success: false,
            errorCode: 'BAD_RESPONSE',
            message: 'Respons server tidak valid. Coba beberapa saat lagi.',
          ),
        );
      }

      final data = Map<String, dynamic>.from(rawRes);
      if (data['success'] != true) {
        return (
          state: null,
          result: ProLicenseActionResult(
            success: false,
            errorCode: data['error'] as String?,
            message:
                (data['message'] as String?) ??
                'Kode lisensi gagal diaktifkan.',
          ),
        );
      }

      final nextState = ProLicenseState(
        code: (data['code'] as String?) ?? code,
        source: (data['source'] as String?) ?? 'code',
        expiresAt: DateTime.tryParse((data['expires_at'] as String?) ?? ''),
        isLifetime: data['is_lifetime'] == true,
        boundDeviceName: (data['bound_device_name'] as String?) ?? deviceName,
        lastVerifiedAt: DateTime.now().toUtc(),
      );

      await saveCachedLicense(nextState);

      return (
        state: nextState,
        result: ProLicenseActionResult(
          success: true,
          message: data['status'] == 'already_bound'
              ? 'Lisensi PRO berhasil disinkronkan kembali di perangkat ini.'
              : 'Lisensi PRO berhasil diaktifkan di $deviceName!',
        ),
      );
    } on PostgrestException catch (e) {
      return (
        state: null,
        result: ProLicenseActionResult(
          success: false,
          errorCode: e.code,
          message: 'Gagal menghubungi server lisensi (${e.message}).',
        ),
      );
    } catch (_) {
      return (
        state: null,
        result: const ProLicenseActionResult(
          success: false,
          errorCode: 'NETWORK_ERROR',
          message: 'Tidak dapat terhubung ke internet. Periksa koneksi kamu.',
        ),
      );
    }
  }

  Future<ProLicenseActionResult> deactivateLicense(String rawCode) async {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) {
      return const ProLicenseActionResult(
        success: false,
        errorCode: 'EMPTY_CODE',
        message: 'Tidak ada kode lisensi aktif pada perangkat ini.',
      );
    }

    try {
      final deviceId = await _deviceIdentity.getOrCreateDeviceId();
      final rawRes = await _client.rpc(
        'deactivate_pro_license',
        params: {'p_code': code, 'p_device_id': deviceId},
      );

      if (rawRes is! Map) {
        return const ProLicenseActionResult(
          success: false,
          errorCode: 'BAD_RESPONSE',
          message: 'Respons server tidak valid.',
        );
      }

      final data = Map<String, dynamic>.from(rawRes);
      if (data['success'] != true) {
        return ProLicenseActionResult(
          success: false,
          errorCode: data['error'] as String?,
          message: (data['message'] as String?) ?? 'Gagal mencopot lisensi.',
        );
      }

      await clearCachedLicense();

      return ProLicenseActionResult(
        success: true,
        message:
            (data['message'] as String?) ??
            'Lisensi berhasil dicopot dari perangkat ini.',
        remainingUnbinds30d: (data['remaining_unbinds_30d'] as num?)?.toInt(),
      );
    } on PostgrestException catch (e) {
      return ProLicenseActionResult(
        success: false,
        errorCode: e.code,
        message: 'Gagal mencopot lisensi (${e.message}).',
      );
    } catch (_) {
      return const ProLicenseActionResult(
        success: false,
        errorCode: 'NETWORK_ERROR',
        message: 'Koneksi internet diperlukan untuk mencopot lisensi.',
      );
    }
  }

  /// Verifikasi diam-diam saat aplikasi dibuka.
  /// Jika offline / error jaringan, cache lama tetap dipertahankan agar tidak salah downgrade.
  Future<({bool shouldClear, ProLicenseState? state, String? reason})>
  verifyLicense(ProLicenseState current) async {
    if (!current.hasCode) {
      return (shouldClear: false, state: null, reason: null);
    }

    try {
      final deviceId = await _deviceIdentity.getOrCreateDeviceId();
      final rawRes = await _client.rpc(
        'verify_pro_license',
        params: {'p_code': current.code!, 'p_device_id': deviceId},
      );

      if (rawRes is! Map) {
        return (shouldClear: false, state: null, reason: null);
      }

      final data = Map<String, dynamic>.from(rawRes);
      if (data['valid'] != true) {
        await clearCachedLicense();
        return (
          shouldClear: true,
          state: null,
          reason: data['reason'] as String?,
        );
      }

      final refreshed = current.copyWith(
        source: (data['source'] as String?) ?? current.source,
        expiresAt: DateTime.tryParse((data['expires_at'] as String?) ?? ''),
        clearExpiresAt: data['is_lifetime'] == true,
        isLifetime: data['is_lifetime'] == true,
        boundDeviceName:
            (data['bound_device_name'] as String?) ?? current.boundDeviceName,
        lastVerifiedAt: DateTime.now().toUtc(),
      );
      await saveCachedLicense(refreshed);
      return (shouldClear: false, state: refreshed, reason: 'OK');
    } catch (_) {
      return (shouldClear: false, state: null, reason: 'OFFLINE');
    }
  }
}
