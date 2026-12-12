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
        .map((e) => AdminUserModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> updateSystemStatus({
    required bool isMaintenance,
    required String bannerTitle,
    required String bannerMessage,
  }) async {
    await _client.from('system_status').update({
      'is_maintenance': isMaintenance,
      'banner_title': bannerTitle.trim(),
      'banner_message': bannerMessage.trim(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', 1);
  }
}

final adminRepositoryProvider = Provider((_) => AdminRepository());

final adminUsersProvider = FutureProvider<List<AdminUserModel>>((ref) {
  return ref.read(adminRepositoryProvider).fetchAllUsers();
});