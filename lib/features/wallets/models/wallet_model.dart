class WalletModel {
  final String id;
  final String name;
  final String walletType; // 'bank' | 'ewallet' | 'cash' | 'nfc_card' | 'credit'
  final int balance;

  const WalletModel({
    required this.id,
    required this.name,
    required this.walletType,
    required this.balance,
  });

  bool get isCredit => walletType == 'credit';

  factory WalletModel.fromJson(Map<String, dynamic> json) {
    return WalletModel(
      id: json['id'] as String,
      name: json['name'] as String,
      walletType: json['wallet_type'] as String,
      balance: (json['balance'] as num).toInt(),
    );
  }
}