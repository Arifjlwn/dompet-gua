class TransactionModel {
  final String id;
  final String walletId;
  final String type; // 'expense' | 'income' | 'side_income'
  final int amount;
  final String note;
  final DateTime createdAt;

  const TransactionModel({
    required this.id,
    required this.walletId,
    required this.type,
    required this.amount,
    required this.note,
    required this.createdAt,
  });

  String get parsedCategory {
    final match = RegExp(r'^\[([^\]]+)\]').firstMatch(note.trim());
    if (match != null) {
      return match.group(1)!.trim();
    }
    return type == 'side_income'
        ? 'Tarikan Reguler'
        : (type == 'income' ? 'Gaji Bulanan' : 'Makan & Minum');
  }

  String get parsedCleanNote {
    final trimmed = note.trim();
    final match = RegExp(r'^\[([^\]]+)\]\s*(.*)$').firstMatch(trimmed);
    if (match != null) {
      return (match.group(2) ?? '').trim();
    }
    return trimmed;
  }

  static String composeNote(String category, String detail) {
    final cleanCat = category.trim();
    final cleanDetail = detail.trim();
    if (cleanCat.isEmpty) return cleanDetail;
    return cleanDetail.isEmpty ? '[$cleanCat]' : '[$cleanCat] $cleanDetail';
  }

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id'] as String,
      walletId: json['wallet_id'] as String,
      type: json['type'] as String,
      amount: (json['amount'] as num).toInt(),
      note: (json['note'] as String?) ?? '',
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}