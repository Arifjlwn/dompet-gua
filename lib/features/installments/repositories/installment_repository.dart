import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/services/offline_sync_service.dart';
import '../models/installment_model.dart';

class InstallmentRepository {
  final _client = Supabase.instance.client;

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
    int startInstallmentNo = 1,
    int? totalTenorOverride,
  }) {
    return createCustomSchedulesContract(
      title: title,
      monthlyAmounts: List<int>.filled(tenor, monthlyAmount),
      dueDay: dueDay,
      startNextMonth: startNextMonth,
      startInstallmentNo: startInstallmentNo,
      totalTenorOverride: totalTenorOverride,
    );
  }

  Future<void> createCustomSchedulesContract({
    required String title,
    required List<int> monthlyAmounts,
    required int dueDay,
    bool startNextMonth = false,
    int startInstallmentNo = 1,
    int? totalTenorOverride,
  }) async {
    if (monthlyAmounts.isEmpty) return;

    final contractId = OfflineSyncService.generateUuid();
    final now = DateTime.now();
    final monthOffset = startNextMonth ? 1 : 0;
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

      remoteSchedules.add({
        'id': schedId,
        'contract_id': contractId,
        'installment_no': currentNo,
        'amount_due': monthlyAmounts[i],
        'due_date': dueIso,
        'status': 'unpaid',
      });

      cacheSchedules.add({
        'id': schedId,
        'contract_id': contractId,
        'installment_no': currentNo,
        'amount_due': monthlyAmounts[i],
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
