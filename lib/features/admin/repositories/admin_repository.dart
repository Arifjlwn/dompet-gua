import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/admin_user_model.dart';

class AdminRepository {
  final _client = Supabase.instance.client;

  Future<List<AdminUserModel>> fetchAllUsers() async {
    final res = await _client
        .from('user_profiles')
        .select()
        .order('last_active_at', ascending: false);
    return (res as List)
        .map(
          (e) => AdminUserModel.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  Future<void> updateSystemStatus({
    required bool isMaintenance,
    required String bannerTitle,
    required String bannerMessage,
  }) async {
    await _client
        .from('system_status')
        .update({
          'is_maintenance': isMaintenance,
          'banner_title': bannerTitle.trim(),
          'banner_message': bannerMessage.trim(),
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', 1);
  }

  /// Override langganan user (Free / Pro Trial / Bulanan / Tahunan / Lifetime).
  /// Otomatis fallback ke update `plan_tier` saja jika kolom `pro_expires_at` belum dibuat.
  Future<void> updateUserSubscription({
    required String userId,
    required String planTier,
    DateTime? proExpiresAt,
    String? note,
  }) async {
    final fullPayload = <String, dynamic>{
      'plan_tier': planTier,
      'pro_expires_at': proExpiresAt?.toUtc().toIso8601String(),
      if (note != null) 'subscription_note': note.trim(),
    };

    try {
      await _client
          .from('user_profiles')
          .update(fullPayload)
          .eq('user_id', userId);
    } on PostgrestException catch (e) {
      if (e.message.contains('pro_expires_at') ||
          e.message.contains('subscription_note')) {
        await _client
            .from('user_profiles')
            .update({'plan_tier': planTier})
            .eq('user_id', userId);
      } else {
        rethrow;
      }
    }
  }

  Future<void> updateUserFlags({
    required String userId,
    bool? isOjol,
    bool? isAdmin,
  }) async {
    final payload = <String, dynamic>{};
    if (isOjol != null) payload['is_ojol'] = isOjol;
    if (isAdmin != null) payload['is_admin'] = isAdmin;
    if (payload.isEmpty) return;

    await _client.from('user_profiles').update(payload).eq('user_id', userId);
  }

  Future<void> resetUserDeviceSession(String userId) async {
    await _client
        .from('user_profiles')
        .update({
          'active_device_id': '',
          'active_device_name': '',
          'device_updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('user_id', userId);
  }

  Future<List<AdminNfcTerminalModel>> fetchNfcTerminals() async {
    final res = await _client
        .from('nfc_terminals')
        .select('terminal_id, label, category, updated_at')
        .order('updated_at', ascending: false);
    return (res as List)
        .map(
          (e) => AdminNfcTerminalModel.fromJson(
            Map<String, dynamic>.from(e as Map),
          ),
        )
        .toList();
  }

  Future<void> upsertNfcTerminal({
    required String terminalId,
    required String label,
    required String category,
  }) async {
    await _client.from('nfc_terminals').upsert({
      'terminal_id': terminalId.trim(),
      'label': label.trim(),
      'category': category.trim(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<void> deleteNfcTerminal(String terminalId) async {
    await _client.from('nfc_terminals').delete().eq('terminal_id', terminalId);
  }
}

final adminRepositoryProvider = Provider((_) => AdminRepository());

final adminUsersProvider = FutureProvider<List<AdminUserModel>>((ref) {
  return ref.read(adminRepositoryProvider).fetchAllUsers();
});

final adminTerminalsProvider = FutureProvider<List<AdminNfcTerminalModel>>((
  ref,
) {
  return ref.read(adminRepositoryProvider).fetchNfcTerminals();
});
