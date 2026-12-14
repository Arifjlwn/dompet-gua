class LegalSectionData {
  final String heading;
  final List<String> paragraphs;
  final List<String> bullets;

  const LegalSectionData({
    required this.heading,
    this.paragraphs = const [],
    this.bullets = const [],
  });
}

class LegalDocumentContent {
  const LegalDocumentContent._();

  static const List<LegalSectionData> privacyId = [
    LegalSectionData(
      heading: '1. Informasi yang Kami Kumpulkan',
      paragraphs: [
        'Jenis data yang diproses oleh DompetGua bergantung pada mode penggunaan yang Anda pilih:',
      ],
      bullets: [
        'Mode Lokal (Tanpa Login): Seluruh catatan dompet, transaksi, jadwal cicilan, dan pengaturan disimpan secara eksklusif di penyimpanan internal perangkat Anda. Kami tidak menerima data keuangan Anda di server cloud.',
        'Mode Cloud Sync (Masuk dengan Google): Apabila Anda menautkan akun Google, kami memproses nama tampilan, alamat email, dan User ID melalui autentikasi resmi Google OAuth.',
        'Data Pencatatan Sukarela: Nama dompet/kartu, saldo, riwayat mutasi, jadwal cicilan, dan catatan shift harian yang Anda input sendiri.',
        'Informasi Keamanan Perangkat: Pengenal perangkat unik (Device ID), model perangkat, dan zona waktu guna menjalankan fitur Proteksi 1 Perangkat (Single-Device Guard).',
      ],
    ),
    LegalSectionData(
      heading: '2. Data yang Tidak Pernah Kami Kumpulkan',
      bullets: [
        'Kami tidak pernah meminta atau menyimpan kata sandi mobile banking, PIN ATM, nomor CVV kartu kredit, maupun kode OTP perbankan Anda.',
        'Kami tidak memiliki akses untuk menarik atau memindahkan dana asli dari rekening bank maupun e-wallet Anda.',
        'Kami tidak menyimpan data biometrik mentah (sidik jari atau pemindaian wajah) di server mana pun.',
      ],
    ),
    LegalSectionData(
      heading: '3. Penggunaan Izin Perangkat (Device Permissions)',
      bullets: [
        'NFC (Near Field Communication): Digunakan hanya untuk membaca saldo terakhir pada chip kartu uang elektronik fisik (e-Money, Flazz, TapCash, Brizzi, KMT) secara lokal di HP Anda.',
        'Biometrik (Fingerprint / Face Unlock): Digunakan untuk autentikasi pembuka kunci layar aplikasi melalui sistem keamanan bawaan Android/iOS.',
        'Notifikasi Lokal: Digunakan untuk menjadwalkan pengingat jatuh tempo tagihan cicilan secara lokal di perangkat Anda.',
        'Akses Internet: Digunakan untuk login Google, sinkronisasi cloud terenkripsi, dan pemeriksaan pembaruan aplikasi.',
      ],
    ),
    LegalSectionData(
      heading: '4. Keamanan & Penyimpanan Data',
      bullets: [
        'PIN keamanan 6-digit diamankan menggunakan algoritma salted cryptographic hash di perangkat Anda dan tidak pernah disimpan dalam bentuk teks biasa.',
        'Pada Mode Cloud Sync, seluruh transmisi data dilindungi enkripsi TLS/HTTPS serta isolasi database Row-Level Security (RLS) sehingga hanya akun Anda yang dapat mengakses data Anda.',
        'Kami tidak pernah menjual, menyewakan, atau membagikan data keuangan Anda kepada pihak ketiga maupun jaringan iklan.',
      ],
    ),
    LegalSectionData(
      heading: '5. Hak Pengguna & Penghapusan Data',
      paragraphs: [
        'Sesuai UU PDP, Anda berhak penuh mengakses, mengekspor (melalui fitur Ekspor CSV di Pengaturan), maupun menghapus data Anda kapan saja.',
        'Untuk permintaan penghapusan akun Cloud dan seluruh data terkait secara permanen, hubungi pengembang melalui email dukungan resmi yang tercantum di halaman Google Play Store DompetGua (diproses maksimal 7×24 jam).',
      ],
    ),
  ];

  static const List<LegalSectionData> privacyEn = [
    LegalSectionData(
      heading: '1. Information We Collect',
      paragraphs: [
        'The data processed by DompetGua depends on the usage mode you select:',
      ],
      bullets: [
        'Local Mode (Without Login): All wallet records, transactions, installment schedules, and settings are stored exclusively on your device local storage. No financial data is sent to our cloud servers.',
        'Cloud Sync Mode (Sign in with Google): When you link a Google account, we process your display name, email address, and unique User ID via official Google OAuth.',
        'User-Entered Financial Records: Wallet/card labels, balances, transaction history, installment schedules, and daily shift logs voluntarily entered by you.',
        'Device Security Metadata: Encrypted Device ID, device model label, and timezone to enforce Single-Device Guard protection.',
      ],
    ),
    LegalSectionData(
      heading: '2. Data We Never Collect',
      bullets: [
        'We never ask for or store mobile banking passwords, ATM PINs, credit card CVV codes, or banking OTPs.',
        'We cannot access, debit, or transfer real funds from your bank accounts or e-wallets.',
        'We never store raw biometric data (fingerprints or facial scans) on any server.',
      ],
    ),
    LegalSectionData(
      heading: '3. Device Permissions Usage',
      bullets: [
        'NFC (Near Field Communication): Used exclusively to read the balance stored on physical transit/e-money cards (e-Money, Flazz, TapCash, Brizzi, KMT) locally on your phone.',
        'Biometrics (Fingerprint / Face Unlock): Used for local app screen unlock via native Android/iOS security APIs.',
        'Local Notifications: Used to schedule installment due-date reminders locally on your device.',
        'Internet Access: Used for Google Sign-In, encrypted cloud sync, and app update checks.',
      ],
    ),
    LegalSectionData(
      heading: '4. Data Security & Storage',
      bullets: [
        'Your 6-digit security PIN is protected using a salted cryptographic hash on your device and is never stored in plain text.',
        'In Cloud Sync Mode, all traffic is encrypted via TLS/HTTPS with strict Row-Level Security (RLS) database isolation.',
        'We never sell, rent, or trade your personal or financial data to third parties or advertisers.',
      ],
    ),
    LegalSectionData(
      heading: '5. User Rights & Data Deletion',
      paragraphs: [
        'Under applicable data protection laws, you have full rights to access, export (via Export CSV in Settings), or delete your records at any time.',
        'To request permanent deletion of your Cloud account and all associated records, please contact the developer support email listed on the DompetGua Google Play Store page (processed within 7×24 hours).',
      ],
    ),
  ];

