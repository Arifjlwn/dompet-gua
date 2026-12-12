import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/user_prefs_provider.dart';

class AppStrings {
  final String lang;
  const AppStrings(this.lang);

  bool get isEn => lang == 'en';

  // Navigasi & Shell
  String get navHome => isEn ? 'Home' : 'Beranda';
  String get navInstallments => isEn ? 'Bills' : 'Cicilan';
  String get navOjol => 'Ojol';
  String get navAnalytics => isEn ? 'Analytics' : 'Analisa';
  String get cycleLabel => isEn ? 'Cycle' : 'Periode';
  String get daysToPayday => isEn ? 'days to payday' : 'hari gajian';
  String get nfcTooltip => isEn ? 'Check NFC Balance' : 'Cek Saldo NFC';
  String get pressBackAgain => isEn
      ? 'Press back again to exit DompetGua'
      : 'Tekan kembali sekali lagi untuk keluar';

  // Dashboard
  String get netWorth => isEn ? 'TOTAL NET WORTH' : 'TOTAL KEKAYAAN BERSIH';
  String get safeRemaining => isEn ? 'Safe Balance' : 'Sisa Aman';
  String get recentMutations => isEn ? 'RECENT TRANSACTIONS' : 'MUTASI TERBARU';
  String get seeAll => isEn ? 'See All' : 'Cek Mutasi';

  // Setup Awal
  String get setupTitle => isEn ? 'Set Up Your Profile' : 'Siapkan Profilmu';
  String get setupSubtitle => isEn
      ? 'Customize your name, language, currency, and daily workspace.'
      : 'Atur nama, bahasa, mata uang, dan tampilan menu harianmu.';
  String get fullNameLabel => isEn ? 'Full Name' : 'Nama Lengkap';
  String get languageLabel => isEn ? 'Language' : 'Bahasa';
  String get currencyLabel => isEn ? 'Currency' : 'Mata Uang';
  String get themeLabel => isEn ? 'Appearance Theme' : 'Tema Tampilan';
  String get themeSystem => isEn ? 'System' : 'Sistem';
  String get themeDark => isEn ? 'Dark' : 'Gelap';
  String get themeLight => isEn ? 'Light' : 'Terang';
  String get userProfileHeader =>
      isEn ? 'SELECT USER PROFILE' : 'PILIH PROFIL PENGGUNA';
  String get ojolRoleTitle =>
      isEn ? 'Ride-Hailing Driver / Courier' : 'Driver Ojol / Mitra Kurir';
  String get ojolRoleSub => isEn
      ? 'Enable Ojol tab, shift income tracker & target calculator.'
      : 'Aktifkan tab Ojol, kalkulator target setoran & rekap shift.';
  String get generalRoleTitle =>
      isEn ? 'General User (Personal Finance)' : 'Pengguna Umum (Non-Ojol)';
  String get generalRoleSub => isEn
      ? 'Clean navigation focused on Wallets, Bills & Analytics.'
      : 'Tampilan bersih fokus ke Dompet, Cicilan & Dashboard Analisa.';
  String get startAppBtn =>
      isEn ? 'Start Using DompetGua' : 'Mulai Pakai DompetGua';

  // Pengaturan
  String get settingsTitle => isEn ? 'Settings' : 'Pengaturan';
  String get saveConfig => isEn ? 'Save Settings' : 'Simpan Pengaturan';
  String get savingText => isEn ? 'Saving...' : 'Menyimpan...';
  String get secAdmin => isEn ? 'CREATOR CONTROLS' : 'KONTROL PEMBUAT APLIKASI';
  String get secPlan => isEn ? 'MEMBERSHIP PLAN' : 'PAKET KEANGGOTAAN';
  String get secSecurity =>
      isEn ? 'SECURITY & BIOMETRICS' : 'KEAMANAN & BIOMETRIK';
  String get secAppearance =>
      isEn ? 'APPEARANCE, LANGUAGE & CURRENCY' : 'TAMPILAN, BAHASA & MATA UANG';
  String get secCycle =>
      isEn ? 'PAYDAY CYCLE & BUDGET' : 'SIKLUS GAJIAN & ANGGARAN';
  String get secTarget => isEn ? 'TARGETS & REMINDERS' : 'TARGET & PENGINGAT';
  String get secData => isEn ? 'DATA & BACKUP' : 'DATA & BACKUP';
  String get secLegal => isEn ? 'ABOUT & LEGAL' : 'TENTANG & LEGAL';
  String get ojolToggleTitle =>
      isEn ? 'Enable Ojol & Shift Mode' : 'Aktifkan Menu Ojol & Shift Narik';
  String get ojolToggleSub => isEn
      ? 'Show Ojol tab and daily shift target calculator'
      : 'Tampilkan tab Ojol & kalkulator target setoran';
}

final appStringsProvider = Provider<AppStrings>((ref) {
  final lang = ref.watch(userPrefsProvider.select((s) => s.languageCode));
  return AppStrings(lang);
});