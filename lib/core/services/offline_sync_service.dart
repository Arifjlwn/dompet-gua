import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef JsonMap = Map<String, dynamic>;
typedef JsonList = List<JsonMap>;

class OfflineSyncService {
  static const _queueKey = 'dompetgua_offline_queue_v1';
  static const deadLetterCacheKey = 'dompetgua_offline_dead_letter_v1';
  static const walletsCacheKey = 'dompetgua_cache_wallets_v1';
  static const transactionsCacheKey = 'dompetgua_cache_transactions_v1';
  static const installmentsCacheKey = 'dompetgua_cache_installments_v1';
  static const settingsCacheKey = 'dompetgua_cache_settings_v1';
  static const systemStatusCacheKey = 'dompetgua_cache_system_status_v1';

  static const Duration netTimeout = Duration(seconds: 4);
  static const Duration offlineCooldown = Duration(seconds: 15);
  static const int _maxRetryAttempts = 3;
  static const int _maxDeadLetterItems = 50;
  static const int _maxMoneyValue = 100000000000000;

  static SharedPreferences? _prefs;
  static final Map<String, dynamic> _memCache = {};
  static Future<void> _queueLock = Future<void>.value();
  static bool _isFlushing = false;
  static String? _inFlightId;
  static DateTime? _offlineUntil;
  static final _rng = Random.secure();

  static void Function(int pendingCount)? onPendingCountChanged;
  static void Function(Set<String> syncedActions)? onActionsSynced;

  static Future<SharedPreferences> _getPrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  static bool get isLocalOnly =>
      Supabase.instance.client.auth.currentSession == null;

  static bool get isInOfflineCooldown {
    final until = _offlineUntil;
    return until != null && DateTime.now().isBefore(until);
  }

  static void markOffline() {
    _offlineUntil = DateTime.now().add(offlineCooldown);
  }

  static void markOnline() {
    _offlineUntil = null;
  }

