import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/offline_sync_provider.dart';
import '../../../core/providers/user_prefs_provider.dart';
import '../../../core/services/bill_notification_service.dart';
import '../../../core/services/offline_sync_service.dart';
import '../../settings/providers/settings_provider.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../wallets/models/wallet_model.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../models/installment_model.dart';
import '../repositories/installment_repository.dart';

final installmentRepositoryProvider = Provider((_) => InstallmentRepository());

final installmentsProvider =
    AsyncNotifierProvider<InstallmentsNotifier, ScheduleList>(
      InstallmentsNotifier.new,
    );

class InstallmentsNotifier extends AsyncNotifier<ScheduleList> {
  static const int _maxSafeMoney = 90000000000000;

  void _rescheduleNotifications(ScheduleList schedules) {
    final daysBefore =
        ref.read(settingsProvider).valueOrNull?.reminderDaysBefore ?? 3;
    final lang = ref.read(userPrefsProvider).languageCode;
    BillNotificationService.syncBillReminders(
      schedules: schedules,
      reminderDaysBefore: daysBefore,
      languageCode: lang,
    );
  }

  @override
  Future<ScheduleList> build() async {
    final repo = ref.read(installmentRepositoryProvider);
    if (await repo.hasLocalCache()) {
      final cached = await repo.readCachedSchedules();
      _rescheduleNotifications(cached);
      if (!OfflineSyncService.isLocalOnly) {
        _syncSilently();
      }
      return cached;
    }
    final fresh = await repo.fetchSchedules();
    _rescheduleNotifications(fresh);
    return fresh;
  }

  Future<void> _syncSilently() async {
    try {
      final fresh = await ref
          .read(installmentRepositoryProvider)
          .fetchSchedules();
      state = AsyncData(fresh);
      _rescheduleNotifications(fresh);
      ref.read(offlineSyncProvider.notifier).refreshCount();
    } catch (_) {}
  }

  Future<void> addInstallment({
    required String title,
    required int monthlyAmount,
    required int tenor,
    required int dueDay,
    bool startNextMonth = false,
    int startInstallmentNo = 1,
    int? totalTenorOverride,
  }) async {
    final repo = ref.read(installmentRepositoryProvider);
    await repo.createContractWithSchedules(
      title: title,
      monthlyAmount: monthlyAmount,
      tenor: tenor,
      dueDay: dueDay,
      startNextMonth: startNextMonth,
      startInstallmentNo: startInstallmentNo,
      totalTenorOverride: totalTenorOverride,
    );
    final updated = await repo.readCachedSchedules();
    state = AsyncData(updated);
    _rescheduleNotifications(updated);
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }

  /// Menambah cicilan custom / sedang berjalan.
  /// Jika [creditLimitWallet] diisi, sisa limit dipotong tanpa membuat mutasi baru.
  Future<void> addCustomInstallment({
    required String title,
    required List<int> monthlyAmounts,
    required int dueDay,
    bool startNextMonth = false,
    int startInstallmentNo = 1,
    int? totalTenorOverride,
    WalletModel? creditLimitWallet,
    int? limitUsedAmount,
  }) async {
    final repo = ref.read(installmentRepositoryProvider);
    await repo.createCustomSchedulesContract(
      title: title,
      monthlyAmounts: monthlyAmounts,
      dueDay: dueDay,
      startNextMonth: startNextMonth,
      startInstallmentNo: startInstallmentNo,
      totalTenorOverride: totalTenorOverride,
    );

    if (creditLimitWallet != null) {
      final totalSchedule = monthlyAmounts.fold<int>(
        0,
        (sum, amt) => sum + amt,
      );
      final used = (limitUsedAmount != null && limitUsedAmount > 0)
          ? limitUsedAmount
          : totalSchedule;
      if (used > 0) {
        final wallets = ref.read(walletsProvider).valueOrNull ?? [];
        final latestCredit =
            wallets.where((w) => w.id == creditLimitWallet.id).firstOrNull ??
            creditLimitWallet;
        final nextLimit = (latestCredit.balance - used).clamp(0, _maxSafeMoney);
        await ref
            .read(walletsProvider.notifier)
            .adjustBalance(latestCredit.id, nextLimit);
      }
    }

    final updated = await repo.readCachedSchedules();
    state = AsyncData(updated);
    _rescheduleNotifications(updated);
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }

