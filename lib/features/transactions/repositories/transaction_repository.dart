import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/transaction_model.dart';

class TransactionRepository {
  final _client = Supabase.instance.client;

  Future<List<TransactionModel>> fetchRecent() async {
    final res = await _client
        .from('transactions')
        .select()
        .order('created_at', ascending: false)
        .limit(50);
    return (res as List).map((e) => TransactionModel.fromJson(e)).toList();
  }

  Future<void> createTransaction({
    required String walletId,
    required String type,
    required int amount,
    required String note,
  }) async {
    await _client.from('transactions').insert({
      'wallet_id': walletId,
      'type': type,
      'amount': amount,
      'note': note,
    });
  }
}