import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef CardDesignMap = Map<String, String>;

enum CardTextureStyle {
  batik,
  wave,
  ripple,
  carbon,
  lattice,
  titanium,
}

class CardColorPreset {
  final String key;
  final String label;
  final List<Color> gradient;
  final Color accentGlow;
  final Color brandColor;

  const CardColorPreset({
    required this.key,
    required this.label,
    required this.gradient,
    required this.accentGlow,
    required this.brandColor,
  });
}

class CardDesignVariant {
  final String id;
  final String brandKey;
  final String walletType;
  final String title;
  final String tierLabel;
  final List<Color> gradient;
  final Color accentGlow;
  final Color brandColor;
  final CardTextureStyle texture;
  final String? svgAsset;
  final String? suffixTag;
  final bool lightPill;
  final String? networkBadge;
  final bool hasImageAsset;

  const CardDesignVariant({
    required this.id,
    required this.brandKey,
    required this.walletType,
    required this.title,
    required this.tierLabel,
    required this.gradient,
    required this.accentGlow,
    required this.brandColor,
    required this.texture,
    this.svgAsset,
    this.suffixTag,
    this.lightPill = true,
    this.networkBadge,
    this.hasImageAsset = true,
  });

  String? get realImageAsset => hasImageAsset ? 'assets/cards/$id.png' : null;

  CardBrandConfig toConfig({String? fallbackTag}) {
    return CardBrandConfig(
      key: id,
      gradient: gradient,
      accentGlow: accentGlow,
      displayTag: (fallbackTag != null && fallbackTag.trim().isNotEmpty)
          ? fallbackTag.trim()
          : title,
      brandColor: brandColor,
      svgAsset: svgAsset,
      suffixTag: suffixTag,
      lightPill: lightPill,
      texture: texture,
      tierLabel: tierLabel,
      networkBadge: networkBadge,
      realImageAsset: realImageAsset,
    );
  }
}

class CardDesignCatalog {
  static const List<CardColorPreset> colorPresets = [
    CardColorPreset(
      key: 'emerald',
      label: 'Emerald',
      gradient: [Color(0xFF0D9488), Color(0xFF0F766E), Color(0xFF071E22)],
      accentGlow: Color(0xFF2DD4BF),
      brandColor: Color(0xFF0D9488),
    ),
    CardColorPreset(
      key: 'royal',
      label: 'Biru',
      gradient: [Color(0xFF1D4ED8), Color(0xFF1E3A8A), Color(0xFF08122E)],
      accentGlow: Color(0xFF60A5FA),
      brandColor: Color(0xFF1D4ED8),
    ),
    CardColorPreset(
      key: 'violet',
      label: 'Ungu',
      gradient: [Color(0xFF6D28D9), Color(0xFF4C1D95), Color(0xFF15092B)],
      accentGlow: Color(0xFFC084FC),
      brandColor: Color(0xFF6D28D9),
    ),
    CardColorPreset(
      key: 'sunset',
      label: 'Oranye',
      gradient: [Color(0xFFEA580C), Color(0xFF9A3412), Color(0xFF210E07)],
      accentGlow: Color(0xFFFB923C),
      brandColor: Color(0xFFEA580C),
    ),
    CardColorPreset(
      key: 'crimson',
      label: 'Merah',
      gradient: [Color(0xFFE11D48), Color(0xFF9F1239), Color(0xFF210811)],
      accentGlow: Color(0xFFFB7185),
      brandColor: Color(0xFFE11D48),
    ),
    CardColorPreset(
      key: 'amber',
      label: 'Emas',
      gradient: [Color(0xFFD97706), Color(0xFF92400E), Color(0xFF1F1406)],
      accentGlow: Color(0xFFFDE047),
      brandColor: Color(0xFFD97706),
    ),
    CardColorPreset(
      key: 'cyan',
      label: 'Cyan',
      gradient: [Color(0xFF0284C7), Color(0xFF0369A1), Color(0xFF061B2E)],
      accentGlow: Color(0xFF38BDF8),
      brandColor: Color(0xFF0284C7),
    ),
    CardColorPreset(
      key: 'obsidian',
      label: 'Hitam',
      gradient: [Color(0xFF334155), Color(0xFF1E293B), Color(0xFF090D16)],
      accentGlow: Color(0xFF94A3B8),
      brandColor: Color(0xFF334155),
    ),
  ];

  static String defaultColorKeyForType(String walletType) {
    switch (walletType) {
      case 'bank':
        return 'royal';
      case 'ewallet':
        return 'emerald';
      case 'nfc_card':
        return 'obsidian';
      case 'credit':
        return 'violet';
      case 'cash':
        return 'amber';
      default:
        return 'emerald';
    }
  }

  static CardDesignVariant buildCustomVariant({
    required String walletType,
    String? colorKey,
  }) {
    final resolvedKey = colorKey ?? defaultColorKeyForType(walletType);
    final preset = colorPresets.firstWhere(
      (c) => c.key == resolvedKey,
      orElse: () => colorPresets.first,
    );

    final (tier, badge, texture) = switch (walletType) {
      'bank' => ('REKENING BANK', 'DEBIT', CardTextureStyle.wave),
      'ewallet' => ('E-WALLET', 'QRIS', CardTextureStyle.ripple),
      'nfc_card' => ('KARTU NFC', 'NFC', CardTextureStyle.carbon),
      'credit' => ('PAYLATER / KREDIT', 'LIMIT', CardTextureStyle.titanium),
      'cash' => ('DOMPET TUNAI', 'CASH', CardTextureStyle.lattice),
      _ => ('DOMPET', 'CARD', CardTextureStyle.wave),
    };

    return CardDesignVariant(
      id: 'custom:$walletType:${preset.key}',
      brandKey: 'custom',
      walletType: walletType,
      title: 'Default',
      tierLabel: tier,
      gradient: preset.gradient,
      accentGlow: preset.accentGlow,
      brandColor: preset.brandColor,
      texture: texture,
      svgAsset: null,
      lightPill: true,
      networkBadge: badge,
      hasImageAsset: false,
    );
  }

