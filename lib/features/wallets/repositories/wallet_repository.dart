import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/wallet_model.dart';

class WalletRepository {
  final _client = Supabase.instance.client;

  Future<List<WalletModel>> fetchWallets() async {
    final res = await _client
        .from('wallets')
        .select()
        .eq('is_archived', false)
        .order('updated_at', ascending: false);
    return (res as List).map((e) => WalletModel.fromJson(e)).toList();
  }

  Future<String> createWallet({
    required String name,
    required String walletType,
    required int balance,
  }) async {
    final row = await _client
        .from('wallets')
        .insert({
          'name': name,
          'wallet_type': walletType,
          'balance': balance,
        })
        .select('id')
        .single();
    return row['id'] as String;
  }

  Future<void> updateBalance(String id, int newBalance) async {
    await _client.from('wallets').update({
      'balance': newBalance,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', id);
  }

  Future<void> updateWallet({
    required String id,
    required String name,
    required String walletType,
    required int balance,
  }) async {
    await _client.from('wallets').update({
      'name': name,
      'wallet_type': walletType,
      'balance': balance,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', id);
  }

  Future<void> archiveWallet(String id) async {
    await _client.from('wallets').update({
      'is_archived': true,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', id);
  }
}