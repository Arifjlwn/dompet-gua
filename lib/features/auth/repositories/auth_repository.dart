import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/offline_sync_service.dart';
import '../models/system_status_model.dart';

class AuthRepository {
  final _client = Supabase.instance.client;

  Session? get currentSession => _client.auth.currentSession;
  User? get currentUser => _client.auth.currentUser;

  Stream<AuthState> get onAuthStateChange => _client.auth.onAuthStateChange;

  Future<void> signInWithGoogle() async {
    await _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: kIsWeb ? '${Uri.base.origin}/' : 'id.dompetgua://login-callback',
      authScreenLaunchMode:
          kIsWeb ? LaunchMode.platformDefault : LaunchMode.externalApplication,
    );
  }

  Future<void> claimLegacyDataIfNeeded() async {
    if (_client.auth.currentSession == null) return;
    try {
      await _client.rpc('claim_legacy_data');
    } catch (_) {}
  }

  Future<void> signOut() async {
    await OfflineSyncService.flushQueue();
    await OfflineSyncService.clearAllUserCaches();
    await _client.auth.signOut();
  }

  Future<SystemStatusModel> fetchSystemStatus() async {
    try {
      final res = await _client
          .from('system_status')
          .select()
          .eq('id', 1)
          .maybeSingle()
          .timeout(OfflineSyncService.netTimeout);
      if (res != null) {
        final map = JsonMap.from(res);
        await OfflineSyncService.writeCacheMap(
          OfflineSyncService.systemStatusCacheKey,
          map,
        );
        return SystemStatusModel.fromJson(map);
      }
      return const SystemStatusModel();
    } catch (_) {
      final cached = await OfflineSyncService.readCacheMap(
        OfflineSyncService.systemStatusCacheKey,
      );
      if (cached != null) {
        return SystemStatusModel.fromJson(cached);
      }
      return const SystemStatusModel();
    }
  }
}