class ProLicenseState {
  final String? code;
  final String source; // 'code' | 'play_billing' | 'admin_grant'
  final DateTime? expiresAt;
  final bool isLifetime;
  final String? boundDeviceName;
  final DateTime? lastVerifiedAt;

  const ProLicenseState({
    this.code,
    this.source = 'code',
    this.expiresAt,
    this.isLifetime = false,
    this.boundDeviceName,
    this.lastVerifiedAt,
  });

  const ProLicenseState.empty()
    : code = null,
      source = 'code',
      expiresAt = null,
      isLifetime = false,
      boundDeviceName = null,
      lastVerifiedAt = null;

  bool get hasCode => code != null && code!.trim().isNotEmpty;

  bool get isExpired {
    if (!hasCode || isLifetime) return false;
    if (expiresAt == null) return false;
    return !expiresAt!.toUtc().isAfter(DateTime.now().toUtc());
  }

  bool get isActive => hasCode && !isExpired;

  int? get remainingDays {
    if (!hasCode || isLifetime || expiresAt == null) return null;
    final diff = expiresAt!.toUtc().difference(DateTime.now().toUtc());
    if (diff.isNegative) return 0;
    return (diff.inHours / 24).ceil();
  }

  String get maskedCode {
    final raw = (code ?? '').trim().toUpperCase();
    if (raw.isEmpty) return '-';
    final parts = raw.split('-');
    if (parts.length >= 3) {
      return [
        parts.first,
        ...List.filled(parts.length - 2, '****'),
        parts.last,
      ].join('-');
    }
    if (raw.length <= 8) return raw;
    return '${raw.substring(0, 4)}****${raw.substring(raw.length - 4)}';
  }

  ProLicenseState copyWith({
    String? code,
    String? source,
    DateTime? expiresAt,
    bool clearExpiresAt = false,
    bool? isLifetime,
    String? boundDeviceName,
    DateTime? lastVerifiedAt,
  }) {
    return ProLicenseState(
      code: code ?? this.code,
      source: source ?? this.source,
      expiresAt: clearExpiresAt ? null : (expiresAt ?? this.expiresAt),
      isLifetime: isLifetime ?? this.isLifetime,
      boundDeviceName: boundDeviceName ?? this.boundDeviceName,
      lastVerifiedAt: lastVerifiedAt ?? this.lastVerifiedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'code': code,
    'source': source,
    'expiresAt': expiresAt?.toUtc().toIso8601String(),
    'isLifetime': isLifetime,
    'boundDeviceName': boundDeviceName,
    'lastVerifiedAt': lastVerifiedAt?.toUtc().toIso8601String(),
  };

  factory ProLicenseState.fromJson(Map<String, dynamic> json) {
    return ProLicenseState(
      code: json['code'] as String?,
      source: (json['source'] as String?) ?? 'code',
      expiresAt: DateTime.tryParse((json['expiresAt'] as String?) ?? ''),
      isLifetime: json['isLifetime'] == true,
      boundDeviceName: json['boundDeviceName'] as String?,
      lastVerifiedAt: DateTime.tryParse(
        (json['lastVerifiedAt'] as String?) ?? '',
      ),
    );
  }
}

class ProLicenseActionResult {
  final bool success;
  final String message;
  final String? errorCode;
  final int? remainingUnbinds30d;

  const ProLicenseActionResult({
    required this.success,
    required this.message,
    this.errorCode,
    this.remainingUnbinds30d,
  });
}
