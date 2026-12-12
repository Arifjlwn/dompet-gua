import 'package:intl/intl.dart';

class CurrencyFormatter {
  static String currencyCode = 'IDR';

  static String get symbol {
    switch (currencyCode) {
      case 'USD':
        return '\$';
      case 'SGD':
        return 'S\$';
      case 'MYR':
        return 'RM ';
      default:
        return 'Rp ';
    }
  }

  static String format(int amount) {
    final locale = currencyCode == 'IDR' ? 'id_ID' : 'en_US';
    final fmt = NumberFormat.decimalPattern(locale);
    final isNeg = amount < 0;
    final formatted = fmt.format(amount.abs());
    return '${isNeg ? '-' : ''}$symbol$formatted';
  }
}