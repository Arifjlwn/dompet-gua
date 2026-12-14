import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

class CategoryIconOption {
  final String key;
  final String label;
  final IconData icon;

  const CategoryIconOption(this.key, this.label, this.icon);
}

class CategoryIconCatalog {
  static const List<CategoryIconOption> options = [
    CategoryIconOption('utensils', 'Makan', LucideIcons.utensils),
    CategoryIconOption('coffee', 'Kopi', Icons.local_cafe_rounded),
    CategoryIconOption('fuel', 'Bensin', LucideIcons.fuel),
    CategoryIconOption('bike', 'Motor/Ojol', LucideIcons.bike),
    CategoryIconOption('car', 'Mobil/Tol', Icons.directions_car_rounded),
    CategoryIconOption('parking', 'Parkir', Icons.local_parking_rounded),
    CategoryIconOption('nfc', 'Kartu NFC', LucideIcons.nfc),
    CategoryIconOption('shopping', 'Belanja', LucideIcons.shoppingBag),
    CategoryIconOption('receipt', 'Tagihan', LucideIcons.receipt),
    CategoryIconOption('zap', 'Listrik/Net', LucideIcons.zap),
    CategoryIconOption('phone', 'Pulsa/HP', Icons.phone_android_rounded),
    CategoryIconOption('house', 'Rumah/Kost', LucideIcons.house),
    CategoryIconOption('gift', 'Keluarga/Hadiah', LucideIcons.gift),
    CategoryIconOption('heart', 'Kesehatan', LucideIcons.heartPulse),
    CategoryIconOption('service', 'Servis/Alat', Icons.build_rounded),
    CategoryIconOption('fashion', 'Pakaian', Icons.checkroom_rounded),
    CategoryIconOption('wallet', 'Gaji/Dompet', Iconsax.wallet_2),
    CategoryIconOption('money', 'Tunai/Bonus', Iconsax.money_4),
    CategoryIconOption('savings', 'Tabungan', Icons.savings_rounded),
    CategoryIconOption('chart', 'Investasi', Iconsax.chart_2),
    CategoryIconOption('education', 'Pendidikan', Icons.school_rounded),
    CategoryIconOption('travel', 'Liburan', Icons.flight_rounded),
    CategoryIconOption('movie', 'Hiburan', Icons.movie_rounded),
    CategoryIconOption('game', 'Game', Icons.sports_esports_rounded),
    CategoryIconOption('sport', 'Olahraga', Icons.fitness_center_rounded),
    CategoryIconOption('pet', 'Peliharaan', Icons.pets_rounded),
    CategoryIconOption('baby', 'Anak', Icons.child_care_rounded),
    CategoryIconOption('tag', 'Umum', Icons.label_outline_rounded),
  ];

  static final Map<String, IconData> _byKey = {
    for (final opt in options) opt.key: opt.icon,
  };

  static IconData? byKey(String? key) {
    if (key == null || key.isEmpty) return null;
    return _byKey[key];
  }
}

class TxCategoryVisual {
  final IconData icon;
  final String? tag;
  final String cleanTitle;

  const TxCategoryVisual({
    required this.icon,
    required this.tag,
    required this.cleanTitle,
  });

