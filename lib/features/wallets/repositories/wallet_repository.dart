import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/services/offline_sync_service.dart';
import '../models/wallet_model.dart';

class WalletRepository {
  final _client = Supabase.instance.client;

  Future<bool> hasLocalCache() =>
      OfflineSyncService.hasCacheKey(OfflineSyncService.walletsCacheKey);

  Future<List<WalletModel>> readCachedWallets() async {
    final cached = await OfflineSyncService.readCacheList(
      OfflineSyncService.walletsCacheKey,
    );
    return cached
        .where((w) => w['is_archived'] != true)
        .map(WalletModel.fromJson)
        .toList();
  }

  Future<List<WalletModel>> fetchWallets() async {
    if (OfflineSyncService.isLocalOnly) {
      return readCachedWallets();
    }

    // Jika masih ada perubahan dompet yang belum terkirim, utamakan cache lokal
    // agar tampilan tetap instan & tidak tertimpa data lama dari server.
    if (await OfflineSyncService.hasPendingPrefix('wallet_')) {
      OfflineSyncService.triggerBackgroundFlush();
      return readCachedWallets();
    }

    if (OfflineSyncService.isInOfflineCooldown) {
      return readCachedWallets();
    }

    try {
      final res = await _client
          .from('wallets')
          .select()
          .eq('is_archived', false)
          .order('updated_at', ascending: false)
          .timeout(OfflineSyncService.netTimeout);
      OfflineSyncService.markOnline();
      final rows = <JsonMap>[
        for (final e in res as List) JsonMap.from(e as Map),
      ];
      await OfflineSyncService.writeCacheList(
        OfflineSyncService.walletsCacheKey,
        rows,
      );
      return rows.map(WalletModel.fromJson).toList();
    } catch (e) {
      if (OfflineSyncService.isNetworkError(e)) {
        OfflineSyncService.markOffline();
        return readCachedWallets();
      }
      rethrow;
    }
  }

  Future<String> createWallet({
    required String name,
    required String walletType,
    required int balance,
    int creditLimit = 0,
    int dueDay = 10,
  }) async {
    final id = OfflineSyncService.generateUuid();
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final row = <String, dynamic>{
      'id': id,
      'name': name,
      'wallet_type': walletType,
      'balance': balance,
      'credit_limit': creditLimit,
      'due_day': dueDay,
      'is_archived': false,
      'updated_at': nowIso,
    };

    // Optimistic local-first: tulis cache dulu agar instan 0 ms.
    final cached = await OfflineSyncService.readCacheList(
      OfflineSyncService.walletsCacheKey,
    );
    cached.insert(0, row);
    await OfflineSyncService.writeCacheList(
      OfflineSyncService.walletsCacheKey,
      cached,
    );

    if (!OfflineSyncService.isLocalOnly) {
      await OfflineSyncService.enqueue('wallet_create', row);
      OfflineSyncService.triggerBackgroundFlush();
    }
    return id;
  }

  Future<void> updateBalance(String id, int newBalance) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final cached = await OfflineSyncService.readCacheList(
      OfflineSyncService.walletsCacheKey,
    );
    for (final w in cached) {
      if (w['id'] == id) {
        w['balance'] = newBalance;
        w['updated_at'] = nowIso;
      }
    }
    await OfflineSyncService.writeCacheList(
      OfflineSyncService.walletsCacheKey,
      cached,
    );

    if (!OfflineSyncService.isLocalOnly) {
      await OfflineSyncService.enqueue('wallet_adjust_balance', {
        'id': id,
        'balance': newBalance,
      });
      OfflineSyncService.triggerBackgroundFlush();
    }
  }

  Future<void> updateWallet({
    required String id,
    required String name,
    required String walletType,
    required int balance,
    int creditLimit = 0,
    int dueDay = 10,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final cached = await OfflineSyncService.readCacheList(
      OfflineSyncService.walletsCacheKey,
    );
    for (final w in cached) {
      if (w['id'] == id) {
        w['name'] = name;
        w['wallet_type'] = walletType;
        w['balance'] = balance;
        w['credit_limit'] = creditLimit;
        w['due_day'] = dueDay;
        w['updated_at'] = nowIso;
      }
    }
    await OfflineSyncService.writeCacheList(
      OfflineSyncService.walletsCacheKey,
      cached,
    );

    if (!OfflineSyncService.isLocalOnly) {
      await OfflineSyncService.enqueue('wallet_update', {
        'id': id,
        'name': name,
        'wallet_type': walletType,
        'balance': balance,
        'credit_limit': creditLimit,
        'due_day': dueDay,
      });
      OfflineSyncService.triggerBackgroundFlush();
    }
  }

  Future<void> archiveWallet(String id) async {
    final cached = await OfflineSyncService.readCacheList(
      OfflineSyncService.walletsCacheKey,
    );
    cached.removeWhere((w) => w['id'] == id);
    await OfflineSyncService.writeCacheList(
      OfflineSyncService.walletsCacheKey,
      cached,
    );

    if (!OfflineSyncService.isLocalOnly) {
      await OfflineSyncService.enqueue('wallet_archive', {'id': id});
      OfflineSyncService.triggerBackgroundFlush();
    }
  }
}
