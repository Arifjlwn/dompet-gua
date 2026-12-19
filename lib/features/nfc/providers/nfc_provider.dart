import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/nfc_card_models.dart';
import '../repositories/nfc_terminal_repository.dart';
import '../services/nfc_card_reader_service.dart';
import '../services/nfc_wallet_sync_service.dart';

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
  final Map<String, String> cardWalletMap;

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
    this.cardWalletMap = const {},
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
    Map<String, String>? cardWalletMap,
  }) {
    return NfcState(
      cards: cards ?? this.cards,
      selectedIndex: selectedIndex ?? this.selectedIndex,
      isScanning: isScanning ?? this.isScanning,
      hideBalance: hideBalance ?? this.hideBalance,
      deepDumpMode: deepDumpMode ?? this.deepDumpMode,
      customApduInput: customApduInput ?? this.customApduInput,
      feedbackMessage: clearFeedback
          ? null
          : (feedbackMessage ?? this.feedbackMessage),
      lastDebugLog: lastDebugLog ?? this.lastDebugLog,
      terminalAliases: terminalAliases ?? this.terminalAliases,
      cardWalletMap: cardWalletMap ?? this.cardWalletMap,
    );
  }
}

class NfcNotifier extends StateNotifier<NfcState> {
  final NfcCardReaderService _reader;
  final NfcTerminalRepository _terminalRepo;
  final NfcWalletSyncService _walletSync;

  NfcNotifier(this._reader, this._terminalRepo, this._walletSync)
    : super(const NfcState()) {
    _bootstrapLocalAndCloud();
  }

  void setDeepDumpMode(bool enabled) {
    state = state.copyWith(deepDumpMode: enabled);
  }

  void setCustomApduInput(String value) {
    state = state.copyWith(customApduInput: value);
  }

  Future<void> _bootstrapLocalAndCloud() async {
    final cached = await _terminalRepo.loadLocalCache();
    if (mounted) {
      state = state.copyWith(
        terminalAliases: {...cached.aliases, ...state.terminalAliases},
        cardWalletMap: {...cached.cardWalletMap, ...state.cardWalletMap},
        cards: cached.cards.isNotEmpty ? cached.cards : state.cards,
      );
    }
    await _loadTerminalDirectory();
  }

  Future<void> _bindCardToWallet(String cardNumber, String walletId) async {
    final key = NfcTerminalRepository.normalizeCardKey(cardNumber);
    if (key.isEmpty || state.cardWalletMap[key] == walletId) return;
    final nextMap = {...state.cardWalletMap, key: walletId};
    if (mounted) {
      state = state.copyWith(cardWalletMap: nextMap);
    }
    await _terminalRepo.persistLocalCache(cardWalletMap: nextMap);
  }

  Future<void> refreshTerminalDirectory() =>
      _loadTerminalDirectory(replaceLocal: true);

  Future<void> _loadTerminalDirectory({bool replaceLocal = false}) async {
    final loaded = await _terminalRepo.fetchRemoteDirectory();
    if (loaded == null || !mounted) return;
    if (!replaceLocal && loaded.isEmpty) return;

    final merged = replaceLocal
        ? loaded
        : {...state.terminalAliases, ...loaded};
    final refreshedCards = state.cards
        .map(
          (c) => c.copyWith(
            chipTransactions: _terminalRepo.applyAliases(
              c.chipTransactions,
              merged,
            ),
            savedTransactions: _terminalRepo.applyAliases(
              c.savedTransactions,
              merged,
            ),
          ),
        )
        .toList();
    state = state.copyWith(terminalAliases: merged, cards: refreshedCards);
    await _terminalRepo.persistLocalCache(
      cards: refreshedCards,
      aliases: merged,
    );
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
          final aliasedChip = _terminalRepo.applyAliases(
            scanned.chipTransactions,
            state.terminalAliases,
          );
          final syncSummary = await _walletSync.syncScannedCardToWallets(
            scanned: scanned,
            chipTxs: aliasedChip,
            cardWalletMap: state.cardWalletMap,
            existingCards: state.cards,
            onBindWallet: _bindCardToWallet,
          );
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
    final aliasedChip = _terminalRepo.applyAliases(
      active.chipTransactions,
      state.terminalAliases,
    );
    final summary = await _walletSync.syncScannedCardToWallets(
      scanned: active,
      chipTxs: aliasedChip,
      cardWalletMap: state.cardWalletMap,
      existingCards: state.cards,
      onBindWallet: _bindCardToWallet,
    );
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

  void _upsertCard(
    NfcCardInfo incoming, {
    String? overrideMessage,
    String? debugLog,
  }) {
    final aliasedChip = _terminalRepo.applyAliases(
      incoming.chipTransactions,
      state.terminalAliases,
    );
    final incomingKey = NfcTerminalRepository.normalizeCardKey(
      incoming.cardNumber,
    );
    final existingIdx = state.cards.indexWhere(
      (c) =>
          NfcTerminalRepository.normalizeCardKey(c.cardNumber) == incomingKey,
    );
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
        feedbackMessage:
            overrideMessage ??
            '${incoming.provider.displayName} berhasil dipindai!',
        lastDebugLog: debugLog ?? incoming.debugLog,
      );
      _terminalRepo.persistLocalCache(cards: updatedList);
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
      chipTransactions: aliasedChip.isNotEmpty
          ? aliasedChip
          : oldCard.chipTransactions,
      savedTransactions: mergedSaved,
      debugLog: debugLog ?? incoming.debugLog ?? oldCard.debugLog,
    );

