import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/user_prefs_provider.dart';

class AppStrings {
  final String lang;
  const AppStrings(this.lang);

  bool get isEn => lang == 'en';

  // Umum
  String get cancel => isEn ? 'Cancel' : 'Batal';
  String get save => isEn ? 'Save' : 'Simpan';
  String get savingText => isEn ? 'Saving...' : 'Menyimpan...';
  String get delete => isEn ? 'Delete' : 'Hapus';
  String get close => isEn ? 'Close' : 'Tutup';
  String get addBtn => isEn ? '+ Add' : '+ Tambah';
  String get payBtn => isEn ? 'Pay' : 'Bayar';
  String get resetBtn => 'Reset';
  String get copiedToClipboard =>
      isEn ? 'Copied to clipboard!' : 'Disalin ke clipboard!';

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

  // Welcome & Maintenance
  String get smartFintechBadge => 'SMART PERSONAL FINTECH';
  String get welcomeHeadline => isEn
      ? 'Master Cashflow, Bills & Daily Targets.'
      : 'Kendalikan Arus Kas, Cicilan & Target Harian.';
  String get welcomeSubheadline => isEn
      ? 'Track bank accounts, e-wallets, PayLater limits, and installments in one place—with Google Cloud Sync or Local Mode.'
      : 'Pantau saldo bank, e-wallet, limit PayLater, dan jadwal angsuran dalam satu layar—bisa pakai akun Google maupun tanpa login.';
  String get loginGoogleCloudBtn => isEn
      ? 'Continue with Google (Cloud Sync)'
      : 'Masuk dengan Google (Cloud Sync)';
  String get continueLocalBtn => isEn
      ? 'Continue Without Login (Local Device)'
      : 'Lanjut Tanpa Login (Simpan di HP Saja)';
  String get maintenanceDefaultTitle => isEn
      ? 'System Maintenance in Progress'
      : 'Pemeliharaan Sistem Sedang Berlangsung';
  String get maintenanceDefaultMsg => isEn
      ? 'We are upgrading our servers and security. Please check back shortly.'
      : 'Kami sedang melakukan peningkatan layanan server & keamanan. Silakan coba beberapa saat lagi.';
  String get retryServerBtn =>
      isEn ? 'Check Server Status Again' : 'Cek Status Server Lagi';
  String get adminLoginBypassBtn =>
      isEn ? 'Admin Sign-In Access' : 'Akses Login Admin';
  String get kickedDeviceTitle => isEn
      ? 'Logged Out — Active on Another Device'
      : 'Sesi Berakhir — Login di Perangkat Lain';
  String kickedDeviceBody(String deviceName) => isEn
      ? 'Your account just signed in on $deviceName. For financial security, 1 account can only be active on 1 device at a time.'
      : 'Akun kamu baru saja masuk di $deviceName. Demi keamanan saldo, 1 akun hanya bisa aktif di 1 perangkat.';
  String get singleDeviceBadge =>
      isEn ? '1-DEVICE GUARD' : 'PROTEKSI 1 PERANGKAT';

