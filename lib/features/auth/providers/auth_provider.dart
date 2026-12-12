import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/system_status_model.dart';
import '../repositories/auth_repository.dart';

final authRepositoryProvider = Provider((_) => AuthRepository());

final authSessionProvider = StreamProvider<Session?>((ref) async* {
  final repo = ref.read(authRepositoryProvider);
  final initial = repo.currentSession;
  if (initial != null) {
    await repo.claimLegacyDataIfNeeded();
  }
  yield initial;

  await for (final state in repo.onAuthStateChange) {
    if (state.session != null) {
      await repo.claimLegacyDataIfNeeded();
    }
    yield state.session;
  }
});

final systemStatusProvider = FutureProvider<SystemStatusModel>((ref) {
  return ref.read(authRepositoryProvider).fetchSystemStatus();
});