  static Future<T> _runQueueSerialized<T>(Future<T> Function() task) {
    final completer = Completer<T>();
    _queueLock = _queueLock.then((_) async {
      try {
        final result = await task();
        if (!completer.isCompleted) completer.complete(result);
      } catch (e, st) {
        if (!completer.isCompleted) completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  static String generateUuid() {
    String hex(int len) =>
        List.generate(len, (_) => _rng.nextInt(16).toRadixString(16)).join();
    final variant = (8 + _rng.nextInt(4)).toRadixString(16);
    return '${hex(8)}-${hex(4)}-4${hex(3)}-$variant${hex(3)}-${hex(12)}';
  }

  static bool isNetworkError(Object e) {
    if (e is PostgrestException) {
      if (e.code != null && e.code!.isNotEmpty) return false;
    }
    final msg = e.toString().toLowerCase();
    return msg.contains('socketexception') ||
        msg.contains('failed host lookup') ||
        msg.contains('clientexception') ||
        msg.contains('connection refused') ||
        msg.contains('connection reset') ||
        msg.contains('connection closed') ||
        msg.contains('software caused connection abort') ||
        msg.contains('handshakeexception') ||
        msg.contains('network is unreachable') ||
        msg.contains('timeout') ||
        msg.contains('xmlhttprequest') ||
        msg.contains('fetch');
  }

  static bool _isAuthExpiredError(Object e) {
    if (e is AuthException) return true;
    if (e is PostgrestException) {
      final code = (e.code ?? '').toUpperCase();
      final msg = e.message.toLowerCase();
      if (code == 'PGRST301' || code == 'PGRST302' || code == '401') {
        return true;
      }
      if (msg.contains('jwt') || msg.contains('token expired')) {
        return true;
      }
    }
    return false;
  }

  static Future<bool> hasCacheKey(String key) async {
    if (_memCache.containsKey(key)) return true;
    final prefs = await _getPrefs();
    return prefs.containsKey(key);
  }

  static Future<JsonList> readCacheList(String key) async {
    final inMem = _memCache[key];
    if (inMem is JsonList) {
      return [for (final item in inMem) JsonMap.from(item)];
    }
    try {
      final prefs = await _getPrefs();
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw) as List;
      final list = <JsonMap>[
        for (final item in decoded) JsonMap.from(item as Map),
      ];
      _memCache[key] = list;
      return [for (final item in list) JsonMap.from(item)];
    } catch (_) {
      return [];
    }
  }

  static Future<void> writeCacheList(String key, JsonList rows) async {
    final copy = <JsonMap>[for (final r in rows) JsonMap.from(r)];
    _memCache[key] = copy;
    try {
      final prefs = await _getPrefs();
      await prefs.setString(key, jsonEncode(copy));
    } catch (_) {}
  }

  static Future<JsonMap?> readCacheMap(String key) async {
    final inMem = _memCache[key];
    if (inMem is JsonMap) {
      return JsonMap.from(inMem);
    }
    try {
      final prefs = await _getPrefs();
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) return null;
      final map = JsonMap.from(jsonDecode(raw) as Map);
      _memCache[key] = map;
      return JsonMap.from(map);
    } catch (_) {
      return null;
    }
  }

  static Future<void> writeCacheMap(String key, JsonMap data) async {
    final copy = JsonMap.from(data);
    _memCache[key] = copy;
    try {
      final prefs = await _getPrefs();
      await prefs.setString(key, jsonEncode(copy));
    } catch (_) {}
  }

  static Future<void> clearAllUserCaches() async {
    _offlineUntil = null;
    _inFlightId = null;
    _memCache.remove(_queueKey);
    _memCache.remove(deadLetterCacheKey);
    _memCache.remove(walletsCacheKey);
    _memCache.remove(transactionsCacheKey);
    _memCache.remove(installmentsCacheKey);
    _memCache.remove(settingsCacheKey);
    try {
      final prefs = await _getPrefs();
      await prefs.remove(_queueKey);
      await prefs.remove(deadLetterCacheKey);
      await prefs.remove(walletsCacheKey);
      await prefs.remove(transactionsCacheKey);
      await prefs.remove(installmentsCacheKey);
      await prefs.remove(settingsCacheKey);
    } catch (_) {}
    onPendingCountChanged?.call(0);
  }

  static Future<JsonList> getQueue() async {
    return readCacheList(_queueKey);
  }

  static Future<JsonList> getDeadLetterQueue() async {
    return readCacheList(deadLetterCacheKey);
  }

  static Future<int> getPendingCount() async {
    final q = await getQueue();
    return q.length;
  }

  static Future<int> getDeadLetterCount() async {
    final q = await getDeadLetterQueue();
    return q.length;
  }

  static Future<bool> hasPendingPrefix(String prefix) async {
    final q = await getQueue();
    return q.any((e) => ((e['action'] as String?) ?? '').startsWith(prefix));
  }

  static void triggerBackgroundFlush() {
    if (isLocalOnly || _isFlushing || isInOfflineCooldown) return;
    unawaited(flushQueue());
  }

  static int _clampMoney(dynamic raw) {
    final int val;
    if (raw is int) {
      val = raw;
    } else if (raw is num) {
      val = raw.round();
    } else {
      val = int.tryParse('${raw ?? ''}'.trim()) ?? 0;
    }
    return val.clamp(0, _maxMoneyValue);
  }

  static String _cleanText(dynamic raw, int maxLen) {
    final str = '${raw ?? ''}'.trim();
    return str.length > maxLen ? str.substring(0, maxLen) : str;
  }

  static JsonMap _sanitizePayload(String action, JsonMap raw) {
    final p = JsonMap.from(raw);
    switch (action) {
      case 'wallet_create':
      case 'wallet_update':
        p['name'] = _cleanText(p['name'], 80);
        p['balance'] = _clampMoney(p['balance']);
        p['credit_limit'] = _clampMoney(p['credit_limit']);
        p['due_day'] = ((p['due_day'] as num?)?.toInt() ?? 10).clamp(1, 31);
        break;
      case 'wallet_adjust_balance':
        p['balance'] = _clampMoney(p['balance']);
        break;
      case 'tx_create':
      case 'tx_update':
        p['amount'] = _clampMoney(p['amount']);
        p['note'] = _cleanText(p['note'], 300);
        break;
      case 'inst_create_contract':
        p['title'] = _cleanText(p['title'], 120);
        p['monthly_amount'] = _clampMoney(p['monthly_amount']);
        p['total_tenor'] = ((p['total_tenor'] as num?)?.toInt() ?? 1).clamp(
          1,
          120,
        );
        p['due_day'] = ((p['due_day'] as num?)?.toInt() ?? 10).clamp(1, 31);
        break;
      case 'inst_update_contract':
        p['title'] = _cleanText(p['title'], 120);
        p['monthly_amount'] = _clampMoney(p['monthly_amount']);
        p['due_day'] = ((p['due_day'] as num?)?.toInt() ?? 10).clamp(1, 31);
        final rawUpd = p['schedules'];
        if (rawUpd is List) {
          p['schedules'] = [
            for (final s in rawUpd)
              if (s is Map && s['id'] is String && s['due_date'] is String)
                {
                  'id': s['id'],
                  'amount_due': _clampMoney(s['amount_due']),
                  'due_date': _cleanText(s['due_date'], 20),
                },
          ];
        }
        break;
    }
    return p;
  }

  /// Menyatukan (coalescing) operasi offline yang menargetkan ID yang sama
  /// secara thread-safe tanpa menyentuh item yang sedang dikirim (_inFlightId).
  static Future<void> enqueue(String action, JsonMap payload) async {
    final pendingCount = await _runQueueSerialized<int>(() async {
      final q = await getQueue();
      final sanitized = _sanitizePayload(action, payload);
      final nowIso = DateTime.now().toUtc().toIso8601String();

      bool canCoalesce(JsonMap e) => e['id'] != _inFlightId;

      if (action == 'wallet_adjust_balance') {
        final walletId = sanitized['id'];
        final createIdx = q.indexWhere(
          (e) =>
              canCoalesce(e) &&
              e['action'] == 'wallet_create' &&
              e['payload']?['id'] == walletId,
        );
        if (createIdx != -1) {
          final existing = JsonMap.from(q[createIdx]['payload'] as Map);
          existing['balance'] = sanitized['balance'];
          q[createIdx]['payload'] = existing;
          q[createIdx]['queued_at'] = nowIso;
          await writeCacheList(_queueKey, q);
          return q.length;
        }
        final updateIdx = q.indexWhere(
          (e) =>
              canCoalesce(e) &&
              e['action'] == 'wallet_update' &&
              e['payload']?['id'] == walletId,
        );
        if (updateIdx != -1) {
          final existing = JsonMap.from(q[updateIdx]['payload'] as Map);
          existing['balance'] = sanitized['balance'];
          q[updateIdx]['payload'] = existing;
          q[updateIdx]['queued_at'] = nowIso;
          await writeCacheList(_queueKey, q);
          return q.length;
        }
        q.removeWhere(
          (e) =>
              canCoalesce(e) &&
              e['action'] == 'wallet_adjust_balance' &&
              e['payload']?['id'] == walletId,
        );
      } else if (action == 'wallet_update') {
        final walletId = sanitized['id'];
        final createIdx = q.indexWhere(
          (e) =>
              canCoalesce(e) &&
              e['action'] == 'wallet_create' &&
              e['payload']?['id'] == walletId,
        );
        if (createIdx != -1) {
          final existing = JsonMap.from(q[createIdx]['payload'] as Map);
          final nextPayload = JsonMap.from(sanitized);
          if (existing['is_archived'] == true) {
            nextPayload['is_archived'] = true;
          }
          q[createIdx]['payload'] = nextPayload;
          q[createIdx]['queued_at'] = nowIso;
          await writeCacheList(_queueKey, q);
          return q.length;
        }
        q.removeWhere(
          (e) =>
              canCoalesce(e) &&
              (e['action'] == 'wallet_update' ||
                  e['action'] == 'wallet_adjust_balance') &&
              e['payload']?['id'] == walletId,
        );
      } else if (action == 'wallet_archive') {
        final walletId = sanitized['id'];
        final createIdx = q.indexWhere(
          (e) =>
              canCoalesce(e) &&
              e['action'] == 'wallet_create' &&
              e['payload']?['id'] == walletId,
        );
        if (createIdx != -1) {
          final existing = JsonMap.from(q[createIdx]['payload'] as Map);
          existing['is_archived'] = true;
          q[createIdx]['payload'] = existing;
          q[createIdx]['queued_at'] = nowIso;
          q.removeWhere(
            (e) =>
                canCoalesce(e) &&
                (e['action'] == 'wallet_update' ||
                    e['action'] == 'wallet_adjust_balance') &&
                e['payload']?['id'] == walletId,
          );
          await writeCacheList(_queueKey, q);
          return q.length;
        }
        q.removeWhere(
          (e) =>
              canCoalesce(e) &&
              (e['action'] == 'wallet_update' ||
                  e['action'] == 'wallet_adjust_balance' ||
                  e['action'] == 'wallet_archive') &&
              e['payload']?['id'] == walletId,
        );
      } else if (action == 'tx_update') {
        final txId = sanitized['id'];
        final createIdx = q.indexWhere(
          (e) =>
              canCoalesce(e) &&
              e['action'] == 'tx_create' &&
              e['payload']?['id'] == txId,
        );
        if (createIdx != -1) {
          q[createIdx]['payload'] = sanitized;
          q[createIdx]['queued_at'] = nowIso;
          await writeCacheList(_queueKey, q);
          return q.length;
        }
        q.removeWhere(
          (e) =>
              canCoalesce(e) &&
              e['action'] == 'tx_update' &&
              e['payload']?['id'] == txId,
        );
      } else if (action == 'tx_delete') {
        final txId = sanitized['id'];
        final hadPendingCreate = q.any(
          (e) =>
              canCoalesce(e) &&
              e['action'] == 'tx_create' &&
              e['payload']?['id'] == txId,
        );
        q.removeWhere(
          (e) =>
              canCoalesce(e) &&
              (e['action'] == 'tx_create' ||
                  e['action'] == 'tx_update' ||
                  e['action'] == 'tx_delete') &&
              e['payload']?['id'] == txId,
        );
        if (hadPendingCreate) {
          await writeCacheList(_queueKey, q);
          return q.length;
        }
      } else if (action == 'inst_mark_paid') {
        final schedId = sanitized['id'];
        q.removeWhere(
          (e) =>
              canCoalesce(e) &&
              e['action'] == 'inst_mark_paid' &&
              e['payload']?['id'] == schedId,
        );
      } else if (action == 'inst_delete_contract') {
        final contractId = sanitized['contract_id'];
        final createIdx = q.indexWhere(
          (e) =>
              canCoalesce(e) &&
              e['action'] == 'inst_create_contract' &&
              e['payload']?['contract_id'] == contractId,
        );
        if (createIdx != -1) {
          final rawScheds = q[createIdx]['payload']?['schedules'];
          final schedIds = <String>{
            if (rawScheds is List)
              for (final s in rawScheds)
                if (s is Map && s['id'] is String) s['id'] as String,
          };
          q.removeAt(createIdx);
          if (schedIds.isNotEmpty) {
            q.removeWhere(
              (e) =>
                  canCoalesce(e) &&
                  e['action'] == 'inst_mark_paid' &&
                  schedIds.contains(e['payload']?['id']),
            );
          }
          await writeCacheList(_queueKey, q);
          return q.length;
        }
        q.removeWhere(
          (e) =>
              canCoalesce(e) &&
              e['action'] == 'inst_delete_contract' &&
              e['payload']?['contract_id'] == contractId,
        );
      } else if (action == 'settings_update') {
        final settingId = sanitized['id'];
        q.removeWhere(
          (e) =>
              canCoalesce(e) &&
              e['action'] == 'settings_update' &&
              e['payload']?['id'] == settingId,
        );
      }

      q.add({
        'id': generateUuid(),
        'action': action,
        'payload': sanitized,
        'queued_at': nowIso,
        'attempts': 0,
      });
      await writeCacheList(_queueKey, q);
      return q.length;
    });

    onPendingCountChanged?.call(pendingCount);
  }

  static Future<int> flushQueue({
    bool bypassCooldown = false,
    bool triggerSyncedCallback = true,
  }) async {
    if (isLocalOnly || _isFlushing) return 0;
    if (!bypassCooldown && isInOfflineCooldown) return 0;
    if (bypassCooldown) _offlineUntil = null;

    _isFlushing = true;
    try {
      final snapshot = await _runQueueSerialized(() => getQueue());
      if (snapshot.isEmpty) return 0;

      final client = Supabase.instance.client;
      final syncedIds = <String>{};
      final syncedActions = <String>{};
      final permanentFailIds = <String>{};
      final retryUpdates = <String, int>{};
      final deadLetterAdditions = <JsonMap>[];

      for (final item in snapshot) {
        final id = (item['id'] as String?) ?? '';
        final action = (item['action'] as String?) ?? '';
        final rawPayload = item['payload'];

        if (rawPayload is! Map) {
          permanentFailIds.add(id);
          continue;
        }

        final payload = _sanitizePayload(action, JsonMap.from(rawPayload));
        _inFlightId = id;
        try {
          await _executeRemoteAction(
            client,
            action,
            payload,
          ).timeout(netTimeout);
          markOnline();
          syncedIds.add(id);
          syncedActions.add(action);
        } catch (e) {
          if (isNetworkError(e)) {
            markOffline();
            break;
          }
          if (_isAuthExpiredError(e)) {
            break;
          }
          if (e is PostgrestException && e.code == '23505') {
            syncedIds.add(id);
            syncedActions.add(action);
            continue;
          }

          final nextAttempts = ((item['attempts'] as num?)?.toInt() ?? 0) + 1;
          if (nextAttempts >= _maxRetryAttempts) {
            permanentFailIds.add(id);
            deadLetterAdditions.add({
              ...item,
              'attempts': nextAttempts,
              'last_error': e.toString(),
              'failed_at': DateTime.now().toUtc().toIso8601String(),
            });
          } else {
            retryUpdates[id] = nextAttempts;
          }
        } finally {
          _inFlightId = null;
        }
      }

      final remainingCount = await _runQueueSerialized<int>(() async {
        final current = await getQueue();
        final updated = <JsonMap>[];
        for (final entry in current) {
          final eid = (entry['id'] as String?) ?? '';
          if (syncedIds.contains(eid) || permanentFailIds.contains(eid)) {
            continue;
          }
          if (retryUpdates.containsKey(eid)) {
            entry['attempts'] = retryUpdates[eid];
          }
          updated.add(entry);
        }
        await writeCacheList(_queueKey, updated);

        if (deadLetterAdditions.isNotEmpty) {
          final dead = await readCacheList(deadLetterCacheKey);
          dead.addAll(deadLetterAdditions);
          final trimmed = dead.length > _maxDeadLetterItems
              ? dead.sublist(dead.length - _maxDeadLetterItems)
              : dead;
          await writeCacheList(deadLetterCacheKey, trimmed);
        }
        return updated.length;
      });

      onPendingCountChanged?.call(remainingCount);
      if (triggerSyncedCallback && syncedActions.isNotEmpty) {
        onActionsSynced?.call(syncedActions);
      }

      return syncedIds.length;
    } finally {
      _inFlightId = null;
      _isFlushing = false;
    }
  }

  static Future<void> _executeRemoteAction(
    SupabaseClient client,
    String action,
    JsonMap p,
  ) async {
    switch (action) {
      case 'wallet_create':
        await client.from('wallets').upsert({
          'id': p['id'],
          'name': p['name'],
          'wallet_type': p['wallet_type'],
          'balance': p['balance'],
          'credit_limit': p['credit_limit'] ?? 0,
          'due_day': p['due_day'] ?? 10,
          if (p['is_archived'] == true) 'is_archived': true,
        });
        break;
      case 'wallet_update':
        await client
            .from('wallets')
            .update({
              'name': p['name'],
              'wallet_type': p['wallet_type'],
              'balance': p['balance'],
              'credit_limit': p['credit_limit'] ?? 0,
              'due_day': p['due_day'] ?? 10,
              'updated_at': DateTime.now().toUtc().toIso8601String(),
            })
            .eq('id', p['id']);
        break;
      case 'wallet_adjust_balance':
        await client
            .from('wallets')
            .update({
              'balance': p['balance'],
              'updated_at': DateTime.now().toUtc().toIso8601String(),
            })
            .eq('id', p['id']);
        break;
      case 'wallet_archive':
        await client
            .from('wallets')
            .update({
              'is_archived': true,
              'updated_at': DateTime.now().toUtc().toIso8601String(),
            })
            .eq('id', p['id']);
        break;
      case 'tx_create':
        await client.from('transactions').upsert({
          'id': p['id'],
          'wallet_id': p['wallet_id'],
          'type': p['type'],
          'amount': p['amount'],
          'note': p['note'],
          'created_at': p['created_at'],
        });
        break;
      case 'tx_update':
        await client
            .from('transactions')
            .update({
              'wallet_id': p['wallet_id'],
              'type': p['type'],
              'amount': p['amount'],
              'note': p['note'],
              'created_at': p['created_at'],
            })
            .eq('id', p['id']);
        break;
      case 'tx_delete':
        await client.from('transactions').delete().eq('id', p['id']);
        break;
      case 'inst_create_contract':
        await client.from('installment_contracts').upsert({
          'id': p['contract_id'],
          'title': p['title'],
          'monthly_amount': p['monthly_amount'],
          'total_tenor': p['total_tenor'],
          'due_day': p['due_day'],
        });
        final rawSchedules = p['schedules'];
        if (rawSchedules is List) {
          final schedules = <JsonMap>[
            for (final s in rawSchedules)
              if (s is Map) JsonMap.from(s),
          ];
          if (schedules.isNotEmpty) {
            await client.from('installment_schedules').upsert(schedules);
          }
        }
        break;
      case 'inst_mark_paid':
        await client
            .from('installment_schedules')
            .update({'status': 'paid', 'paid_at': p['paid_at']})
            .eq('id', p['id']);
        break;
      case 'inst_delete_contract':
        await client
            .from('installment_schedules')
            .delete()
            .eq('contract_id', p['contract_id']);
        await client
            .from('installment_contracts')
            .delete()
            .eq('id', p['contract_id']);
        break;
      case 'inst_update_contract':
        await client
            .from('installment_contracts')
            .update({
              'title': p['title'],
              'monthly_amount': p['monthly_amount'],
              'due_day': p['due_day'],
            })
            .eq('id', p['contract_id']);
        final rawUpd = p['schedules'];
        if (rawUpd is List) {
          for (final s in rawUpd) {
            if (s is Map && s['id'] is String) {
              await client
                  .from('installment_schedules')
                  .update({
                    'amount_due': s['amount_due'],
                    'due_date': s['due_date'],
                  })
                  .eq('id', s['id'])
                  .eq('status', 'unpaid');
            }
          }
        }
        break;
      case 'settings_update':
        final id = p['id'] as String;
        final updateData = JsonMap.from(p)..remove('id');
        await client.from('app_settings').update(updateData).eq('id', id);
        break;
    }
  }
}
