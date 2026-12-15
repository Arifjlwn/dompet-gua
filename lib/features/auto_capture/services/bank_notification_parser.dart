import '../../wallets/models/wallet_model.dart';
import '../models/captured_tx_candidate.dart';

class DebugNotifPreset {
  final String label;
  final String provider;
  final String packageName;
  final String title;
  final String body;

  const DebugNotifPreset({
    required this.label,
    required this.provider,
    required this.packageName,
    required this.title,
    required this.body,
  });
}

class BankNotificationParser {
  static const List<DebugNotifPreset> debugPresets = [
    DebugNotifPreset(
      label: 'myBCA • QRIS Kopi',
      provider: 'BCA',
      packageName: 'com.bca.mybca.omni.android',
      title: 'Transaksi QRIS Berhasil',
      body:
          'Pembayaran QRIS sebesar Rp 28.000 di KOPI KENANGAN SUDIRMAN berhasil diproses.',
    ),
    DebugNotifPreset(
      label: 'SeaBank • Transfer Masuk',
      provider: 'SeaBank',
      packageName: 'id.co.seabank.mobile',
      title: 'Dana Masuk Rp 250.000',
      body:
          'Kamu menerima transfer masuk sebesar Rp 250.000 dari BUDI SANTOSO.',
    ),
    DebugNotifPreset(
      label: "Livin' Mandiri • SPBU",
      provider: 'Mandiri',
      packageName: 'id.co.bankmandiri.livin',
      title: 'Pembayaran QRIS Sukses',
      body:
          'Transaksi Rp 45.000,00 di SPBU PERTAMINA 34.12902 berhasil.',
    ),
    DebugNotifPreset(
      label: 'Bank Jago • Indomaret',
      provider: 'Bank Jago',
      packageName: 'com.jago.digitalBanking',
      title: 'Pembayaran berhasil!',
      body: 'Kamu bayar Rp 34.500 ke INDOMARET POINT menggunakan Kantong Utama.',
    ),
    DebugNotifPreset(
      label: 'GoPay • GoFood',
      provider: 'GoPay',
      packageName: 'com.gopay.app',
      title: 'Pembayaran GoPay berhasil',
      body: 'Pembayaran sebesar Rp 52.000 ke GoFood - Mie Gacoan telah berhasil.',
    ),
    DebugNotifPreset(
      label: 'DANA • Terima Saldo',
      provider: 'DANA',
      packageName: 'id.dana',
      title: 'Saldo DANA Bertambah!',
      body: 'Berhasil menerima transfer masuk Rp 100.000 dari RINA WIJAYA.',
    ),
  ];

  static const Set<String> _noiseLabels = {
    'rincian transaksi',
    'detail transaksi',
    'bukti transaksi',
    'bukti transfer',
    'transaksi berhasil',
    'pembayaran berhasil',
    'pembayaran sukses',
    'transfer berhasil',
    'dari',
    'ke',
    'kepada',
    'penerima',
    'tujuan',
    'pengirim',
    'jumlah',
    'total',
    'nominal',
    'nama acquirer',
    'metode pembayaran',
    'sumber dana',
    'no. transaksi',
    'no transaksi',
    'no. referensi',
    'no referensi',
    'terminal id',
    'waktu transaksi',
    'tanggal transaksi',
    'status',
    'berhasil',
    'sukses',
    'butuh bantuan',
    'butuh bantuan?',
    'bagikan',
    'selesai',
    'qris',
  };

  static bool _isNoiseLine(String raw) {
    final cleaned = raw.trim().toLowerCase();
    if (cleaned.isEmpty) return true;
    if (_noiseLabels.contains(cleaned)) return true;
    // Abaikan jam status bar seperti "18:40", "18.40", atau angka murni seperti "1840"
    if (RegExp(r'^\d{1,2}[:.]\d{2}$').hasMatch(cleaned)) return true;
    if (RegExp(r'^\d+$').hasMatch(cleaned)) return true;
    // Abaikan kecepatan internet / baterai di status bar
    if (RegExp(r'^\d+([.,]\d+)?\s*(kb/s|mb/s|b/s|%)$').hasMatch(cleaned)) {
      return true;
    }
    // Abaikan baris rekening seperti "SeaBank: 901750374402"
    if (RegExp(r':\s*\d{6,}').hasMatch(cleaned)) return true;
    return false;
  }

