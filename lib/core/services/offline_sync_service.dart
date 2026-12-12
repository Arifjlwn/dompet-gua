import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef JsonMap = Map<String, dynamic>;
typedef JsonList = List<JsonMap>;

class OfflineSyncService {
  static const _queueKey = 'dompetgua_offline_queue_v1';
  static const walletsCacheKey = 'dompetgua_cache_wallets_v1';
  static const transactionsCacheKey = 'dompetgua_cache_transactions_v1';
  static const installmentsCacheKey = 'dompetgua_cache_installments_v1';
  static const settingsCacheKey = 'dompetgua_cache_settings_v1';
  static const systemStatusCacheKey = 'dompetgua_cache_system_status_v1';
  static const Duration netTimeout = Duration(seconds: 4);

  static SharedPreferences? _prefs;
  static final Map<String, dynamic> _memCache = {};
  static bool _isFlushing = false;
  static final _rng = Random.secure();

  static Future<SharedPreferences> _getPrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  static bool get isLocalOnly =>
      Supabase.instance.client.auth.currentSession == null;

  static String generateUuid() {
    String hex(int len) => List.generate(
          len,
          (_) => _rng.nextInt(16).toRadixString(16),
        ).join();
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
        msg.contains('network is unreachable') ||
        msg.contains('timeout') ||
        msg.contains('xmlhttprequest') ||
        msg.contains('fetch');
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
    _memCache.remove(_queueKey);
    _memCache.remove(walletsCacheKey);
    _memCache.remove(transactionsCacheKey);
    _memCache.remove(installmentsCacheKey);
    _memCache.remove(settingsCacheKey);
    try {
      final prefs = await _getPrefs();
      await prefs.remove(_queueKey);
      await prefs.remove(walletsCacheKey);
      await prefs.remove(transactionsCacheKey);
      await prefs.remove(installmentsCacheKey);
      await prefs.remove(settingsCacheKey);
    } catch (_) {}
  }

  static Future<JsonList> getQueue() async {
    return readCacheList(_queueKey);
  }

  static Future<int> getPendingCount() async {
    final q = await getQueue();
    return q.length;
  }

  static Future<void> enqueue(String action, JsonMap payload) async {
    final q = await getQueue();
    q.add({
      'id': generateUuid(),
      'action': action,
      'payload': payload,
      'queued_at': DateTime.now().toUtc().toIso8601String(),
    });
    await writeCacheList(_queueKey, q);
  }

  static Future<int> flushQueue() async {
    if (isLocalOnly || _isFlushing) return 0;
    _isFlushing = true;
    try {
      final q = await getQueue();
      if (q.isEmpty) return 0;

      final client = Supabase.instance.client;
      final remaining = JsonList.from(q);
      int syncedCount = 0;

      for (final item in q) {
        final action = item['action'] as String;
        final payload = JsonMap.from(item['payload'] as Map);
        try {
          await _executeRemoteAction(client, action, payload)
              .timeout(netTimeout);
          remaining.removeWhere((e) => e['id'] == item['id']);
          syncedCount++;
        } catch (e) {
          if (isNetworkError(e)) {
            break;
          }
          remaining.removeWhere((e) => e['id'] == item['id']);
        }
      }

      await writeCacheList(_queueKey, remaining);
      return syncedCount;
    } finally {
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
        });
        break;
      case 'wallet_update':
        await client.from('wallets').update({
          'name': p['name'],
          'wallet_type': p['wallet_type'],
          'balance': p['balance'],
          'credit_limit': p['credit_limit'] ?? 0,
          'due_day': p['due_day'] ?? 10,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        }).eq('id', p['id']);
        break;
      case 'wallet_adjust_balance':
        await client.from('wallets').update({
          'balance': p['balance'],
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        }).eq('id', p['id']);
        break;
      case 'wallet_archive':
        await client.from('wallets').update({
          'is_archived': true,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        }).eq('id', p['id']);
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
        await client.from('transactions').update({
          'wallet_id': p['wallet_id'],
          'type': p['type'],
          'amount': p['amount'],
          'note': p['note'],
          'created_at': p['created_at'],
        }).eq('id', p['id']);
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
        final rawSchedules = p['schedules'] as List;
        final schedules = <JsonMap>[
          for (final s in rawSchedules) JsonMap.from(s as Map),
        ];
        if (schedules.isNotEmpty) {
          await client.from('installment_schedules').upsert(schedules);
        }
        break;
      case 'inst_mark_paid':
        await client.from('installment_schedules').update({
          'status': 'paid',
          'paid_at': p['paid_at'],
        }).eq('id', p['id']);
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
      case 'settings_update':
        final id = p['id'] as String;
        final updateData = JsonMap.from(p)..remove('id');
        await client.from('app_settings').update(updateData).eq('id', id);
        break;
    }
  }
}