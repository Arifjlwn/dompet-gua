class SystemStatusModel {
  /// Diatur saat build rilis Google Play Store:
  /// flutter build appbundle --dart-define=STORE_CHANNEL=play_store
  static const String storeChannel = String.fromEnvironment(
    'STORE_CHANNEL',
    defaultValue: 'direct',
  );
  static const bool isPlayStoreBuild = storeChannel == 'play_store';

  final bool isMaintenance;
  final String bannerTitle;
  final String bannerMessage;
  final String minAppVersion;
  final String billingMode; // 'hidden' | 'license' | 'play_billing'
  final bool enforceProLimits;

  const SystemStatusModel({
    this.isMaintenance = false,
    this.bannerTitle = '',
    this.bannerMessage = '',
    this.minAppVersion = '1.0.0',
    this.billingMode = 'license',
    this.enforceProLimits = false,
  });

  bool get hasAnnouncement =>
      !isMaintenance &&
      (bannerTitle.trim().isNotEmpty || bannerMessage.trim().isNotEmpty);

  /// Mode billing efektif.
  /// Pada build Play Store (`STORE_CHANNEL=play_store`), mode `'license'`
  /// dikunci mati agar tidak pernah muncul walaupun diaktifkan dari Admin.
  String get effectiveBillingMode {
    if (isPlayStoreBuild) {
      return billingMode == 'hidden' ? 'hidden' : 'play_billing';
    }
    return billingMode;
  }

  bool get isSubscriptionVisible => effectiveBillingMode != 'hidden';
  bool get isLicenseMode => effectiveBillingMode == 'license';
  bool get isPlayBillingMode => effectiveBillingMode == 'play_billing';

  static String _normalizeBillingMode(dynamic raw) {
    final value = (raw as String?)?.trim().toLowerCase() ?? '';
    if (value == 'hidden' || value == 'license' || value == 'play_billing') {
      return value;
    }
    return 'license';
  }

  factory SystemStatusModel.fromJson(Map<String, dynamic> json) {
    return SystemStatusModel(
      isMaintenance: json['is_maintenance'] == true,
      bannerTitle: (json['banner_title'] as String?) ?? '',
      bannerMessage: (json['banner_message'] as String?) ?? '',
      minAppVersion: (json['min_app_version'] as String?) ?? '1.0.0',
      billingMode: _normalizeBillingMode(json['billing_mode']),
      enforceProLimits: json['enforce_pro_limits'] == true,
    );
  }
}
