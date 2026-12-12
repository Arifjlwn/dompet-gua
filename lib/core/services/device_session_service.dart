import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'offline_sync_service.dart';

class DeviceSessionService {
  static const _kDeviceId = 'dg_sec_device_install_id_v1';
  static const _kPendingClaim = 'dg_sec_pending_device_claim_v1';

  static Future<String> getOrCreateDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString(_kDeviceId);
    if (id == null || id.isEmpty) {
      id = OfflineSyncService.generateUuid();
      await prefs.setString(_kDeviceId, id);
    }
    return id;
  }

  static String getDeviceLabel() {
    final tz = DateTime.now().timeZoneName;
    if (kIsWeb) return 'Web Browser ($tz)';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'Android ($tz)';
      case TargetPlatform.iOS:
        return 'iPhone / iOS ($tz)';
      default:
        return 'Desktop ($tz)';
    }
  }

  static Future<void> markPendingDeviceClaim() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kPendingClaim, true);
  }

  static Future<bool> consumePendingDeviceClaim() async {
    final prefs = await SharedPreferences.getInstance();
    final pending = prefs.getBool(_kPendingClaim) ?? false;
    if (pending) {
      await prefs.remove(_kPendingClaim);
    }
    return pending;
  }

  static RealtimeChannel watchUserDevice({
    required String userId,
    required void Function(String remoteDeviceId, String remoteDeviceName)
        onRemoteDeviceChanged,
  }) {
    return Supabase.instance.client
        .channel('dg_device_guard_$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'user_profiles',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: userId,
          ),
          callback: (payload) {
            final row = payload.newRecord;
            final remoteId =
                (row['active_device_id'] as String?)?.trim() ?? '';
            final remoteName =
                (row['active_device_name'] as String?)?.trim() ?? '';
            if (remoteId.isNotEmpty) {
              onRemoteDeviceChanged(remoteId, remoteName);
            }
          },
        )
        .subscribe();
  }
}