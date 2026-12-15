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
      body: 'Pembayaran QRIS sebesar Rp 28.000 di KOPI KENANGAN SUDIRMAN berhasil diproses.',
    ),
    DebugNotifPreset(
      label: 'SeaBank • Transfer Masuk',
      provider: 'SeaBank',
      packageName: 'id.co.seabank.mobile',
      title: 'Dana Masuk Rp 250.000',
      body: 'Kamu menerima transfer masuk sebesar Rp 250.000 dari BUDI SANTOSO.',
    ),
    DebugNotifPreset(
      label: "Livin' Mandiri • SPBU",
      provider: 'Mandiri',
      packageName: 'id.co.bankmandiri.livin',
      title: 'Pembayaran QRIS Sukses',
      body: 'Transaksi Rp 45.000,00 di SPBU PERTAMINA 34.12902 berhasil.',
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

  static String detectProviderName(String packageName, String combinedText) {
    final pkg = packageName.toLowerCase();
    final hay = '$pkg $combinedText'.toLowerCase();

    if (pkg.contains('bca') || hay.contains('mybca') || hay.contains('bca')) {
      if (pkg.contains('blu') || hay.contains('blu by bca')) return 'Blu';
      return 'BCA';
    }
    if (pkg.contains('mandiri') || hay.contains("livin'") || hay.contains('mandiri')) {
      return 'Mandiri';
    }
    if (pkg.contains('bri') || hay.contains('brimo') || hay.contains('bri')) {
      return 'BRI';
    }
    if (pkg.contains('bni') || hay.contains('wondr') || hay.contains('bni')) {
      return 'BNI';
    }
    if (pkg.contains('seabank') || hay.contains('seabank')) return 'SeaBank';
    if (pkg.contains('jago') || hay.contains('bank jago') || hay.contains('jago')) {
      return 'Bank Jago';
    }
    if (pkg.contains('bsi') || hay.contains('byond') || hay.contains('bsi')) {
      return 'BSI';
    }
    if (pkg.contains('gopay') || pkg.contains('gojek') || hay.contains('gopay')) {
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
    // Cocokkan pola Rp 28.500,00 atau IDR 150,000 atau Rp50.000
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

    // Fallback angka berformat ribuan tanpa prefix Rp (misal pada struk OCR)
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
            !candidate.toLowerCase().startsWith('rp')) {
          return candidate;
        }
      }
    }

    final cleanTitle = title.trim();
    if (cleanTitle.isNotEmpty &&
        !cleanTitle.toLowerCase().contains('berhasil') &&
        !cleanTitle.toLowerCase().contains('sukses')) {
      return cleanTitle;
    }

    return 'Transaksi $providerName';
  }

  static String suggestCategory(String text, String type) {
    if (type == 'income') return 'Gaji / Pemasukan';
    final hay = text.toLowerCase();

    if (hay.contains('kopi') ||
        hay.contains('kenangan') ||
        hay.contains('janji jiwa') ||
        hay.contains('starbucks') ||
        hay.contains('gofood') ||
        hay.contains('grabfood') ||
        hay.contains('resto') ||
        hay.contains('cafe') ||
        hay.contains('mie') ||
        hay.contains('ayam') ||
        hay.contains('bakso') ||
        hay.contains('makan')) {
      return 'Makan & Minum';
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
      return 'Bensin & Parkir';
    }
    if (hay.contains('indomaret') ||
        hay.contains('alfamart') ||
        hay.contains('alfamidi') ||
        hay.contains('supermarket') ||
        hay.contains('tokopedia') ||
        hay.contains('shopee') ||
        hay.contains('lazada')) {
      return 'Belanja';
    }
    if (hay.contains('pln') ||
        hay.contains('listrik') ||
        hay.contains('pdam') ||
        hay.contains('wifi') ||
        hay.contains('indihome') ||
        hay.contains('telkomsel') ||
        hay.contains('pulsa') ||
        hay.contains('kuota')) {
      return 'Tagihan';
    }
    return 'Lainnya';
  }

  static CapturedTxCandidate? parseNotification({
    required String packageName,
    required String title,
    required String body,
    DateTime? timestamp,
    List<WalletModel> wallets = const [],
    bool isSimulated = false,
  }) {
    final combined = '$title $body'.trim();
    if (combined.isEmpty) return null;

    final amount = extractAmount(combined);
    if (amount <= 0) return null;

    final provider = detectProviderName(packageName, combined);
    final type = detectDirection(combined);
    final merchant = extractMerchantOrTitle(title, body, provider);
    final category = suggestCategory('$merchant $combined', type);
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
  }) {
    final lines = rawText
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (lines.isEmpty) return null;

    final fullText = lines.join(' ');
    final provider = detectProviderName('', fullText);
    final type = detectDirection(fullText);

    // Prioritaskan baris yang menyebut TOTAL / NOMINAL / JUMLAH / PEMBAYARAN
    int totalAmount = 0;
    for (final line in lines) {
      final lower = line.toLowerCase();
      if (lower.contains('total') ||
          lower.contains('nominal') ||
          lower.contains('jumlah') ||
          lower.contains('pembayaran') ||
          lower.contains('bayar')) {
        final v = extractAmount(line);
        if (v > totalAmount) totalAmount = v;
      }
    }
    if (totalAmount <= 0) {
      totalAmount = extractAmount(fullText);
    }
    if (totalAmount <= 0) return null;

    String merchant = extractMerchantOrTitle('', fullText, provider);
    if (merchant.startsWith('Transaksi ')) {
      for (final line in lines.take(4)) {
        final clean = line.replaceAll(RegExp(r'[^A-Za-z0-9\s&.-]'), '').trim();
        if (clean.length >= 4 &&
            !clean.toLowerCase().contains('berhasil') &&
            !clean.toLowerCase().contains('transaksi') &&
            !clean.toLowerCase().contains('qris')) {
          merchant = clean;
          break;
        }
      }
    }

    final category = suggestCategory('$merchant $fullText', type);
    final matched = matchWallet(wallets, provider);

    return CapturedTxCandidate(
      id: 'ocr_${DateTime.now().millisecondsSinceEpoch}_$totalAmount',
      source: 'ocr',
      providerName: provider,
      packageName: 'ocr.receipt',
      type: type,
      amount: totalAmount,
      merchantOrTitle: merchant,
      suggestedCategory: category,
      rawTitle: 'Scan Struk / Bukti TF',
      rawBody: fullText.length > 240 ? fullText.substring(0, 240) : fullText,
      capturedAt: DateTime.now(),
      matchedWalletId: matched?.id,
    );
  }
}