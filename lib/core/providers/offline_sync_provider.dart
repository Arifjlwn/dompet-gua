import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/installments/providers/installment_provider.dart';
import '../../features/settings/providers/settings_provider.dart';
import '../../features/transactions/providers/transaction_provider.dart';
import '../../features/wallets/providers/wallet_provider.dart';
import '../services/offline_sync_service.dart';

class OfflineSyncState {
  final int pendingCount;
  final bool isSyncing;
  final String? statusMessage;

  const OfflineSyncState({
    this.pendingCount = 0,
    this.isSyncing = false,
    this.statusMessage,
  });

  OfflineSyncState copyWith({
    int? pendingCount,
    bool? isSyncing,
    String? statusMessage,
    bool clearMessage = false,
  }) {
    return OfflineSyncState(
      pendingCount: pendingCount ?? this.pendingCount,
      isSyncing: isSyncing ?? this.isSyncing,
      statusMessage: clearMessage
          ? null
          : (statusMessage ?? this.statusMessage),
    );
  }
}

class OfflineSyncNotifier extends StateNotifier<OfflineSyncState> {
  final Ref _ref;

  OfflineSyncNotifier(this._ref) : super(const OfflineSyncState()) {
    OfflineSyncService.onPendingCountChanged = _handlePendingCountChanged;
    OfflineSyncService.onActionsSynced = _handleActionsSynced;
    refreshCount();
  }

  @override
  void dispose() {
    if (OfflineSyncService.onPendingCountChanged ==
        _handlePendingCountChanged) {
      OfflineSyncService.onPendingCountChanged = null;
    }
    if (OfflineSyncService.onActionsSynced == _handleActionsSynced) {
      OfflineSyncService.onActionsSynced = null;
    }
    super.dispose();
  }

  void _handlePendingCountChanged(int count) {
    if (mounted) {
      state = state.copyWith(pendingCount: count);
    }
  }

  void _handleActionsSynced(Set<String> actions) {
    if (!mounted || actions.isEmpty) return;
    if (actions.any((a) => a.startsWith('wallet_'))) {
      _ref.invalidate(walletsProvider);
    }
    if (actions.any((a) => a.startsWith('tx_'))) {
      _ref.invalidate(transactionsProvider);
    }
    if (actions.any((a) => a.startsWith('inst_'))) {
      _ref.invalidate(installmentsProvider);
    }
    if (actions.any((a) => a.startsWith('settings_'))) {
      _ref.invalidate(settingsProvider);
    }
  }

  Future<void> refreshCount() async {
    final count = await OfflineSyncService.getPendingCount();
    if (mounted) {
      state = state.copyWith(pendingCount: count);
    }
  }

  Future<void> syncNow() async {
    if (state.isSyncing) return;
    final initialCount = await OfflineSyncService.getPendingCount();
    if (mounted) {
      state = state.copyWith(
        pendingCount: initialCount,
        isSyncing: true,
        clearMessage: true,
      );
    }

    final synced = await OfflineSyncService.flushQueue(bypassCooldown: true);
    final remaining = await OfflineSyncService.getPendingCount();

    if (mounted) {
      state = state.copyWith(
        pendingCount: remaining,
        isSyncing: false,
        statusMessage: synced > 0
            ? '$synced data offline berhasil disinkronkan!'
            : null,
      );
    }
  }
}

final offlineSyncProvider =
    StateNotifierProvider<OfflineSyncNotifier, OfflineSyncState>(
      (ref) => OfflineSyncNotifier(ref),
    );
