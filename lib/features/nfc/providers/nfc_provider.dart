import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../wallets/models/wallet_model.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../models/nfc_card_models.dart';
import '../services/nfc_card_reader_service.dart';

class NfcState {
  final List<NfcCardInfo> cards;
  final int selectedIndex;
  final bool isScanning;
  final bool hideBalance;
  final bool deepDumpMode;
  final String customApduInput;
  final String? feedbackMessage;
  final String? lastDebugLog;
  final Map<String, String> terminalAliases;

  const NfcState({
    this.cards = const [],
    this.selectedIndex = 0,
    this.isScanning = false,
    this.hideBalance = false,
    this.deepDumpMode = false,
    this.customApduInput = '',
    this.feedbackMessage,
    this.lastDebugLog,
    this.terminalAliases = const {},
  });

  NfcCardInfo? get activeCard =>
      cards.isEmpty ? null : cards[selectedIndex.clamp(0, cards.length - 1)];

  NfcState copyWith({
    List<NfcCardInfo>? cards,
    int? selectedIndex,
    bool? isScanning,
    bool? hideBalance,
    bool? deepDumpMode,
    String? customApduInput,
    String? feedbackMessage,
    bool clearFeedback = false,
    String? lastDebugLog,
    Map<String, String>? terminalAliases,
  }) {
    return NfcState(
      cards: cards ?? this.cards,
      selectedIndex: selectedIndex ?? this.selectedIndex,
      isScanning: isScanning ?? this.isScanning,
      hideBalance: hideBalance ?? this.hideBalance,
      deepDumpMode: deepDumpMode ?? this.deepDumpMode,
      customApduInput: customApduInput ?? this.customApduInput,
      feedbackMessage:
          clearFeedback ? null : (feedbackMessage ?? this.feedbackMessage),
      lastDebugLog: lastDebugLog ?? this.lastDebugLog,
      terminalAliases: terminalAliases ?? this.terminalAliases,
    );
  }
}

class NfcNotifier extends StateNotifier<NfcState> {
  static const String _kLocalCardsKey = 'dg_nfc_saved_cards_v1';
  static const String _kLocalAliasesKey = 'dg_nfc_terminal_aliases_v1';

  final NfcCardReaderService _reader;
  final Ref _ref;

  NfcNotifier(this._reader, this._ref) : super(const NfcState()) {
    _bootstrapLocalAndCloud();
  }

  void setDeepDumpMode(bool enabled) {
    state = state.copyWith(deepDumpMode: enabled);
  }

  void setCustomApduInput(String value) {
    state = state.copyWith(customApduInput: value);
  }

  Future<void> _bootstrapLocalAndCloud() async {
    await _loadLocalCache();
    await _loadTerminalDirectory();
  }

  Future<void> _loadLocalCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawAliases = prefs.getString(_kLocalAliasesKey);
      final localAliases = <String, String>{};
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

