import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/services/offline_sync_service.dart';
import '../models/app_settings_model.dart';

class SettingsRepository {
  final _client = Supabase.instance.client;

  Future<bool> hasLocalCache() =>
      OfflineSyncService.hasCacheKey(OfflineSyncService.settingsCacheKey);

  Future<AppSettingsModel> readCachedSettings() async {
    final cached = await OfflineSyncService.readCacheMap(
      OfflineSyncService.settingsCacheKey,
    );
    return cached != null
        ? AppSettingsModel.fromJson(cached)
        : AppSettingsModel.fallback();
  }

  Future<AppSettingsModel> fetchSettings() async {
    if (OfflineSyncService.isLocalOnly) {
      return readCachedSettings();
    }

    if (await OfflineSyncService.hasPendingPrefix('settings_')) {
      OfflineSyncService.triggerBackgroundFlush();
      return readCachedSettings();
    }

    if (OfflineSyncService.isInOfflineCooldown) {
      return readCachedSettings();
    }

    try {
      final res = await _client
          .from('app_settings')
          .select()
          .limit(1)
          .maybeSingle()
          .timeout(OfflineSyncService.netTimeout);
      OfflineSyncService.markOnline();
      if (res != null) {
        final map = JsonMap.from(res);
        await OfflineSyncService.writeCacheMap(
          OfflineSyncService.settingsCacheKey,
          map,
        );
        return AppSettingsModel.fromJson(map);
      }

      final user = _client.auth.currentUser;
      final defaultEmails = (user?.email != null && user!.email!.isNotEmpty)
          ? [user.email!]
          : <String>[];
      final inserted = await _client
          .from('app_settings')
          .insert({
            'payday_date': 28,
            'side_income_target_pct': 30,
            'weekly_divider': 4,
            'reminder_days_before': 3,
            'report_emails': defaultEmails,
          })
          .select()
          .single()
          .timeout(OfflineSyncService.netTimeout);
      final map = JsonMap.from(inserted);
      await OfflineSyncService.writeCacheMap(
        OfflineSyncService.settingsCacheKey,
        map,
      );
      return AppSettingsModel.fromJson(map);
    } catch (e) {
      if (OfflineSyncService.isNetworkError(e)) {
        OfflineSyncService.markOffline();
        return readCachedSettings();
      }
      rethrow;
    }
  }

  Future<AppSettingsModel> updateSettings(AppSettingsModel model) async {
    await OfflineSyncService.writeCacheMap(
      OfflineSyncService.settingsCacheKey,
      model.toJson(),
    );

    if (OfflineSyncService.isLocalOnly) {
      return model;
    }

    final updatePayload = model.toUpdateJson();
    if (model.id != 'offline-default') {
      await OfflineSyncService.enqueue('settings_update', {
        'id': model.id,
        ...updatePayload,
      });
      OfflineSyncService.triggerBackgroundFlush();
      return model;
    }

    if (OfflineSyncService.isInOfflineCooldown) {
      return model;
    }

    try {
      final existing = await _client
          .from('app_settings')
          .select('id')
          .limit(1)
          .maybeSingle()
          .timeout(OfflineSyncService.netTimeout);
      OfflineSyncService.markOnline();
      if (existing != null) {
        final realId = existing['id'] as String;
        final res = await _client
            .from('app_settings')
            .update(updatePayload)
            .eq('id', realId)
            .select()
            .single()
            .timeout(OfflineSyncService.netTimeout);
        final map = JsonMap.from(res);
        await OfflineSyncService.writeCacheMap(
          OfflineSyncService.settingsCacheKey,
          map,
        );
        return AppSettingsModel.fromJson(map);
      }
      return model;
    } catch (e) {
      if (OfflineSyncService.isNetworkError(e)) {
        OfflineSyncService.markOffline();
        return model;
      }
      rethrow;
    }
  }
}
