import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/offline_sync_service.dart';
import '../models/transaction_model.dart';

class TransactionRepository {
  final _client = Supabase.instance.client;

  Future<bool> hasLocalCache() =>
      OfflineSyncService.hasCacheKey(OfflineSyncService.transactionsCacheKey);

  Future<List<TransactionModel>> readCachedTransactions() async {
    final cached = await OfflineSyncService.readCacheList(
      OfflineSyncService.transactionsCacheKey,
    );
    cached.sort((a, b) =>
        (b['created_at'] as String).compareTo(a['created_at'] as String));
    return cached.map(TransactionModel.fromJson).toList();
  }

  Future<List<TransactionModel>> fetchRecent() async {
    if (OfflineSyncService.isLocalOnly) {
      return readCachedTransactions();
    }

    await OfflineSyncService.flushQueue();
    try {
      final res = await _client
          .from('transactions')
          .select()
          .order('created_at', ascending: false)
          .limit(100)
          .timeout(OfflineSyncService.netTimeout);
      final rows = <JsonMap>[
        for (final e in res as List) JsonMap.from(e as Map),
      ];
      await OfflineSyncService.writeCacheList(
        OfflineSyncService.transactionsCacheKey,
        rows,
      );
      return rows.map(TransactionModel.fromJson).toList();
    } catch (e) {
      if (OfflineSyncService.isNetworkError(e)) {
        return readCachedTransactions();
      }
      rethrow;
    }
  }

  Future<void> createTransaction({
    required String walletId,
    required String type,
    required int amount,
    required String note,
    DateTime? createdAt,
  }) async {
    final id = OfflineSyncService.generateUuid();
    final createdIso = (createdAt ?? DateTime.now()).toUtc().toIso8601String();
    final payload = <String, dynamic>{
      'id': id,
      'wallet_id': walletId,
      'type': type,
      'amount': amount,
      'note': note,
      'created_at': createdIso,
    };

    if (!OfflineSyncService.isLocalOnly) {
      try {
        await _client
            .from('transactions')
            .insert(payload)
            .timeout(OfflineSyncService.netTimeout);
      } catch (e) {
        if (!OfflineSyncService.isNetworkError(e)) rethrow;
        await OfflineSyncService.enqueue('tx_create', payload);
      }
    }

    final cached = await OfflineSyncService.readCacheList(
      OfflineSyncService.transactionsCacheKey,
    );
    cached.insert(0, payload);
    await OfflineSyncService.writeCacheList(
      OfflineSyncService.transactionsCacheKey,
      cached,
    );
  }

  Future<void> updateTransaction({
    required String id,
    required String walletId,
    required String type,
    required int amount,
    required String note,
    required DateTime createdAt,
  }) async {
    final createdIso = createdAt.toUtc().toIso8601String();
    final payload = <String, dynamic>{
      'id': id,
      'wallet_id': walletId,
      'type': type,
      'amount': amount,
      'note': note,
      'created_at': createdIso,
    };

    if (!OfflineSyncService.isLocalOnly) {
      try {
        await _client.from('transactions').update({
          'wallet_id': walletId,
          'type': type,
          'amount': amount,
          'note': note,
          'created_at': createdIso,
        }).eq('id', id).timeout(OfflineSyncService.netTimeout);
      } catch (e) {
        if (!OfflineSyncService.isNetworkError(e)) rethrow;
        await OfflineSyncService.enqueue('tx_update', payload);
      }
    }

    final cached = await OfflineSyncService.readCacheList(
      OfflineSyncService.transactionsCacheKey,
    );
    for (final t in cached) {
      if (t['id'] == id) {
        t['wallet_id'] = walletId;
        t['type'] = type;
        t['amount'] = amount;
        t['note'] = note;
        t['created_at'] = createdIso;
      }
    }
    await OfflineSyncService.writeCacheList(
      OfflineSyncService.transactionsCacheKey,
      cached,
    );
  }

  Future<void> deleteTransaction(String id) async {
    if (!OfflineSyncService.isLocalOnly) {
      try {
        await _client
            .from('transactions')
            .delete()
            .eq('id', id)
            .timeout(OfflineSyncService.netTimeout);
      } catch (e) {
        if (!OfflineSyncService.isNetworkError(e)) rethrow;
        await OfflineSyncService.enqueue('tx_delete', {'id': id});
      }
    }

    final cached = await OfflineSyncService.readCacheList(
      OfflineSyncService.transactionsCacheKey,
    );
    cached.removeWhere((t) => t['id'] == id);
    await OfflineSyncService.writeCacheList(
      OfflineSyncService.transactionsCacheKey,
      cached,
    );
  }
}