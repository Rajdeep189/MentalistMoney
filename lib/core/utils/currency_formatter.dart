import 'package:intl/intl.dart';

enum AppCurrency {
  inr('INR', '₹', 'en_IN'),
  usd('USD', r'$', 'en_US'),
  eur('EUR', '€', 'en_IE'),
  gbp('GBP', '£', 'en_GB');

  const AppCurrency(this.code, this.symbol, this.locale);
  final String code;
  final String symbol;
  final String locale;
}

class CurrencyFormatter {
  const CurrencyFormatter(this.currency);
  final AppCurrency currency;

  /// Accepts major units. Database monetary values are stored in minor units.
  String format(num amount) => NumberFormat.currency(
        locale: currency.locale,
        name: currency.code,
        symbol: currency.symbol,
        decimalDigits: 2,
      ).format(amount);

  String formatMinor(int amount) => format(amount / 100);
}