  static const List<CardDesignVariant> allDesigns = [
    // --- BCA ---
    CardDesignVariant(
      id: 'bca_platinum_batik',
      brandKey: 'bca',
      walletType: 'bank',
      title: 'BCA',
      tierLabel: 'PASPOR PLATINUM DEBIT',
      gradient: [Color(0xFF005AA7), Color(0xFF003876), Color(0xFF041633)],
      accentGlow: Color(0xFF38BDF8),
      brandColor: Color(0xFF00529C),
      texture: CardTextureStyle.batik,
      svgAsset: 'assets/logos/bca.svg',
      networkBadge: 'GPN',
    ),
    CardDesignVariant(
      id: 'bca_xpresi',
      brandKey: 'bca',
      walletType: 'bank',
      title: 'BCA Xpresi',
      tierLabel: 'TAHAPAN XPRESI',
      gradient: [Color(0xFF0284C7), Color(0xFF1D4ED8), Color(0xFF091433)],
      accentGlow: Color(0xFF7DD3FC),
      brandColor: Color(0xFF00529C),
      texture: CardTextureStyle.wave,
      svgAsset: 'assets/logos/bca.svg',
      suffixTag: 'Xpresi',
      networkBadge: 'GPN',
    ),
    CardDesignVariant(
      id: 'bca_prioritas',
      brandKey: 'bca',
      walletType: 'bank',
      title: 'BCA Prioritas',
      tierLabel: 'SOLITAIRE / PRIORITAS',
      gradient: [Color(0xFF1E293B), Color(0xFF0F172A), Color(0xFF05080F)],
      accentGlow: Color(0xFFFBBF24),
      brandColor: Color(0xFF00529C),
      texture: CardTextureStyle.batik,
      svgAsset: 'assets/logos/bca.svg',
      suffixTag: 'Prioritas',
      networkBadge: 'MASTERCARD',
    ),
    CardDesignVariant(
      id: 'bca_gold',
      brandKey: 'bca',
      walletType: 'bank',
      title: 'BCA Gold',
      tierLabel: 'PASPOR GOLD DEBIT',
      gradient: [Color(0xFF1E3A8A), Color(0xFF78350F), Color(0xFF14110F)],
      accentGlow: Color(0xFFFDE047),
      brandColor: Color(0xFF00529C),
      texture: CardTextureStyle.titanium,
      svgAsset: 'assets/logos/bca.svg',
      suffixTag: 'Gold',
      networkBadge: 'GPN',
    ),

    // --- MANDIRI ---
    CardDesignVariant(
      id: 'mandiri_livin_blue',
      brandKey: 'mandiri',
      walletType: 'bank',
      title: 'mandiri',
      tierLabel: "LIVIN' DEBIT GOLD",
      gradient: [Color(0xFF003D79), Color(0xFF0A2E5C), Color(0xFF141E30)],
      accentGlow: Color(0xFFFDB813),
      brandColor: Color(0xFF003D79),
      texture: CardTextureStyle.wave,
      svgAsset: 'assets/logos/mandiri.svg',
      networkBadge: 'GPN',
    ),
    CardDesignVariant(
      id: 'mandiri_batik',
      brandKey: 'mandiri',
      walletType: 'bank',
      title: 'mandiri',
      tierLabel: 'PLATINUM BATIK EDITION',
      gradient: [Color(0xFF002855), Color(0xFF1E293B), Color(0xFF090D16)],
      accentGlow: Color(0xFFFBBF24),
      brandColor: Color(0xFF003D79),
      texture: CardTextureStyle.batik,
      svgAsset: 'assets/logos/mandiri.svg',
      networkBadge: 'VISA',
    ),
    CardDesignVariant(
      id: 'mandiri_prioritas',
      brandKey: 'mandiri',
      walletType: 'bank',
      title: 'Mandiri Prioritas',
      tierLabel: 'PRIVATE / PRIORITAS',
      gradient: [Color(0xFF18181B), Color(0xFF27272A), Color(0xFF09090B)],
      accentGlow: Color(0xFFFDE047),
      brandColor: Color(0xFF003D79),
      texture: CardTextureStyle.titanium,
      svgAsset: 'assets/logos/mandiri.svg',
      suffixTag: 'Prioritas',
      networkBadge: 'VISA',
    ),

    // --- BRI ---
    CardDesignVariant(
      id: 'bri_britama',
      brandKey: 'bri',
      walletType: 'bank',
      title: 'BRI',
      tierLabel: 'BRITAMA DEBIT',
      gradient: [Color(0xFF00529C), Color(0xFF003566), Color(0xFF07152B)],
      accentGlow: Color(0xFF60A5FA),
      brandColor: Color(0xFF00529C),
      texture: CardTextureStyle.batik,
      svgAsset: 'assets/logos/bri.svg',
      networkBadge: 'GPN',
    ),
    CardDesignVariant(
      id: 'bri_prioritas',
      brandKey: 'bri',
      walletType: 'bank',
      title: 'BRI Prioritas',
      tierLabel: 'BRI PRIORITAS BLACK',
      gradient: [Color(0xFF0F172A), Color(0xFF1E3A8A), Color(0xFF060B19)],
      accentGlow: Color(0xFFFBBF24),
      brandColor: Color(0xFF00529C),
      texture: CardTextureStyle.titanium,
      svgAsset: 'assets/logos/bri.svg',
      suffixTag: 'Prioritas',
      networkBadge: 'MASTERCARD',
    ),

    // --- BNI ---
    CardDesignVariant(
      id: 'bni_taplus',
      brandKey: 'bni',
      walletType: 'bank',
      title: 'BNI',
      tierLabel: 'BNI TAPLUS DEBIT',
      gradient: [Color(0xFF006677), Color(0xFF004B57), Color(0xFF0D1D24)],
      accentGlow: Color(0xFFF15A22),
      brandColor: Color(0xFF006677),
      texture: CardTextureStyle.batik,
      svgAsset: 'assets/logos/bni.svg',
      networkBadge: 'GPN',
    ),
    CardDesignVariant(
      id: 'bni_emerald',
      brandKey: 'bni',
      walletType: 'bank',
      title: 'BNI Emerald',
      tierLabel: 'BNI EMERALD PRIVATE',
      gradient: [Color(0xFF065F46), Color(0xFF064E3B), Color(0xFF041D17)],
      accentGlow: Color(0xFFFBBF24),
      brandColor: Color(0xFF006677),
      texture: CardTextureStyle.titanium,
      svgAsset: 'assets/logos/bni.svg',
      suffixTag: 'Emerald',
      networkBadge: 'MASTERCARD',
    ),

    // --- SEABANK ---
    CardDesignVariant(
      id: 'seabank_orange',
      brandKey: 'seabank',
      walletType: 'bank',
      title: 'SeaBank',
      tierLabel: 'DIGITAL SAVINGS',
      gradient: [Color(0xFFFF5722), Color(0xFFC2410C), Color(0xFF210E08)],
      accentGlow: Color(0xFFFB923C),
      brandColor: Color(0xFFD84315),
      texture: CardTextureStyle.wave,
      svgAsset: 'assets/logos/seabank.svg',
      networkBadge: 'QRIS',
    ),
    CardDesignVariant(
      id: 'seabank_midnight',
      brandKey: 'seabank',
      walletType: 'bank',
      title: 'SeaBank Dark',
      tierLabel: 'OBSIDIAN EDITION',
      gradient: [Color(0xFF1F120D), Color(0xFF7C2D12), Color(0xFF0F0A08)],
      accentGlow: Color(0xFFFF5722),
      brandColor: Color(0xFFD84315),
      texture: CardTextureStyle.ripple,
      svgAsset: 'assets/logos/seabank.svg',
      networkBadge: 'QRIS',
    ),

    // --- BANK JAGO ---
    CardDesignVariant(
      id: 'jago_visa',
      brandKey: 'jago',
      walletType: 'bank',
      title: 'Bank Jago',
      tierLabel: 'JAGO VISA DEBIT',
      gradient: [Color(0xFFF59E0B), Color(0xFF6D28D9), Color(0xFF170D2E)],
      accentGlow: Color(0xFFFACC15),
      brandColor: Color(0xFF5B21B6),
      texture: CardTextureStyle.wave,
      svgAsset: 'assets/logos/jago.svg',
      networkBadge: 'VISA',
    ),
    CardDesignVariant(
      id: 'jago_syariah',
      brandKey: 'jago',
      walletType: 'bank',
      title: 'Jago Syariah',
      tierLabel: 'JAGO SYARIAH DEBIT',
      gradient: [Color(0xFF10B981), Color(0xFF065F46), Color(0xFF071D18)],
      accentGlow: Color(0xFFFDE047),
      brandColor: Color(0xFF059669),
      texture: CardTextureStyle.wave,
      svgAsset: 'assets/logos/jago.svg',
      suffixTag: 'Syariah',
      networkBadge: 'GPN',
    ),

    // --- BLU BY BCA ---
    CardDesignVariant(
      id: 'blu_cyan',
      brandKey: 'blu',
      walletType: 'bank',
      title: 'blu by BCA',
      tierLabel: 'BLU VIRTUAL & DEBIT',
      gradient: [Color(0xFF00B4D8), Color(0xFF0077B6), Color(0xFF041B33)],
      accentGlow: Color(0xFF7DD3FC),
      brandColor: Color(0xFF0096C7),
      texture: CardTextureStyle.ripple,
      svgAsset: 'assets/logos/blu.svg',
      networkBadge: 'MASTERCARD',
    ),

    // --- BSI ---
    CardDesignVariant(
      id: 'bsi_hasanah',
      brandKey: 'bsi',
      walletType: 'bank',
      title: 'BSI',
      tierLabel: 'BSI DEBIT SYARIAH',
      gradient: [Color(0xFF00A39D), Color(0xFF007570), Color(0xFF061F1E)],
      accentGlow: Color(0xFFFBBF24),
      brandColor: Color(0xFF007974),
      texture: CardTextureStyle.batik,
      svgAsset: 'assets/logos/bsi.svg',
      networkBadge: 'GPN',
    ),

    // --- E-WALLETS ---
    CardDesignVariant(
      id: 'gopay_sonic',
      brandKey: 'gopay',
      walletType: 'ewallet',
      title: 'gopay',
      tierLabel: 'GOPAY E-WALLET',
      gradient: [Color(0xFF00AED6), Color(0xFF007B9E), Color(0xFF061E26)],
      accentGlow: Color(0xFF5EEAD4),
      brandColor: Color(0xFF0088A8),
      texture: CardTextureStyle.ripple,
      svgAsset: 'assets/logos/gopay.svg',
      networkBadge: 'QRIS',
    ),
    CardDesignVariant(
      id: 'gopay_plus_dark',
      brandKey: 'gopay',
      walletType: 'ewallet',
      title: 'GoPay Plus',
      tierLabel: 'GOPAY PLUS DARK',
      gradient: [Color(0xFF082F49), Color(0xFF0F766E), Color(0xFF04141C)],
      accentGlow: Color(0xFF2DD4BF),
      brandColor: Color(0xFF0088A8),
      texture: CardTextureStyle.wave,
      svgAsset: 'assets/logos/gopay.svg',
      suffixTag: 'Plus',
      networkBadge: 'QRIS',
    ),
    CardDesignVariant(
      id: 'ovo_purple',
      brandKey: 'ovo',
      walletType: 'ewallet',
      title: 'OVO',
      tierLabel: 'OVO PREMIER',
      gradient: [Color(0xFF4C3494), Color(0xFF311B70), Color(0xFF13092B)],
      accentGlow: Color(0xFFC084FC),
      brandColor: Color(0xFF4C3494),
      texture: CardTextureStyle.ripple,
      svgAsset: 'assets/logos/ovo.svg',
      networkBadge: 'QRIS',
    ),
    CardDesignVariant(
      id: 'dana_blue',
      brandKey: 'dana',
      walletType: 'ewallet',
      title: 'DANA',
      tierLabel: 'DANA PREMIUM',
      gradient: [Color(0xFF118EEA), Color(0xFF0A66C2), Color(0xFF061A33)],
      accentGlow: Color(0xFF38BDF8),
      brandColor: Color(0xFF118EEA),
      texture: CardTextureStyle.ripple,
      svgAsset: 'assets/logos/dana.svg',
      networkBadge: 'QRIS',
    ),
    CardDesignVariant(
      id: 'shopeepay_orange',
      brandKey: 'shopeepay',
      walletType: 'ewallet',
      title: 'ShopeePay',
      tierLabel: 'SHOPEEPAY PLUS',
      gradient: [Color(0xFFEE4D2D), Color(0xFFB91C1C), Color(0xFF210D08)],
      accentGlow: Color(0xFFFDBA74),
      brandColor: Color(0xFFEE4D2D),
      texture: CardTextureStyle.ripple,
      svgAsset: 'assets/logos/shopeepay.svg',
      networkBadge: 'QRIS',
    ),
    CardDesignVariant(
      id: 'linkaja_red',
      brandKey: 'linkaja',
      walletType: 'ewallet',
      title: 'LinkAja',
      tierLabel: 'LINKAJA FULL SERVICE',
      gradient: [Color(0xFFE82529), Color(0xFF991B1B), Color(0xFF1F090A)],
      accentGlow: Color(0xFFFCA5A5),
      brandColor: Color(0xFFDC2626),
      texture: CardTextureStyle.ripple,
      svgAsset: 'assets/logos/linkaja.svg',
      networkBadge: 'QRIS',
    ),

    // --- KARTU NFC ---
    CardDesignVariant(
      id: 'emoney_carbon',
      brandKey: 'emoney',
      walletType: 'nfc_card',
      title: 'e-money',
      tierLabel: 'MANDIRI E-MONEY NFC',
      gradient: [Color(0xFF1E293B), Color(0xFF0F172A), Color(0xFF060911)],
      accentGlow: Color(0xFFFDB813),
      brandColor: Color(0xFF003D79),
      texture: CardTextureStyle.carbon,
      svgAsset: 'assets/logos/emoney.svg',
      networkBadge: 'NFC',
    ),
    CardDesignVariant(
      id: 'emoney_blue',
      brandKey: 'emoney',
      walletType: 'nfc_card',
      title: 'e-money Blue',
      tierLabel: 'MANDIRI E-MONEY EDITION',
      gradient: [Color(0xFF003D79), Color(0xFF0A2E5C), Color(0xFF141E30)],
      accentGlow: Color(0xFFFDB813),
      brandColor: Color(0xFF003D79),
      texture: CardTextureStyle.batik,
      svgAsset: 'assets/logos/emoney.svg',
      networkBadge: 'NFC',
    ),
    CardDesignVariant(
      id: 'flazz_blue',
      brandKey: 'flazz',
      walletType: 'nfc_card',
      title: 'flazz',
      tierLabel: 'BCA FLAZZ GEN 2',
      gradient: [Color(0xFF009FE3), Color(0xFF00529C), Color(0xFF041C3C)],
      accentGlow: Color(0xFF38BDF8),
      brandColor: Color(0xFF00529C),
      texture: CardTextureStyle.wave,
      svgAsset: 'assets/logos/flazz.svg',
      networkBadge: 'NFC',
    ),
    CardDesignVariant(
      id: 'flazz_carbon',
      brandKey: 'flazz',
      walletType: 'nfc_card',
      title: 'flazz Carbon',
      tierLabel: 'BCA FLAZZ MATTE',
      gradient: [Color(0xFF1E293B), Color(0xFF0B2545), Color(0xFF050B14)],
      accentGlow: Color(0xFF38BDF8),
      brandColor: Color(0xFF00529C),
      texture: CardTextureStyle.carbon,
      svgAsset: 'assets/logos/flazz.svg',
      networkBadge: 'NFC',
    ),
    CardDesignVariant(
      id: 'tapcash_carbon',
      brandKey: 'tapcash',
      walletType: 'nfc_card',
      title: 'TapCash',
      tierLabel: 'BNI TAPCASH NFC',
      gradient: [Color(0xFF006677), Color(0xFFE85D04), Color(0xFF121C24)],
      accentGlow: Color(0xFFFB923C),
      brandColor: Color(0xFF006677),
      texture: CardTextureStyle.carbon,
      svgAsset: 'assets/logos/tapcash.svg',
      networkBadge: 'NFC',
    ),
    CardDesignVariant(
      id: 'brizzi_carbon',
      brandKey: 'brizzi',
      walletType: 'nfc_card',
      title: 'BRIZZI',
      tierLabel: 'BRI BRIZZI NFC',
      gradient: [Color(0xFF0077B6), Color(0xFF00529C), Color(0xFF08162E)],
      accentGlow: Color(0xFF60A5FA),
      brandColor: Color(0xFF00529C),
      texture: CardTextureStyle.carbon,
      svgAsset: 'assets/logos/brizzi.svg',
      networkBadge: 'NFC',
    ),

    // --- KREDIT & PAYLATER ---
    CardDesignVariant(
      id: 'kredivo_titanium',
      brandKey: 'kredivo',
      walletType: 'credit',
      title: 'Kredivo',
      tierLabel: 'KREDIVO FLEXI LIMIT',
      gradient: [Color(0xFF0284C7), Color(0xFFEA580C), Color(0xFF111A29)],
      accentGlow: Color(0xFF38BDF8),
      brandColor: Color(0xFF0284C7),
      texture: CardTextureStyle.titanium,
      svgAsset: 'assets/logos/kredivo.svg',
      networkBadge: 'LIMIT',
    ),
    CardDesignVariant(
      id: 'spaylater_titanium',
      brandKey: 'spaylater',
      walletType: 'credit',
      title: 'SPayLater',
      tierLabel: 'SHOPEE PAYLATER LIMIT',
      gradient: [Color(0xFFEE4D2D), Color(0xFFC2410C), Color(0xFF1F110A)],
      accentGlow: Color(0xFFFDE047),
      brandColor: Color(0xFFEE4D2D),
      texture: CardTextureStyle.titanium,
      svgAsset: 'assets/logos/spaylater.svg',
      networkBadge: 'LIMIT',
    ),
    CardDesignVariant(
      id: 'yup_titanium',
      brandKey: 'yup',
      walletType: 'credit',
      title: 'YUP',
      tierLabel: 'YUP CREDIT CARD',
      gradient: [Color(0xFF7C3AED), Color(0xFF4C1D95), Color(0xFF140B29)],
      accentGlow: Color(0xFFA3E635),
      brandColor: Color(0xFF6D28D9),
      texture: CardTextureStyle.titanium,
      svgAsset: 'assets/logos/yup.svg',
      networkBadge: 'GPN',
    ),
    CardDesignVariant(
      id: 'akulaku_titanium',
      brandKey: 'akulaku',
      walletType: 'credit',
      title: 'Akulaku',
      tierLabel: 'AKULAKU PAYLATER',
      gradient: [Color(0xFFE11D48), Color(0xFF881337), Color(0xFF1C0A11)],
      accentGlow: Color(0xFFFB7185),
      brandColor: Color(0xFFE11D48),
      texture: CardTextureStyle.titanium,
      svgAsset: 'assets/logos/akulaku.svg',
      networkBadge: 'LIMIT',
    ),

    // --- TUNAI / CASH ---
    CardDesignVariant(
      id: 'cash_obsidian_gold',
      brandKey: 'cash',
      walletType: 'cash',
      title: 'TUNAI',
      tierLabel: 'DOMPET FISIK',
      gradient: [Color(0xFF1F1C14), Color(0xFF14171D), Color(0xFF090D16)],
      accentGlow: Color(0xFFFBBF24),
      brandColor: Color(0xFFD97706),
      texture: CardTextureStyle.lattice,
      lightPill: false,
      networkBadge: 'CASH',
    ),
    CardDesignVariant(
      id: 'cash_emerald',
      brandKey: 'cash',
      walletType: 'cash',
      title: 'TUNAI EMERALD',
      tierLabel: 'UANG TUNAI HARIAN',
      gradient: [Color(0xFF065F46), Color(0xFF064E3B), Color(0xFF051B14)],
      accentGlow: Color(0xFF34D399),
      brandColor: Color(0xFF059669),
      texture: CardTextureStyle.lattice,
      lightPill: false,
      networkBadge: 'CASH',
    ),
  ];