    state = state.copyWith(
      cards: updatedList,
      selectedIndex: existingIdx,
      isScanning: false,
      feedbackMessage:
          overrideMessage ??
          'Saldo ${updatedList[existingIdx].titleLabel} diperbarui!',
      lastDebugLog: debugLog ?? incoming.debugLog,
    );
    _terminalRepo.persistLocalCache(cards: updatedList);
  }

  void selectCard(int index) {
    state = state.copyWith(selectedIndex: index);
  }

  void toggleHideBalance() {
    state = state.copyWith(hideBalance: !state.hideBalance);
  }

  void renameCard(String cardNumber, String newLabel) {
    final targetKey = NfcTerminalRepository.normalizeCardKey(cardNumber);
    final updated = state.cards.map((c) {
      if (NfcTerminalRepository.normalizeCardKey(c.cardNumber) == targetKey) {
        return c.copyWith(customLabel: newLabel);
      }
      return c;
    }).toList();
    state = state.copyWith(cards: updated);
    _terminalRepo.persistLocalCache(cards: updated);
  }

  Future<void> updateTransactionDetails({
    required String cardNumber,
    required String txId,
    String? location,
    String? note,
  }) async {
    final targetKey = NfcTerminalRepository.normalizeCardKey(cardNumber);
    final nextAliases = Map<String, String>.from(state.terminalAliases);
    String? targetTerminalId;
    String targetCategory = 'Pembayaran';
    NfcCardInfo? targetCard;
    final affectedTxs = <NfcTransactionItem>[];

    final updatedCards = state.cards.map((card) {
      NfcTransactionItem patchTx(NfcTransactionItem tx) {
        if (NfcTerminalRepository.normalizeCardKey(card.cardNumber) ==
                targetKey &&
            tx.id == txId) {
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
            .map(
              (t) => t.terminalId == targetTerminalId
                  ? t.copyWith(location: location)
                  : t,
            )
            .toList();
      }

      return card.copyWith(chipTransactions: chip, savedTransactions: saved);
    }).toList();

    state = state.copyWith(cards: updatedCards, terminalAliases: nextAliases);
    await _terminalRepo.persistLocalCache(
      cards: updatedCards,
      aliases: nextAliases,
    );

    if (location != null && location.trim().isNotEmpty && targetCard != null) {
      await _walletSync.propagateLocationToMainTransactions(
        card: targetCard!,
        affectedTxs: affectedTxs,
        newLocation: location.trim(),
        cardWalletMap: state.cardWalletMap,
        existingCards: updatedCards,
      );
    }

    if (targetTerminalId != null &&
        location != null &&
        location.trim().isNotEmpty) {
      await _terminalRepo.saveAliasRemote(
        terminalId: targetTerminalId!,
        label: location.trim(),
        category: targetCategory,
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

final nfcTerminalRepositoryProvider = Provider<NfcTerminalRepository>(
  (ref) => NfcTerminalRepository(),
);

final nfcWalletSyncServiceProvider = Provider<NfcWalletSyncService>(
  (ref) => NfcWalletSyncService(ref),
);

final nfcProvider = StateNotifierProvider<NfcNotifier, NfcState>(
  (ref) => NfcNotifier(
    ref.watch(nfcCardReaderServiceProvider),
    ref.watch(nfcTerminalRepositoryProvider),
    ref.watch(nfcWalletSyncServiceProvider),
  ),
);