  static String detectProviderName(String packageName, String combinedText) {
    final pkg = packageName.toLowerCase();
    final hay = '$pkg $combinedText'.toLowerCase();

    if (pkg.contains('bca') || hay.contains('mybca') || hay.contains('bca')) {
      if (pkg.contains('blu') || hay.contains('blu by bca')) return 'Blu';
      return 'BCA';
    }
    if (pkg.contains('mandiri') ||
        hay.contains("livin'") ||
        hay.contains('mandiri')) {
      return 'Mandiri';
    }
    if (pkg.contains('bri') || hay.contains('brimo') || hay.contains('bri')) {
      return 'BRI';
    }
    if (pkg.contains('bni') || hay.contains('wondr') || hay.contains('bni')) {
      return 'BNI';
    }
    if (pkg.contains('seabank') || hay.contains('seabank')) return 'SeaBank';
    if (pkg.contains('jago') ||
        hay.contains('bank jago') ||
        hay.contains('jago')) {
      return 'Bank Jago';
    }
    if (pkg.contains('bsi') || hay.contains('byond') || hay.contains('bsi')) {
      return 'BSI';
    }
    if (pkg.contains('gopay') ||
        pkg.contains('gojek') ||
        hay.contains('gopay')) {
      return 'GoPay';
    }
    if (pkg.contains('ovo') || hay.contains('ovo')) return 'OVO';
    if (pkg.contains('dana') || hay.contains('dana')) return 'DANA';
    if (pkg.contains('shopee') || hay.contains('shopeepay')) return 'ShopeePay';
    if (pkg.contains('mwallet') || hay.contains('linkaja')) return 'LinkAja';
    return 'Bank / E-Wallet';
  }

  static WalletModel? matchWallet(
    List<WalletModel> wallets,
    String providerName,
  ) {
    final nonCredit = wallets.where((w) => !w.isCredit).toList();
    if (nonCredit.isEmpty) return null;

    final pLower = providerName.toLowerCase().trim();
    for (final w in nonCredit) {
      final wLower = w.name.toLowerCase();
      if (wLower.contains(pLower) || pLower.contains(wLower)) {
        return w;
      }
    }
    return nonCredit.first;
  }

  static int extractAmount(String text) {
    final currencyMatches = RegExp(
      r'(?:rp\.?|idr)\s*([0-9]{1,3}(?:[.,][0-9]{3})+|[0-9]{4,9})(?:[.,]00)?\b',
      caseSensitive: false,
    ).allMatches(text);

    int best = 0;
    for (final m in currencyMatches) {
      final rawDigits = (m.group(1) ?? '').replaceAll(RegExp(r'[^0-9]'), '');
      final val = int.tryParse(rawDigits) ?? 0;
      if (val >= 500 && val <= 500000000 && val > best) {
        best = val;
      }
    }
    if (best > 0) return best;

    final numMatches = RegExp(
      r'\b([0-9]{1,3}(?:[.,][0-9]{3})+)(?:[.,]00)?\b',
    ).allMatches(text);
    for (final m in numMatches) {
      final rawDigits = (m.group(1) ?? '').replaceAll(RegExp(r'[^0-9]'), '');
      final val = int.tryParse(rawDigits) ?? 0;
      if (val >= 1000 && val <= 500000000 && val > best) {
        best = val;
      }
    }
    return best;
  }