  static final Map<String, CardDesignVariant> _byId = {
    for (final d in allDesigns) d.id: d,
  };

  static CardDesignVariant? byId(String? id) {
    if (id == null || id.isEmpty) return null;
    if (id.startsWith('custom:')) {
      final parts = id.split(':');
      final wType = parts.length > 1 ? parts[1] : 'ewallet';
      final cKey = parts.length > 2 ? parts[2] : null;
      return buildCustomVariant(walletType: wType, colorKey: cKey);
    }
    return _byId[id];
  }

  static String? detectBrandKey(String walletName, String walletType) {
    final lower = walletName.toLowerCase().trim();
    if (lower.contains('flazz')) return 'flazz';
    if (lower.contains('blu')) return 'blu';
    if (lower.contains('bca')) return 'bca';
    if (lower.contains('emoney') || lower.contains('e-money')) return 'emoney';
    if (lower.contains('mandiri')) return 'mandiri';
    if (lower.contains('tapcash')) return 'tapcash';
    if (lower.contains('bni')) return 'bni';
    if (lower.contains('brizzi')) return 'brizzi';
    if (lower.contains('bri')) return 'bri';
    if (lower.contains('bsi') || lower.contains('syariah indonesia')) return 'bsi';
    if (lower.contains('seabank')) return 'seabank';
    if (lower.contains('jago')) return 'jago';
    if (lower.contains('gopay')) return 'gopay';
    if (lower.contains('ovo')) return 'ovo';
    if (lower.contains('dana') && !lower.contains('indodana')) return 'dana';
    if (lower.contains('spaylater') || lower.contains('shopee paylater')) {
      return 'spaylater';
    }
    if (lower.contains('shopee')) return 'shopeepay';
    if (lower.contains('linkaja') || lower.contains('link aja')) return 'linkaja';
    if (lower.contains('kredivo')) return 'kredivo';
    if (lower.contains('akulaku')) return 'akulaku';
    if (lower.contains('yup')) return 'yup';
    if (walletType == 'cash' &&
        (lower.contains('cash') || lower.contains('tunai'))) {
      return 'cash';
    }
    return null;
  }

