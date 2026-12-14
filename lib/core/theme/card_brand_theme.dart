import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

class CardBrandConfig {
  final String key;
  final List<Color> gradient;
  final Color accentGlow;
  final String displayTag;
  final String? svgAsset;
  final String? suffixTag;
  final Color brandColor;
  final bool lightPill;

  const CardBrandConfig({
    required this.key,
    required this.gradient,
    required this.accentGlow,
    required this.displayTag,
    required this.brandColor,
    this.svgAsset,
    this.suffixTag,
    this.lightPill = true,
  });

  static CardBrandConfig resolve(String walletName, String walletType) {
    final lower = walletName.toLowerCase().trim();

    // 1. Produk Turunan & Pinjaman Bank / E-Wallet (dicek lebih dulu agar spesifik)
    if (lower.contains('flazz')) {
      return _brand('flazz', [0xFF009FE3, 0xFF00529C, 0xFF041C3C], 0xFF38BDF8,
          'flazz', 0xFF00529C, svg: 'flazz');
    }
    if (lower.contains('blu')) {
      return _brand('blu', [0xFF00B4D8, 0xFF0077B6, 0xFF041B33], 0xFF7DD3FC,
          'blu by BCA', 0xFF0096C7, svg: 'blu');
    }
    if (lower.contains('bca') &&
        (lower.contains('loan') || lower.contains('personal'))) {
      return _brand('bca_loan', [0xFF00529C, 0xFF003876, 0xFF041633], 0xFF38BDF8,
          'BCA Personal Loan', 0xFF00529C, svg: 'bca', suffix: 'Personal Loan');
    }
    if (lower.contains('bca')) {
      return _brand('bca', [0xFF00529C, 0xFF003876, 0xFF041633], 0xFF38BDF8,
          'BCA', 0xFF00529C, svg: 'bca');
    }

    if (lower.contains('emoney') || lower.contains('e-money')) {
      return _brand('emoney', [0xFF003D79, 0xFF0A2E5C, 0xFF141E30], 0xFFFDB813,
          'e-money', 0xFF003D79, svg: 'emoney');
    }
    if (lower.contains('mandiri') && lower.contains('ksm')) {
      return _brand('mandiri_ksm', [0xFF003D79, 0xFF002855, 0xFF0E1B30],
          0xFFFDB813, 'Mandiri KSM', 0xFF003D79, svg: 'mandiri', suffix: 'KSM');
    }
    if (lower.contains('mandiri')) {
      return _brand('mandiri', [0xFF003D79, 0xFF002855, 0xFF0E1B30], 0xFFFDB813,
          'mandiri', 0xFF003D79, svg: 'mandiri');
    }

    if (lower.contains('tapcash')) {
      return _brand('tapcash', [0xFF006677, 0xFFE85D04, 0xFF121C24], 0xFFFB923C,
          'TapCash', 0xFF006677, svg: 'tapcash');
    }
    if (lower.contains('bni') && lower.contains('fleksi')) {
      return _brand('bni_fleksi', [0xFF006677, 0xFF004B57, 0xFF0D1D24],
          0xFFF15A22, 'BNI Fleksi', 0xFF006677, svg: 'bni', suffix: 'Fleksi');
    }
    if (lower.contains('bni')) {
      return _brand('bni', [0xFF006677, 0xFF004B57, 0xFF0D1D24], 0xFFF15A22,
          'BNI', 0xFF006677, svg: 'bni');
    }

    if (lower.contains('brizzi')) {
      return _brand('brizzi', [0xFF0077B6, 0xFF00529C, 0xFF08162E], 0xFF60A5FA,
          'BRIZZI', 0xFF00529C, svg: 'brizzi');
    }
    if (lower.contains('briguna')) {
      return _brand('briguna', [0xFF00529C, 0xFF003566, 0xFF07152B], 0xFF60A5FA,
          'BRIguna', 0xFF00529C, svg: 'bri', suffix: 'BRIguna');
    }
    if (lower.contains('bri')) {
      return _brand('bri', [0xFF00529C, 0xFF003566, 0xFF07152B], 0xFF60A5FA,
          'BRI', 0xFF00529C, svg: 'bri');
    }

    // 2. Bank Konvensional & Syariah Indonesia
    if (lower.contains('bsi') || lower.contains('syariah indonesia')) {
      return _brand('bsi', [0xFF00A39D, 0xFF007570, 0xFF061F1E], 0xFFFBBF24,
          'BSI', 0xFF007974, svg: 'bsi');
    }
    if (lower.contains('cimb')) {
      return _brand('cimb', [0xFFEC1C24, 0xFF8B1116, 0xFF1E090B], 0xFFFCA5A5,
          'CIMB Niaga', 0xFFB91C1C, svg: 'cimb');
    }
    if (lower.contains('danamon')) {
      return _brand('danamon', [0xFFF58220, 0xFF007A33, 0xFF0B1F14], 0xFFFDBA74,
          'Danamon', 0xFFD96B0C, svg: 'danamon');
    }
    if (lower.contains('permata') && lower.contains('kta')) {
      return _brand('permata_kta', [0xFF007A33, 0xFF004D20, 0xFF071A10],
          0xFF4ADE80, 'PermataKTA', 0xFF007A33, svg: 'permata', suffix: 'KTA');
    }
    if (lower.contains('permata')) {
      return _brand('permata', [0xFF007A33, 0xFF004D20, 0xFF071A10], 0xFF4ADE80,
          'PermataBank', 0xFF007A33, svg: 'permata');
    }
    if (lower.contains('btn')) {
      return _brand('btn', [0xFF00529C, 0xFFE31E24, 0xFF0A162B], 0xFF60A5FA,
          'BTN', 0xFF00529C, svg: 'btn');
    }
    if (lower.contains('ocbc')) {
      return _brand('ocbc', [0xFFED1C24, 0xFF991B1B, 0xFF1F0A0B], 0xFFFCA5A5,
          'OCBC', 0xFFDC2626, svg: 'ocbc');
    }
    if (lower.contains('maybank')) {
      return _brand('maybank', [0xFFFFC700, 0xFFB45309, 0xFF1C1606], 0xFFFDE047,
          'Maybank', 0xFF92400E, svg: 'maybank');
    }
    if (lower.contains('mega')) {
      return _brand('mega', [0xFFF37021, 0xFF9A3412, 0xFF1F1209], 0xFFFDBA74,
          'Bank Mega', 0xFFEA580C, svg: 'mega');
    }
    if (lower.contains('panin')) {
      return _brand('panin', [0xFF005596, 0xFF003366, 0xFF081426], 0xFF38BDF8,
          'PaninBank', 0xFF005596, svg: 'panin');
    }
    if (lower.contains('muamalat')) {
      return _brand('muamalat', [0xFF5C2D91, 0xFF3B1A63, 0xFF140924],
          0xFFC084FC, 'Muamalat', 0xFF5C2D91, svg: 'muamalat');
    }
    if (lower.contains('digibank') || lower.contains('dbs')) {
      final isKta = lower.contains('kta');
      return _brand('dbs', [0xFFFF3333, 0xFF991B1B, 0xFF1C0A0A], 0xFFFCA5A5,
          isKta ? 'digibank KTA' : 'digibank DBS', 0xFFDC2626,
          svg: 'dbs', suffix: isKta ? 'KTA' : null);
    }
    if (lower.contains('ok bank') || lower.contains('okbank')) {
      return _brand('okbank', [0xFF005BAC, 0xFF003B73, 0xFF071629], 0xFF60A5FA,
          'OK Bank', 0xFF005BAC, svg: 'okbank');
    }
    if (lower.contains('tunaiku') || lower.contains('amar')) {
      return _brand('amar', [0xFF0066B3, 0xFF004073, 0xFF071626], 0xFF38BDF8,
          lower.contains('tunaiku') ? 'Tunaiku' : 'Amar Bank', 0xFF0066B3,
          svg: 'amar', suffix: lower.contains('tunaiku') ? 'Tunaiku' : null);
    }

    // 3. Bank Digital Indonesia
    if (lower.contains('jago')) {
      return _brand('jago', [0xFFF59E0B, 0xFF6D28D9, 0xFF170D2E], 0xFFFACC15,
          'Bank Jago', 0xFF5B21B6, svg: 'jago');
    }
    if (lower.contains('seabank') && lower.contains('pinjam')) {
      return _brand('seabank_pinjam', [0xFFFF5722, 0xFF9A3412, 0xFF1E100A],
          0xFFFDE047, 'SeaBank Pinjam', 0xFFD84315,
          svg: 'seabank', suffix: 'Pinjam');
    }
    if (lower.contains('seabank')) {
      return _brand('seabank', [0xFFFF5722, 0xFFC2410C, 0xFF210E08], 0xFFFB923C,
          'SeaBank', 0xFFD84315, svg: 'seabank');
    }
    if (lower.contains('jenius') && lower.contains('flexi')) {
      return _brand('jenius_flexi', [0xFF00A8E8, 0xFF005F8A, 0xFF061B29],
          0xFF38BDF8, 'Jenius Flexi Cash', 0xFF0284C7,
          svg: 'jenius', suffix: 'Flexi Cash');
    }
    if (lower.contains('jenius')) {
      return _brand('jenius', [0xFF00A8E8, 0xFF006D9E, 0xFF061C2B], 0xFF38BDF8,
          'Jenius', 0xFF0284C7, svg: 'jenius');
    }
    if (lower.contains('allo')) {
      return _brand('allobank', [0xFF00B14F, 0xFF065F46, 0xFF061F17], 0xFF34D399,
          'Allo Bank', 0xFF059669, svg: 'allobank');
    }
    if (lower.contains('neo') || lower.contains('bnc')) {
      return _brand('neobank', [0xFFFFC700, 0xFFD97706, 0xFF1F1606], 0xFFFDE047,
          'Neobank', 0xFFB45309, svg: 'neobank');
    }
    if (lower.contains('raya')) {
      return _brand('raya', [0xFF00529C, 0xFF00A8E8, 0xFF07192E], 0xFF38BDF8,
          'Bank Raya', 0xFF00529C, svg: 'raya');
    }
    if (lower.contains('line bank') || lower.contains('linebank')) {
      return _brand('linebank', [0xFF06C755, 0xFF047857, 0xFF061F14], 0xFF4ADE80,
          'LINE Bank', 0xFF059669, svg: 'linebank');
    }
    if (lower.contains('krom')) {
      return _brand('krom', [0xFF10B981, 0xFF047857, 0xFF061D18], 0xFF34D399,
          'Krom Bank', 0xFF059669, svg: 'krom');
    }

    // 4. E-Wallet & Turunan Kreditnya
    if (lower.contains('gopay') && lower.contains('later')) {
      return _brand('gopay_later', [0xFF00AED6, 0xFF007B9E, 0xFF061E26],
          0xFF5EEAD4, 'GoPay Later', 0xFF0088A8, svg: 'gopaylater');
    }
    if (lower.contains('gopay') && lower.contains('pinjam')) {
      return _brand('gopay_pinjam', [0xFF00AED6, 0xFF006A8A, 0xFF061E26],
          0xFF5EEAD4, 'GoPay Pinjam', 0xFF0088A8,
          svg: 'gopay', suffix: 'Pinjam');
    }
    if (lower.contains('gopay')) {
      return _brand('gopay', [0xFF00AED6, 0xFF007B9E, 0xFF061E26], 0xFF5EEAD4,
          'gopay', 0xFF0088A8, svg: 'gopay');
    }
    if (lower.contains('yup')) {
      return _brand('yup', [0xFF7C3AED, 0xFF4C1D95, 0xFF140B29], 0xFFA3E635,
          'YUP', 0xFF6D28D9, svg: 'yup');
    }

    if (lower.contains('ovo') && lower.contains('uangku')) {
      return _brand('ovo_uangku', [0xFF4C3494, 0xFF311B70, 0xFF13092B],
          0xFFC084FC, 'OVO Uangku', 0xFF4C3494, svg: 'ovo', suffix: 'Uangku');
    }
    if (lower.contains('ovo')) {
      return _brand('ovo', [0xFF4C3494, 0xFF311B70, 0xFF13092B], 0xFFC084FC,
          'OVO', 0xFF4C3494, svg: 'ovo');
    }

    if (lower.contains('dana') && lower.contains('cicil')) {
      return _brand('dana_cicil', [0xFF118EEA, 0xFF0A66C2, 0xFF061A33],
          0xFF38BDF8, 'DANA Cicil', 0xFF118EEA, svg: 'dana', suffix: 'Cicil');
    }
    if (lower.contains('dana') && !lower.contains('indodana') && !lower.contains('danarupiah')) {
      return _brand('dana', [0xFF118EEA, 0xFF0A66C2, 0xFF061A33], 0xFF38BDF8,
          'DANA', 0xFF118EEA, svg: 'dana');
    }

    if (lower.contains('spaylater') || lower.contains('shopee paylater')) {
      return _brand('spaylater', [0xFFEE4D2D, 0xFFC2410C, 0xFF1F110A],
          0xFFFDE047, 'SPayLater', 0xFFEE4D2D, svg: 'spaylater');
    }
    if (lower.contains('spinjam') || lower.contains('shopee pinjam')) {
      return _brand('spinjam', [0xFFF97316, 0xFFB45309, 0xFF1E130B], 0xFFFDE047,
          'SPinjam', 0xFFEA580C, svg: 'spinjam');
    }
    if (lower.contains('shopeepay') || lower.contains('shopee')) {
      return _brand('shopeepay', [0xFFEE4D2D, 0xFFB91C1C, 0xFF210D08],
          0xFFFDBA74, 'ShopeePay', 0xFFEE4D2D, svg: 'shopeepay');
    }

    if (lower.contains('linkaja') || lower.contains('link aja')) {
      return _brand('linkaja', [0xFFE82529, 0xFF991B1B, 0xFF1F090A], 0xFFFCA5A5,
          'LinkAja', 0xFFDC2626, svg: 'linkaja');
    }
    if (lower.contains('astrapay') || lower.contains('astra pay')) {
      return _brand('astrapay', [0xFF005BAA, 0xFF003B73, 0xFF071629],
          0xFF60A5FA, 'AstraPay', 0xFF005BAA, svg: 'astrapay');
    }
    if (lower.contains('isaku') || lower.contains('i.saku')) {
      return _brand('isaku', [0xFF0066B3, 0xFFE31E24, 0xFF0A162B], 0xFF60A5FA,
          'i.saku', 0xFF0066B3, svg: 'isaku');
    }

    // 5. PayLater & Pinjol / Multifinance Indonesia
    if (lower.contains('kredivo')) {
      return _brand('kredivo', [0xFF0284C7, 0xFFEA580C, 0xFF111A29], 0xFF38BDF8,
          'Kredivo', 0xFF0284C7, svg: 'kredivo');
    }
    if (lower.contains('akulaku')) {
      return _brand('akulaku', [0xFFE11D48, 0xFF881337, 0xFF1C0A11], 0xFFFB7185,
          'Akulaku', 0xFFE11D48, svg: 'akulaku');
    }
    if (lower.contains('indodana')) {
      return _brand('indodana', [0xFF00A896, 0xFF028090, 0xFF061E24],
          0xFF2DD4BF, 'Indodana', 0xFF008F80, svg: 'indodana');
    }
    if (lower.contains('home credit') || lower.contains('homecredit')) {
      return _brand('homecredit', [0xFFE11931, 0xFF991B1B, 0xFF1F090C],
          0xFFFCA5A5, 'Home Credit', 0xFFE11931, svg: 'homecredit');
    }
    if (lower.contains('atome')) {
      return _brand('atome', [0xFF84CC16, 0xFF3F6212, 0xFF141C08], 0xFFBEF264,
          'Atome', 0xFF4D7C0F, svg: 'atome');
    }
    if (lower.contains('traveloka')) {
      return _brand('traveloka', [0xFF0194F3, 0xFF0369A1, 0xFF061B2E],
          0xFF38BDF8, 'Traveloka PayLater', 0xFF0284C7,
          svg: 'traveloka', suffix: 'PayLater');
    }
    if (lower.contains('adakami')) {
      return _brand('adakami', [0xFF00B14F, 0xFF047857, 0xFF061F15], 0xFF4ADE80,
          'AdaKami', 0xFF009944, svg: 'adakami');
    }
    if (lower.contains('kredit pintar') || lower.contains('kreditpintar')) {
      return _brand('kreditpintar', [0xFF0095DA, 0xFF0369A1, 0xFF061B2B],
          0xFF38BDF8, 'Kredit Pintar', 0xFF0284C7, svg: 'kreditpintar');
    }
    if (lower.contains('easycash')) {
      return _brand('easycash', [0xFFFF5722, 0xFFC2410C, 0xFF1F1009],
          0xFFFDBA74, 'Easycash', 0xFFEA580C, svg: 'easycash');
    }
    if (lower.contains('julo')) {
      return _brand('julo', [0xFF00AEEF, 0xFF0284C7, 0xFF061B2B], 0xFF38BDF8,
          'JULO', 0xFF0284C7, svg: 'julo');
    }
    if (lower.contains('rupiah cepat') || lower.contains('rupiahcepat')) {
      return _brand('rupiahcepat', [0xFFD32F2F, 0xFF991B1B, 0xFF1E0A0A],
          0xFFFCA5A5, 'Rupiah Cepat', 0xFFD32F2F, svg: 'rupiahcepat');
    }
    if (lower.contains('singa')) {
      return _brand('singa', [0xFFF59E0B, 0xFF92400E, 0xFF1C1306], 0xFFFDE047,
          'Singa', 0xFFB45309);
    }
    if (lower.contains('cairin')) {
      return _brand('cairin', [0xFF2563EB, 0xFF1E40AF, 0xFF091433], 0xFF60A5FA,
          'Cairin', 0xFF1D4ED8);
    }
    if (lower.contains('uatas')) {
      return _brand('uatas', [0xFF0EA5E9, 0xFF0369A1, 0xFF061B2B], 0xFF38BDF8,
          'UATAS', 0xFF0284C7);
    }
    if (lower.contains('bantusaku') || lower.contains('bantu saku')) {
      return _brand('bantusaku', [0xFF1D4ED8, 0xFF1E3A8A, 0xFF091330],
          0xFF60A5FA, 'BantuSaku', 0xFF1D4ED8);
    }
    if (lower.contains('finplus')) {
      return _brand('finplus', [0xFF059669, 0xFF065F46, 0xFF061D16], 0xFF34D399,
          'FinPlus', 0xFF059669);
    }
    if (lower.contains('danarupiah') || lower.contains('dana rupiah')) {
      return _brand('danarupiah', [0xFF0284C7, 0xFF075985, 0xFF061926],
          0xFF38BDF8, 'DanaRupiah', 0xFF0284C7);
    }
    if (lower.contains('indosaku')) {
      return _brand('indosaku', [0xFFDC2626, 0xFF991B1B, 0xFF1E0A0A],
          0xFFFCA5A5, 'Indosaku', 0xFFDC2626);
    }
    if (lower.contains('samir')) {
      return _brand('samir', [0xFF7C3AED, 0xFF4C1D95, 0xFF160B2B], 0xFFC084FC,
          'Samir', 0xFF6D28D9);
    }

    // 6. Kartu & Dompet Global (Dunia)
    if (lower.contains('mastercard')) {
      return _brand('mastercard', [0xFF334155, 0xFF1E293B, 0xFF090D16],
          0xFFF59E0B, 'Mastercard', 0xFFEA580C, svg: 'mastercard', light: false);
    }
    if (lower.contains('visa')) {
      return _brand('visa', [0xFF1A1F71, 0xFF102A6B, 0xFF080E26], 0xFFF7B600,
          'VISA', 0xFF1A1F71, svg: 'visa');
    }
    if (lower.contains('amex') || lower.contains('american express')) {
      return _brand('amex', [0xFF006FCF, 0xFF004B8D, 0xFF06182B], 0xFF38BDF8,
          'AMEX', 0xFF006FCF, svg: 'amex');
    }
    if (lower.contains('jcb')) {
      return _brand('jcb', [0xFF0E4C96, 0xFF007A33, 0xFF091829], 0xFF60A5FA,
          'JCB', 0xFF0E4C96, svg: 'jcb');
    }
    if (lower.contains('paypal')) {
      return _brand('paypal', [0xFF003087, 0xFF0079C1, 0xFF061633], 0xFF38BDF8,
          'PayPal', 0xFF003087, svg: 'paypal');
    }
    if (lower.contains('wise')) {
      return _brand('wise', [0xFF163300, 0xFF285400, 0xFF0C1A04], 0xFF9FE870,
          'Wise', 0xFF163300, svg: 'wise');
    }
    if (lower.contains('revolut')) {
      return _brand('revolut', [0xFF1E293B, 0xFF0F172A, 0xFF060911], 0xFF94A3B8,
          'Revolut', 0xFF0F172A, svg: 'revolut');
    }
    if (lower.contains('apple pay')) {
      return _brand('applepay', [0xFF27272A, 0xFF18181B, 0xFF09090B], 0xFFE4E4E7,
          'Apple Pay', 0xFF18181B, svg: 'applepay');
    }
    if (lower.contains('google pay') || lower.contains('gpay')) {
      return _brand('googlepay', [0xFF1E293B, 0xFF0F172A, 0xFF060911],
          0xFF38BDF8, 'Google Pay', 0xFF1D4ED8, svg: 'googlepay');
    }
    if (lower.contains('alipay')) {
      return _brand('alipay', [0xFF1677FF, 0xFF0958D9, 0xFF061936], 0xFF60A5FA,
          'Alipay', 0xFF1677FF, svg: 'alipay');
    }
    if (lower.contains('wechat')) {
      return _brand('wechatpay', [0xFF07C160, 0xFF047857, 0xFF061F13],
          0xFF4ADE80, 'WeChat Pay', 0xFF07C160, svg: 'wechatpay');
    }

    // 7. Fallback Tipe Umum
    if (walletType == 'credit' || walletType == 'paylater') {
      return _brand('credit_generic', [0xFF6D28D9, 0xFF3B0764, 0xFF120A21],
          0xFFC084FC, walletName.isNotEmpty ? walletName : 'PAYLATER / CC',
          0xFF6D28D9, light: false);
    }
    if (walletType == 'nfc_card') {
      return _brand('nfc_generic', [0xFFD97706, 0xFF78350F, 0xFF14110F],
          0xFFFACC15, walletName.isNotEmpty ? walletName : 'KARTU NFC',
          0xFFD97706, light: false);
    }
    if (walletType == 'cash') {
      return _brand('cash_generic', [0xFF15803D, 0xFF14532D, 0xFF0A1C12],
          0xFF4ADE80, 'TUNAI', 0xFF15803D, light: false);
    }
    return _brand('default_card', [0xFF0D9488, 0xFF115E59, 0xFF0B1520],
        0xFF2DD4BF, walletName.isNotEmpty ? walletName : 'DOMPET',
        0xFF0D9488, light: false);
  }