  static const List<LegalSectionData> termsId = [
    LegalSectionData(
      heading: '1. Ruang Lingkup & Status Layanan',
      paragraphs: [
        'DompetGua adalah aplikasi utilitas pencatatan, penganggaran, dan simulasi keuangan pribadi (personal finance tracker).',
        'DompetGua bukan merupakan lembaga perbankan, perusahaan pembiayaan, penyelenggara pinjam-meminjam uang berbasis teknologi (P2P lending), maupun penyedia jasa pembayaran. Seluruh saldo, limit PayLater, pinjaman, dan cicilan merupakan catatan pribadi yang dikelola sendiri oleh pengguna.',
      ],
    ),
    LegalSectionData(
      heading: '2. Akun, Mode Lokal & Keamanan Perangkat',
      bullets: [
        'Anda bertanggung jawab penuh menjaga kerahasiaan akun Google, perangkat seluler, serta kombinasi PIN 6-digit yang Anda buat di dalam aplikasi.',
        'Demi keamanan saldo, satu akun Google hanya dapat aktif pada 1 perangkat dalam satu waktu (Proteksi 1 Perangkat). Masuk di perangkat baru akan mengakhiri sesi pada perangkat sebelumnya secara otomatis.',
        'Pada Mode Lokal (Tanpa Login), data hanya tersimpan di memori HP tersebut. Menghapus aplikasi (uninstall) atau mereset data perangkat tanpa menautkan akun Google akan menghapus data lokal secara permanen.',
      ],
    ),
    LegalSectionData(
      heading: '3. Penggunaan yang Dilarang',
      bullets: [
        'Menggunakan aplikasi untuk aktivitas yang melanggar hukum yang berlaku di wilayah Republik Indonesia.',
        'Melakukan rekayasa balik (reverse engineering), memodifikasi aplikasi secara tidak sah, atau mengganggu stabilitas server dan layanan sinkronisasi DompetGua.',
      ],
    ),
    LegalSectionData(
      heading: '4. Batasan Tanggung Jawab (Disclaimer)',
      bullets: [
        'Fitur perhitungan sisa dana aman, burn rate harian, skor kesehatan finansial, dan simulasi pelunasan bersifat informatif untuk membantu perencanaan pribadi dan bukan merupakan nasihat investasi, pajak, atau konsultasi keuangan profesional.',
        'DompetGua tidak bertanggung jawab atas denda keterlambatan pembayaran tagihan pihak ketiga maupun kesalahan input nominal oleh pengguna.',
      ],
    ),
    LegalSectionData(
      heading: '5. Pembaruan Ketentuan',
      paragraphs: [
        'Kami dapat memperbarui fitur, meningkatkan standar keamanan, atau menyesuaikan Ketentuan Layanan ini sewaktu-waktu seiring pengembangan aplikasi. Penggunaan berkelanjutan setelah pembaruan dianggap sebagai persetujuan atas ketentuan terbaru.',
      ],
    ),
  ];

  static const List<LegalSectionData> termsEn = [
    LegalSectionData(
      heading: '1. Scope & Service Status',
      paragraphs: [
        'DompetGua is a personal finance tracking, budgeting, and simulation utility application.',
        'DompetGua is not a bank, financing institution, peer-to-peer (P2P) lending operator, or payment gateway. All balances, PayLater limits, loans, and installments are personal records entered and managed solely by the user.',
      ],
    ),
    LegalSectionData(
      heading: '2. Accounts, Local Mode & Device Security',
      bullets: [
        'You are solely responsible for safeguarding your Google account, mobile device, and 6-digit app security PIN.',
        'For financial security, each Google account may only be active on 1 device at a time (Single-Device Guard). Signing in on a new device automatically signs out the previous device.',
        'In Local Mode (Without Login), data is stored only on that specific device. Uninstalling the app or clearing app data without linking a Google account will permanently erase local records.',
      ],
    ),
    LegalSectionData(
      heading: '3. Prohibited Use',
      bullets: [
        'Using the application for any unlawful activity.',
        'Reverse engineering, unauthorized modification, or interfering with DompetGua servers and synchronization infrastructure.',
      ],
    ),
    LegalSectionData(
      heading: '4. Limitation of Liability (Disclaimer)',
      bullets: [
        'Safe-to-spend calculations, daily burn rates, financial health scores, and debt payoff simulators are informational planning tools and do not constitute professional financial, tax, or investment advice.',
        'DompetGua is not liable for third-party late payment fees or manual entry errors made by users.',
      ],
    ),
    LegalSectionData(
      heading: '5. Updates to Terms',
      paragraphs: [
        'We may update features, enhance security controls, or revise these Terms of Service from time to time. Continued use of the application constitutes acceptance of the updated terms.',
      ],
    ),
  ];
}