  static List<CardDesignVariant> designsFor(
    String walletName,
    String walletType, {
    String? customColorKey,
  }) {
    final defaultCard = buildCustomVariant(
      walletType: walletType,
      colorKey: customColorKey,
    );
    final brand = detectBrandKey(walletName, walletType);
    if (brand != null) {
      final exact = allDesigns.where((d) => d.brandKey == brand).toList();
      if (exact.isNotEmpty) {
        return [...exact, defaultCard];
      }
    }
    final byType =
        allDesigns.where((d) => d.walletType == walletType).toList();
    return [defaultCard, ...byType];
  }
}

class CardDesignNotifier extends Notifier<CardDesignMap> {
  static const String _kPrefKey = 'dg_wallet_card_designs_v1';

  @override
  CardDesignMap build() {
    _load();
    return const {};
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kPrefKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        final mapped = CardDesignMap.from({});
        decoded.forEach((k, v) {
          if (k != null && v != null) {
            mapped[k.toString()] = v.toString();
          }
        });
        state = mapped;
      }
    } catch (_) {}
  }

  Future<void> setDesignForWallet({
    required String walletName,
    required String designId,
    String? walletId,
  }) async {
    final next = CardDesignMap.from(state);
    final cleanName = walletName.trim().toLowerCase();
    if (cleanName.isNotEmpty) {
      next['name::$cleanName'] = designId;
    }
    if (walletId != null && walletId.isNotEmpty) {
      next['id::$walletId'] = designId;
    }
    state = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kPrefKey, jsonEncode(next));
    } catch (_) {}
  }
}

