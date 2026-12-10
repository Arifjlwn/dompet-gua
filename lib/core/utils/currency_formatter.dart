import 'package:intl/intl.dart';

class CurrencyFormatter {
  static final _rp = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static String format(num amount) => _rp.format(amount);
}