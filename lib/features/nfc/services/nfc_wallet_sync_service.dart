import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../transactions/providers/transaction_provider.dart';
import '../../wallets/models/wallet_model.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../models/nfc_card_models.dart';
import '../repositories/nfc_terminal_repository.dart';

class NfcWalletSyncService {
  static const int _maxReasonableCardBalance = 2000000;
  static final Set<String> _inFlightCards = <String>{};

  final Ref _ref;

  const NfcWalletSyncService(this._ref);

  String cardSuffix(String raw) {
    final clean = NfcTerminalRepository.normalizeCardKey(raw).toUpperCase();
    if (clean.length < 4) return clean;
    return clean.substring(clean.length - 4);
  }

  String? extractCardTag(String walletName) {
    final trimmed = walletName.trim();
    final parenMatch = RegExp(r'\(([0-9A-Fa-f]{4})\)\s*$').firstMatch(trimmed);
    if (parenMatch != null) return parenMatch.group(1)!.toUpperCase();

    final numTokenMatch = RegExp(r'(?:^|[\s•\-])(\d{4})$').firstMatch(trimmed);
    if (numTokenMatch != null) return numTokenMatch.group(1)!;

    return null;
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

  bool _matchesProviderName(String nameLower, EWalletCardProvider provider) {
    final providerLower = provider.displayName.toLowerCase();
    if (nameLower.contains(providerLower)) return true;
    switch (provider) {
      case EWalletCardProvider.mandiriEmoney:
        return nameLower.contains('emoney') || nameLower.contains('e-money');
      case EWalletCardProvider.bcaFlazz:
        return nameLower.contains('flazz');
      case EWalletCardProvider.bniTapCash:
        return nameLower.contains('tapcash') || nameLower.contains('tap cash');
      case EWalletCardProvider.briBrizzi:
        return nameLower.contains('brizzi');
      case EWalletCardProvider.kmtKrl:
        return nameLower.contains('kmt') || nameLower.contains('commuter');
      case EWalletCardProvider.jakLingko:
        return nameLower.contains('jaklingko') ||
            nameLower.contains('jak lingko');
      case EWalletCardProvider.unknown:
        return false;
    }
  }

  WalletModel? findMatchingWallet({
    required List<WalletModel> allWallets,
    required NfcCardInfo scanned,
    required Map<String, String> cardWalletMap,
    required List<NfcCardInfo> existingCards,
  }) {
    final nfcWallets = allWallets
        .where((w) => w.walletType == 'nfc_card')
        .toList();
    if (nfcWallets.isEmpty) return null;

    final cardKey = NfcTerminalRepository.normalizeCardKey(
      scanned.cardNumber,
    ).toUpperCase();
    final suffix = cardSuffix(scanned.cardNumber);

    // 1. Mapping permanen nomor kartu -> walletId
    final mappedWalletId = cardWalletMap[cardKey];
    if (mappedWalletId != null) {
      for (final w in nfcWallets) {
        if (w.id == mappedWalletId) return w;
      }
    }

    final claimedByOtherCard = <String>{
      for (final entry in cardWalletMap.entries)
        if (entry.key.toUpperCase() != cardKey) entry.value,
    };

    // 2. Cocokkan berdasarkan 4 karakter terakhir pada nama dompet (lintas provider dicegah)
    if (suffix.isNotEmpty) {
      for (final w in nfcWallets) {
        if (claimedByOtherCard.contains(w.id)) continue;
        if (_belongsToOtherProvider(w.name.toLowerCase(), scanned.provider)) {
          continue;
        }
        final existingTag = extractCardTag(w.name);
        if (existingTag == suffix || w.name.toUpperCase().contains(suffix)) {
          return w;
        }
      }
    }

    final hasOtherCardSameProvider = existingCards.any(
      (c) =>
          c.provider == scanned.provider &&
          NfcTerminalRepository.normalizeCardKey(c.cardNumber).toUpperCase() !=
              cardKey,
    );

    // 3. Migrasi dompet NFC lama yang belum punya akhiran 4 digit
    if (!hasOtherCardSameProvider) {
      for (final w in nfcWallets) {
        if (claimedByOtherCard.contains(w.id)) continue;
        final existingTag = extractCardTag(w.name);
        if (existingTag != null && existingTag != suffix) continue;
        if (_matchesProviderName(w.name.toLowerCase(), scanned.provider)) {
          return w;
        }
      }

      if (nfcWallets.length == 1 &&
          !claimedByOtherCard.contains(nfcWallets.first.id)) {
        final only = nfcWallets.first;
        final existingTag = extractCardTag(only.name);
        if ((existingTag == null || existingTag == suffix) &&
            !_belongsToOtherProvider(
              only.name.toLowerCase(),
              scanned.provider,
            )) {
          return only;
        }
      }
    }

    return null;
  }

  Future<String?> syncScannedCardToWallets({
    required NfcCardInfo scanned,
    required List<NfcTransactionItem> chipTxs,
    required Map<String, String> cardWalletMap,
    required List<NfcCardInfo> existingCards,
    required Future<void> Function(String cardNumber, String walletId)
    onBindWallet,
  }) async {
    // Tolak hasil baca chip tidak wajar (mis. misread byte seperti 0x440000 = Rp 4.456.448)
    if (scanned.balance < 0 || scanned.balance > _maxReasonableCardBalance) {
      return 'Saldo kartu terbaca tidak wajar (Rp ${scanned.balance}). Coba tempel ulang kartu.';
    }

    final normalizedKey = NfcTerminalRepository.normalizeCardKey(
      scanned.cardNumber,
    ).toUpperCase();
    final lockKey = normalizedKey.isNotEmpty
        ? normalizedKey
        : '${scanned.provider.name}:${cardSuffix(scanned.cardNumber)}';

    // Single-flight lock: cegah tap beruntun bikin dompet duplikat
    if (!_inFlightCards.add(lockKey)) return null;

    try {
      // Pastikan walletsProvider sudah ter-load sebelum memutuskan bikin dompet baru
      final List<WalletModel> allWallets;
      final cachedWallets = _ref.read(walletsProvider).valueOrNull;
      if (cachedWallets != null) {
        allWallets = cachedWallets;
      } else {
        try {
          allWallets = await _ref.read(walletsProvider.future);
        } catch (_) {
          return 'Gagal memuat daftar dompet, sinkronisasi kartu ditunda.';
        }
      }

      final suffix = cardSuffix(scanned.cardNumber);
      final matched = findMatchingWallet(
        allWallets: allWallets,
        scanned: scanned,
        cardWalletMap: cardWalletMap,
        existingCards: existingCards,
      );

      if (matched == null) {
        final cardLabel = suffix.isNotEmpty
            ? '${scanned.provider.displayName} ($suffix)'
            : scanned.provider.displayName;
        final newWalletId = await _ref
            .read(walletsProvider.notifier)
            .addWallet(
              name: cardLabel,
              type: 'nfc_card',
              balance: scanned.balance,
            );
        await onBindWallet(scanned.cardNumber, newWalletId);
        return 'Kartu baru "$cardLabel" otomatis ditambahkan ke dompet!';
      }

      await onBindWallet(scanned.cardNumber, matched.id);

      var displayWalletName = matched.name;
      final oldBalance = matched.balance;
      final delta = scanned.balance - oldBalance;

      if (extractCardTag(matched.name) == null && suffix.isNotEmpty) {
        displayWalletName = '${matched.name} ($suffix)';
        await _ref
            .read(walletsProvider.notifier)
            .editWallet(
              id: matched.id,
              name: displayWalletName,
              type: matched.walletType,
              balance: scanned.balance,
              creditLimit: matched.creditLimit,
              dueDay: matched.dueDay,
            );
      } else if (delta != 0) {
        await _ref
            .read(walletsProvider.notifier)
            .adjustBalance(matched.id, scanned.balance);
      }

      List<dynamic> existingTxs;
      final cachedTxs = _ref.read(transactionsProvider).valueOrNull;
      if (cachedTxs != null) {
        existingTxs = cachedTxs;
      } else {
        try {
          existingTxs = await _ref.read(transactionsProvider.future);
        } catch (_) {
          existingTxs = const [];
        }
      }

      final walletTxs = existingTxs
          .where((t) => t.walletId == matched.id)
          .toList();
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

        final candidates = reachedOldBalance
            ? toRecord.reversed.toList()
            : [chipTxs.first];
        for (final tx in candidates) {
          final absAmt = tx.amount.abs();
          final txUtc = tx.timestamp.toUtc();
          final alreadyExists = walletTxs.any((row) {
            return row.amount == absAmt &&
                row.createdAt.toUtc().difference(txUtc).inSeconds.abs() <= 90;
          });

          if (!alreadyExists) {
            await _ref
                .read(transactionsProvider.notifier)
                .addTransaction(
                  walletId: matched.id,
                  currentWalletBalance: scanned.balance,
                  type: tx.amount > 0 ? 'income' : 'expense',
                  amount: absAmt,
                  note: formatSyncedNote(tx),
                  createdAt: txUtc,
                  overrideNextBalance: scanned.balance,
                );
            syncedCount++;
          }
        }
      } else if (delta != 0 && chipTxs.isEmpty) {
        await _ref
            .read(transactionsProvider.notifier)
            .addTransaction(
              walletId: matched.id,
              currentWalletBalance: scanned.balance,
              type: delta > 0 ? 'income' : 'expense',
              amount: delta.abs(),
              note: delta > 0
                  ? '[Top Up NFC] $displayWalletName'
                  : '[NFC] Pengeluaran $displayWalletName',
              overrideNextBalance: scanned.balance,
            );
        syncedCount = 1;
      }

      if (syncedCount > 0) {
        return 'Tersinkron ke $displayWalletName (+$syncedCount mutasi dicatat)!';
      }
      if (delta != 0) {
        return 'Saldo $displayWalletName diperbarui di dompet utama!';
      }
      return 'Saldo $displayWalletName sudah sinkron!';
    } catch (_) {
      return null;
    } finally {
      _inFlightCards.remove(lockKey);
    }
  }

  String formatSyncedNote(NfcTransactionItem tx) {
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

  Future<void> propagateLocationToMainTransactions({
    required NfcCardInfo card,
    required List<NfcTransactionItem> affectedTxs,
    required String newLocation,
    required Map<String, String> cardWalletMap,
    required List<NfcCardInfo> existingCards,
  }) async {
    try {
      final allWallets = _ref.read(walletsProvider).valueOrNull ?? [];
      final matchedWallet = findMatchingWallet(
        allWallets: allWallets,
        scanned: card,
        cardWalletMap: cardWalletMap,
        existingCards: existingCards,
      );
      if (matchedWallet == null) return;

      final allTxs = _ref.read(transactionsProvider).valueOrNull ?? [];
      final walletTxs = allTxs
          .where((t) => t.walletId == matchedWallet.id)
          .toList();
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
            final updatedNote = formatSyncedNote(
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
}