final cardDesignProvider =
    NotifierProvider<CardDesignNotifier, CardDesignMap>(
  CardDesignNotifier.new,
);

class CardBrandConfig {
  final String key;
  final List<Color> gradient;
  final Color accentGlow;
  final String displayTag;
  final String? svgAsset;
  final String? suffixTag;
  final Color brandColor;
  final bool lightPill;
  final CardTextureStyle texture;
  final String? tierLabel;
  final String? networkBadge;
  final String? realImageAsset;

  const CardBrandConfig({
    required this.key,
    required this.gradient,
    required this.accentGlow,
    required this.displayTag,
    required this.brandColor,
    this.svgAsset,
    this.suffixTag,
    this.lightPill = true,
    this.texture = CardTextureStyle.wave,
    this.tierLabel,
    this.networkBadge,
    this.realImageAsset,
  });

  static CardBrandConfig resolveWithDesign({
    required String walletName,
    required String walletType,
    String? walletId,
    CardDesignMap designMap = const {},
  }) {
    final byIdKey = walletId != null ? designMap['id::$walletId'] : null;
    final byNameKey = designMap['name::${walletName.trim().toLowerCase()}'];
    final chosen =
        CardDesignCatalog.byId(byIdKey) ?? CardDesignCatalog.byId(byNameKey);

    if (chosen != null) {
      return chosen.toConfig(fallbackTag: walletName);
    }
    return resolve(walletName, walletType);
  }

