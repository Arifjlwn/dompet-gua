import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/app_settings_model.dart';

class SettingsRepository {
  final _client = Supabase.instance.client;

  Future<AppSettingsModel> fetchSettings() async {
    final res = await _client.from('app_settings').select().limit(1).single();
    return AppSettingsModel.fromJson(res);
  }

  Future<AppSettingsModel> updateSettings(AppSettingsModel model) async {
    final res = await _client
        .from('app_settings')
        .update(model.toUpdateJson())
        .eq('id', model.id)
        .select()
        .single();
    return AppSettingsModel.fromJson(res);
  }
}