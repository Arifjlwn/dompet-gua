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

  /// Mengambil nama penyedia utama (misal "SeaBank Pinjam - Cair 08 Des" -> "SeaBank Pinjam")
  String get providerName {
    final cleaned = title.trim();
    final idxDash = cleaned.indexOf(' - ');
    if (idxDash > 0) return cleaned.substring(0, idxDash).trim();
    final idxParen = cleaned.indexOf(' (');
    if (idxParen > 0) return cleaned.substring(0, idxParen).trim();
    return cleaned;
  }

  /// Mengambil keterangan sub-kontrak jika ada (misal "Cair 08 Des")
  String? get subLabel {
    final cleaned = title.trim();
    final idxDash = cleaned.indexOf(' - ');
    if (idxDash > 0) return cleaned.substring(idxDash + 3).trim();
    final idxParen = cleaned.indexOf(' (');
    if (idxParen > 0) {
      return cleaned
          .substring(idxParen + 2)
          .replaceAll(RegExp(r'\)$'), '')
          .trim();
    }
    return null;
  }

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