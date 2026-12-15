import 'dart:math';

/// Fictional 12-digit reference used only for local demo receipts.
String createDemoReference() => List.generate(12, (_) => Random.secure().nextInt(10).toString()).join();
