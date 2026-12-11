import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/nfc_card_models.dart';
import '../services/nfc_card_reader_service.dart';

class NfcState {
  final List<NfcCardInfo> cards;
  final int selectedIndex;
  final bool isScanning;
  final bool hideBalance;
  final String? feedbackMessage;

  const NfcState({
    this.cards = const [],
    this.selectedIndex = 0,
    this.isScanning = false,
    this.hideBalance = false,
    this.feedbackMessage,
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
  }) {
    return NfcState(
      cards: cards ?? this.cards,
      selectedIndex: selectedIndex ?? this.selectedIndex,
      isScanning: isScanning ?? this.isScanning,
      hideBalance: hideBalance ?? this.hideBalance,
      feedbackMessage: clearFeedback ? null : (feedbackMessage ?? this.feedbackMessage),
    );
  }
}

class NfcNotifier extends StateNotifier<NfcState> {
  final NfcCardReaderService _reader;

  NfcNotifier(this._reader) : super(const NfcState());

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
      onCardRead: (scanned) {
        _upsertCard(scanned);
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

  void _upsertCard(NfcCardInfo incoming) {
    final existingIdx = state.cards.indexWhere((c) => c.cardNumber == incoming.cardNumber);
    final updatedList = [...state.cards];

    if (existingIdx == -1) {
      updatedList.insert(0, incoming.copyWith(savedTransactions: incoming.chipTransactions));
      state = state.copyWith(
        cards: updatedList,
        selectedIndex: 0,
        isScanning: false,
        feedbackMessage: '${incoming.provider.displayName} berhasil dipindai!',
      );
      return;
    }

    final oldCard = updatedList[existingIdx];
    final diff = incoming.balance - oldCard.balance;
    final mergedSaved = [...oldCard.savedTransactions];

    // Smart Diff: catat selisih saldo otomatis jika ada perubahan sejak scan terakhir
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
      chipTransactions: incoming.chipTransactions.isNotEmpty
          ? incoming.chipTransactions
          : oldCard.chipTransactions,
      savedTransactions: mergedSaved,
      debugLog: incoming.debugLog ?? oldCard.debugLog,
    );

    state = state.copyWith(
      cards: updatedList,
      selectedIndex: existingIdx,
      isScanning: false,
      feedbackMessage: 'Saldo ${updatedList[existingIdx].titleLabel} diperbarui!',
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
  (ref) => NfcNotifier(ref.watch(nfcCardReaderServiceProvider)),
);