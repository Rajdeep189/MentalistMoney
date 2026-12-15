import 'dart:math';

/// Generates local identifiers without a network service or code generation.
class IdGenerator {
  static final Random _random = Random.secure();
  static String create() => List.generate(16, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
}