  // Dashboard & Dompet
  String get netWorth => isEn ? 'TOTAL NET WORTH' : 'TOTAL KEKAYAAN BERSIH';
  String get hide => isEn ? 'Hide' : 'Sembunyikan';
  String get show => isEn ? 'Show' : 'Tampilkan';
  String get safeRemaining => isEn ? 'Safe Balance' : 'Sisa Aman';
  String get dailyLimit => isEn ? 'Daily Limit' : 'Limit / Hari';
  String get weeklyLimit => isEn ? 'Weekly Limit' : 'Limit / Minggu';
  String get bills30Days => isEn ? '30-day bills' : 'Cicilan 30 hari';
  String get myWalletsHeader =>
      isEn ? 'MY WALLETS & CARDS' : 'DOMPET & KARTU SAYA';
  String get catAll => isEn ? 'All' : 'Semua';
  String get catBankCash => isEn ? 'Bank & Cash' : 'Bank & Tunai';
  String get catEwallet => 'E-Wallet';
  String get catNfc => isEn ? 'NFC Card' : 'Kartu NFC';
  String get catCredit => isEn ? 'Credit & PayLater' : 'Kredit & PayLater';
  String get subtotalCategory =>
      isEn ? 'Category subtotal' : 'Subtotal kategori ini';
  String get totalCreditLimitRemaining =>
      isEn ? 'Remaining credit limit' : 'Total sisa limit kredit';
  String get emptyWallets => isEn
      ? 'No wallets yet. Tap + Add to get started.'
      : 'Belum ada dompet. Ketuk + Tambah untuk mulai.';
  String get emptyCategoryWallets => isEn
      ? 'No wallets or cards in this category.'
      : 'Belum ada kartu/dompet di kategori ini.';
  String get addWalletTitle =>
      isEn ? 'Add Wallet / Card' : 'Tambah Dompet / Kartu';
  String get editWalletTitle =>
      isEn ? 'Edit Wallet / Card' : 'Edit Dompet / Kartu';
  String get accountTypeLabel =>
      isEn ? 'Account / Card Type' : 'Jenis Akun / Kartu';
  String get walletNameLabel =>
      isEn ? 'Wallet / Card Name' : 'Nama Dompet / Kartu';
  String get creditNameLabel =>
      isEn ? 'Card / PayLater Name' : 'Nama Kartu / PayLater';
  String get maxLimitLabel =>
      isEn ? 'Total Credit Limit' : 'Total Plafon / Limit';
  String get availLimitLabel =>
      isEn ? 'Available Limit Now' : 'Sisa Limit Tersedia';
  String get initialBalanceLabel => isEn ? 'Initial Balance' : 'Saldo Awal';
  String get currentBalanceLabel => isEn ? 'Current Balance' : 'Saldo Saat Ini';
  String get dueDayLabel =>
      isEn ? 'Monthly Due Day (1-31)' : 'Tgl Jatuh Tempo (1-31)';
  String get saveWalletBtn => isEn ? 'Save Wallet' : 'Simpan Dompet';
  String get scanNfcBtn =>
      isEn ? 'Scan Card via NFC' : 'Scan Saldo Kartu via NFC';
  String get scanningNfcBtn =>
      isEn ? 'Waiting for NFC Tap...' : 'Menunggu Tap Kartu NFC...';
  String get editLimitDue =>
      isEn ? 'Edit Limit & Due Date' : 'Edit Limit & Jatuh Tempo';
  String get editWalletInfo =>
      isEn ? 'Edit Wallet Name & Balance' : 'Edit Nama & Saldo Dompet';
  String get deleteWallet =>
      isEn ? 'Delete Wallet / Card' : 'Hapus Dompet / Kartu';

  // Mutasi & Transaksi
  String get recentMutations => isEn ? 'RECENT TRANSACTIONS' : 'MUTASI TERBARU';
  String get seeAll => isEn ? 'See All' : 'Cek Mutasi';
  String get mutationHistoryTitle =>
      isEn ? 'Account Mutations' : 'Mutasi Rekening';
  String get allAccountsLabel => isEn ? 'All Accounts' : 'Semua Rekening';
  String get allTimeLabel => isEn ? 'All Time' : 'Semua Waktu';
  String get todayLabel => isEn ? 'Today' : 'Hari Ini';
  String get last7DaysLabel => isEn ? 'Last 7 Days' : '7 Hari Terakhir';
  String get last30DaysLabel => isEn ? 'Last 30 Days' : '30 Hari Terakhir';
  String get customDateLabel => isEn ? 'Custom Range' : 'Pilih Tanggal';
  String get searchTxHint =>
      isEn ? 'Search transaction notes...' : 'Cari catatan transaksi...';
  String get txCountUnit => isEn ? 'transactions' : 'transaksi';
  String get emptyMutationsPeriod => isEn
      ? 'No mutations in this period'
      : 'Belum ada mutasi di periode ini';
  String get filterAll => isEn ? 'All' : 'Semua';
  String get filterOut => isEn ? 'Expense' : 'Keluar';
  String get filterIn => isEn ? 'Income' : 'Masuk';
  String get filterOjol => 'Ojol';
  String get emptyMutationsFilter => isEn
      ? 'No transactions found for this filter.'
      : 'Belum ada transaksi pada filter ini.';
  String get recordTxTitle => isEn ? 'Record Transaction' : 'Catat Transaksi';
  String get editTxTitle => isEn ? 'Edit Transaction' : 'Edit Transaksi';
  String get quickCatHeader => isEn ? 'CATEGORY' : 'KATEGORI TRANSAKSI';
  String get amountLabel => isEn ? 'Amount' : 'Nominal';
  String get calcResultBtn => isEn ? '= Calculate' : '= Hitung Hasil';
  String get selectWalletLabel =>
      isEn ? 'Select Wallet / Card' : 'Pilih Dompet / Kartu';
  String get fromWalletLabel => isEn ? 'From Wallet' : 'Dari Dompet';
  String get toWalletLabel => isEn ? 'To Wallet' : 'Ke Dompet Tujuan';
  String get optionalNoteLabel =>
      isEn ? 'Additional Note (Optional)' : 'Catatan Tambahan (Opsional)';
  String get txTimeHeader => isEn ? 'TRANSACTION TIME' : 'WAKTU TRANSAKSI';
  String get nowLabel => isEn ? 'Now' : 'Sekarang';
  String get yesterdayLabel => isEn ? 'Yesterday' : 'Kemarin';
  String get saveTxBtn => isEn ? 'Save Transaction' : 'Simpan Transaksi';
  String get saveChangesBtn => isEn ? 'Save Changes' : 'Simpan Perubahan';
  String get deleteTxTitle =>
      isEn ? 'Delete Transaction?' : 'Hapus Transaksi?';
  String get deleteTxConfirm => isEn
      ? 'Wallet balance will be automatically refunded.'
      : 'Saldo dompet akan dikembalikan otomatis.';
  String get deleteAndRefundBtn =>
      isEn ? 'Delete & Refund' : 'Hapus & Kembalikan';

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

