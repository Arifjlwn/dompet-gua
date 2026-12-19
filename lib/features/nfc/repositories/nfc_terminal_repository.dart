import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/nfc_card_models.dart';

class NfcTerminalRepository {
  static const String _kLocalCardsKey = 'dg_nfc_saved_cards_v1';
  static const String _kLocalAliasesKey = 'dg_nfc_terminal_aliases_v1';
  static const String _kLocalCardWalletMapKey = 'dg_nfc_card_wallet_map_v1';

  static String normalizeCardKey(String raw) =>
      raw.replaceAll(RegExp(r'\s+'), '').toUpperCase();

  Future<
    ({
      List<NfcCardInfo> cards,
      Map<String, String> aliases,
      Map<String, String> cardWalletMap,
    })
  >
  loadLocalCache() async {
    final localAliases = <String, String>{};
    final localCardWalletMap = <String, String>{};
    final localCards = <NfcCardInfo>[];

    try {
      final prefs = await SharedPreferences.getInstance();

      final rawAliases = prefs.getString(_kLocalAliasesKey);
      if (rawAliases != null && rawAliases.isNotEmpty) {
        final decoded = jsonDecode(rawAliases);
        if (decoded is Map) {
          decoded.forEach((k, v) {
            if (k != null && v != null) {
              localAliases[k.toString()] = v.toString();
            }
          });
        }
      }

      final rawMap = prefs.getString(_kLocalCardWalletMapKey);
      if (rawMap != null && rawMap.isNotEmpty) {
        final decoded = jsonDecode(rawMap);
        if (decoded is Map) {
          decoded.forEach((k, v) {
            if (k != null && v != null) {
              localCardWalletMap[normalizeCardKey(k.toString())] = v.toString();
            }
          });
        }
      }

      final rawCards = prefs.getString(_kLocalCardsKey);
      if (rawCards != null && rawCards.isNotEmpty) {
        final decoded = jsonDecode(rawCards);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              final card = NfcCardInfo.fromJson(
                Map<String, dynamic>.from(item),
              );
              if (card.cardNumber.isNotEmpty) {
                localCards.add(
                  card.copyWith(
                    chipTransactions: applyAliases(
                      card.chipTransactions,
                      localAliases,
                    ),
                    savedTransactions: applyAliases(
                      card.savedTransactions,
                      localAliases,
                    ),
                  ),
                );
              }
            }
          }
        }
      }
    } catch (_) {}

    return (
      cards: localCards,
      aliases: localAliases,
      cardWalletMap: localCardWalletMap,
    );
  }

  Future<void> persistLocalCache({
    List<NfcCardInfo>? cards,
    Map<String, String>? aliases,
    Map<String, String>? cardWalletMap,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (cards != null) {
        await prefs.setString(
          _kLocalCardsKey,
          jsonEncode(cards.map((c) => c.toJson()).toList()),
        );
      }
      if (aliases != null) {
        await prefs.setString(_kLocalAliasesKey, jsonEncode(aliases));
      }
      if (cardWalletMap != null) {
        await prefs.setString(
          _kLocalCardWalletMapKey,
          jsonEncode(cardWalletMap),
        );
      }
    } catch (_) {}
  }

  Future<Map<String, String>?> fetchRemoteDirectory() async {
    try {
      final rows = await Supabase.instance.client
          .from('nfc_terminals')
          .select('terminal_id, label');
      final loaded = <String, String>{};
      for (final row in rows) {
        final id = (row['terminal_id'] as String?)?.trim();
        final label = (row['label'] as String?)?.trim();
        if (id != null && id.isNotEmpty && label != null && label.isNotEmpty) {
          loaded[id] = label;
        }
      }
      return loaded;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveAliasRemote({
    required String terminalId,
    required String label,
    required String category,
  }) async {
    try {
      await Supabase.instance.client.from('nfc_terminals').upsert({
        'terminal_id': terminalId,
        'label': label,
        'category': category,
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  /// Hybrid Matching:
  /// 1) Prioritas utama: kecocokan persis Full ID (misal Gerbang Tol / EDC spesifik)
  /// 2) Prioritas kedua: aturan Prefix Wildcard (misal `29010100-*`), prefix terpanjang menang
  String? resolveAlias(String? terminalId, Map<String, String> aliases) {
    if (terminalId == null || terminalId.trim().isEmpty || aliases.isEmpty) {
      return null;
    }
    final tid = terminalId.trim().toUpperCase();

    for (final entry in aliases.entries) {
      if (entry.key.trim().toUpperCase() == tid) {
        return entry.value;
      }
    }

    String? bestMatch;
    int bestPrefixLen = -1;
    for (final entry in aliases.entries) {
      final key = entry.key.trim().toUpperCase();
      if (!key.endsWith('*')) continue;
      final prefix = key.substring(0, key.length - 1);
      if (prefix.isNotEmpty &&
          tid.startsWith(prefix) &&
          prefix.length > bestPrefixLen) {
        bestPrefixLen = prefix.length;
        bestMatch = entry.value;
      }
    }
    return bestMatch;
  }

  List<NfcTransactionItem> applyAliases(
    List<NfcTransactionItem> list,
    Map<String, String> aliases,
  ) {
    if (aliases.isEmpty) return list;
    return list.map((tx) {
      final resolved = resolveAlias(tx.terminalId, aliases);
      if (resolved != null && resolved.isNotEmpty) {
        return tx.copyWith(location: resolved);
      }
      return tx;
    }).toList();
  }
}
