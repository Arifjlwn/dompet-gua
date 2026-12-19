import 'package:material_ui/material_ui.dart';

enum EWalletCardProvider {
  mandiriEmoney,
  bcaFlazz,
  bniTapCash,
  briBrizzi,
  kmtKrl,
  jakLingko,
  unknown,
}

extension EWalletCardProviderX on EWalletCardProvider {
  String get displayName {
    switch (this) {
      case EWalletCardProvider.mandiriEmoney:
        return 'Mandiri e-Money';
      case EWalletCardProvider.bcaFlazz:
        return 'BCA Flazz';
      case EWalletCardProvider.bniTapCash:
        return 'BNI TapCash';
      case EWalletCardProvider.briBrizzi:
        return 'BRI Brizzi';
      case EWalletCardProvider.kmtKrl:
        return 'KMT KRL';
      case EWalletCardProvider.jakLingko:
        return 'JakLingko';
      case EWalletCardProvider.unknown:
        return 'Kartu Uang Elektronik';
    }
  }

  bool get supportsChipHistory {
    switch (this) {
      case EWalletCardProvider.mandiriEmoney:
      case EWalletCardProvider.bcaFlazz:
        return true;
      case EWalletCardProvider.bniTapCash:
      case EWalletCardProvider.briBrizzi:
      case EWalletCardProvider.kmtKrl:
      case EWalletCardProvider.jakLingko:
      case EWalletCardProvider.unknown:
        return false;
    }
  }

  String supportBadgeLabel(bool isEn) {
    if (supportsChipHistory) {
      return isEn ? 'Full History' : 'Full Riwayat';
    }
    return isEn ? 'In Development • Beta' : 'Tahap Pengembangan • Beta';
  }

  int get maxChipRecords {
    switch (this) {
      case EWalletCardProvider.mandiriEmoney:
        return 20;
      case EWalletCardProvider.kmtKrl:
        return 10;
      case EWalletCardProvider.bcaFlazz:
        return 42;
      default:
        return 0;
    }
  }

  Color get accentColor {
    switch (this) {
      case EWalletCardProvider.mandiriEmoney:
        return const Color(0xFF38BDF8);
      case EWalletCardProvider.bcaFlazz:
        return const Color(0xFF60A5FA);
      case EWalletCardProvider.bniTapCash:
        return const Color(0xFFFB923C);
      case EWalletCardProvider.briBrizzi:
        return const Color(0xFF818CF8);
      case EWalletCardProvider.kmtKrl:
        return const Color(0xFFF87171);
      case EWalletCardProvider.jakLingko:
        return const Color(0xFF34D399);
      case EWalletCardProvider.unknown:
        return const Color(0xFF10B981);
    }
  }

  static EWalletCardProvider fromName(String? raw) {
    if (raw == null) return EWalletCardProvider.unknown;
    for (final val in EWalletCardProvider.values) {
      if (val.name == raw) return val;
    }
    return EWalletCardProvider.unknown;
  }
}

class NfcTransactionItem {
  final String id;
  final String title;
  final int amount;
  final int balanceAfter;
  final DateTime timestamp;
  final bool fromChip;
  final String? location;
  final String? terminalId;
  final String? note;

  const NfcTransactionItem({
    required this.id,
    required this.title,
    required this.amount,
    required this.balanceAfter,
    required this.timestamp,
    required this.fromChip,
    this.location,
    this.terminalId,
    this.note,
  });

  bool get isTopUp => amount > 0;

