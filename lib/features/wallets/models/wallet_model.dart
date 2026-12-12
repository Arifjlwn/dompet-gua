class WalletModel {
  final String id;
  final String name;
  final String walletType; // 'bank' | 'ewallet' | 'cash' | 'nfc_card' | 'credit'
  final int balance;
  final int creditLimit;
  final int dueDay;

  const WalletModel({
    required this.id,
    required this.name,
    required this.walletType,
    required this.balance,
    this.creditLimit = 0,
    this.dueDay = 10,
  });

  bool get isCredit => walletType == 'credit';
  int get effectiveMaxLimit => creditLimit > 0 ? creditLimit : balance;

  factory WalletModel.fromJson(Map<String, dynamic> json) {
    return WalletModel(
      id: json['id'] as String,
      name: json['name'] as String,
      walletType: json['wallet_type'] as String,
      balance: (json['balance'] as num).toInt(),
      creditLimit: (json['credit_limit'] as num?)?.toInt() ?? 0,
      dueDay: (json['due_day'] as num?)?.toInt() ?? 10,
    );
  }
}