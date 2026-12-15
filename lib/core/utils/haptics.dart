import 'package:flutter/services.dart';

/// Small tactile cues for locally interactive controls.
class Haptics {
  Haptics._();

  static Future<void> selection() => HapticFeedback.selectionClick();
  static Future<void> lightImpact() => HapticFeedback.lightImpact();
  static Future<void> success() => HapticFeedback.mediumImpact();
}