  static String detectDirection(String text) {
    final lower = text.toLowerCase();
    const incomeKeywords = [
      'dana masuk',
      'transfer masuk',
      'berhasil diterima',
      'menerima',
      'terima saldo',
      'saldo bertambah',
      'top up berhasil',
      'topup berhasil',
      'uang masuk',
      'cashback',
      'kredit rekening',
    ];
    for (final kw in incomeKeywords) {
      if (lower.contains(kw)) return 'income';
    }
    return 'expense';
  }

  static String extractMerchantOrTitle(
    String title,
    String body,
    String providerName,
  ) {
    final cleanBody = body.replaceAll(RegExp(r'\s+'), ' ').trim();

    final patterns = [
      RegExp(
        r'(?:di|ke|kepada|dari|merchant|penerima)\s+([A-Za-z0-9\s\-&./]{3,36}?)(?=\s+(?:sebesar|berhasil|telah|menggunakan|pada|tgl|rp|idr)|[.,!]|$)',
        caseSensitive: false,
      ),
    ];

    for (final re in patterns) {
      final m = re.firstMatch(cleanBody);
      if (m != null) {
        final candidate = (m.group(1) ?? '').trim();
        if (candidate.length >= 3 &&
            !_isNoiseLine(candidate) &&
            !candidate.toLowerCase().startsWith('rp')) {
          return candidate;
        }
      }
    }

    final cleanTitle = title.trim();
    if (cleanTitle.isNotEmpty && !_isNoiseLine(cleanTitle)) {
      return cleanTitle;
    }

    return 'Transaksi $providerName';
  }

  static String suggestCategory(
    String text,
    String type, {
    List<String> availableCategories = const [],
  }) {
    String resolveLabel(List<String> keywords, String fallback) {
      for (final cat in availableCategories) {
        final cLower = cat.toLowerCase();
        if (keywords.any((kw) => cLower.contains(kw))) {
          return cat;
        }
      }
      return fallback;
    }

    if (type == 'income') {
      return resolveLabel(['gaji', 'pemasukan', 'income'], 'Gaji / Pemasukan');
    }

    final hay = text.toLowerCase();

    if (hay.contains('domainesia') ||
        hay.contains('niagahoster') ||
        hay.contains('cloudflare') ||
        hay.contains('github') ||
        hay.contains('vercel') ||
        hay.contains('supabase') ||
        hay.contains('aws') ||
        hay.contains('digitalocean') ||
        hay.contains('hosting') ||
        hay.contains('domain')) {
      return resolveLabel(['dev', 'tagihan', 'belanja'], 'Tagihan');
    }
    if (hay.contains('kopi') ||
        hay.contains('kenangan') ||
        hay.contains('janji jiwa') ||
        hay.contains('starbucks') ||
        hay.contains('tomoro') ||
        hay.contains('fore')) {
      return resolveLabel(['kopi', 'jajan', 'makan'], 'Makan & Minum');
    }
    if (hay.contains('gofood') ||
        hay.contains('grabfood') ||
        hay.contains('resto') ||
        hay.contains('cafe') ||
        hay.contains('mie') ||
        hay.contains('ayam') ||
        hay.contains('bakso') ||
        hay.contains('gorengan') ||
        hay.contains('makan')) {
      return resolveLabel(['makan', 'minum'], 'Makan & Minum');
    }
    if (hay.contains('spbu') ||
        hay.contains('pertamina') ||
        hay.contains('pertalite') ||
        hay.contains('pertamax') ||
        hay.contains('shell') ||
        hay.contains('parkir') ||
        hay.contains('tol') ||
        hay.contains('gojek') ||
        hay.contains('grab')) {
      return resolveLabel(['bensin', 'parkir', 'transport'], 'Bensin & Parkir');
    }
    if (hay.contains('indomaret') ||
        hay.contains('alfamart') ||
        hay.contains('alfamidi') ||
        hay.contains('supermarket') ||
        hay.contains('tokopedia') ||
        hay.contains('shopee') ||
        hay.contains('lazada')) {
      return resolveLabel(['belanja', 'shop'], 'Belanja');
    }
    if (hay.contains('pln') ||
        hay.contains('listrik') ||
        hay.contains('pdam') ||
        hay.contains('wifi') ||
        hay.contains('indihome') ||
        hay.contains('telkomsel') ||
        hay.contains('pulsa') ||
        hay.contains('kuota')) {
      return resolveLabel(['tagihan', 'listrik'], 'Tagihan');
    }
    return resolveLabel(['lainnya'], 'Lainnya');
  }