  // Pengaturan & Admin
  String get settingsTitle => isEn ? 'Settings' : 'Pengaturan';
  String get saveConfig => isEn ? 'Save Settings' : 'Simpan Pengaturan';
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
  String get adminCenterTitle => 'Admin Command Center';
  String get adminCenterSub => isEn
      ? 'View registered users, global map & maintenance mode'
      : 'Lihat pengguna terdaftar, peta sebaran & mode maintenance';
  String get totalUsersHeader => isEn ? 'TOTAL USERS' : 'TOTAL PENGGUNA';
  String get ojolPartnersHeader => isEn ? 'OJOL PARTNERS' : 'MITRA OJOL';
  String get userMapHeader =>
      isEn ? 'USER DISTRIBUTION MAP' : 'PETA SEBARAN PENGGUNA';
  String get regionsUnit => isEn ? 'Regions' : 'Wilayah';
  String get usersUnit => isEn ? 'users' : 'user';
  String get globalMaintenanceHeader =>
      isEn ? 'GLOBAL MAINTENANCE MODE' : 'MODE MAINTENANCE GLOBAL';
  String get globalMaintenanceSub => isEn
      ? 'Temporarily lock access for non-admin users'
      : 'Kunci sementara akses user non-admin';
  String get announcementTitleLabel =>
      isEn ? 'Announcement Title' : 'Judul Pengumuman';
  String get announcementBodyLabel =>
      isEn ? 'Banner Message' : 'Isi Pesan Banner';
  String get applyBroadcastBtn =>
      isEn ? 'Apply to All Users' : 'Terapkan ke Semua Pengguna';
  String get clearBannerBtn =>
      isEn ? 'Normalize Server & Clear Banner' : 'Normalisasi & Hapus Banner';
  String get registeredUsersHeader =>
      isEn ? 'REGISTERED USERS' : 'DAFTAR PENGGUNA';
  String get ojolModeTag => isEn ? 'Ojol Mode' : 'Mode Ojol';
  String get generalModeTag => isEn ? 'General' : 'Umum';
  String get broadcastAppliedMsg => isEn
      ? 'System status & banner updated live!'
      : 'Status sistem & pengumuman berhasil diperbarui live!';
  String get bannerClearedMsg => isEn
      ? 'Maintenance turned off & banner cleared!'
      : 'Maintenance dimatikan & seluruh banner dibersihkan!';

