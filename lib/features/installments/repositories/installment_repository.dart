import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/services/offline_sync_service.dart';
import '../models/installment_model.dart';

class InstallmentRepository {
  final _client = Supabase.instance.client;

  /// Membagi [totalPrincipal] ke tiap termin secara presisi (sisa pembulatan
  /// masuk ke termin terakhir agar jumlah persis sama dengan [totalPrincipal]).
  static List<int>? splitPrincipal({
    required int totalPrincipal,
    required List<int> monthlyAmounts,
  }) {
    if (totalPrincipal <= 0 || monthlyAmounts.isEmpty) return null;
    final count = monthlyAmounts.length;
    if (count == 1) return [totalPrincipal];

    final totalSchedule = monthlyAmounts.fold<int>(0, (s, a) => s + a);
    if (totalSchedule == totalPrincipal) {
      return List<int>.from(monthlyAmounts);
    }

    final allEqual = monthlyAmounts.every((a) => a == monthlyAmounts.first);
    if (allEqual || totalSchedule <= 0) {
      final base = totalPrincipal ~/ count;
      final rem = totalPrincipal - (base * count);
      return [
        for (int i = 0; i < count; i++) i == count - 1 ? base + rem : base,
      ];
    }

    final result = <int>[];
    int allocated = 0;
    final totalSchedBig = BigInt.from(totalSchedule);
    final totalPrinBig = BigInt.from(totalPrincipal);
    for (int i = 0; i < count; i++) {
      if (i == count - 1) {
        final last = totalPrincipal - allocated;
        result.add(last < 0 ? 0 : last);
      } else {
        final share =
            ((totalPrinBig * BigInt.from(monthlyAmounts[i])) ~/ totalSchedBig)
                .toInt();
        result.add(share);
        allocated += share;
      }
    }
    return result;
  }

  Future<bool> hasLocalCache() =>
      OfflineSyncService.hasCacheKey(OfflineSyncService.installmentsCacheKey);

  Future<ScheduleList> readCachedSchedules() async {
    final cached = await OfflineSyncService.readCacheList(
      OfflineSyncService.installmentsCacheKey,
    );
    cached.sort(
      (a, b) => ((a['due_date'] as String?) ?? '').compareTo(
        (b['due_date'] as String?) ?? '',
      ),
    );
    return cached.map(InstallmentScheduleModel.fromJson).toList();
  }

  Future<ScheduleList> fetchSchedules() async {
    if (OfflineSyncService.isLocalOnly) {
      return readCachedSchedules();
    }

    if (await OfflineSyncService.hasPendingPrefix('inst_')) {
      OfflineSyncService.triggerBackgroundFlush();
      return readCachedSchedules();
    }

    if (OfflineSyncService.isInOfflineCooldown) {
      return readCachedSchedules();
    }

    try {
      final res = await _client
          .from('installment_schedules')
          .select('*, installment_contracts(title, total_tenor)')
          .order('due_date', ascending: true)
          .timeout(OfflineSyncService.netTimeout);
      OfflineSyncService.markOnline();
      final rows = <JsonMap>[
        for (final e in res as List) JsonMap.from(e as Map),
      ];
      await OfflineSyncService.writeCacheList(
        OfflineSyncService.installmentsCacheKey,
        rows,
      );
      return rows.map(InstallmentScheduleModel.fromJson).toList();
    } catch (e) {
      if (OfflineSyncService.isNetworkError(e)) {
        OfflineSyncService.markOffline();
        return readCachedSchedules();
      }
      rethrow;
    }
  }

  Future<void> createContractWithSchedules({
    required String title,
    required int monthlyAmount,
    required int tenor,
    required int dueDay,
    bool startNextMonth = false,
    int? startMonthOffset,
    int startInstallmentNo = 1,
    int? totalTenorOverride,
    int? totalPrincipalAmount,
  }) {
    final monthlyAmounts = List<int>.filled(tenor, monthlyAmount);
    final principals = totalPrincipalAmount != null && totalPrincipalAmount > 0
        ? splitPrincipal(
            totalPrincipal: totalPrincipalAmount,
            monthlyAmounts: monthlyAmounts,
          )
        : null;
    return createCustomSchedulesContract(
      title: title,
      monthlyAmounts: monthlyAmounts,
      dueDay: dueDay,
      startNextMonth: startNextMonth,
      startMonthOffset: startMonthOffset,
      startInstallmentNo: startInstallmentNo,
      totalTenorOverride: totalTenorOverride,
      principalAmounts: principals,
    );
  }