  static DateTime? extractReceiptDateTime(List<String> lines) {
    const months = <String, int>{
      'jan': 1,
      'feb': 2,
      'mar': 3,
      'apr': 4,
      'mei': 5,
      'may': 5,
      'jun': 6,
      'jul': 7,
      'agu': 8,
      'agt': 8,
      'aug': 8,
      'sep': 9,
      'okt': 10,
      'oct': 10,
      'nov': 11,
      'des': 12,
      'dec': 12,
    };

    final namedMonthRe = RegExp(
      r'\b(\d{1,2})\s+([A-Za-z]{3,9})\s+(20\d{2})(?:[,\s]+(\d{1,2})[:.](\d{2}))?',
      caseSensitive: false,
    );

    for (final line in lines) {
      final m = namedMonthRe.firstMatch(line);
      if (m != null) {
        final day = int.tryParse(m.group(1) ?? '');
        final monRaw = (m.group(2) ?? '').toLowerCase();
        final monKey = monRaw.length >= 3 ? monRaw.substring(0, 3) : monRaw;
        final month = months[monKey];
        final year = int.tryParse(m.group(3) ?? '');
        final hour = int.tryParse(m.group(4) ?? '') ?? 12;
        final minute = int.tryParse(m.group(5) ?? '') ?? 0;
        if (day != null && month != null && year != null) {
          return DateTime(year, month, day, hour, minute);
        }
      }
    }
    return null;
  }

  static CapturedTxCandidate? parseNotification({
    required String packageName,
    required String title,
    required String body,
    DateTime? timestamp,
    List<WalletModel> wallets = const [],
    List<String> availableCategories = const [],
    bool isSimulated = false,
  }) {
    final combined = '$title $body'.trim();
    if (combined.isEmpty) return null;

    final amount = extractAmount(combined);
    if (amount <= 0) return null;

    final provider = detectProviderName(packageName, combined);
    final type = detectDirection(combined);
    final merchant = extractMerchantOrTitle(title, body, provider);
    final category = suggestCategory(
      '$merchant $combined',
      type,
      availableCategories: availableCategories,
    );
    final matched = matchWallet(wallets, provider);
    final ts = timestamp ?? DateTime.now();

    return CapturedTxCandidate(
      id: 'cap_${ts.millisecondsSinceEpoch}_${amount}_${merchant.hashCode.abs()}',
      source: isSimulated ? 'debug_sim' : 'notification',
      providerName: provider,
      packageName: packageName,
      type: type,
      amount: amount,
      merchantOrTitle: merchant,
      suggestedCategory: category,
      rawTitle: title,
      rawBody: body,
      capturedAt: ts,
      matchedWalletId: matched?.id,
    );
  }

