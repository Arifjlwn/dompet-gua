typedef ScheduleList = List<InstallmentScheduleModel>;
typedef ScheduleMap = Map<String, ScheduleList>;

class InstallmentScheduleModel {
  final String id;
  final String contractId;
  final String title;
  final int installmentNo;
  final int totalTenor;
  final int amountDue;
  final int? principalAmount;
  final DateTime dueDate;
  final String status;

  const InstallmentScheduleModel({
    required this.id,
    required this.contractId,
    required this.title,
    required this.installmentNo,
    required this.totalTenor,
    required this.amountDue,
    this.principalAmount,
    required this.dueDate,
    required this.status,
  });

  /// Porsi pokok per termin yang memotong & memulihkan limit kredit/PayLater.
  /// Fallback ke [amountDue] untuk data lama (principal_amount == NULL).
  int get effectivePrincipal => principalAmount ?? amountDue;

  /// Porsi bunga / biaya platform per termin (tidak memakan limit pokok).
  int get interestOrFeePart =>
      (amountDue - effectivePrincipal).clamp(0, amountDue);

  String get contractTitle => title.replaceAll('[Pinjaman]', '').trim();

  bool get isLoan {
    final lower = title.toLowerCase();
    return lower.contains('pinjam') ||
        lower.contains('loan') ||
        lower.contains('kta') ||
        lower.contains('tunai') ||
        lower.contains('[pinjaman]');
  }

  String get providerName {
    final cleaned = contractTitle;
    final idxDash = cleaned.indexOf(' - ');
    if (idxDash > 0) return cleaned.substring(0, idxDash).trim();
    final idxParen = cleaned.indexOf(' (');
    if (idxParen > 0) return cleaned.substring(0, idxParen).trim();
    return cleaned;
  }

  String? get subLabel {
    final cleaned = contractTitle;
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
      principalAmount: (json['principal_amount'] as num?)?.toInt(),
      dueDate: DateTime.parse(json['due_date'] as String),
      status: (json['status'] as String?) ?? 'unpaid',
    );
  }
}

class MonthlyBillBatch {
  final String providerName;
  final String monthKey;
  final DateTime dueDate;
  final ScheduleList items;

  const MonthlyBillBatch({
    required this.providerName,
    required this.monthKey,
    required this.dueDate,
    required this.items,
  });

  int get totalAmount => items.fold<int>(0, (s, e) => s + e.amountDue);

  int get totalPrincipal =>
      items.fold<int>(0, (s, e) => s + e.effectivePrincipal);

  int get totalInterestOrFee =>
      (totalAmount - totalPrincipal).clamp(0, totalAmount);

  static List<MonthlyBillBatch> groupUnpaidByMonth(
    String providerName,
    ScheduleList unpaidSchedules,
  ) {
    final map = ScheduleMap();
    for (final s in unpaidSchedules) {
      final key =
          '${s.dueDate.year}-${s.dueDate.month.toString().padLeft(2, '0')}';
      map.putIfAbsent(key, () => []).add(s);
    }

    final batches = <MonthlyBillBatch>[];
    map.forEach((key, list) {
      list.sort((a, b) => a.dueDate.compareTo(b.dueDate));
      batches.add(
        MonthlyBillBatch(
          providerName: providerName,
          monthKey: key,
          dueDate: list.first.dueDate,
          items: list,
        ),
      );
    });

    batches.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return batches;
  }
}