  String get planProActive =>
      isEn ? 'DompetGua PRO Active' : 'DompetGua PRO Aktif';
  String get planFreeActive => 'DompetGua Free Tier';
  String get planSub => isEn
      ? 'Compare Free vs Pro tiers & Midtrans readiness'
      : 'Lihat perbandingan fitur Free vs Pro & Midtrans';
  String get pinLockTitle => isEn ? '6-Digit PIN Lock' : 'Kunci PIN 6-Digit';
  String get pinLockSub => isEn
      ? 'Require PIN verification when opening DompetGua'
      : 'Wajib verifikasi saat membuka DompetGua';
  String get biometricTitle =>
      isEn ? 'Fingerprint / Face Unlock' : 'Sidik Jari / Pengenalan Wajah';
  String get biometricSub => isEn
      ? 'Quick unlock using device biometrics'
      : 'Buka kunci cepat menggunakan biometrik HP';
  String get changePinTitle =>
      isEn ? 'Change 6-Digit PIN' : 'Ubah PIN 6-Digit';
  String get changePinSub => isEn
      ? 'Update your device security PIN'
      : 'Ganti kombinasi PIN keamanan perangkat';
  String get lockNowTitle =>
      isEn ? 'Lock App Now' : 'Kunci Aplikasi Sekarang';
  String get lockNowSub => isEn
      ? 'Hide balances and require PIN / Biometrics immediately'
      : 'Tutup layar saldo dan minta PIN / Biometrik';
  String get ojolToggleTitle =>
      isEn ? 'Enable Ojol & Shift Mode' : 'Aktifkan Menu Ojol & Shift Narik';
  String get ojolToggleSub => isEn
      ? 'Show Ojol tab and daily shift target calculator'
      : 'Tampilkan tab Ojol & kalkulator target setoran';
  String get paydayLabel => isEn ? 'Payday Date' : 'Tanggal Gajian';
  String get paydayHint =>
      isEn ? 'Monthly Payday (1 - 31)' : 'Tanggal Gajian Rutin (1 - 31)';
  String get weeklyDividerLabel =>
      isEn ? 'Weekly Safe Budget Divider' : 'Pembagi Jatah Aman Mingguan';
  String get weeks4Label =>
      isEn ? '4 Weeks (Standard)' : '4 Minggu (Standar)';
  String get weeks5Label => isEn ? '5 Weeks (Strict)' : '5 Minggu (Ketat)';
  String get ojolSubsidyLabel =>
      isEn ? 'Bill Subsidy from Ojol' : 'Subsidi Cicilan dari Ojol';
  String get ojolSubsidyHint =>
      isEn ? 'Bill Subsidy Target (%)' : 'Target Subsidi Cicilan (%)';
  String get reminderLabel =>
      isEn ? 'Due Date Reminder' : 'Pengingat Jatuh Tempo';
  String get reminderHint =>
      isEn ? 'Remind Days Before Due' : 'Pengingat Sebelum Tempo (Hari)';
  String get reportEmailsLabel =>
      isEn ? 'Monthly Report Emails' : 'Email Laporan Bulanan';
  String get exportCsvTitle =>
      isEn ? 'Export Transactions to CSV' : 'Ekspor Mutasi ke CSV';
  String get exportCsvSub => isEn
      ? 'Copy report for Excel / Google Sheets'
      : 'Salin laporan untuk Excel / Google Sheets';
  String get resetTxTitle =>
      isEn ? 'Clear Transaction History' : 'Bersihkan Riwayat Transaksi';
  String get resetTxSub => isEn
      ? 'Delete test mutations (wallet balances stay safe)'
      : 'Hapus catatan mutasi uji coba (saldo tetap aman)';
  String get privacyTitle => isEn ? 'Privacy Policy' : 'Kebijakan Privasi';
  String get privacySub => isEn
      ? 'Protection & encryption of user financial data'
      : 'Perlindungan & enkripsi data keuangan pengguna';
  String get termsTitle => isEn ? 'Terms of Service' : 'Ketentuan Layanan';
  String get termsSub => isEn
      ? 'Rules for using DompetGua application'
      : 'Aturan penggunaan aplikasi DompetGua';
  String get localModeTitle =>
      isEn ? 'Local Mode (Device Only)' : 'Mode Lokal (HP Saja)';
  String get localModeSub => isEn
      ? 'Data is stored locally on this device'
      : 'Data tersimpan lokal di perangkat ini';
  String get verifiedGoogleTitle =>
      isEn ? 'Verified Google Account' : 'Akun Google Terverifikasi';
  String get badgeLocal => isEn ? 'LOCAL' : 'LOKAL HP';
  String get badgeRls => isEn ? 'RLS ACTIVE' : 'RLS AKTIF';
  String get statAccounts => isEn ? 'Wallets' : 'Akun';
  String get statMutations => isEn ? 'Txns' : 'Mutasi';
  String get statBills => isEn ? 'Bills' : 'Cicilan';
  String get linkGoogleBtn =>
      isEn ? 'Sign In / Link Google Account' : 'Masuk / Tautkan Akun Google';
  String get signOutGuestBtn =>
      isEn ? 'Exit & Repeat Initial Setup' : 'Keluar & Ulangi Setup Awal';
  String get signOutGoogleBtn =>
      isEn ? 'Sign Out from Google' : 'Keluar dari Akun Google';