  static CapturedTxCandidate? parseReceiptOcrText(
    String rawText, {
    List<WalletModel> wallets = const [],
    List<String> availableCategories = const [],
  }) {
    final lines = rawText
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (lines.isEmpty) return null;

    final fullText = lines.join(' ');

    // 1. Deteksi bank/dompet sumber dari baris "Metode Pembayaran" / "Sumber Dana" / "Dari" dulu
    String provider = 'Bank / E-Wallet';
    for (int i = 0; i < lines.length; i++) {
      final lower = lines[i].toLowerCase();
      if (lower.startsWith('metode pembayaran') ||
          lower.startsWith('sumber dana') ||
          lower == 'dari') {
        final window = [
          lines[i],
          if (i + 1 < lines.length) lines[i + 1],
          if (i + 2 < lines.length) lines[i + 2],
        ].join(' ');
        final detected = detectProviderName('', window);
        if (detected != 'Bank / E-Wallet') {
          provider = detected;
          break;
        }
      }
    }
    if (provider == 'Bank / E-Wallet') {
      provider = detectProviderName('', fullText);
    }

    final type = detectDirection(fullText);

    // 2. Ekstrak nominal utama
    int totalAmount = 0;
    for (int i = 0; i < lines.length; i++) {
      final lower = lines[i].toLowerCase();
      if (lower.contains('total') ||
          lower.contains('nominal') ||
          lower.contains('jumlah') ||
          lower.contains('pembayaran') ||
          lower.contains('bayar')) {
        final sameLineVal = extractAmount(lines[i]);
        if (sameLineVal > totalAmount) totalAmount = sameLineVal;
        if (sameLineVal == 0 && i + 1 < lines.length) {
          final nextLineVal = extractAmount(lines[i + 1]);
          if (nextLineVal > totalAmount) totalAmount = nextLineVal;
        }
      }
    }
    if (totalAmount <= 0) {
      totalAmount = extractAmount(fullText);
    }
    if (totalAmount <= 0) return null;

    // 3. Ekstrak nama merchant/tujuan dari label baris ("Ke", "Penerima", "Tujuan", "Merchant")
    String? merchant;
    const targetLabels = {
      'ke',
      'kepada',
      'penerima',
      'tujuan',
      'merchant',
      'nama merchant',
      'bayar ke',
    };

    for (int i = 0; i < lines.length; i++) {
      final lower = lines[i].toLowerCase().replaceAll(':', '').trim();
      if (targetLabels.contains(lower)) {
        for (int j = i + 1; j <= i + 2 && j < lines.length; j++) {
          final candidate = lines[j].trim();
          if (!_isNoiseLine(candidate) && extractAmount(candidate) == 0) {
            merchant = candidate;
            break;
          }
        }
        if (merchant != null) break;
      }
    }

    // Jika label dan merchant ada di 1 baris (misal "Ke Domainesia" atau "Merchant: Kopi Kenangan")
    if (merchant == null) {
      for (final line in lines) {
        final m = RegExp(
          r'^(?:ke|kepada|penerima|tujuan|merchant|nama merchant)[:\s]+(.+)$',
          caseSensitive: false,
        ).firstMatch(line);
        if (m != null) {
          final candidate = (m.group(1) ?? '').trim();
          if (!_isNoiseLine(candidate) && extractAmount(candidate) == 0) {
            merchant = candidate;
            break;
          }
        }
      }
    }

    // Fallback: ambil baris teks bersih pertama yang bukan status bar atau label struk
    if (merchant == null) {
      for (final line in lines) {
        if (!_isNoiseLine(line) &&
            extractAmount(line) == 0 &&
            line.length >= 3 &&
            !line.toLowerCase().contains('seabank') &&
            !line.toLowerCase().contains('gopay')) {
          merchant = line;
          break;
        }
      }
    }

    final resolvedMerchant = merchant ?? 'Transaksi $provider';
    final category = suggestCategory(
      '$resolvedMerchant $fullText',
      type,
      availableCategories: availableCategories,
    );
    final matched = matchWallet(wallets, provider);
    final receiptTime = extractReceiptDateTime(lines) ?? DateTime.now();

    return CapturedTxCandidate(
      id: 'ocr_${DateTime.now().millisecondsSinceEpoch}_$totalAmount',
      source: 'ocr',
      providerName: provider,
      packageName: 'ocr.receipt',
      type: type,
      amount: totalAmount,
      merchantOrTitle: resolvedMerchant,
      suggestedCategory: category,
      rawTitle: 'Scan Struk / Bukti TF',
      rawBody: fullText.length > 240 ? fullText.substring(0, 240) : fullText,
      capturedAt: receiptTime,
      matchedWalletId: matched?.id,
    );
  }
}