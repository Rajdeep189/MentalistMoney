import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

enum AppCurrency {
  inr('INR', '₹', 'en_IN'),
  usd('USD', r'$', 'en_US'),
  eur('EUR', '€', 'en_IE'),
  gbp('GBP', '£', 'en_GB'),
  ngn('NGN', '₦', 'en_NG');

  const AppCurrency(this.code, this.symbol, this.locale);
  final String code;
  final String symbol;
  final String locale;
}

class CurrencyFormatter {
  const CurrencyFormatter(this.currency);
  final AppCurrency currency;

  /// Formats major currency units. SQLite stores monetary values in minor units.
  String format(num amount) => NumberFormat.currency(
        locale: currency.locale,
        name: currency.code,
        symbol: currency.symbol,
        decimalDigits: 2,
      ).format(amount);

  String formatMinor(int amount) => format(amount / 100);
}

/// Fintech-style amount: high-contrast integer and a quieter decimal suffix.
class StyledAmountText extends StatelessWidget {
  const StyledAmountText({
    super.key,
    required this.amount,
    required this.currency,
    this.style,
    this.decimalOpacity = 0.58,
    this.maxLines = 1,
    this.overflow = TextOverflow.ellipsis,
    this.textAlign,
  });

  final num amount;
  final AppCurrency currency;
  final TextStyle? style;
  final double decimalOpacity;
  final int maxLines;
  final TextOverflow overflow;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final baseStyle = (style ?? DefaultTextStyle.of(context).style).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final formatted = CurrencyFormatter(currency).format(amount);
    final decimalIndex = formatted.lastIndexOf('.');
    final integerText = decimalIndex < 0 ? formatted : formatted.substring(0, decimalIndex);
    final decimalText = decimalIndex < 0 ? '' : formatted.substring(decimalIndex);
    final color = baseStyle.color ?? Theme.of(context).colorScheme.onSurface;

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: integerText, style: baseStyle.copyWith(fontWeight: FontWeight.w700)),
          if (decimalText.isNotEmpty)
            TextSpan(
              text: decimalText,
              style: baseStyle.copyWith(
                color: color.withValues(alpha: decimalOpacity.clamp(0, 1).toDouble()),
                fontWeight: FontWeight.w500,
              ),
            ),
        ],
      ),
      maxLines: maxLines,
      overflow: overflow,
      textAlign: textAlign,
    );
  }
}