  // Cicilan & Pinjaman
  String get billsTitle =>
      isEn ? 'Bills & Installments' : 'Tagihan & Cicilan';
  String get kindAll => isEn ? 'All' : 'Semua';
  String get kindPaylater => 'PayLater';
  String get kindLoan => isEn ? 'Loan' : 'Pinjaman';
  String get totalActiveDebt =>
      isEn ? 'TOTAL REMAINING DEBT' : 'TOTAL SISA TANGGUNGAN AKTIF';
  String get dueThisMonth => isEn ? 'Due This Month' : 'Tagihan Bulan Ini';
  String get paidLabel => isEn ? 'Paid' : 'Lunas';
  String get tabByAccount => isEn ? 'Accounts' : 'Per Akun';
  String get tabBills => isEn ? 'Bills' : 'Tagihan';
  String get tabPaid => isEn ? 'Paid' : 'Lunas';
  String get emptyBills => isEn
      ? 'No bills in this category. Tap + Add at top right to create a schedule.'
      : 'Belum ada data pada kategori ini. Ketuk + Tambah di kanan atas untuk membuat jadwal.';
  String get remainingBill => isEn ? 'Remaining' : 'Sisa Tagihan';
  String get dueDateLabel => isEn ? 'Due' : 'Jatuh tempo';
  String get showDetails =>
      isEn ? 'Show Details & Contracts' : 'Lihat Jadwal & Kontrak';
  String get hideDetails => isEn ? 'Hide Details' : 'Sembunyikan Rincian';
  String get addBillSheetTitle =>
      isEn ? 'Record Installment / PayLater' : 'Catat Cicilan / PayLater';
  String get addLoanSheetTitle =>
      isEn ? 'Record Cash Loan' : 'Catat Tagihan Pinjaman';
  String get newBillTab => isEn ? 'New Bill' : 'Cicilan Baru';
  String get newLoanTab => isEn ? 'New Loan (Disburse)' : 'Pinjaman Baru';
  String get ongoingTab => isEn ? 'Ongoing' : 'Sudah Berjalan';
  String get providerNameLabel =>
      isEn ? 'Provider / Account Name' : 'Nama Penyedia / Akun';
  String get subNoteLabel =>
      isEn ? 'Contract Note (Optional)' : 'Keterangan Kontrak (Opsional)';
  String get scheduleSchemeHeader =>
      isEn ? 'INSTALLMENT SCHEME' : 'SKEMA ANGSURAN';
  String get fixedMonthlyLabel => isEn ? 'Fixed' : 'Nominal Sama';
  String get variableMonthlyLabel => isEn ? 'Variable' : 'Beda per Bulan';
  String get monthlyBillLabel =>
      isEn ? 'Monthly Bill Amount' : 'Nominal Tagihan / Bulan';
  String get tenorMonthsLabel => isEn ? 'Tenor (Months)' : 'Tenor (Bulan)';
  String get firstBillStartHeader =>
      isEn ? 'FIRST BILL STARTS' : 'TAGIHAN BERIKUTNYA MULAI';
  String get thisMonthLabel => isEn ? 'This Month' : 'Bulan Ini';
  String get nextMonthLabel => isEn ? 'Next Month' : 'Bulan Depan';
  String get totalCommitmentHeader =>
      isEn ? 'TOTAL OBLIGATION' : 'TOTAL SISA KEWAJIBAN';
  String get nearestDueHeader =>
      isEn ? 'NEAREST DUE DATE' : 'JATUH TEMPO TERDEKAT';
  String get createScheduleBtn =>
      isEn ? 'Create Schedule' : 'Buat Jadwal Cicilan';
  String get disburseAndCreateBtn =>
      isEn ? 'Disburse & Create Schedule' : 'Cairkan & Buat Jadwal';
  String get saveOngoingBtn =>
      isEn ? 'Save Ongoing Schedule' : 'Simpan Sisa Angsuran';
  String get confirmPayTitle =>
      isEn ? 'Confirm Payment' : 'Konfirmasi Pembayaran';
  String get payConsolidatedTitle =>
      isEn ? 'Pay Consolidated Bill' : 'Bayar Gabungan';
  String get deductWalletSwitch => isEn
      ? 'Deduct Bank / E-Wallet Balance'
      : 'Potong Saldo Rekening / E-Wallet';
  String get fundingSourceLabel => isEn ? 'Funding Source' : 'Sumber Dana';
  String get restoreLimitSwitch =>
      isEn ? 'Restore Credit / Loan Limit' : 'Pulihkan Limit Kredit / Pinjaman';
  String get creditAccountLabel =>
      isEn ? 'Credit / Loan Account' : 'Akun Kredit / Pinjaman';
  String get insufficientBalanceMsg =>
      isEn ? 'Insufficient wallet balance' : 'Saldo sumber dana kurang';
  String get remainingAfterPayMsg =>
      isEn ? 'Remaining balance after pay' : 'Sisa saldo setelah bayar';
  String get confirmPayBtn => isEn ? 'Confirm Payment' : 'Konfirmasi Bayar';

