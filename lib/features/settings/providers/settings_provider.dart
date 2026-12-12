import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/offline_sync_provider.dart';
import '../models/app_settings_model.dart';
import '../repositories/settings_repository.dart';

final settingsRepositoryProvider = Provider((_) => SettingsRepository());

final settingsProvider =
    AsyncNotifierProvider<SettingsNotifier, AppSettingsModel>(
  SettingsNotifier.new,
);

class SettingsNotifier extends AsyncNotifier<AppSettingsModel> {
  @override
  Future<AppSettingsModel> build() {
    return ref.read(settingsRepositoryProvider).fetchSettings();
  }

  Future<void> save(AppSettingsModel updated) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(settingsRepositoryProvider).updateSettings(updated),
    );
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }
}