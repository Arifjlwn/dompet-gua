import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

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
  }) {
    final trimmed = note.trim();
    final bracket = RegExp(r'^\[([^\]]+)\]\s*(.*)$').firstMatch(trimmed);
    final rawTag = bracket?.group(1)?.trim();
    final cleanTitle = (bracket?.group(2)?.trim().isNotEmpty ?? false)
        ? bracket!.group(2)!.trim()
        : (rawTag ?? trimmed);

    final hay = '${rawTag ?? ''} $trimmed'.toLowerCase();

    if (type == 'side_income' ||
        hay.contains('ojol') ||
        hay.contains('grab') ||
        hay.contains('gojek') ||
        hay.contains('maxim') ||
        hay.contains('shopee food')) {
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
    if (hay.contains('makan') ||
        hay.contains('minum') ||
        hay.contains('kopi') ||
        hay.contains('cafe') ||
        hay.contains('food')) {
      return TxCategoryVisual(
        icon: LucideIcons.utensils,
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