  static CardBrandConfig resolve(String walletName, String walletType) {
    final lower = walletName.toLowerCase().trim();

    if (lower.contains('flazz')) {
      return CardDesignCatalog.byId('flazz_blue')!
          .toConfig(fallbackTag: 'flazz');
    }
    if (lower.contains('blu')) {
      return CardDesignCatalog.byId('blu_cyan')!
          .toConfig(fallbackTag: 'blu by BCA');
    }
    if (lower.contains('bca') &&
        (lower.contains('loan') || lower.contains('personal'))) {
      return _brand('bca_loan', [0xFF00529C, 0xFF003876, 0xFF041633], 0xFF38BDF8,
          'BCA Personal Loan', 0xFF00529C,
          svg: 'bca',
          suffix: 'Personal Loan',
          texture: CardTextureStyle.titanium);
    }
    if (lower.contains('bca')) {
      return CardDesignCatalog.byId('bca_platinum_batik')!
          .toConfig(fallbackTag: 'BCA');
    }

    if (lower.contains('emoney') || lower.contains('e-money')) {
      return CardDesignCatalog.byId('emoney_carbon')!
          .toConfig(fallbackTag: 'e-money');
    }
    if (lower.contains('mandiri') && lower.contains('ksm')) {
      return _brand('mandiri_ksm', [0xFF003D79, 0xFF002855, 0xFF0E1B30],
          0xFFFDB813, 'Mandiri KSM', 0xFF003D79,
          svg: 'mandiri', suffix: 'KSM', texture: CardTextureStyle.titanium);
    }
    if (lower.contains('mandiri')) {
      return CardDesignCatalog.byId('mandiri_livin_blue')!
          .toConfig(fallbackTag: 'mandiri');
    }

    if (lower.contains('tapcash')) {
      return CardDesignCatalog.byId('tapcash_carbon')!
          .toConfig(fallbackTag: 'TapCash');
    }
    if (lower.contains('bni') && lower.contains('fleksi')) {
      return _brand('bni_fleksi', [0xFF006677, 0xFF004B57, 0xFF0D1D24],
          0xFFF15A22, 'BNI Fleksi', 0xFF006677,
          svg: 'bni', suffix: 'Fleksi', texture: CardTextureStyle.titanium);
    }
    if (lower.contains('bni')) {
      return CardDesignCatalog.byId('bni_taplus')!
          .toConfig(fallbackTag: 'BNI');
    }

    if (lower.contains('brizzi')) {
      return CardDesignCatalog.byId('brizzi_carbon')!
          .toConfig(fallbackTag: 'BRIZZI');
    }
    if (lower.contains('briguna')) {
      return _brand('briguna', [0xFF00529C, 0xFF003566, 0xFF07152B], 0xFF60A5FA,
          'BRIguna', 0xFF00529C,
          svg: 'bri', suffix: 'BRIguna', texture: CardTextureStyle.titanium);
    }
    if (lower.contains('bri')) {
      return CardDesignCatalog.byId('bri_britama')!
          .toConfig(fallbackTag: 'BRI');
    }

    if (lower.contains('bsi') || lower.contains('syariah indonesia')) {
      return CardDesignCatalog.byId('bsi_hasanah')!
          .toConfig(fallbackTag: 'BSI');
    }
    if (lower.contains('cimb')) {
      return _brand('cimb', [0xFFEC1C24, 0xFF8B1116, 0xFF1E090B], 0xFFFCA5A5,
          'CIMB Niaga', 0xFFB91C1C,
          svg: 'cimb', texture: CardTextureStyle.batik);
    }
    if (lower.contains('danamon')) {
      return _brand('danamon', [0xFFF58220, 0xFF007A33, 0xFF0B1F14], 0xFFFDBA74,
          'Danamon', 0xFFD96B0C,
          svg: 'danamon', texture: CardTextureStyle.batik);
    }
    if (lower.contains('permata')) {
      return _brand('permata', [0xFF007A33, 0xFF004D20, 0xFF071A10], 0xFF4ADE80,
          'PermataBank', 0xFF007A33,
          svg: 'permata', texture: CardTextureStyle.batik);
    }
    if (lower.contains('btn')) {
      return _brand('btn', [0xFF00529C, 0xFFE31E24, 0xFF0A162B], 0xFF60A5FA,
          'BTN', 0xFF00529C,
          svg: 'btn', texture: CardTextureStyle.batik);
    }
    if (lower.contains('ocbc')) {
      return _brand('ocbc', [0xFFED1C24, 0xFF991B1B, 0xFF1F0A0B], 0xFFFCA5A5,
          'OCBC', 0xFFDC2626,
          svg: 'ocbc', texture: CardTextureStyle.wave);
    }
    if (lower.contains('maybank')) {
      return _brand('maybank', [0xFFFFC700, 0xFFB45309, 0xFF1C1606], 0xFFFDE047,
          'Maybank', 0xFF92400E,
          svg: 'maybank', texture: CardTextureStyle.wave);
    }
    if (lower.contains('mega')) {
      return _brand('mega', [0xFFF37021, 0xFF9A3412, 0xFF1F1209], 0xFFFDBA74,
          'Bank Mega', 0xFFEA580C,
          svg: 'mega', texture: CardTextureStyle.wave);
    }
    if (lower.contains('panin')) {
      return _brand('panin', [0xFF005596, 0xFF003366, 0xFF081426], 0xFF38BDF8,
          'PaninBank', 0xFF005596,
          svg: 'panin', texture: CardTextureStyle.wave);
    }
    if (lower.contains('muamalat')) {
      return _brand('muamalat', [0xFF5C2D91, 0xFF3B1A63, 0xFF140924],
          0xFFC084FC, 'Muamalat', 0xFF5C2D91,
          svg: 'muamalat', texture: CardTextureStyle.batik);
    }
    if (lower.contains('digibank') || lower.contains('dbs')) {
      return _brand('dbs', [0xFFFF3333, 0xFF991B1B, 0xFF1C0A0A], 0xFFFCA5A5,
          'digibank DBS', 0xFFDC2626,
          svg: 'dbs', texture: CardTextureStyle.wave);
    }

    // Bank Digital
    if (lower.contains('jago')) {
      return CardDesignCatalog.byId('jago_visa')!
          .toConfig(fallbackTag: 'Bank Jago');
    }
    if (lower.contains('seabank')) {
      return CardDesignCatalog.byId('seabank_orange')!
          .toConfig(fallbackTag: 'SeaBank');
    }
    if (lower.contains('jenius')) {
      return _brand('jenius', [0xFF00A8E8, 0xFF006D9E, 0xFF061C2B], 0xFF38BDF8,
          'Jenius', 0xFF0284C7,
          svg: 'jenius', texture: CardTextureStyle.wave);
    }
    if (lower.contains('allo')) {
      return _brand('allobank', [0xFF00B14F, 0xFF065F46, 0xFF061F17], 0xFF34D399,
          'Allo Bank', 0xFF059669,
          svg: 'allobank', texture: CardTextureStyle.wave);
    }
    if (lower.contains('neo') || lower.contains('bnc')) {
      return _brand('neobank', [0xFFFFC700, 0xFFD97706, 0xFF1F1606], 0xFFFDE047,
          'Neobank', 0xFFB45309,
          svg: 'neobank', texture: CardTextureStyle.wave);
    }
    if (lower.contains('line bank') || lower.contains('linebank')) {
      return _brand('linebank', [0xFF06C755, 0xFF047857, 0xFF061F14], 0xFF4ADE80,
          'LINE Bank', 0xFF059669,
          svg: 'linebank', texture: CardTextureStyle.wave);
    }

    // E-Wallet
    if (lower.contains('gopay') && lower.contains('later')) {
      return _brand('gopay_later', [0xFF00AED6, 0xFF007B9E, 0xFF061E26],
          0xFF5EEAD4, 'GoPay Later', 0xFF0088A8,
          svg: 'gopaylater', texture: CardTextureStyle.titanium);
    }
    if (lower.contains('gopay')) {
      return CardDesignCatalog.byId('gopay_sonic')!
          .toConfig(fallbackTag: 'gopay');
    }
    if (lower.contains('yup')) {
      return CardDesignCatalog.byId('yup_titanium')!.toConfig(fallbackTag: 'YUP');
    }
    if (lower.contains('ovo')) {
      return CardDesignCatalog.byId('ovo_purple')!.toConfig(fallbackTag: 'OVO');
    }
    if (lower.contains('dana') &&
        !lower.contains('indodana') &&
        !lower.contains('danarupiah')) {
      return CardDesignCatalog.byId('dana_blue')!.toConfig(fallbackTag: 'DANA');
    }
    if (lower.contains('spaylater') || lower.contains('shopee paylater')) {
      return CardDesignCatalog.byId('spaylater_titanium')!
          .toConfig(fallbackTag: 'SPayLater');
    }
    if (lower.contains('spinjam') || lower.contains('shopee pinjam')) {
      return _brand('spinjam', [0xFFF97316, 0xFFB45309, 0xFF1E130B], 0xFFFDE047,
          'SPinjam', 0xFFEA580C,
          svg: 'spinjam', texture: CardTextureStyle.titanium);
    }
    if (lower.contains('shopeepay') || lower.contains('shopee')) {
      return CardDesignCatalog.byId('shopeepay_orange')!
          .toConfig(fallbackTag: 'ShopeePay');
    }
    if (lower.contains('linkaja') || lower.contains('link aja')) {
      return CardDesignCatalog.byId('linkaja_red')!
          .toConfig(fallbackTag: 'LinkAja');
    }
    if (lower.contains('astrapay') || lower.contains('astra pay')) {
      return _brand('astrapay', [0xFF005BAA, 0xFF003B73, 0xFF071629],
          0xFF60A5FA, 'AstraPay', 0xFF005BAA,
          svg: 'astrapay', texture: CardTextureStyle.ripple);
    }

    // PayLater & Pinjaman
    if (lower.contains('kredivo')) {
      return CardDesignCatalog.byId('kredivo_titanium')!
          .toConfig(fallbackTag: 'Kredivo');
    }
    if (lower.contains('akulaku')) {
      return CardDesignCatalog.byId('akulaku_titanium')!
          .toConfig(fallbackTag: 'Akulaku');
    }
    if (lower.contains('indodana')) {
      return _brand('indodana', [0xFF00A896, 0xFF028090, 0xFF061E24],
          0xFF2DD4BF, 'Indodana', 0xFF008F80,
          svg: 'indodana', texture: CardTextureStyle.titanium);
    }
    if (lower.contains('home credit') || lower.contains('homecredit')) {
      return _brand('homecredit', [0xFFE11931, 0xFF991B1B, 0xFF1F090C],
          0xFFFCA5A5, 'Home Credit', 0xFFE11931,
          svg: 'homecredit', texture: CardTextureStyle.titanium);
    }
    if (lower.contains('atome')) {
      return _brand('atome', [0xFF84CC16, 0xFF3F6212, 0xFF141C08], 0xFFBEF264,
          'Atome', 0xFF4D7C0F,
          svg: 'atome', texture: CardTextureStyle.titanium);
    }

    // Global
    if (lower.contains('mastercard')) {
      return _brand('mastercard', [0xFF334155, 0xFF1E293B, 0xFF090D16],
          0xFFF59E0B, 'Mastercard', 0xFFEA580C,
          svg: 'mastercard', light: false, texture: CardTextureStyle.titanium);
    }
    if (lower.contains('visa')) {
      return _brand('visa', [0xFF1A1F71, 0xFF102A6B, 0xFF080E26], 0xFFF7B600,
          'VISA', 0xFF1A1F71,
          svg: 'visa', texture: CardTextureStyle.titanium);
    }

    // Fallback Default per Jenis Dompet
    return CardDesignCatalog.buildCustomVariant(walletType: walletType)
        .toConfig(fallbackTag: walletName.isNotEmpty ? walletName : null);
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
    CardTextureStyle texture = CardTextureStyle.wave,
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
      texture: texture,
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
          Colors.white.withValues(alpha: 0.16),
          Colors.white.withValues(alpha: 0.0),
        ],
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawCircle(
      Offset(size.width * 0.90, size.height * 0.12),
      size.width * 0.55,
      sheenPaint,
    );