  static CardBrandConfig _brand(
    String key,
    List<int> gradHex,
    int glowHex,
    String tag,
    int brandHex, {
    String? svg,
    String? suffix,
    bool light = true,
  }) {
    return CardBrandConfig(
      key: key,
      gradient: gradHex.map((c) => Color(c)).toList(),
      accentGlow: Color(glowHex),
      displayTag: tag,
      brandColor: Color(brandHex),
      svgAsset: svg != null ? 'assets/logos/$svg.svg' : null,
      suffixTag: suffix,
      lightPill: light,
    );
  }
}

class BrandLogoBadge extends StatelessWidget {
  final CardBrandConfig config;
  final double height;

  const BrandLogoBadge({
    super.key,
    required this.config,
    this.height = 26,
  });

  @override
  Widget build(BuildContext context) {
    final hasSvg = config.svgAsset != null;
    final bgColor = config.lightPill
        ? Colors.white.withValues(alpha: 0.96)
        : Colors.black.withValues(alpha: 0.34);

    final fallbackBadge = _MonogramLabel(config: config, height: height);

    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.20),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasSvg) ...[
            _CachedBrandSvg(
              assetPath: config.svgAsset!,
              config: config,
              height: height,
              fallback: fallbackBadge,
            ),
            if (config.suffixTag != null) ...[
              const SizedBox(width: 5),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 4.5, vertical: 2),
                decoration: BoxDecoration(
                  color: config.brandColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  config.suffixTag!,
                  style: TextStyle(
                    color: config.brandColor,
                    fontSize: height * 0.34,
                    fontWeight: FontWeight.w800,
                    height: 1.0,
                  ),
                ),
              ),
            ],
          ] else
            fallbackBadge,
        ],
      ),
    );
  }
}

