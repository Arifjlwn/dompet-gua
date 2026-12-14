const List<String> kOjolPlatforms = [
  'GoCar',
  'GrabCar',
  'GoRide',
  'GrabBike',
  'Maxim',
  'InDrive',
];

class ShiftExpense {
  final String category; // Bensin | Tol | Parkir | Makan / Minum | Lainnya
  final int amount;
  final bool reimbursed;
  final DateTime time;
  final String? walletId;
  final String? walletName;
  final bool deductWallet;

  const ShiftExpense({
    required this.category,
    required this.amount,
    required this.reimbursed,
    required this.time,
    this.walletId,
    this.walletName,
    this.deductWallet = false,
  });

  Map<String, dynamic> toJson() => {
        'category': category,
        'amount': amount,
        'reimbursed': reimbursed,
        'time': time.toIso8601String(),
        'walletId': walletId,
        'walletName': walletName,
        'deductWallet': deductWallet,
      };

  factory ShiftExpense.fromJson(Map<String, dynamic> map) {
    return ShiftExpense(
      category: (map['category'] as String?) ?? 'Lainnya',
      amount: (map['amount'] as num?)?.toInt() ?? 0,
      reimbursed: map['reimbursed'] == true,
      time: DateTime.tryParse((map['time'] as String?) ?? '') ?? DateTime.now(),
      walletId: map['walletId'] as String?,
      walletName: map['walletName'] as String?,
      deductWallet: map['deductWallet'] == true,
    );
  }
}

class StartShiftResult {
  final DateTime startTime;
  final int modalTunai;
  final int modalAplikasi;
  final List<String> activePlatforms;

  const StartShiftResult({
    required this.startTime,
    required this.modalTunai,
    required this.modalAplikasi,
    required this.activePlatforms,
  });

  int get totalModal => modalTunai + modalAplikasi;
}