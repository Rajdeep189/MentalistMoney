import 'package:flutter/services.dart';

class HapticHelper {
  static Future<void> selection() => HapticFeedback.selectionClick();
  static Future<void> lightImpact() => HapticFeedback.lightImpact();
}
