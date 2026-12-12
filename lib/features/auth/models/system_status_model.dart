class SystemStatusModel {
  final bool isMaintenance;
  final String bannerTitle;
  final String bannerMessage;
  final String minAppVersion;

  const SystemStatusModel({
    this.isMaintenance = false,
    this.bannerTitle = '',
    this.bannerMessage = '',
    this.minAppVersion = '1.0.0',
  });

  bool get hasAnnouncement =>
      !isMaintenance &&
      (bannerTitle.trim().isNotEmpty || bannerMessage.trim().isNotEmpty);

  factory SystemStatusModel.fromJson(Map<String, dynamic> json) {
    return SystemStatusModel(
      isMaintenance: json['is_maintenance'] == true,
      bannerTitle: (json['banner_title'] as String?) ?? '',
      bannerMessage: (json['banner_message'] as String?) ?? '',
      minAppVersion: (json['min_app_version'] as String?) ?? '1.0.0',
    );
  }
}