  /// Menambah cicilan/tagihan PayLater baru sekaligus memotong limit dompet
  /// kredit terkait & mencatat mutasi keluar `[PayLater]`.
  Future<void> addPaylaterInstallment({
    required String title,
    required List<int> monthlyAmounts,
    required int dueDay,
    bool startNextMonth = false,
    WalletModel? creditLimitWallet,
    int? limitUsedAmount,
  }) async {
    final repo = ref.read(installmentRepositoryProvider);
    final totalSchedule = monthlyAmounts.fold<int>(0, (sum, amt) => sum + amt);
    final usedAmount = (limitUsedAmount != null && limitUsedAmount > 0)
        ? limitUsedAmount
        : totalSchedule;

    await repo.createCustomSchedulesContract(
      title: title,
      monthlyAmounts: monthlyAmounts,
      dueDay: dueDay,
      startNextMonth: startNextMonth,
    );

    if (creditLimitWallet != null && usedAmount > 0) {
      final wallets = ref.read(walletsProvider).valueOrNull ?? [];
      final latestCredit =
          wallets.where((w) => w.id == creditLimitWallet.id).firstOrNull ??
          creditLimitWallet;
      final cleanTitle = title.replaceAll('[Pinjaman]', '').trim();
      final nextBalance = (latestCredit.balance - usedAmount).clamp(
        0,
        _maxSafeMoney,
      );

      await ref
          .read(transactionsProvider.notifier)
          .addTransaction(
            walletId: latestCredit.id,
            currentWalletBalance: latestCredit.balance,
            type: 'expense',
            amount: usedAmount,
            note: '[PayLater] $cleanTitle',
            overrideNextBalance: nextBalance,
          );
    }

    final updated = await repo.readCachedSchedules();
    state = AsyncData(updated);
    _rescheduleNotifications(updated);
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }

  Future<void> disburseLoan({
    required String title,
    required int disbursedAmount,
    required WalletModel targetWallet,
    required List<int> monthlyAmounts,
    required int dueDay,
    bool startNextMonth = true,
    WalletModel? creditLimitWallet,
    int? limitUsedAmount,
  }) async {
    await ref
        .read(transactionsProvider.notifier)
        .addTransaction(
          walletId: targetWallet.id,
          currentWalletBalance: targetWallet.balance,
          type: 'income',
          amount: disbursedAmount,
          note: '[Pinjaman Cair] ${title.replaceAll('[Pinjaman]', '').trim()}',
        );

    if (creditLimitWallet != null && (limitUsedAmount ?? disbursedAmount) > 0) {
      final used = limitUsedAmount ?? disbursedAmount;
      final nextLimit = (creditLimitWallet.balance - used).clamp(
        0,
        _maxSafeMoney,
      );
      await ref
          .read(walletsProvider.notifier)
          .adjustBalance(creditLimitWallet.id, nextLimit);
    }

    final repo = ref.read(installmentRepositoryProvider);
    await repo.createCustomSchedulesContract(
      title: title,
      monthlyAmounts: monthlyAmounts,
      dueDay: dueDay,
      startNextMonth: startNextMonth,
    );
    final updated = await repo.readCachedSchedules();
    state = AsyncData(updated);
    _rescheduleNotifications(updated);
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }

  Future<void> payConsolidatedSchedules({
    required String providerTitle,
    required ScheduleList schedules,
    WalletModel? sourceWallet,
    WalletModel? restoreCreditWallet,
    int adminFee = 0,
  }) async {
    if (schedules.isEmpty) return;
    final totalBill = schedules.fold<int>(0, (s, e) => s + e.amountDue);
    final safeFee = adminFee < 0 ? 0 : adminFee;
    final repo = ref.read(installmentRepositoryProvider);

    for (final item in schedules) {
      await repo.markAsPaid(item.id);
    }

    if (sourceWallet != null) {
      final wallets = ref.read(walletsProvider).valueOrNull ?? [];
      final latestSource =
          wallets.where((w) => w.id == sourceWallet.id).firstOrNull ??
          sourceWallet;
      final baseNote = schedules.length == 1
          ? 'Cicilan ${schedules.first.contractTitle} (${schedules.first.installmentNo}/${schedules.first.totalTenor})'
          : 'Tagihan $providerTitle (${schedules.length} cicilan gabungan)';

      await ref
          .read(transactionsProvider.notifier)
          .addTransaction(
            walletId: latestSource.id,
            currentWalletBalance: latestSource.balance,
            type: 'expense',
            amount: totalBill,
            note: baseNote,
          );

      // Biaya admin dicatat terpisah agar limit PayLater tetap murni & admin kebaca di kategori Analisa.
      if (safeFee > 0) {
        final balanceAfterBill = latestSource.balance - totalBill;
        await ref
            .read(transactionsProvider.notifier)
            .addTransaction(
              walletId: latestSource.id,
              currentWalletBalance: balanceAfterBill,
              type: 'expense',
              amount: safeFee,
              note: '[Biaya Admin] $baseNote',
              overrideNextBalance: (balanceAfterBill - safeFee).clamp(
                0,
                _maxSafeMoney,
              ),
            );
      }
    }

    if (restoreCreditWallet != null) {
      final wallets = ref.read(walletsProvider).valueOrNull ?? [];
      final latestCredit =
          wallets.where((w) => w.id == restoreCreditWallet.id).firstOrNull ??
          restoreCreditWallet;
      final maxLim = latestCredit.creditLimit;
      final nextLimit = maxLim > 0
          ? (latestCredit.balance + totalBill).clamp(0, maxLim)
          : (latestCredit.balance + totalBill).clamp(0, _maxSafeMoney);
      await ref
          .read(walletsProvider.notifier)
          .adjustBalance(latestCredit.id, nextLimit);
    }

    final updated = await repo.readCachedSchedules();
    state = AsyncData(updated);
    _rescheduleNotifications(updated);
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }

