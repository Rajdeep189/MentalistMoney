import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/theme_controller.dart';
import '../core/utils/id_generator.dart';

final sessionProvider = StateNotifierProvider<SessionController, SessionState>((ref) => SessionController(ref));
class SessionState {
  const SessionState({required this.setup, required this.locked, required this.name, required this.showDemo, required this.allowOverdraft});
  final bool setup, locked, showDemo, allowOverdraft;
  final String name;
  SessionState copyWith({bool? setup, bool? locked, String? name, bool? showDemo, bool? allowOverdraft}) => SessionState(setup: setup ?? this.setup, locked: locked ?? this.locked, name: name ?? this.name, showDemo: showDemo ?? this.showDemo, allowOverdraft: allowOverdraft ?? this.allowOverdraft);
}
class SessionController extends StateNotifier<SessionState> {
  SessionController(this.ref) : super(_load(ref));
  final Ref ref;
  static SessionState _load(Ref ref) {
    final p = ref.read(localPrefsProvider);
    final setup = p.getString('setup.complete') == 'true';
    return SessionState(setup: setup, locked: setup && p.getString('lock.enabled') == 'true', name: p.getString('user.name') ?? '', showDemo: p.getString('demo.visible') != 'false', allowOverdraft: p.getString('allow.overdraft') == 'true');
  }
  // A salted verifier avoids storing the PIN in plaintext, but a four-digit PIN
  // is inherently weak and these preferences are not hardware-backed storage.
  static String _digest(String pin, String salt) {
    List<int> bytes = utf8.encode('$salt:$pin');
    for (var i = 0; i < 20000; i++) { bytes = sha256.convert(bytes).bytes; }
    return base64Encode(bytes);
  }
  Future<void> finish({required String name, required String pin, required bool lock}) async {
    final p = ref.read(localPrefsProvider);
    final salt = IdGenerator.create();
    await p.setString('user.name', name);
    await p.setString('pin.salt', salt);
    await p.setString('pin.hash', _digest(pin, salt));
    await p.setString('lock.enabled', '$lock');
    await p.setString('setup.complete', 'true');
    state = state.copyWith(setup: true, locked: false, name: name);
  }
  bool verify(String pin) {
    final p = ref.read(localPrefsProvider);
    final salt = p.getString('pin.salt');
    final hash = p.getString('pin.hash');
    return salt != null && hash != null && _digest(pin, salt) == hash;
  }
  void unlock() => state = state.copyWith(locked: false);
  Future<void> setOverdraft(bool value) async { await ref.read(localPrefsProvider).setString('allow.overdraft', '$value'); state = state.copyWith(allowOverdraft: value); }
  Future<void> setDemo(bool value) async { await ref.read(localPrefsProvider).setString('demo.visible', '$value'); state = state.copyWith(showDemo: value); }
  Future<void> setLock(bool value) async { await ref.read(localPrefsProvider).setString('lock.enabled', '$value'); }
  bool get lockEnabled => ref.read(localPrefsProvider).getString('lock.enabled') == 'true';
}
