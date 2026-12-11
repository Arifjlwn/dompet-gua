const List<String> kOjolPlatforms = [
  'GoCar',
  'GrabCar',
  'GoRide',
  'GrabBike',
  'Maxim',
  'InDrive',
];

class ShiftExpense {
  final String category; // Bensin | Tol | e-Money | Parkir | Lainnya
  final int amount;
  final bool reimbursed;
  final DateTime time;

  const ShiftExpense({
    required this.category,
    required this.amount,
    required this.reimbursed,
    required this.time,
  });
}

class StartShiftResult {
  final DateTime startTime;
  final int modalAwal;
  final List<String> activePlatforms;

  const StartShiftResult({
    required this.startTime,
    required this.modalAwal,
    required this.activePlatforms,
  });
}