  /// Dipanggil otomatis saat transaksi `[Pinjaman Cair]` atau `[PayLater]` dihapus.
  Future<void> removeContractByTitle(
    String cleanContractTitle, {
    int? expectedAmount,
  }) async {
    final repo = ref.read(installmentRepositoryProvider);
    final current = state.valueOrNull ?? await repo.readCachedSchedules();
    final targetLower = cleanContractTitle.trim().toLowerCase();

    final matches = current
        .where((s) => s.contractTitle.trim().toLowerCase() == targetLower)
        .toList();
    if (matches.isEmpty) return;

    String? contractIdToRemove;
    if (expectedAmount != null) {
      final byContract = ScheduleMap();
      for (final s in matches) {
        byContract.putIfAbsent(s.contractId, () => []).add(s);
      }
      for (final entry in byContract.entries) {
        final total = entry.value.fold<int>(
          0,
          (sum, item) => sum + item.amountDue,
        );
        if (total == expectedAmount) {
          contractIdToRemove = entry.key;
          break;
        }
      }
      if (contractIdToRemove == null && byContract.length == 1) {
        contractIdToRemove = byContract.keys.first;
      }
    } else {
      contractIdToRemove = matches.last.contractId;
    }

    if (contractIdToRemove == null) return;

    await repo.deleteContract(contractIdToRemove);
    final updated = await repo.readCachedSchedules();
    state = AsyncData(updated);
    _rescheduleNotifications(updated);
    ref.read(offlineSyncProvider.notifier).refreshCount();
  }

  /// Menghapus kontrak cicilan sekaligus membersihkan mutasi pencairan/PayLater terkait & memulihkan limit.
  Future<void> removeContract(String contractId) async {
    final repo = ref.read(installmentRepositoryProvider);
    final current = state.valueOrNull ?? await repo.readCachedSchedules();
    final contractItems = current
        .where((s) => s.contractId == contractId)
        .toList();

    await repo.deleteContract(contractId);
    final updated = await repo.readCachedSchedules();
    state = AsyncData(updated);
    _rescheduleNotifications(updated);

    if (contractItems.isNotEmpty) {
      final first = contractItems.first;
      final totalContractAmount = contractItems.fold<int>(
        0,
        (sum, s) => sum + s.amountDue,
      );
      final hasPaidSchedule = contractItems.any((s) => s.status == 'paid');

      final refundedDisbursement = await ref
          .read(transactionsProvider.notifier)
          .removeDisbursementByContractTitle(first.contractTitle);

      if (refundedDisbursement > 0) {
        final wallets = ref.read(walletsProvider).valueOrNull ?? [];
        final pLower = first.providerName.trim().toLowerCase();
        final tLower = first.contractTitle.trim().toLowerCase();
        final creditWallet = wallets.where((w) {
          if (!w.isCredit) return false;
          final wLower = w.name.trim().toLowerCase();
          return wLower == pLower ||
              tLower.startsWith(wLower) ||
              pLower.contains(wLower);
        }).firstOrNull;

        if (creditWallet != null) {
          final maxLim = creditWallet.creditLimit;
          final nextLimit = maxLim > 0
              ? (creditWallet.balance + refundedDisbursement).clamp(0, maxLim)
              : (creditWallet.balance + refundedDisbursement).clamp(
                  0,
                  _maxSafeMoney,
                );
          await ref
              .read(walletsProvider.notifier)
              .adjustBalance(creditWallet.id, nextLimit);
        }
      } else if (!hasPaidSchedule) {
        await ref
            .read(transactionsProvider.notifier)
            .removePaylaterByContractTitle(
              first.contractTitle,
              expectedAmount: totalContractAmount,
            );
      }
    }

    ref.read(offlineSyncProvider.notifier).refreshCount();
  }
}
