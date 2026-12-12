class AppStrings {
  final String lang;
  const AppStrings(this.lang);

  bool get isEn => lang == 'en';

  String get navHome => isEn ? 'Home' : 'Beranda';
  String get navInstallments => isEn ? 'Bills' : 'Cicilan';
  String get navOjol => 'Ojol';
  String get navAnalytics => isEn ? 'Analytics' : 'Analisa';
  String get settingsTitle => isEn ? 'Settings' : 'Pengaturan';
  String get cycleLabel => isEn ? 'Cycle' : 'Periode';
  String get daysToPayday => isEn ? 'days to payday' : 'hari gajian';
  String get saveConfig => isEn ? 'Save Settings' : 'Simpan Pengaturan';
  String get netWorth => isEn ? 'TOTAL NET WORTH' : 'TOTAL KEKAYAAN BERSIH';
  String get safeRemaining => isEn ? 'Safe Balance' : 'Sisa Aman';
  String get recentMutations => isEn ? 'RECENT TRANSACTIONS' : 'MUTASI TERBARU';
  String get seeAll => isEn ? 'See All' : 'Cek Mutasi';
}