  // Ojol & Shift Dialogs
  String get ojolHeroHeader => isEn ? 'OJOL THIS CYCLE' : 'OJOL PERIODE INI';
  String get ojolTargetLabel => isEn ? 'Monthly Target' : 'Target Bulanan';
  String get ojolWeeklyTarget => isEn ? 'Weekly Target' : 'Target / Minggu';
  String get shiftModeHeader =>
      isEn ? 'MULTI-ACCOUNT SHIFT MODE' : 'MODE SHIFT NARIK (MULTI-AKUN)';
  String get shiftModeDesc => isEn
      ? 'Run GoCar + GrabCar simultaneously, log fuel/toll/reimbursements, and deposit net profit automatically.'
      : 'Nyalakan beberapa akun sekaligus, catat bensin/tol/rembes, lalu setor profit bersih otomatis.';
  String get startShiftBtn =>
      isEn ? 'Start Driving Shift' : 'Mulai Shift Narik Sekarang';
  String get stopShiftBtn => isEn ? 'Stop & Close Shift' : 'Stop & Tutup Shift';
  String get orderCalcHeader =>
      isEn ? 'ORDER TARGET CALCULATOR' : 'KALKULATOR KEJAR SETORAN';
  String get avgFareLabel =>
      isEn ? 'Average Fare / Order' : 'Rata-rata Ongkos / Order';
  String get tripHistoryHeader => isEn ? 'SHIFT HISTORY' : 'RIWAYAT TARIKAN';
  String get thisCycle => isEn ? 'This Cycle' : 'Periode Ini';
  String get startShiftDialogTitle =>
      isEn ? 'Start Driving Shift' : 'Mulai Shift Narik';
  String get activePlatformsHeader =>
      isEn ? 'ACTIVE PLATFORMS (MULTI-SELECT)' : 'AKUN YANG DINYALAKAN (BISA >1)';
  String get addAccountChip => isEn ? '+ Account' : '+ Akun';
  String get addOjolAccountTitle =>
      isEn ? 'Add Ojol Platform' : 'Tambah Akun Ojol';
  String get shiftStartTimeHeader =>
      isEn ? 'SHIFT START TIME' : 'WAKTU MULAI NARIK';
  String get changeDateBtn => isEn ? 'Change Date' : 'Ubah Tgl';
  String get changeTimeBtn => isEn ? 'Change Time' : 'Ubah Jam';
  String get startingCapitalLabel =>
      isEn ? 'Starting Cash Capital' : 'Modal Awal di Tangan';
  String get goDriveBtn => isEn ? 'Start Shift!' : 'Gass Narik!';
  String get logExpenseTitle =>
      isEn ? 'Log Shift Expense' : 'Catat Biaya Shift';
  String get expenseTypeLabel =>
      isEn ? 'Expense Category' : 'Jenis Pengeluaran';
  String get reimbursedSwitchTitle =>
      isEn ? 'Reimbursed by Passenger?' : 'Dirembes Konsumen?';
  String get reimbursedSwitchSub => isEn
      ? 'If enabled, does not deduct net profit'
      : 'Jika aktif, tidak memotong profit bersih';
  String get addExpenseBtn => isEn ? 'Add Expense' : 'Tambahkan';
  String get closeShiftTitle =>
      isEn ? 'Close Shift & Deposit' : 'Tutup Shift & Setor Hasil';
  String get invalidTimeRangeMsg => isEn
      ? 'Stop time cannot be earlier than start time.'
      : 'Waktu stop lebih awal dari waktu mulai.';
  String get opsCostLabel =>
      isEn ? 'Operational Cost' : 'Biaya Operasional';
  String get reimbursedLabel =>
      isEn ? 'Reimbursed (Safe)' : 'Dirembes Konsumen';
  String get grossIncomeHeader =>
      isEn ? 'GROSS INCOME PER PLATFORM' : 'PENDAPATAN KOTOR PER AKUN';
  String get depositToWalletLabel =>
      isEn ? 'Deposit Net Profit to Wallet' : 'Setor Profit Bersih ke Dompet';
  String get netProfitHeader =>
      isEn ? 'NET PROFIT' : 'PROFIT BERSIH (NETTO)';
  String get avgPerHourHeader => isEn ? 'AVG / HOUR' : 'RATA-RATA / JAM';
  String get saveAndDepositBtn =>
      isEn ? 'Save & Deposit Net Profit' : 'Simpan & Setor Profit Bersih';