  Future<void> createCustomSchedulesContract({
    required String title,
    required List<int> monthlyAmounts,
    required int dueDay,
    bool startNextMonth = false,
    int? startMonthOffset,
    int startInstallmentNo = 1,
    int? totalTenorOverride,
    List<int>? principalAmounts,
  }) async {
    if (monthlyAmounts.isEmpty) return;

    final contractId = OfflineSyncService.generateUuid();
    final now = DateTime.now();
    final monthOffset = (startMonthOffset ?? (startNextMonth ? 1 : 0)).clamp(
      0,
      24,
    );
    final resolvedTotalTenor =
        totalTenorOverride ?? (startInstallmentNo - 1 + monthlyAmounts.length);

    final remoteSchedules = <JsonMap>[];
    final cacheSchedules = <JsonMap>[];

    for (int i = 0; i < monthlyAmounts.length; i++) {
      final targetMonth = DateTime(now.year, now.month + monthOffset + i, 1);
      final maxDay = DateTime(targetMonth.year, targetMonth.month + 1, 0).day;
      final clampedDay = dueDay > maxDay ? maxDay : dueDay;
      final dueDate = DateTime(targetMonth.year, targetMonth.month, clampedDay);
      final dueIso = dueDate.toIso8601String().split('T').first;
      final schedId = OfflineSyncService.generateUuid();
      final currentNo = startInstallmentNo + i;
      final pAmt =
          (principalAmounts != null &&
              principalAmounts.length == monthlyAmounts.length)
          ? principalAmounts[i]
          : null;

      remoteSchedules.add({
        'id': schedId,
        'contract_id': contractId,
        'installment_no': currentNo,
        'amount_due': monthlyAmounts[i],
        if (pAmt != null) 'principal_amount': pAmt,
        'due_date': dueIso,
        'status': 'unpaid',
      });

      cacheSchedules.add({
        'id': schedId,
        'contract_id': contractId,
        'installment_no': currentNo,
        'amount_due': monthlyAmounts[i],
        if (pAmt != null) 'principal_amount': pAmt,
        'due_date': dueIso,
        'status': 'unpaid',
        'installment_contracts': {
          'title': title,
          'total_tenor': resolvedTotalTenor,
        },
      });
    }

    final cached = await OfflineSyncService.readCacheList(
      OfflineSyncService.installmentsCacheKey,
    );
    cached.addAll(cacheSchedules);
    await OfflineSyncService.writeCacheList(
      OfflineSyncService.installmentsCacheKey,
      cached,
    );

    if (!OfflineSyncService.isLocalOnly) {
      await OfflineSyncService.enqueue('inst_create_contract', {
        'contract_id': contractId,
        'title': title,
        'monthly_amount': monthlyAmounts.first,
        'total_tenor': resolvedTotalTenor,
        'due_day': dueDay,
        'schedules': remoteSchedules,
      });
      OfflineSyncService.triggerBackgroundFlush();
    }
  }

  /// Edit aman kontrak tanpa mengubah termin `paid`, `principal_amount`, atau `total_tenor`.
  Future<void> updateContractSchedules({
    required String contractId,
    required String title,
    required int dueDay,
    required List<({String id, int amountDue, DateTime dueDate})> unpaidUpdates,
    int? fallbackMonthlyAmount,
  }) async {
    final safeDueDay = dueDay.clamp(1, 31);
    final updateById = {for (final u in unpaidUpdates) u.id: u};
    final remoteUpdates = <JsonMap>[];

    final cached = await OfflineSyncService.readCacheList(
      OfflineSyncService.installmentsCacheKey,
    );
    int resolvedMonthlyAmount = unpaidUpdates.isNotEmpty
        ? unpaidUpdates.first.amountDue
        : (fallbackMonthlyAmount ?? 0);

    for (final s in cached) {
      if (s['contract_id'] != contractId) continue;

      final contractMap = s['installment_contracts'] is Map
          ? JsonMap.from(s['installment_contracts'] as Map)
          : <String, dynamic>{};
      contractMap['title'] = title;
      s['installment_contracts'] = contractMap;

      if (s['status'] != 'paid') {
        final schedId = s['id'] as String?;
        final upd = schedId != null ? updateById[schedId] : null;
        if (upd != null) {
          final dueIso = upd.dueDate.toIso8601String().split('T').first;
          s['amount_due'] = upd.amountDue;
          s['due_date'] = dueIso;
          if (resolvedMonthlyAmount <= 0) {
            resolvedMonthlyAmount = upd.amountDue;
          }
          remoteUpdates.add({
            'id': upd.id,
            'amount_due': upd.amountDue,
            'due_date': dueIso,
          });
        }
      }
    }

    await OfflineSyncService.writeCacheList(
      OfflineSyncService.installmentsCacheKey,
      cached,
    );

    if (!OfflineSyncService.isLocalOnly) {
      await OfflineSyncService.enqueue('inst_update_contract', {
        'contract_id': contractId,
        'title': title,
        'monthly_amount': resolvedMonthlyAmount,
        'due_day': safeDueDay,
        'schedules': remoteUpdates,
      });
      OfflineSyncService.triggerBackgroundFlush();
    }
  }

  Future<void> markAsPaid(String scheduleId) async {
    final paidIso = DateTime.now().toUtc().toIso8601String();
    final cached = await OfflineSyncService.readCacheList(
      OfflineSyncService.installmentsCacheKey,
    );
    for (final s in cached) {
      if (s['id'] == scheduleId) {
        s['status'] = 'paid';
        s['paid_at'] = paidIso;
      }
    }
    await OfflineSyncService.writeCacheList(
      OfflineSyncService.installmentsCacheKey,
      cached,
    );

    if (!OfflineSyncService.isLocalOnly) {
      await OfflineSyncService.enqueue('inst_mark_paid', {
        'id': scheduleId,
        'paid_at': paidIso,
      });
      OfflineSyncService.triggerBackgroundFlush();
    }
  }

  Future<void> deleteContract(String contractId) async {
    final cached = await OfflineSyncService.readCacheList(
      OfflineSyncService.installmentsCacheKey,
    );
    cached.removeWhere((s) => s['contract_id'] == contractId);
    await OfflineSyncService.writeCacheList(
      OfflineSyncService.installmentsCacheKey,
      cached,
    );

    if (!OfflineSyncService.isLocalOnly) {
      await OfflineSyncService.enqueue('inst_delete_contract', {
        'contract_id': contractId,
      });
      OfflineSyncService.triggerBackgroundFlush();
    }
  }
}
