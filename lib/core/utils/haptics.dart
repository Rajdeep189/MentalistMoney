import 'package:flutter/services.dart';

/// Subtle haptic vocabulary for Vaulta.
///
/// Every tap, success and error in the app routes through here so the
/// feedback feels consistent (and can be silenced in one place).
class Haptics {
  static Future<void> light() => HapticFeedback.lightImpact();

  static Future<void> medium() => HapticFeedback.mediumImpact();

  static Future<void> heavy() => HapticFeedback.heavyImpact();

  static Future<void> selection() => HapticFeedback.selectionClick();

  static Future<void> vibrate() => HapticFeedback.vibrate();

  /// Two soft taps — used for successful payments / saves.
  static Future<void> success() async {
    await HapticFeedback.lightImpact();
    await Future<void>.delayed(const Duration(milliseconds: 60));
    await HapticFeedback.lightImpact();
  }

  /// One firm thud — used for errors and destructive confirmations.
  static Future<void> error() => HapticFeedback.heavyImpact();
}
