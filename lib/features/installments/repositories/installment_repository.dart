import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/installment_model.dart';

class InstallmentRepository {
  final _client = Supabase.instance.client;

  Future<List<InstallmentScheduleModel>> fetchSchedules() async {
    final res = await _client
        .from('installment_schedules')
        .select('*, installment_contracts(title, total_tenor)')
        .order('due_date', ascending: true);
    return (res as List)
        .map((e) => InstallmentScheduleModel.fromJson(e))
        .toList();
  }

  Future<void> createContractWithSchedules({
    required String title,
    required int monthlyAmount,
    required int tenor,
    required int dueDay,
    bool startNextMonth = false,
  }) async {
    final contract = await _client
        .from('installment_contracts')
        .insert({
          'title': title,
          'monthly_amount': monthlyAmount,
          'total_tenor': tenor,
          'due_day': dueDay,
        })
        .select()
        .single();

    final contractId = contract['id'] as String;
    final now = DateTime.now();
    final monthOffset = startNextMonth ? 1 : 0;

    final schedules = List.generate(tenor, (i) {
      final targetMonth = DateTime(now.year, now.month + monthOffset + i, 1);
      final maxDay = DateTime(targetMonth.year, targetMonth.month + 1, 0).day;
      final clampedDay = dueDay > maxDay ? maxDay : dueDay;
      final dueDate = DateTime(targetMonth.year, targetMonth.month, clampedDay);

      return {
        'contract_id': contractId,
        'installment_no': i + 1,
        'amount_due': monthlyAmount,
        'due_date': dueDate.toIso8601String().split('T').first,
        'status': 'unpaid',
      };
    });

    await _client.from('installment_schedules').insert(schedules);
  }

  Future<void> markAsPaid(String scheduleId) async {
    await _client.from('installment_schedules').update({
      'status': 'paid',
      'paid_at': DateTime.now().toIso8601String(),
    }).eq('id', scheduleId);
  }

  Future<void> deleteContract(String contractId) async {
    await _client
        .from('installment_schedules')
        .delete()
        .eq('contract_id', contractId);
    await _client
        .from('installment_contracts')
        .delete()
        .eq('id', contractId);
  }
}