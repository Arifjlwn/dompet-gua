import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../models/nfc_card_models.dart';
import '../services/nfc_card_reader_service.dart';

class NfcState {
  final List<NfcCardInfo> cards;
  final int selectedIndex;
  final bool isScanning;
  final bool hideBalance;
  final String? feedbackMessage;
  final Map<String, String> terminalAliases;

  const NfcState({
    this.cards = const [],
    this.selectedIndex = 0,
    this.isScanning = false,
    this.hideBalance = false,
    this.feedbackMessage,
    this.terminalAliases = const {},
  });

  NfcCardInfo? get activeCard =>
      cards.isEmpty ? null : cards[selectedIndex.clamp(0, cards.length - 1)];

  NfcState copyWith({
    List<NfcCardInfo>? cards,
    int? selectedIndex,
    bool? isScanning,
    bool? hideBalance,
    String? feedbackMessage,
    bool clearFeedback = false,
    Map<String, String>? terminalAliases,
  }) {
    return NfcState(
      cards: cards ?? this.cards,
      selectedIndex: selectedIndex ?? this.selectedIndex,
      isScanning: isScanning ?? this.isScanning,
      hideBalance: hideBalance ?? this.hideBalance,
      feedbackMessage: clearFeedback ? null : (feedbackMessage ?? this.feedbackMessage),
      terminalAliases: terminalAliases ?? this.terminalAliases,
    );
  }
}

class NfcNotifier extends StateNotifier<NfcState> {
  final NfcCardReaderService _reader;
  final Ref _ref;

