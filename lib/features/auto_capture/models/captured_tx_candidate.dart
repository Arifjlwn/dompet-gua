class CapturedTxCandidate {
  final String id;
  final String source; // 'notification' | 'ocr' | 'debug_sim'
  final String providerName;
  final String packageName;
  final String type; // 'expense' | 'income'
  final int amount;
  final String merchantOrTitle;
  final String suggestedCategory;
  final String rawTitle;
  final String rawBody;
  final DateTime capturedAt;
  final String? matchedWalletId;

  const CapturedTxCandidate({
    required this.id,
    required this.source,
    required this.providerName,
    required this.packageName,
    required this.type,
    required this.amount,
    required this.merchantOrTitle,
    required this.suggestedCategory,
    required this.rawTitle,
    required this.rawBody,
    required this.capturedAt,
    this.matchedWalletId,
  });

  CapturedTxCandidate copyWith({
    String? id,
    String? source,
    String? providerName,
    String? packageName,
    String? type,
    int? amount,
    String? merchantOrTitle,
    String? suggestedCategory,
    String? rawTitle,
    String? rawBody,
    DateTime? capturedAt,
    String? matchedWalletId,
  }) {
    return CapturedTxCandidate(
      id: id ?? this.id,
      source: source ?? this.source,
      providerName: providerName ?? this.providerName,
      packageName: packageName ?? this.packageName,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      merchantOrTitle: merchantOrTitle ?? this.merchantOrTitle,
      suggestedCategory: suggestedCategory ?? this.suggestedCategory,
      rawTitle: rawTitle ?? this.rawTitle,
      rawBody: rawBody ?? this.rawBody,
      capturedAt: capturedAt ?? this.capturedAt,
      matchedWalletId: matchedWalletId ?? this.matchedWalletId,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'source': source,
        'providerName': providerName,
        'packageName': packageName,
        'type': type,
        'amount': amount,
        'merchantOrTitle': merchantOrTitle,
        'suggestedCategory': suggestedCategory,
        'rawTitle': rawTitle,
        'rawBody': rawBody,
        'capturedAt': capturedAt.toIso8601String(),
        'matchedWalletId': matchedWalletId,
      };

  factory CapturedTxCandidate.fromJson(Map<String, dynamic> json) {
    return CapturedTxCandidate(
      id: (json['id'] as String?) ?? '',
      source: (json['source'] as String?) ?? 'notification',
      providerName: (json['providerName'] as String?) ?? 'Bank',
      packageName: (json['packageName'] as String?) ?? '',
      type: (json['type'] as String?) == 'income' ? 'income' : 'expense',
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      merchantOrTitle: (json['merchantOrTitle'] as String?) ?? 'Transaksi',
      suggestedCategory: (json['suggestedCategory'] as String?) ?? 'Lainnya',
      rawTitle: (json['rawTitle'] as String?) ?? '',
      rawBody: (json['rawBody'] as String?) ?? '',
      capturedAt: DateTime.tryParse((json['capturedAt'] as String?) ?? '') ??
          DateTime.now(),
      matchedWalletId: json['matchedWalletId'] as String?,
    );
  }
}