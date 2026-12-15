import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Multi-currency formatting for Vaulta.
///
/// Defaults to ₹ INR with `en_IN` Indian comma grouping
/// (e.g. `₹54,00,000.00`) and switches instantly to USD `$`, EUR `€`,
/// GBP `£` or NGN `₦` from Settings.
class CurrencyFormatter {
  static const List<String> supportedCodes = ['INR', 'USD', 'EUR', 'GBP', 'NGN'];

  static String symbolFor(String code) {
    switch (code) {
      case 'USD':
        return '\$';
      case 'EUR':
        return '€';
      case 'GBP':
        return '£';
      case 'NGN':
        return '₦';
      case 'INR':
      default:
        return '₹';
    }
  }

  static String labelFor(String code) {
    switch (code) {
      case 'USD':
        return 'US Dollar';
      case 'EUR':
        return 'Euro';
      case 'GBP':
        return 'British Pound';
      case 'NGN':
        return 'Nigerian Naira';
      case 'INR':
      default:
        return 'Indian Rupee';
    }
  }

  static NumberFormat _format(String code) {
    switch (code) {
      case 'USD':
        return NumberFormat.currency(locale: 'en_US', symbol: '\$', decimalDigits: 2);
      case 'EUR':
        return NumberFormat.currency(locale: 'en_IE', symbol: '€', decimalDigits: 2);
      case 'GBP':
        return NumberFormat.currency(locale: 'en_GB', symbol: '£', decimalDigits: 2);
      case 'NGN':
        return NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 2);
      case 'INR':
      default:
        return NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);
    }
  }

  /// Full format, e.g. `₹54,00,000.00`.
  static String format(double amount, String currencyCode) {
    return _format(currencyCode).format(amount);
  }

  /// Signed format, e.g. `+₹1,200.00` / `-₹160.00`.
  static String formatSigned(double amount, String currencyCode) {
    final sign = amount < 0 ? '-' : '+';
    return '$sign${format(amount.abs(), currencyCode)}';
  }

  /// Compact format for dense UI, e.g. `₹54.0L` / `$12.4K`.
  static String compact(double amount, String currencyCode) {
    switch (currencyCode) {
      case 'USD':
        return NumberFormat.compactCurrency(locale: 'en_US', symbol: '\$').format(amount);
      case 'EUR':
        return NumberFormat.compactCurrency(locale: 'en_IE', symbol: '€').format(amount);
      case 'GBP':
        return NumberFormat.compactCurrency(locale: 'en_GB', symbol: '£').format(amount);
      case 'NGN':
        return NumberFormat.compactCurrency(locale: 'en_NG', symbol: '₦').format(amount);
      case 'INR':
      default:
        return NumberFormat.compactCurrency(locale: 'en_IN', symbol: '₹').format(amount);
    }
  }

  /// Parses user input like `1,200.50` into a double (null when invalid).
  static double? parse(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^0-9.]'), '');
    if (cleaned.isEmpty) return null;
    return double.tryParse(cleaned);
  }
}

/// Fintech-style amount text: the integer part renders in bold high-contrast
/// ink while the decimal part (`.28`, `.00`) renders smaller and muted —
/// matching the modern banking typography in the reference designs.
class StyledAmountText extends StatelessWidget {
  final double amount;
  final String currencyCode;
  final TextStyle? style;
  final TextStyle? decimalStyle;
  final bool showSign;
  final TextAlign textAlign;

  /// Font-size ratio of the decimal part relative to the integer part.
  final double decimalScale;

  const StyledAmountText({
    super.key,
    required this.amount,
    required this.currencyCode,
    this.style,
    this.decimalStyle,
    this.showSign = false,
    this.textAlign = TextAlign.start,
    this.decimalScale = 0.58,
  });

  @override
  Widget build(BuildContext context) {
    final formatted = CurrencyFormatter.format(amount.abs(), currencyCode);
    final dotIndex = formatted.lastIndexOf('.');
    final intPart = dotIndex == -1 ? formatted : formatted.substring(0, dotIndex);
    final decPart = dotIndex == -1 ? '' : formatted.substring(dotIndex);

    final sign = showSign ? (amount < 0 ? '-' : '+') : (amount < 0 ? '-' : '');
    final base = style ?? Theme.of(context).textTheme.headlineMedium;
    final baseSize = base?.fontSize ?? 28;
    final muted = decimalStyle ??
        base?.copyWith(
          fontSize: baseSize * decimalScale,
          fontWeight: FontWeight.w600,
          color: base?.color?.withValues(alpha: 0.45),
        );

    return Text.rich(
      TextSpan(
        children: [
          if (sign.isNotEmpty) TextSpan(text: sign, style: base),
          TextSpan(text: intPart, style: base),
          TextSpan(text: decPart, style: muted),
        ],
      ),
      textAlign: textAlign,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