  NfcTransactionItem copyWith({
    String? id,
    String? title,
    int? amount,
    int? balanceAfter,
    DateTime? timestamp,
    bool? fromChip,
    String? location,
    String? terminalId,
    String? note,
  }) {
    return NfcTransactionItem(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      balanceAfter: balanceAfter ?? this.balanceAfter,
      timestamp: timestamp ?? this.timestamp,
      fromChip: fromChip ?? this.fromChip,
      location: location ?? this.location,
      terminalId: terminalId ?? this.terminalId,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'amount': amount,
    'balanceAfter': balanceAfter,
    'timestamp': timestamp.toIso8601String(),
    'fromChip': fromChip,
    'location': location,
    'terminalId': terminalId,
    'note': note,
  };

  factory NfcTransactionItem.fromJson(Map<String, dynamic> json) {
    return NfcTransactionItem(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? 'Pembayaran',
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      balanceAfter: (json['balanceAfter'] as num?)?.toInt() ?? 0,
      timestamp:
          DateTime.tryParse((json['timestamp'] as String?) ?? '') ??
          DateTime.now(),
      fromChip: json['fromChip'] == true,
      location: json['location'] as String?,
      terminalId: json['terminalId'] as String?,
      note: json['note'] as String?,
    );
  }
}

class NfcCardInfo {
  final String cardNumber;
  final EWalletCardProvider provider;
  final String? customLabel;
  final int balance;
  final DateTime lastScannedAt;
  final List<NfcTransactionItem> chipTransactions;
  final List<NfcTransactionItem> savedTransactions;
  final bool isChipLogUnsupported;
  final String? debugLog;

  const NfcCardInfo({
    required this.cardNumber,
    required this.provider,
    this.customLabel,
    required this.balance,
    required this.lastScannedAt,
    this.chipTransactions = const [],
    this.savedTransactions = const [],
    this.isChipLogUnsupported = false,
    this.debugLog,
  });

  String get titleLabel =>
      (customLabel != null && customLabel!.trim().isNotEmpty)
      ? customLabel!.trim()
      : provider.displayName;

  String get formattedCardNumber {
    final clean = cardNumber.replaceAll(' ', '');
    if (clean.length != 16) return cardNumber;
    return '${clean.substring(0, 4)} ${clean.substring(4, 8)} ${clean.substring(8, 12)} ${clean.substring(12, 16)}';
  }

  NfcCardInfo copyWith({
    String? cardNumber,
    EWalletCardProvider? provider,
    String? customLabel,
    int? balance,
    DateTime? lastScannedAt,
    List<NfcTransactionItem>? chipTransactions,
    List<NfcTransactionItem>? savedTransactions,
    bool? isChipLogUnsupported,
    String? debugLog,
  }) {
    return NfcCardInfo(
      cardNumber: cardNumber ?? this.cardNumber,
      provider: provider ?? this.provider,
      customLabel: customLabel ?? this.customLabel,
      balance: balance ?? this.balance,
      lastScannedAt: lastScannedAt ?? this.lastScannedAt,
      chipTransactions: chipTransactions ?? this.chipTransactions,
      savedTransactions: savedTransactions ?? this.savedTransactions,
      isChipLogUnsupported: isChipLogUnsupported ?? this.isChipLogUnsupported,
      debugLog: debugLog ?? this.debugLog,
    );
  }

  Map<String, dynamic> toJson() => {
    'cardNumber': cardNumber,
    'provider': provider.name,
    'customLabel': customLabel,
    'balance': balance,
    'lastScannedAt': lastScannedAt.toIso8601String(),
    'chipTransactions': chipTransactions.map((e) => e.toJson()).toList(),
    'savedTransactions': savedTransactions.map((e) => e.toJson()).toList(),
    'isChipLogUnsupported': isChipLogUnsupported,
  };

  factory NfcCardInfo.fromJson(Map<String, dynamic> json) {
    final rawChip = (json['chipTransactions'] as List?) ?? const [];
    final rawSaved = (json['savedTransactions'] as List?) ?? const [];
    return NfcCardInfo(
      cardNumber: (json['cardNumber'] as String?) ?? '',
      provider: EWalletCardProviderX.fromName(json['provider'] as String?),
      customLabel: json['customLabel'] as String?,
      balance: (json['balance'] as num?)?.toInt() ?? 0,
      lastScannedAt:
          DateTime.tryParse((json['lastScannedAt'] as String?) ?? '') ??
          DateTime.now(),
      chipTransactions: rawChip
          .whereType()
          .map((e) => NfcTransactionItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      savedTransactions: rawSaved
          .whereType()
          .map((e) => NfcTransactionItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      isChipLogUnsupported: json['isChipLogUnsupported'] == true,
    );
  }
}

class NfcScanResult {
  final NfcCardInfo? card;
  final String? errorMessage;
  final String debugLog;

  const NfcScanResult({this.card, this.errorMessage, required this.debugLog});

  bool get isSuccess => card != null;
}
