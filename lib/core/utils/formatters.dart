import 'package:intl/intl.dart';

class AppFormatters {
  static final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'tr_TR',
    symbol: '₺',
    decimalDigits: 2,
  );

  static final NumberFormat _decimalFormat = NumberFormat('#,##0.00', 'tr_TR');
  static final NumberFormat _intFormat = NumberFormat('#,##0', 'tr_TR');
  static final DateFormat _dateFormat = DateFormat('dd.MM.yyyy');

  static String currency(double amount) => _currencyFormat.format(amount);
  static String kg(double weight) => '${_decimalFormat.format(weight)} KG';
  static String number(double val) => _decimalFormat.format(val);
  static String integer(int val) => _intFormat.format(val);
  static String date(DateTime date) => _dateFormat.format(date);
}