// Platform-free sanity tests for the Vaulta project.
// (The app itself uses sqflite / shared_preferences, which only run on a
//  device or emulator, so widget tests are kept minimal here and full
//  verification happens in the GitHub Actions APK build.)
import 'package:flutter_test/flutter_test.dart';

import 'package:vaulta/core/utils/currency_formatter.dart';

void main() {
  test('currency formatter sanity', () {
    expect(CurrencyFormatter.symbolFor('INR'), '₹');
    expect(CurrencyFormatter.symbolFor('USD'), r'$');
    expect(CurrencyFormatter.symbolFor('EUR'), '€');
    expect(CurrencyFormatter.symbolFor('GBP'), '£');
    expect(CurrencyFormatter.symbolFor('NGN'), '₦');
    expect(CurrencyFormatter.parse('1,234.50'), 1234.5);
    expect(CurrencyFormatter.parse('not-a-number'), isNull);
  });

  test('INR grouping uses lakh/crore commas', () {
    final formatted = CurrencyFormatter.format(5400000, 'INR');
    expect(formatted, contains('54,00,000'));
    expect(formatted, startsWith('₹'));
  });
}
