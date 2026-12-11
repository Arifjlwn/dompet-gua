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

    final now = DateTime.now();
    final rows = List.generate(tenor, (i) {
      final targetMonth = now.month + i;
      final lastDay = DateTime(now.year, targetMonth + 1, 0).day;
      final safeDay = dueDay > lastDay ? lastDay : dueDay;
      final date = DateTime(now.year, targetMonth, safeDay);
      return {
        'contract_id': contract['id'],
        'installment_no': i + 1,
        'amount_due': monthlyAmount,
        'due_date': date.toIso8601String().split('T').first,
        'status': 'unpaid',
      };
    });

    await _client.from('installment_schedules').insert(rows);
  }

  Future<void> markAsPaid(String scheduleId) async {
    await _client.from('installment_schedules').update({
      'status': 'paid',
      'paid_at': DateTime.now().toIso8601String(),
    }).eq('id', scheduleId);
  }
}