    switch (config.texture) {
      case CardTextureStyle.batik:
        _paintBatikFiligree(canvas, size);
        break;
      case CardTextureStyle.carbon:
        _paintCarbonFiber(canvas, size);
        break;
      case CardTextureStyle.ripple:
        _paintSonicRipple(canvas, size);
        break;
      case CardTextureStyle.lattice:
        _paintGoldLattice(canvas, size);
        break;
      case CardTextureStyle.titanium:
        _paintBrushedTitanium(canvas, size);
        break;
      case CardTextureStyle.wave:
        _paintModernWave(canvas, size);
        break;
    }
  }

  void _paintBatikFiligree(Canvas canvas, Size size) {
    final goldStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..color = const Color(0xFFFDE68A).withValues(alpha: 0.22);

    final accentFill = Paint()
      ..style = PaintingStyle.fill
      ..color = config.accentGlow.withValues(alpha: 0.11);

    final origin = Offset(size.width * 0.82, size.height * 0.72);
    canvas.drawCircle(origin, 72, accentFill);

    for (int ring = 1; ring <= 4; ring++) {
      final radius = ring * 22.0;
      final petals = 6 + ring * 2;
      for (int i = 0; i < petals; i++) {
        final angle = (i * 2 * math.pi) / petals + (ring * 0.2);
        final cx = origin.dx + math.cos(angle) * radius;
        final cy = origin.dy + math.sin(angle) * radius;
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, cy), width: 18, height: 10),
          goldStroke,
        );
      }
    }
  }

  void _paintCarbonFiber(Canvas canvas, Size size) {
    final cellPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.white.withValues(alpha: 0.045);

    const step = 10.0;
    for (double y = 0; y < size.height; y += step) {
      final shift = ((y ~/ step).isEven) ? 0.0 : step / 2;
      for (double x = -step; x < size.width + step; x += step) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x + shift, y, 4.5, 4.5),
            const Radius.circular(1),
          ),
          cellPaint,
        );
      }
    }

    final glow = Paint()
      ..color = config.accentGlow.withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(size.width * 0.88, size.height * 0.5), 52, glow);
  }

  void _paintSonicRipple(Canvas canvas, Size size) {
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = Colors.white.withValues(alpha: 0.14);

    final center = Offset(size.width * 0.76, size.height * 0.45);
    for (int i = 1; i <= 6; i++) {
      canvas.drawCircle(center, i * 18.0, ringPaint);
    }
  }

  void _paintGoldLattice(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = const Color(0xFFFBBF24).withValues(alpha: 0.16);

    const spacing = 22.0;
    for (double x = -size.height; x < size.width + size.height; x += spacing) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height, size.height),
        linePaint,
      );
      canvas.drawLine(
        Offset(x + size.height, 0),
        Offset(x, size.height),
        linePaint,
      );
    }
  }

  void _paintBrushedTitanium(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.48, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width * 0.25, size.height)
      ..close();

    final metallicPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.white.withValues(alpha: 0.14),
          config.accentGlow.withValues(alpha: 0.10),
          Colors.transparent,
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(path, metallicPaint);
  }

  void _paintModernWave(Canvas canvas, Size size) {
    final wavePath = Path()
      ..moveTo(0, size.height * 0.68)
      ..quadraticBezierTo(
        size.width * 0.35,
        size.height * 0.34,
        size.width * 0.72,
        size.height * 0.62,
      )
      ..quadraticBezierTo(
        size.width * 0.88,
        size.height * 0.74,
        size.width,
        size.height * 0.45,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final wavePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.09)
      ..style = PaintingStyle.fill;
    canvas.drawPath(wavePath, wavePaint);

    final circlePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = config.accentGlow.withValues(alpha: 0.22);
    canvas.drawCircle(
      Offset(size.width * 0.86, size.height * 0.38),
      44,
      circlePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CardWatermarkPainter oldDelegate) =>
      oldDelegate.config.key != config.key ||
      oldDelegate.config.texture != config.texture;
}