  // NFC Scanner & Receipt
  String get nfcTitle => isEn ? 'NFC Card Reader' : 'Cek Saldo NFC';
  String get readyToScanTitle => isEn ? 'Ready to scan' : 'Siap memindai';
  String get tapCardInstruction => isEn
      ? 'Hold your e-Money card against the back of your phone.'
      : 'Tempelkan kartu ke belakang ponsel.';
  String get scanCardBtn => isEn ? 'Scan Card' : 'Pindai Kartu';
  String get scanningBtn => isEn ? 'Scanning...' : 'Memindai...';
  String get noCardScannedTitle =>
      isEn ? 'No Card Scanned Yet' : 'Belum Ada Kartu Dipindai';
  String get noCardScannedSub => isEn
      ? 'Tap "Scan Card" and hold Mandiri e-Money, Flazz, TapCash, Brizzi, or KMT to the back of your phone.'
      : 'Tekan "Pindai Kartu" lalu tempelkan Mandiri e-Money, Flazz, TapCash, Brizzi, atau KMT ke belakang HP.';
  String get balanceHeader => isEn ? 'BALANCE' : 'SALDO';
  String get lastScannedLabel =>
      isEn ? 'Last scanned' : 'Terakhir dipindai';
  String get fromCardTab => isEn ? 'From Card' : 'Dari Kartu';
  String get savedTab => isEn ? 'Saved' : 'Tersimpan';
  String get topUpLabel => 'Top up';
  String get spentLabel => isEn ? 'Spent' : 'Terpakai';
  String get endingBalanceLabel =>
      isEn ? 'Ending balance' : 'Saldo akhir';
  String get onCardChip => isEn ? 'On card chip' : 'Di chip kartu';
  String get autoSavedLabel =>
      isEn ? 'Auto-saved' : 'Tersimpan otomatis';
  String get locationLabel => isEn ? 'Location' : 'Lokasi';
  String get cardNameTitle => isEn ? 'Card Label' : 'Nama Kartu';
  String get txDetailTitle =>
      isEn ? 'Transaction Detail' : 'Detail Transaksi';
  String get receiptPreviewTitle =>
      isEn ? 'Digital Receipt Preview' : 'Pratinjau Struk Digital';
  String get receiptImageBtn => isEn ? 'Receipt Image' : 'Gambar Struk';
  String get copyReceiptBtn => isEn ? 'Copy Receipt' : 'Salin Struk';
  String get sourceLabel => isEn ? 'Source' : 'Sumber';
  String get transactionLabel => isEn ? 'Transaction' : 'Transaksi';
  String get dateLabel => isEn ? 'Date' : 'Tanggal';
  String get fareLabel => isEn ? 'Amount' : 'Tarif';
  String get balanceLabel => isEn ? 'Balance' : 'Saldo';
  String get activityHeader => isEn ? 'Activity / Note' : 'Kegiatan / Catatan';
  String get noteLabel => isEn ? 'Note' : 'Keterangan';
  String get topUpSourceTitle =>
      isEn ? 'Top Up Source' : 'Sumber Top Up';
  String get merchantLocationTitle =>
      isEn ? 'Merchant / Gate Name' : 'Nama Lokasi / Merchant';