      final rawCards = prefs.getString(_kLocalCardsKey);
      final localCards = <NfcCardInfo>[];
      if (rawCards != null && rawCards.isNotEmpty) {
        final decoded = jsonDecode(rawCards);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              final card =
                  NfcCardInfo.fromJson(Map<String, dynamic>.from(item));
              if (card.cardNumber.isNotEmpty) {
                localCards.add(
                  card.copyWith(
                    chipTransactions:
                        _applyAliasesWith(card.chipTransactions, localAliases),
                    savedTransactions:
                        _applyAliasesWith(card.savedTransactions, localAliases),
                  ),
                );
              }
            }
          }
        }
      }

      if (!mounted) return;
      state = state.copyWith(
        terminalAliases: {...localAliases, ...state.terminalAliases},
        cards: localCards.isNotEmpty ? localCards : state.cards,
      );
    } catch (_) {}
  }

  Future<void> _persistLocalCache({
    List<NfcCardInfo>? cards,
    Map<String, String>? aliases,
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
    } catch (_) {}
  }

  Future<void> _loadTerminalDirectory() async {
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
      if (loaded.isNotEmpty && mounted) {
        final merged = {...loaded, ...state.terminalAliases};
        final refreshedCards = state.cards
            .map((c) => c.copyWith(
                  chipTransactions:
                      _applyAliasesWith(c.chipTransactions, merged),
                  savedTransactions:
                      _applyAliasesWith(c.savedTransactions, merged),
                ))
            .toList();
        state = state.copyWith(terminalAliases: merged, cards: refreshedCards);
        await _persistLocalCache(cards: refreshedCards, aliases: merged);
      }
    } catch (_) {}
  }

  Future<void> _saveTerminalAliasRemote(
    String terminalId,
    String label,
    String category,
  ) async {
    try {
      await Supabase.instance.client.from('nfc_terminals').upsert({
        'terminal_id': terminalId,
        'label': label,
        'category': category,
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  Future<void> toggleScan() async {
    if (state.isScanning) {
      await _reader.stopScan();
      state = state.copyWith(isScanning: false, clearFeedback: true);
      return;
    }

    final customLines = state.customApduInput
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    state = state.copyWith(
      isScanning: true,
      feedbackMessage:
          'Tempelkan kartu e-Money / Flazz / TapCash / Brizzi ke belakang HP...',
    );

    await _reader.startScan(
      deepDump: state.deepDumpMode,
      customApdus: customLines,
      onResult: (scanRes) async {
        if (scanRes.card != null) {
          final scanned = scanRes.card!;
          await _loadTerminalDirectory();
          final aliasedChip = _applyAliases(scanned.chipTransactions);
          final syncSummary =
              await _syncScannedCardToWallets(scanned, aliasedChip);
          _upsertCard(
            scanned,
            overrideMessage: syncSummary,
            debugLog: scanRes.debugLog,
          );
        } else {
          state = state.copyWith(
            isScanning: false,
            feedbackMessage:
                scanRes.errorMessage ?? 'Kartu NFC tidak dikenali.',
            lastDebugLog: scanRes.debugLog,
          );
        }
      },
    );
  }

  Future<void> syncActiveCardToWallet() async {
    final active = state.activeCard;
    if (active == null) return;
    final aliasedChip = _applyAliases(active.chipTransactions);
    final summary = await _syncScannedCardToWallets(active, aliasedChip);
    if (mounted) {
      state = state.copyWith(
        feedbackMessage: summary ?? 'Saldo ${active.titleLabel} sudah sinkron!',
      );
    }
  }

  void simulateTap(EWalletCardProvider provider) {
    final simulated = _reader.createSimulatedCard(provider);
    _upsertCard(simulated, debugLog: simulated.debugLog);
  }

  bool _belongsToOtherProvider(String walletNameLower, EWalletCardProvider p) {
    const providerKeywords = {
      EWalletCardProvider.mandiriEmoney: ['mandiri', 'emoney', 'e-money'],
      EWalletCardProvider.bcaFlazz: ['bca', 'flazz'],
      EWalletCardProvider.bniTapCash: ['bni', 'tapcash', 'tap cash'],
      EWalletCardProvider.briBrizzi: ['bri', 'brizzi'],
      EWalletCardProvider.kmtKrl: ['kmt', 'krl', 'commuter'],
      EWalletCardProvider.jakLingko: ['jaklingko', 'jak lingko'],
    };

    for (final entry in providerKeywords.entries) {
      if (entry.key == p) continue;
      if (entry.value.any((kw) => walletNameLower.contains(kw))) {
        return true;
      }
    }
    return false;
  }

  WalletModel? _findMatchingWallet(
    List<WalletModel> allWallets,
    NfcCardInfo scanned,
  ) {
    final nfcWallets =
        allWallets.where((w) => w.walletType == 'nfc_card').toList();

    final digits = scanned.cardNumber.replaceAll(RegExp(r'[^0-9]'), '');
    final last4 =
        digits.length >= 4 ? digits.substring(digits.length - 4) : '';
    final providerLower = scanned.provider.displayName.toLowerCase();

    for (final w in nfcWallets) {
      final nameLower = w.name.toLowerCase();
      if (last4.isNotEmpty && nameLower.contains(last4)) {
        return w;
      }
    }
    for (final w in nfcWallets) {
      final nameLower = w.name.toLowerCase();
      if (nameLower.contains(providerLower) ||
          (scanned.provider == EWalletCardProvider.mandiriEmoney &&
              (nameLower.contains('emoney') ||
                  nameLower.contains('e-money'))) ||
          (scanned.provider == EWalletCardProvider.bcaFlazz &&
              nameLower.contains('flazz')) ||
          (scanned.provider == EWalletCardProvider.bniTapCash &&
              nameLower.contains('tapcash')) ||
          (scanned.provider == EWalletCardProvider.briBrizzi &&
              nameLower.contains('brizzi')) ||
          (scanned.provider == EWalletCardProvider.kmtKrl &&
              nameLower.contains('kmt')) ||
          (scanned.provider == EWalletCardProvider.jakLingko &&
              nameLower.contains('jaklingko'))) {
        return w;
      }
    }
    if (nfcWallets.length == 1 &&
        !_belongsToOtherProvider(
            nfcWallets.first.name.toLowerCase(), scanned.provider)) {
      return nfcWallets.first;
    }
    return null;
  }

  Future<String?> _syncScannedCardToWallets(
    NfcCardInfo scanned,
    List<NfcTransactionItem> chipTxs,
  ) async {
    try {
      final allWallets = _ref.read(walletsProvider).valueOrNull ?? [];
      final digits = scanned.cardNumber.replaceAll(RegExp(r'[^0-9]'), '');
      final last4 =
          digits.length >= 4 ? digits.substring(digits.length - 4) : '';
      final matched = _findMatchingWallet(allWallets, scanned);

      if (matched == null) {
        final cardLabel = last4.isNotEmpty
            ? '${scanned.provider.displayName} ($last4)'
            : scanned.provider.displayName;
        await _ref.read(walletsProvider.notifier).addWallet(
              name: cardLabel,
              type: 'nfc_card',
              balance: scanned.balance,
            );
        return 'Kartu baru "$cardLabel" otomatis ditambahkan ke dompet!';
      }

      final oldBalance = matched.balance;
      final delta = scanned.balance - oldBalance;

      if (delta != 0) {
        await _ref
            .read(walletsProvider.notifier)
            .adjustBalance(matched.id, scanned.balance);
      }

      final existingTxs = _ref.read(transactionsProvider).valueOrNull ?? [];
      final walletTxs =
          existingTxs.where((t) => t.walletId == matched.id).toList();
      int syncedCount = 0;

      if (delta != 0 && chipTxs.isNotEmpty) {
        final toRecord = <NfcTransactionItem>[];
        int walkBalance = scanned.balance;
        bool reachedOldBalance = false;

        for (final tx in chipTxs) {
          if (tx.balanceAfter != walkBalance && toRecord.isNotEmpty) break;
          toRecord.add(tx);
          walkBalance = tx.balanceAfter - tx.amount;
          if (walkBalance == oldBalance) {
            reachedOldBalance = true;
            break;
          }
        }

        final candidates =
            reachedOldBalance ? toRecord.reversed.toList() : [chipTxs.first];
        for (final tx in candidates) {
          final absAmt = tx.amount.abs();
          final txUtc = tx.timestamp.toUtc();
          final alreadyExists = walletTxs.any((row) {
            return row.amount == absAmt &&
                row.createdAt.toUtc().difference(txUtc).inSeconds.abs() <= 90;
          });

          if (!alreadyExists) {
            await _ref.read(transactionsProvider.notifier).addTransaction(
                  walletId: matched.id,
                  currentWalletBalance: scanned.balance,
                  type: tx.amount > 0 ? 'income' : 'expense',
                  amount: absAmt,
                  note: _formatSyncedNote(tx),
                  createdAt: txUtc,
                );
            await _ref
                .read(walletsProvider.notifier)
                .adjustBalance(matched.id, scanned.balance);
            syncedCount++;
          }
        }
      } else if (delta != 0 && chipTxs.isEmpty) {
        await _ref.read(transactionsProvider.notifier).addTransaction(
              walletId: matched.id,
              currentWalletBalance: scanned.balance,
              type: delta > 0 ? 'income' : 'expense',
              amount: delta.abs(),
              note: delta > 0
                  ? '[Top Up NFC] ${matched.name}'
                  : '[NFC] Pengeluaran ${matched.name}',
            );
        await _ref
            .read(walletsProvider.notifier)
            .adjustBalance(matched.id, scanned.balance);
        syncedCount = 1;
      }

      if (syncedCount > 0) {
        return 'Tersinkron ke ${matched.name} (+$syncedCount mutasi dicatat)!';
      }
      if (delta != 0) {
        return 'Saldo ${matched.name} diperbarui di dompet utama!';
      }
      return 'Saldo ${matched.name} sudah sinkron!';
    } catch (_) {
      return null;
    }
  }

  String _formatSyncedNote(NfcTransactionItem tx) {
    final loc = (tx.location ?? '').trim();
    if (tx.amount > 0) {
      return '[Top Up NFC] ${loc.isNotEmpty ? loc : tx.title}';
    }
    if (tx.title == 'Jalan tol' ||
        loc.toLowerCase().contains('tol') ||
        loc.toLowerCase().contains('parkir')) {
      return '[Tol & Parkir] ${loc.isNotEmpty ? loc : 'Jalan tol'}';
    }
    if (tx.title == 'Transportasi' ||
        loc.toLowerCase().contains('transjakarta') ||
        loc.toLowerCase().contains('krl') ||
        loc.toLowerCase().contains('stasiun')) {
      return '[Transportasi] ${loc.isNotEmpty ? loc : 'Transportasi'}';
    }
    return '[NFC] ${loc.isNotEmpty ? loc : 'Pembayaran'}';
  }

  List<NfcTransactionItem> _applyAliases(List<NfcTransactionItem> list) =>
      _applyAliasesWith(list, state.terminalAliases);

  List<NfcTransactionItem> _applyAliasesWith(
    List<NfcTransactionItem> list,
    Map<String, String> aliases,
  ) {
    if (aliases.isEmpty) return list;
    return list.map((tx) {
      if (tx.terminalId != null && aliases.containsKey(tx.terminalId)) {
        return tx.copyWith(location: aliases[tx.terminalId]);
      }
      return tx;
    }).toList();
  }

  void _upsertCard(
    NfcCardInfo incoming, {
    String? overrideMessage,
    String? debugLog,
  }) {
    final aliasedChip = _applyAliases(incoming.chipTransactions);
    final existingIdx =
        state.cards.indexWhere((c) => c.cardNumber == incoming.cardNumber);
    final updatedList = [...state.cards];

    if (existingIdx == -1) {
      updatedList.insert(
        0,
        incoming.copyWith(
          chipTransactions: aliasedChip,
          savedTransactions: aliasedChip,
        ),
      );
      state = state.copyWith(
        cards: updatedList,
        selectedIndex: 0,
        isScanning: false,
        feedbackMessage: overrideMessage ??
            '${incoming.provider.displayName} berhasil dipindai!',
        lastDebugLog: debugLog ?? incoming.debugLog,
      );
      _persistLocalCache(cards: updatedList);
      return;
    }

    final oldCard = updatedList[existingIdx];
    final diff = incoming.balance - oldCard.balance;
    final mergedSaved = [...oldCard.savedTransactions];

    if (diff != 0) {
      mergedSaved.insert(
        0,
        NfcTransactionItem(
          id: 'diff_${DateTime.now().millisecondsSinceEpoch}',
          title: diff > 0 ? 'Top Up Terdeteksi' : 'Pembayaran Terdeteksi',
          amount: diff,
          balanceAfter: incoming.balance,
          timestamp: incoming.lastScannedAt,
          fromChip: false,
        ),
      );
    }

    updatedList[existingIdx] = incoming.copyWith(
      customLabel: oldCard.customLabel,
      chipTransactions:
          aliasedChip.isNotEmpty ? aliasedChip : oldCard.chipTransactions,
      savedTransactions: mergedSaved,
      debugLog: debugLog ?? incoming.debugLog ?? oldCard.debugLog,
    );

    state = state.copyWith(
      cards: updatedList,
      selectedIndex: existingIdx,
      isScanning: false,
      feedbackMessage: overrideMessage ??
          'Saldo ${updatedList[existingIdx].titleLabel} diperbarui!',
      lastDebugLog: debugLog ?? incoming.debugLog,
    );
    _persistLocalCache(cards: updatedList);
  }

  void selectCard(int index) {
    state = state.copyWith(selectedIndex: index);
  }

  void toggleHideBalance() {
    state = state.copyWith(hideBalance: !state.hideBalance);
  }

  void renameCard(String cardNumber, String newLabel) {
    final updated = state.cards.map((c) {
      if (c.cardNumber == cardNumber) {
        return c.copyWith(customLabel: newLabel);
      }
      return c;
    }).toList();
    state = state.copyWith(cards: updated);
    _persistLocalCache(cards: updated);
  }

  Future<void> _propagateLocationToMainTransactions({
    required NfcCardInfo card,
    required List<NfcTransactionItem> affectedTxs,
    required String newLocation,
  }) async {
    try {
      final allWallets = _ref.read(walletsProvider).valueOrNull ?? [];
      final matchedWallet = _findMatchingWallet(allWallets, card);
      if (matchedWallet == null) return;

      final allTxs = _ref.read(transactionsProvider).valueOrNull ?? [];
      final walletTxs =
          allTxs.where((t) => t.walletId == matchedWallet.id).toList();
      if (walletTxs.isEmpty) return;

      final walletMap = {for (final w in allWallets) w.id: w};
      final txNotifier = _ref.read(transactionsProvider.notifier);

      for (final nfcTx in affectedTxs) {
        final absAmt = nfcTx.amount.abs();
        final txUtc = nfcTx.timestamp.toUtc();
        for (final row in walletTxs) {
          final sameAmt = row.amount == absAmt;
          final closeTime =
              row.createdAt.toUtc().difference(txUtc).inSeconds.abs() <= 90;
          if (sameAmt && closeTime) {
            final updatedNote = _formatSyncedNote(
              nfcTx.copyWith(location: newLocation),
            );
            if (row.note != updatedNote) {
              await txNotifier.updateTransaction(
                oldTx: row,
                newWalletId: row.walletId,
                newType: row.type,
                newAmount: row.amount,
                newNote: updatedNote,
                newCreatedAt: row.createdAt,
                walletMap: walletMap,
              );
            }
          }
        }
      }
    } catch (_) {}
  }

  Future<void> updateTransactionDetails({
    required String cardNumber,
    required String txId,
    String? location,
    String? note,
  }) async {
    final nextAliases = Map<String, String>.from(state.terminalAliases);
    String? targetTerminalId;
    String targetCategory = 'Pembayaran';
    NfcCardInfo? targetCard;
    final affectedTxs = <NfcTransactionItem>[];

    final updatedCards = state.cards.map((card) {
      NfcTransactionItem patchTx(NfcTransactionItem tx) {
        if (card.cardNumber == cardNumber && tx.id == txId) {
          targetCard = card;
          if (location != null && tx.terminalId != null) {
            targetTerminalId = tx.terminalId;
            targetCategory = tx.title;
            nextAliases[tx.terminalId!] = location;
          }
          final updatedItem = tx.copyWith(
            location: location ?? tx.location,
            note: note ?? tx.note,
          );
          affectedTxs.add(updatedItem);
          return updatedItem;
        }
        return tx;
      }

      var chip = card.chipTransactions.map(patchTx).toList();
      var saved = card.savedTransactions.map(patchTx).toList();

      if (targetTerminalId != null && location != null) {
        chip = chip.map((t) {
          if (t.terminalId == targetTerminalId) {
            final updatedItem = t.copyWith(location: location);
            if (!affectedTxs.any((a) => a.id == updatedItem.id)) {
              affectedTxs.add(updatedItem);
            }
            return updatedItem;
          }
          return t;
        }).toList();
        saved = saved
            .map((t) => t.terminalId == targetTerminalId
                ? t.copyWith(location: location)
                : t)
            .toList();
      }

      return card.copyWith(chipTransactions: chip, savedTransactions: saved);
    }).toList();

    state = state.copyWith(cards: updatedCards, terminalAliases: nextAliases);
    await _persistLocalCache(cards: updatedCards, aliases: nextAliases);

    if (location != null && location.trim().isNotEmpty && targetCard != null) {
      await _propagateLocationToMainTransactions(
        card: targetCard!,
        affectedTxs: affectedTxs,
        newLocation: location.trim(),
      );
    }

    if (targetTerminalId != null &&
        location != null &&
        location.trim().isNotEmpty) {
      await _saveTerminalAliasRemote(
        targetTerminalId!,
        location.trim(),
        targetCategory,
      );
    }
  }

  @override
  void dispose() {
    _reader.stopScan();
    super.dispose();
  }
}

final nfcCardReaderServiceProvider = Provider<NfcCardReaderService>(
  (ref) => NfcCardReaderService(),
);

final nfcProvider = StateNotifierProvider<NfcNotifier, NfcState>(
  (ref) => NfcNotifier(ref.watch(nfcCardReaderServiceProvider), ref),
);