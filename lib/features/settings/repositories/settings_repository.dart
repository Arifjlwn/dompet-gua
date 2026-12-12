import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/offline_sync_service.dart';
import '../models/app_settings_model.dart';

class SettingsRepository {
  final _client = Supabase.instance.client;

  Future<AppSettingsModel> fetchSettings() async {
    await OfflineSyncService.flushQueue();
    try {
      final res = await _client.from('app_settings').select().limit(1).maybeSingle();
      if (res != null) {
        final map = JsonMap.from(res);
        await OfflineSyncService.writeCacheMap(
          OfflineSyncService.settingsCacheKey,
          map,
        );
        return AppSettingsModel.fromJson(map);
      }

      // Buat pengaturan awal otomatis untuk pengguna baru Play Store
      final user = _client.auth.currentUser;
      final defaultEmails =
          (user?.email != null && user!.email!.isNotEmpty) ? [user.email!] : <String>[];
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
          .single();
      final map = JsonMap.from(inserted);
      await OfflineSyncService.writeCacheMap(
        OfflineSyncService.settingsCacheKey,
        map,
      );
      return AppSettingsModel.fromJson(map);
    } catch (e) {
      if (OfflineSyncService.isNetworkError(e)) {
        final cached = await OfflineSyncService.readCacheMap(
          OfflineSyncService.settingsCacheKey,
        );
        if (cached != null) {
          return AppSettingsModel.fromJson(cached);
        }
        return AppSettingsModel.fallback();
      }
      rethrow;
    }
  }

  Future<AppSettingsModel> updateSettings(AppSettingsModel model) async {
    final updatePayload = model.toUpdateJson();
    try {
      if (model.id == 'offline-default') {
        final existing =
            await _client.from('app_settings').select('id').limit(1).maybeSingle();
        if (existing != null) {
          final realId = existing['id'] as String;
          final res = await _client
              .from('app_settings')
              .update(updatePayload)
              .eq('id', realId)
              .select()
              .single();
          final map = JsonMap.from(res);
          await OfflineSyncService.writeCacheMap(
            OfflineSyncService.settingsCacheKey,
            map,
          );
          return AppSettingsModel.fromJson(map);
        }
      }

      final res = await _client
          .from('app_settings')
          .update(updatePayload)
          .eq('id', model.id)
          .select()
          .single();
      final map = JsonMap.from(res);
      await OfflineSyncService.writeCacheMap(
        OfflineSyncService.settingsCacheKey,
        map,
      );
      return AppSettingsModel.fromJson(map);
    } catch (e) {
      if (!OfflineSyncService.isNetworkError(e)) rethrow;
      await OfflineSyncService.writeCacheMap(
        OfflineSyncService.settingsCacheKey,
        model.toJson(),
      );
      if (model.id != 'offline-default') {
        await OfflineSyncService.enqueue('settings_update', {
          'id': model.id,
          ...updatePayload,
        });
      }
      return model;
    }
  }
}