class _MonogramLabel extends StatelessWidget {
  final CardBrandConfig config;
  final double height;

  const _MonogramLabel({required this.config, required this.height});

  @override
  Widget build(BuildContext context) {
    final textColor = config.lightPill ? config.brandColor : Colors.white;
    final letter = config.displayTag.isNotEmpty
        ? config.displayTag[0].toUpperCase()
        : 'W';

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: height * 0.64,
          height: height * 0.64,
          decoration: BoxDecoration(
            color: config.brandColor,
            borderRadius: BorderRadius.circular(5),
          ),
          alignment: Alignment.center,
          child: Text(
            letter,
            style: TextStyle(
              color: Colors.white,
              fontSize: height * 0.38,
              fontWeight: FontWeight.w900,
              height: 1.0,
            ),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          config.displayTag,
          style: TextStyle(
            color: textColor,
            fontSize: height * 0.43,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.1,
            height: 1.0,
          ),
        ),
      ],
    );
  }
}

class _CachedBrandSvg extends StatelessWidget {
  final String assetPath;
  final CardBrandConfig config;
  final double height;
  final Widget fallback;

  const _CachedBrandSvg({
    required this.assetPath,
    required this.config,
    required this.height,
    required this.fallback,
  });

  static final Map<String, Future<({String svg, bool isWide})?>> _cache = {};

