class AdminUserModel {
  final String userId;
  final String email;
  final String fullName;
  final bool isOjol;
  final String city;
  final String country;
  final String timezone;
  final String appVersion;
  final bool isAdmin;
  final String planTier; // 'free' | 'pro'
  final DateTime? proExpiresAt;
  final String? subscriptionNote;
  final String activeDeviceId;
  final String activeDeviceName;
  final String language;
  final String currency;
  final DateTime lastActiveAt;

  const AdminUserModel({
    required this.userId,
    required this.email,
    required this.fullName,
    required this.isOjol,
    required this.city,
    required this.country,
    required this.timezone,
    required this.appVersion,
    required this.isAdmin,
    this.planTier = 'free',
    this.proExpiresAt,
    this.subscriptionNote,
    this.activeDeviceId = '',
    this.activeDeviceName = '',
    this.language = 'id',
    this.currency = 'IDR',
    required this.lastActiveAt,
  });

  bool get isExpired =>
      proExpiresAt != null && proExpiresAt!.isBefore(DateTime.now().toUtc());

  bool get isEffectivePro => isAdmin || (planTier == 'pro' && !isExpired);

  bool get isLifetimePro => planTier == 'pro' && proExpiresAt == null;

  bool get isActive24h =>
      DateTime.now().toUtc().difference(lastActiveAt.toUtc()).inHours < 24;

  int? get remainingProDays {
    if (proExpiresAt == null) return null;
    final diff = proExpiresAt!.difference(DateTime.now().toUtc());
    if (diff.isNegative) return 0;
    return (diff.inHours / 24).ceil();
  }

  factory AdminUserModel.fromJson(Map<String, dynamic> json) {
    return AdminUserModel(
      userId: json['user_id'] as String,
      email: (json['email'] as String?) ?? '',
      fullName: (json['full_name'] as String?) ?? 'Pengguna',
      isOjol: json['is_ojol'] == true,
      city: (json['city'] as String?) ?? 'Indonesia',
      country: (json['country'] as String?) ?? 'Indonesia',
      timezone: (json['timezone'] as String?) ?? 'WIB',
      appVersion: (json['app_version'] as String?) ?? '1.0.0',
      isAdmin: json['is_admin'] == true,
      planTier: (json['plan_tier'] as String?) ?? 'free',
      proExpiresAt: DateTime.tryParse(
        (json['pro_expires_at'] as String?) ?? '',
      ),
      subscriptionNote: json['subscription_note'] as String?,
      activeDeviceId: (json['active_device_id'] as String?) ?? '',
      activeDeviceName: (json['active_device_name'] as String?) ?? '',
      language: (json['language'] as String?) ?? 'id',
      currency: (json['currency'] as String?) ?? 'IDR',
      lastActiveAt:
          DateTime.tryParse((json['last_active_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

class AdminNfcTerminalModel {
  final String terminalId;
  final String label;
  final String category;
  final DateTime? updatedAt;

  const AdminNfcTerminalModel({
    required this.terminalId,
    required this.label,
    required this.category,
    this.updatedAt,
  });

  factory AdminNfcTerminalModel.fromJson(Map<String, dynamic> json) {
    return AdminNfcTerminalModel(
      terminalId: (json['terminal_id'] as String?) ?? '',
      label: (json['label'] as String?) ?? '',
      category: (json['category'] as String?) ?? 'Pembayaran',
      updatedAt: DateTime.tryParse((json['updated_at'] as String?) ?? ''),
    );
  }
}
