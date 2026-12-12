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
    required this.lastActiveAt,
  });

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
      lastActiveAt: DateTime.tryParse(
            (json['last_active_at'] as String?) ?? '',
          ) ??
          DateTime.now(),
    );
  }
}