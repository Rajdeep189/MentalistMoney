import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Subtle haptics across the scoring experience.
class Haptics {
  Haptics._();

  static Future<void> light() => HapticFeedback.lightImpact();

  static Future<void> medium() => HapticFeedback.mediumImpact();

  static Future<void> heavy() => HapticFeedback.heavyImpact();

  static Future<void> selection() => HapticFeedback.selectionClick();

  static Future<void> success() async {
    await HapticFeedback.mediumImpact();
    await Future<void>.delayed(const Duration(milliseconds: 60));
    await HapticFeedback.lightImpact();
  }

  static Future<void> error() => HapticFeedback.heavyImpact();
}

/// Formatting helpers for cricket numbers.
class Fmt {
  Fmt._();

  /// "3.5" style overs from a legal-ball count.
  static String overs(int legalBalls) => '${legalBalls ~/ 6}.${legalBalls % 6}';

  /// Overs as "4.2 ov" for compact chips.
  static String oversShort(int legalBalls) => '${overs(legalBalls)} ov';

  static double economy(int runsConceded, int legalBalls) =>
      legalBalls == 0 ? 0 : runsConceded / (legalBalls / 6.0);

  static String economyStr(int runsConceded, int legalBalls) =>
      economy(runsConceded, legalBalls).toStringAsFixed(1);

  static double strikeRate(int runs, int balls) =>
      balls == 0 ? 0 : runs / balls * 100;

  static String strikeRateStr(int runs, int balls) =>
      strikeRate(runs, balls).toStringAsFixed(1);

  static String date(DateTime d) =>
      '${d.day} ${_months[d.month - 1]} ${d.year}';

  static String dateShort(DateTime d) => '${d.day} ${_months[d.month - 1]}';

  static String monthYear(DateTime d) => '${_months[d.month - 1]} ${d.year}';

  static String time(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    final suffix = d.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $suffix';
  }

  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  /// Compact score "184/6" or "128" when no wickets.
  static String score(int runs, int wickets) =>
      wickets > 0 ? '$runs/$wickets' : '$runs';
}