  static bool _detectWideLogo(String svg) {
    final vb = RegExp(
      r'''viewBox\s*=\s*["']\s*[-\d.]+\s+[-\d.]+\s+([\d.]+)\s+([\d.]+)\s*["']''',
      caseSensitive: false,
    ).firstMatch(svg);
    if (vb != null) {
      final w = double.tryParse(vb.group(1) ?? '') ?? 0;
      final h = double.tryParse(vb.group(2) ?? '') ?? 0;
      if (w > 0 && h > 0) return (w / h) > 1.35;
    }
    final wm = RegExp(r'''\bwidth\s*=\s*["']([\d.]+)''', caseSensitive: false)
        .firstMatch(svg);
    final hm = RegExp(r'''\bheight\s*=\s*["']([\d.]+)''', caseSensitive: false)
        .firstMatch(svg);
    if (wm != null && hm != null) {
      final w = double.tryParse(wm.group(1) ?? '') ?? 0;
      final h = double.tryParse(hm.group(1) ?? '') ?? 0;
      if (w > 0 && h > 0) return (w / h) > 1.35;
    }
    return false;
  }

  static Future<({String svg, bool isWide})?> _load(String path) {
    return _cache.putIfAbsent(path, () async {
      try {
        final raw = await rootBundle.loadString(path);
        if (!raw.toLowerCase().contains('<svg')) return null;
        return (svg: raw, isWide: _detectWideLogo(raw));
      } catch (_) {
        return null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<({String svg, bool isWide})?>(
      future: _load(assetPath),
      builder: (context, snap) {
        final item = snap.data;
        if (item == null) return fallback;

        if (item.isWide) {
          return ConstrainedBox(
            constraints: BoxConstraints(maxWidth: height * 3.5),
            child: SvgPicture.string(
              item.svg,
              height: height * 0.62,
              fit: BoxFit.contain,
            ),
          );
        }

        final textColor = config.lightPill ? config.brandColor : Colors.white;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SvgPicture.string(
                item.svg,
                width: height * 0.64,
                height: height * 0.64,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              config.displayTag,
              style: TextStyle(
                color: textColor,
                fontSize: height * 0.43,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.1,
                height: 1.0,
              ),
            ),
          ],
        );
      },
    );
  }
}

class CardWatermarkPainter extends CustomPainter {
  final CardBrandConfig config;

  const CardWatermarkPainter({required this.config});

  @override
  void paint(Canvas canvas, Size size) {
    final sheenPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.white.withValues(alpha: 0.14),
          Colors.white.withValues(alpha: 0.0),
        ],
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawCircle(
      Offset(size.width * 0.92, size.height * 0.12),
      size.width * 0.55,
      sheenPaint,
    );

    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..color = Colors.white.withValues(alpha: 0.08);

    final fillPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = config.accentGlow.withValues(alpha: 0.14);

    final center = Offset(size.width * 0.84, size.height * 0.62);
    canvas.drawCircle(center, 54, fillPaint);
    canvas.drawCircle(center, 36, strokePaint..strokeWidth = 2.6);
    canvas.drawCircle(center, 66, strokePaint..strokeWidth = 1.4);
  }

  @override
  bool shouldRepaint(covariant CardWatermarkPainter oldDelegate) =>
      oldDelegate.config.key != config.key;
}