  // Analisa
  String get cycleOnlyTab => isEn ? 'Current Cycle' : 'Periode Gajian Ini';
  String get allHistoryTab => isEn ? 'All History' : 'Semua Riwayat';
  String get netCashflowHeader =>
      isEn ? 'NET CASHFLOW' : 'ARUS KAS BERSIH (CASHFLOW)';
  String get totalInLabel => isEn ? 'Total Income' : 'Total Masuk';
  String get dailyBurnLabel => isEn ? 'Daily Burn Rate' : 'Burn Rate / Hari';
  String get healthScoreHeader =>
      isEn ? 'FINANCIAL HEALTH SCORE' : 'SKOR KESEHATAN FINANSIAL';
  String get liquidAssetsLabel => isEn ? 'Liquid Assets' : 'Aset Likuid';
  String get assetAllocHeader =>
      isEn ? 'CASH & ACCOUNT ALLOCATION' : 'ALOKASI ASET TUNAI & REKENING';
  String get categorySpendHeader =>
      isEn ? 'EXPENSE BY CATEGORY' : 'DISTRIBUSI PENGELUARAN PER KATEGORI';
  String get emptyExpensePeriod => isEn
      ? 'No expenses recorded in this period.'
      : 'Belum ada transaksi pengeluaran pada periode ini.';
  String get simulatorHeader =>
      isEn ? 'FINANCIAL SIMULATOR' : 'SIMULASI FINANSIAL & TARGET';
  String get simulatorDesc => isEn
      ? 'Simulate extra monthly savings to pay off debt and build your emergency fund.'
      : 'Simulasikan kemampuan sisih dana tambahan per bulan untuk pelunasan cicilan & dana darurat.';
  String get monthlySaveLabel =>
      isEn ? 'Monthly Extra Savings' : 'Kemampuan Sisih Dana / Bulan';
  String get debtFreeEstTitle =>
      isEn ? 'Estimated Debt-Free Time' : 'Estimasi Bebas Sisa Cicilan';
  String get emergencyFundTitle =>
      isEn ? 'Ideal Emergency Fund (3x Expense)' : 'Dana Darurat Ideal (3x Pengeluaran)';
  String get monthsUnit => isEn ? 'Months' : 'Bulan';
  String get safeBadge => isEn ? 'SAFE' : 'AMAN';

  // PIN & Paket Pro
  String get enterPinTitle =>
      isEn ? 'Enter Security PIN' : 'Masukkan PIN Keamanan';
  String get enterPinSub => isEn
      ? 'Enter your 6-digit PIN to unlock DompetGua'
      : 'Masukkan 6 digit PIN untuk membuka DompetGua';
  String get enterPinBioSub => isEn
      ? 'Use fingerprint or enter 6-digit PIN'
      : 'Gunakan sidik jari atau masukkan 6 digit PIN';
  String get forgotPinBtn => isEn ? 'Forgot PIN?' : 'Lupa PIN?';
  String get createPinTitle =>
      isEn ? 'Create New 6-Digit PIN' : 'Buat PIN 6-Digit Baru';
  String get confirmPinTitle =>
      isEn ? 'Confirm New PIN' : 'Konfirmasi PIN Baru';
  String get disablePinTitle =>
      isEn ? 'Disable PIN Lock' : 'Nonaktifkan Kunci PIN';
  String get createPinSub => isEn
      ? 'PIN is required whenever opening DompetGua'
      : 'PIN digunakan setiap kali membuka DompetGua';
  String get confirmPinSub => isEn
      ? 'Re-enter the same 6-digit PIN'
      : 'Masukkan ulang 6 digit PIN yang sama';
  String get disablePinSub => isEn
      ? 'Enter current PIN to disable screen lock'
      : 'Masukkan PIN saat ini untuk mematikan kunci layar';
  String get pinMismatchError => isEn
      ? 'PIN does not match. Please try again.'
      : 'Konfirmasi PIN tidak cocok. Ulangi dari awal.';
  String get wrongPinError =>
      isEn ? 'Incorrect current PIN.' : 'PIN saat ini salah.';
  String get planSheetTitle =>
      isEn ? 'DompetGua Plans' : 'Paket DompetGua';
  String get testerTierTitle =>
      isEn ? 'Tier Simulation (Tester Mode)' : 'Simulasi Tier (Mode Tester)';
  String get testerTierSub => isEn
      ? 'Preview Free vs Pro before Midtrans live'
      : 'Uji tampilan Free vs Pro sebelum live Midtrans';
}

final appStringsProvider = Provider<AppStrings>((ref) {
  final lang = ref.watch(userPrefsProvider.select((s) => s.languageCode));
  return AppStrings(lang);
});