import 'dart:math';

/// Generates realistic-looking simulator identifiers (UTRs, invoice codes,
/// account/card numbers). All values are created locally — nothing here
/// touches a network.
class IdGenerator {
  static final Random _random = Random();

  static String _digits(int count) {
    final buffer = StringBuffer();
    for (var i = 0; i < count; i++) {
      buffer.write(_random.nextInt(10));
    }
    return buffer.toString();
  }

  /// 12-digit UTR-style reference, e.g. `VLT4829103756`.
  static String utrId() {
    final stamp = DateTime.now().millisecondsSinceEpoch.toString();
    final tail = stamp.length > 8 ? stamp.substring(stamp.length - 8) : stamp;
    return 'VLT$tail${_digits(4)}';
  }

  /// Invoice code, e.g. `INV-2026-482913`.
  static String invoiceCode() {
    return 'INV-${DateTime.now().year}-${_digits(6)}';
  }

  /// 12-digit account number.
  static String accountNumber() => _digits(12);

  /// 16-digit card number with a network-correct prefix.
  static String cardNumber(String network) {
    final prefix = switch (network) {
      'mastercard' => '55',
      'rupay' => '60',
      _ => '41', // visa
    };
    return '$prefix${_digits(14)}';
  }

  /// Expiry `MM/YY` roughly two years out.
  static String expiry() {
    final now = DateTime.now();
    final month = (now.month).toString().padLeft(2, '0');
    final year = ((now.year + 2) % 100).toString().padLeft(2, '0');
    return '$month/$year';
  }

  static String cvv() => _digits(3);

  static String pin() => _digits(4);

  /// Random ARGB color from a curated fintech palette.
  static int randomColor() {
    const palette = [
      0xFF2F74FF, // cobalt
      0xFF10B981, // emerald
      0xFFF43F5E, // coral rose
      0xFFF59E0B, // amber
      0xFF8B5CF6, // violet
      0xFF06B6D4, // cyan
      0xFFEC4899, // pink
      0xFF84CC16, // lime
    ];
    return palette[_random.nextInt(palette.length)];
  }
}
