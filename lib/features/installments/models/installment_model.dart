class InstallmentScheduleModel {
  final String id;
  final String contractId;
  final String title;
  final int installmentNo;
  final int totalTenor;
  final int amountDue;
  final DateTime dueDate;
  final String status;

  const InstallmentScheduleModel({
    required this.id,
    required this.contractId,
    required this.title,
    required this.installmentNo,
    required this.totalTenor,
    required this.amountDue,
    required this.dueDate,
    required this.status,
  });

  String get contractTitle => title;

  factory InstallmentScheduleModel.fromJson(Map<String, dynamic> json) {
    final contract = json['installment_contracts'] as Map<String, dynamic>?;
    return InstallmentScheduleModel(
      id: json['id'] as String,
      contractId: json['contract_id'] as String,
      title: (contract?['title'] as String?) ?? 'Cicilan',
      installmentNo: (json['installment_no'] as num?)?.toInt() ?? 1,
      totalTenor: (contract?['total_tenor'] as num?)?.toInt() ?? 1,
      amountDue: (json['amount_due'] as num?)?.toInt() ?? 0,
      dueDate: DateTime.parse(json['due_date'] as String),
      status: (json['status'] as String?) ?? 'unpaid',
    );
  }
}