  static TxCategoryVisual resolve({
    required String note,
    required String type,
    Map<String, String> customIconMap = const {},
  }) {
    final trimmed = note.trim();
    final bracket = RegExp(r'^\[([^\]]+)\]\s*(.*)$').firstMatch(trimmed);
    final rawTag = bracket?.group(1)?.trim();
    final cleanTitle = (bracket?.group(2)?.trim().isNotEmpty ?? false)
        ? bracket!.group(2)!.trim()
        : (rawTag ?? trimmed);

    if (rawTag != null && rawTag.isNotEmpty) {
      final baseTag = rawTag.replaceAll(RegExp(r'\s*•\s*\d+x$'), '').trim();
      final customKey = customIconMap['$type::$baseTag'] ??
          customIconMap[baseTag] ??
          customIconMap[baseTag.toLowerCase()];
      final customIcon = CategoryIconCatalog.byKey(customKey);
      if (customIcon != null) {
        return TxCategoryVisual(
          icon: customIcon,
          tag: rawTag,
          cleanTitle: cleanTitle,
        );
      }
    }

    final hay = '${rawTag ?? ''} $trimmed'.toLowerCase();

    if (type == 'side_income' ||
        hay.contains('ojol') ||
        hay.contains('grab') ||
        hay.contains('gojek') ||
        hay.contains('maxim') ||
        hay.contains('tarikan')) {
      return TxCategoryVisual(
        icon: LucideIcons.bike,
        tag: rawTag,
        cleanTitle: cleanTitle,
      );
    }
    if (hay.contains('nfc') ||
        hay.contains('emoney') ||
        hay.contains('e-money') ||
        hay.contains('flazz') ||
        hay.contains('tapcash') ||
        hay.contains('brizzi') ||
        hay.contains('parkir') ||
        hay.contains('tol')) {
      return TxCategoryVisual(
        icon: LucideIcons.nfc,
        tag: rawTag,
        cleanTitle: cleanTitle,
      );
    }
    if (hay.contains('bensin') ||
        hay.contains('pertalite') ||
        hay.contains('pertamax') ||
        hay.contains('bbm') ||
        hay.contains('spbu')) {
      return TxCategoryVisual(
        icon: LucideIcons.fuel,
        tag: rawTag,
        cleanTitle: cleanTitle,
      );
    }
    if (hay.contains('kopi') || hay.contains('cafe')) {
      return TxCategoryVisual(
        icon: Icons.local_cafe_rounded,
        tag: rawTag,
        cleanTitle: cleanTitle,
      );
    }
    if (hay.contains('makan') ||
        hay.contains('minum') ||
        hay.contains('food')) {
      return TxCategoryVisual(
        icon: LucideIcons.utensils,
        tag: rawTag,
        cleanTitle: cleanTitle,
      );
    }
    if (hay.contains('servis') || hay.contains('oli')) {
      return TxCategoryVisual(
        icon: Icons.build_rounded,
        tag: rawTag,
        cleanTitle: cleanTitle,
      );
    }
    if (hay.contains('cicil') ||
        hay.contains('tagihan') ||
        hay.contains('pinjam') ||
        hay.contains('paylater') ||
        hay.contains('kredivo') ||
        hay.contains('spaylater')) {
      return TxCategoryVisual(
        icon: LucideIcons.receipt,
        tag: rawTag,
        cleanTitle: cleanTitle,
      );
    }
    if (hay.contains('listrik') ||
        hay.contains('token') ||
        hay.contains('wifi') ||
        hay.contains('internet') ||
        hay.contains('pulsa') ||
        hay.contains('kuota') ||
        hay.contains('air')) {
      return TxCategoryVisual(
        icon: LucideIcons.zap,
        tag: rawTag,
        cleanTitle: cleanTitle,
      );
    }
    if (hay.contains('belanja') ||
        hay.contains('shop') ||
        hay.contains('mart') ||
        hay.contains('alfamart') ||
        hay.contains('indomaret') ||
        hay.contains('tokopedia')) {
      return TxCategoryVisual(
        icon: LucideIcons.shoppingBag,
        tag: rawTag,
        cleanTitle: cleanTitle,
      );
    }
    if (hay.contains('transfer') ||
        hay.contains('top up') ||
        hay.contains('topup')) {
      return TxCategoryVisual(
        icon: LucideIcons.arrowLeftRight,
        tag: rawTag,
        cleanTitle: cleanTitle,
      );
    }
    if (hay.contains('istri') ||
        hay.contains('keluarga') ||
        hay.contains('anak') ||
        hay.contains('orang tua') ||
        hay.contains('hadiah')) {
      return TxCategoryVisual(
        icon: LucideIcons.gift,
        tag: rawTag,
        cleanTitle: cleanTitle,
      );
    }
    if (hay.contains('sehat') ||
        hay.contains('obat') ||
        hay.contains('dokter') ||
        hay.contains('apotek')) {
      return TxCategoryVisual(
        icon: LucideIcons.heartPulse,
        tag: rawTag,
        cleanTitle: cleanTitle,
      );
    }
    if (hay.contains('kost') || hay.contains('sewa') || hay.contains('rumah')) {
      return TxCategoryVisual(
        icon: LucideIcons.house,
        tag: rawTag,
        cleanTitle: cleanTitle,
      );
    }

    return TxCategoryVisual(
      icon: type == 'expense'
          ? LucideIcons.arrowUpRight
          : LucideIcons.arrowDownLeft,
      tag: rawTag,
      cleanTitle: cleanTitle,
    );
  }
}