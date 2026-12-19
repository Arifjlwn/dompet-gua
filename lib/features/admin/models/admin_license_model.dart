class AdminProLicenseModel {
  final String code;
  final int? durationDays; // null = Lifetime
  final String status; // 'unused' | 'active' | 'revoked'
  final DateTime? activatedAt;
  final DateTime? expiresAt;
  final String? boundDeviceId;
  final String? boundDeviceName;
  final String? boundUserId;
  final int unbindCount;
  final int unbindWindowCount;
  final DateTime? lastUnboundAt;
  final String? note;
  final DateTime createdAt;

  const AdminProLicenseModel({
    required this.code,
    this.durationDays,
    required this.status,
    this.activatedAt,
    this.expiresAt,
    this.boundDeviceId,
    this.boundDeviceName,
    this.boundUserId,
    this.unbindCount = 0,
    this.unbindWindowCount = 0,
    this.lastUnboundAt,
    this.note,
    required this.createdAt,
  });

  bool get isLifetime => durationDays == null;
  bool get isRevoked => status == 'revoked';
  bool get isBound => boundDeviceId != null && boundDeviceId!.trim().isNotEmpty;

  bool get isExpired =>
      expiresAt != null && !expiresAt!.toUtc().isAfter(DateTime.now().toUtc());

  int? get remainingDays {
    if (expiresAt == null) return null;
    final diff = expiresAt!.toUtc().difference(DateTime.now().toUtc());
    if (diff.isNegative) return 0;
    return (diff.inHours / 24).ceil();
  }

  String get durationLabel {
    if (durationDays == null) return 'Lifetime';
    if (durationDays == 30) return 'Bulanan (30h)';
    if (durationDays == 365) return 'Tahunan (365h)';
    if (durationDays == 7) return 'Trial (7h)';
    return '$durationDays hari';
  }

  factory AdminProLicenseModel.fromJson(Map<String, dynamic> json) {
    return AdminProLicenseModel(
      code: (json['code'] as String?) ?? '',
      durationDays: (json['duration_days'] as num?)?.toInt(),
      status: (json['status'] as String?) ?? 'unused',
      activatedAt: DateTime.tryParse((json['activated_at'] as String?) ?? ''),
      expiresAt: DateTime.tryParse((json['expires_at'] as String?) ?? ''),
      boundDeviceId: json['bound_device_id'] as String?,
      boundDeviceName: json['bound_device_name'] as String?,
      boundUserId: json['bound_user_id'] as String?,
      unbindCount: (json['unbind_count'] as num?)?.toInt() ?? 0,
      unbindWindowCount: (json['unbind_window_count'] as num?)?.toInt() ?? 0,
      lastUnboundAt: DateTime.tryParse(
        (json['last_unbound_at'] as String?) ?? '',
      ),
      note: json['note'] as String?,
      createdAt:
          DateTime.tryParse((json['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