  NfcNotifier(this._reader, this._ref) : super(const NfcState()) {
    _loadTerminalDirectory();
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
                  chipTransactions: _applyAliasesWith(c.chipTransactions, merged),
                  savedTransactions: _applyAliasesWith(c.savedTransactions, merged),
                ))
            .toList();
        state = state.copyWith(terminalAliases: merged, cards: refreshedCards);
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

    state = state.copyWith(
      isScanning: true,
      feedbackMessage: 'Tempelkan kartu e-Money / Flazz / TapCash ke belakang HP...',
    );

    await _reader.startScan(
      onCardRead: (scanned) async {
        await _loadTerminalDirectory();
        final aliasedChip = _applyAliases(scanned.chipTransactions);
        final syncSummary = await _syncScannedCardToSupabase(scanned, aliasedChip);
        _upsertCard(scanned, overrideMessage: syncSummary);
      },
      onError: (msg) {
        state = state.copyWith(isScanning: false, feedbackMessage: msg);
      },
    );
  }

  void simulateTap(EWalletCardProvider provider) {
    final simulated = _reader.createSimulatedCard(provider);
    _upsertCard(simulated);
  }

  Future<String?> _syncScannedCardToSupabase(
    NfcCardInfo scanned,
    List<NfcTransactionItem> chipTxs,
  ) async {
    try {
      final client = Supabase.instance.client;
      final res = await client
          .from('wallets')
          .select()
          .eq('is_archived', false)
          .eq('wallet_type', 'nfc_card');

      final nfcWallets = [
        for (final e in res as List) Map<String, dynamic>.from(e as Map),
      ];
      final digits = scanned.cardNumber.replaceAll(RegExp(r'[^0-9]'), '');
      final last4 = digits.length >= 4 ? digits.substring(digits.length - 4) : '';
      final providerLower = scanned.provider.displayName.toLowerCase();

      Map<String, dynamic>? matched;
      for (final w in nfcWallets) {
        final nameLower = ((w['name'] as String?) ?? '').toLowerCase();
        if (last4.isNotEmpty && nameLower.contains(last4)) {
          matched = w;
          break;
        }
      }
      if (matched == null) {
        for (final w in nfcWallets) {
          final nameLower = ((w['name'] as String?) ?? '').toLowerCase();
          if (nameLower.contains(providerLower) ||
              (providerLower.contains('mandiri') &&
                  (nameLower.contains('emoney') || nameLower.contains('e-money'))) ||
              (providerLower.contains('flazz') && nameLower.contains('flazz')) ||
              (providerLower.contains('tapcash') && nameLower.contains('tapcash')) ||
              (providerLower.contains('brizzi') && nameLower.contains('brizzi'))) {
            matched = w;
            break;
          }
        }
      }
      if (matched == null && nfcWallets.length == 1) {
        matched = nfcWallets.first;
      }

      if (matched == null) {
        final cardLabel = last4.isNotEmpty
            ? '${scanned.provider.displayName} ($last4)'
            : scanned.provider.displayName;
        await client.from('wallets').insert({
          'name': cardLabel,
          'wallet_type': 'nfc_card',
          'balance': scanned.balance,
        });
        _ref.invalidate(walletsProvider);
        return 'Kartu baru "$cardLabel" otomatis ditambahkan ke dompet!';
      }

      final walletId = matched['id'] as String;
      final walletName = (matched['name'] as String?) ?? scanned.provider.displayName;
      final oldBalance = (matched['balance'] as num).toInt();
      final delta = scanned.balance - oldBalance;

      if (delta != 0) {
        await client.from('wallets').update({
          'balance': scanned.balance,
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('id', walletId);
      }

      final existingRows = await client
          .from('transactions')
          .select('amount, created_at')
          .eq('wallet_id', walletId)
          .order('created_at', ascending: false)
          .limit(30);

      final existingTxs = [
        for (final e in existingRows as List) Map<String, dynamic>.from(e as Map),
      ];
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

        final candidates = reachedOldBalance ? toRecord.reversed.toList() : [chipTxs.first];
        for (final tx in candidates) {
          final absAmt = tx.amount.abs();
          final txUtc = tx.timestamp.toUtc();
          final alreadyExists = existingTxs.any((row) {
            final rowAmt = (row['amount'] as num).toInt();
            final rowTime = DateTime.parse(row['created_at'] as String).toUtc();
            return rowAmt == absAmt && rowTime.difference(txUtc).inSeconds.abs() <= 90;
          });

          if (!alreadyExists) {
            await client.from('transactions').insert({
              'wallet_id': walletId,
              'type': tx.amount > 0 ? 'income' : 'expense',
              'amount': absAmt,
              'note': _formatSyncedNote(tx),
              'created_at': txUtc.toIso8601String(),
            });
            syncedCount++;
          }
        }
      } else if (delta != 0 && chipTxs.isEmpty) {
        await client.from('transactions').insert({
          'wallet_id': walletId,
          'type': delta > 0 ? 'income' : 'expense',
          'amount': delta.abs(),
          'note': delta > 0
              ? '[Top Up NFC] $walletName'
              : '[NFC] Pengeluaran $walletName',
        });
        syncedCount = 1;
      }

      if (delta != 0 || syncedCount > 0) {
        _ref.invalidate(walletsProvider);
        _ref.invalidate(transactionsProvider);
      }

      if (syncedCount > 0) {
        return 'Tersinkron ke $walletName (+$syncedCount mutasi dicatat)!';
      }
      if (delta != 0) {
        return 'Saldo $walletName diperbarui di dompet utama!';
      }
      return 'Saldo $walletName sudah sinkron!';
    } catch (_) {
      return null;
    }
  }

  String _formatSyncedNote(NfcTransactionItem tx) {
    final loc = (tx.location ?? '').trim();
    if (tx.amount > 0) {
      return '[Top Up NFC] ${loc.isNotEmpty ? loc : tx.title}';
    }
    if (tx.title == 'Jalan tol') {
      return '[Tol & Parkir] ${loc.isNotEmpty ? loc : 'Jalan tol'}';
    }
    if (tx.title == 'Transportasi') {
      return '[Transportasi] ${loc.isNotEmpty ? loc : 'Transportasi'}';
    }
    return '[NFC] ${loc.isNotEmpty ? loc : 'Pembayaran e-Money'}';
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

  void _upsertCard(NfcCardInfo incoming, {String? overrideMessage}) {
    final aliasedChip = _applyAliases(incoming.chipTransactions);
    final existingIdx = state.cards.indexWhere((c) => c.cardNumber == incoming.cardNumber);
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
        feedbackMessage: overrideMessage ?? '${incoming.provider.displayName} berhasil dipindai!',
      );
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
      chipTransactions: aliasedChip.isNotEmpty ? aliasedChip : oldCard.chipTransactions,
      savedTransactions: mergedSaved,
      debugLog: incoming.debugLog ?? oldCard.debugLog,
    );

    state = state.copyWith(
      cards: updatedList,
      selectedIndex: existingIdx,
      isScanning: false,
      feedbackMessage:
          overrideMessage ?? 'Saldo ${updatedList[existingIdx].titleLabel} diperbarui!',
    );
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
  }

  void updateTransactionDetails({
    required String cardNumber,
    required String txId,
    String? location,
    String? note,
  }) {
    final nextAliases = Map<String, String>.from(state.terminalAliases);
    String? targetTerminalId;
    String targetCategory = 'Pembayaran';

    final updatedCards = state.cards.map((card) {
      if (card.cardNumber != cardNumber) return card;

      NfcTransactionItem patchTx(NfcTransactionItem tx) {
        if (tx.id == txId) {
          if (location != null && tx.terminalId != null) {
            targetTerminalId = tx.terminalId;
            targetCategory = tx.title;
            nextAliases[tx.terminalId!] = location;
          }
          return tx.copyWith(
            location: location ?? tx.location,
            note: note ?? tx.note,
          );
        }
        return tx;
      }

      var chip = card.chipTransactions.map(patchTx).toList();
      var saved = card.savedTransactions.map(patchTx).toList();

      if (targetTerminalId != null && location != null) {
        chip = chip
            .map((t) => t.terminalId == targetTerminalId ? t.copyWith(location: location) : t)
            .toList();
        saved = saved
            .map((t) => t.terminalId == targetTerminalId ? t.copyWith(location: location) : t)
            .toList();
      }

      return card.copyWith(chipTransactions: chip, savedTransactions: saved);
    }).toList();

    state = state.copyWith(cards: updatedCards, terminalAliases: nextAliases);

    if (targetTerminalId != null && location != null && location.trim().isNotEmpty) {
      _saveTerminalAliasRemote(targetTerminalId!, location.trim(), targetCategory);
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