import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CreditCardMeta {
  final int maxLimit;
  final int dueDay;

  const CreditCardMeta({
    required this.maxLimit,
    this.dueDay = 10,
  });

  Map<String, dynamic> toJson() => {
        'maxLimit': maxLimit,
        'dueDay': dueDay,
      };

  factory CreditCardMeta.fromJson(Map<String, dynamic> json) => CreditCardMeta(
        maxLimit: (json['maxLimit'] as num?)?.toInt() ?? 0,
        dueDay: (json['dueDay'] as num?)?.toInt() ?? 10,
      );
}

typedef CreditMetaMap = Map<String, CreditCardMeta>;

class CreditLimitNotifier extends StateNotifier<CreditMetaMap> {
  static const _storageKey = 'dompetgua_credit_meta_v1';

  CreditLimitNotifier() : super(const {}) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final parsed = CreditMetaMap();
      decoded.forEach((k, v) {
        if (v is Map) {
          parsed[k] = CreditCardMeta.fromJson(Map<String, dynamic>.from(v));
        }
      });
      if (mounted) state = parsed;
    } catch (_) {}
  }

  Future<void> setMeta(String walletId, CreditCardMeta meta) async {
    final next = CreditMetaMap.from(state);
    next[walletId] = meta;
    state = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(next.map((k, v) => MapEntry(k, v.toJson())));
      await prefs.setString(_storageKey, encoded);
    } catch (_) {}
  }

  Future<void> removeMeta(String walletId) async {
    final next = CreditMetaMap.from(state)..remove(walletId);
    state = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(next.map((k, v) => MapEntry(k, v.toJson())));
      await prefs.setString(_storageKey, encoded);
    } catch (_) {}
  }
}

final creditLimitProvider =
    StateNotifierProvider<CreditLimitNotifier, CreditMetaMap>(
  (_) => CreditLimitNotifier(),
);