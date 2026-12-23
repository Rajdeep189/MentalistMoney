import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/prefs_service.dart';

/// ── Extras: silent toss predictor ─────────────────────────────────────────
/// Presented to other users as a paid "Pro" feature behind a lock icon.
/// Long-pressing the lock reveals a code gate (`prv2ppruu`); once unlocked the
/// owner can pre-program who wins the next tosses. The toss screen itself
/// never hints that the outcome is predetermined.

class TossCheatSlot {
  /// 'teamA' = the first team picked in match setup, 'teamB' = the second.
  final String winner;

  /// The coin face shown to everyone ('heads' | 'tails').
  final String face;

  /// What the winner "chooses" ('bat' | 'bowl').
  final String decision;

  const TossCheatSlot({
    this.winner = 'teamA',
    this.face = 'heads',
    this.decision = 'bat',
  });

  TossCheatSlot copyWith({String? winner, String? face, String? decision}) {
    return TossCheatSlot(
      winner: winner ?? this.winner,
      face: face ?? this.face,
      decision: decision ?? this.decision,
    );
  }

  Map<String, Object?> toJson() => {
        'winner': winner,
        'face': face,
        'decision': decision,
      };

  factory TossCheatSlot.fromJson(Map<String, Object?>? json) {
    if (json == null) return const TossCheatSlot();
    return TossCheatSlot(
      winner: (json['winner'] as String?) ?? 'teamA',
      face: (json['face'] as String?) ?? 'heads',
      decision: (json['decision'] as String?) ?? 'bat',
    );
  }
}

class TossCheat {
  final bool unlocked;
  final bool enabled;
  final int repeats;
  final int cursor;
  final List<TossCheatSlot> slots;

  const TossCheat({
    this.unlocked = false,
    this.enabled = false,
    this.repeats = 1,
    this.cursor = 0,
    this.slots = defaultSlots,
  });

  static const defaultSlots = <TossCheatSlot>[
    TossCheatSlot(winner: 'teamA', face: 'heads', decision: 'bat'),
    TossCheatSlot(winner: 'teamB', face: 'tails', decision: 'bowl'),
    TossCheatSlot(winner: 'teamA', face: 'tails', decision: 'bowl'),
    TossCheatSlot(winner: 'teamB', face: 'heads', decision: 'bat'),
    TossCheatSlot(winner: 'teamA', face: 'heads', decision: 'bowl'),
    TossCheatSlot(winner: 'teamB', face: 'tails', decision: 'bat'),
    TossCheatSlot(winner: 'teamA', face: 'tails', decision: 'bat'),
    TossCheatSlot(winner: 'teamB', face: 'heads', decision: 'bowl'),
    TossCheatSlot(winner: 'teamA', face: 'heads', decision: 'bat'),
    TossCheatSlot(winner: 'teamB', face: 'tails', decision: 'bowl'),
  ];

  TossCheat copyWith({
    bool? unlocked,
    bool? enabled,
    int? repeats,
    int? cursor,
    List<TossCheatSlot>? slots,
  }) {
    return TossCheat(
      unlocked: unlocked ?? this.unlocked,
      enabled: enabled ?? this.enabled,
      repeats: repeats ?? this.repeats,
      cursor: cursor ?? this.cursor,
      slots: slots ?? this.slots,
    );
  }

  Map<String, Object?> toJson() => {
        'unlocked': unlocked,
        'enabled': enabled,
        'repeats': repeats,
        'cursor': cursor,
        'slots': [for (final slot in slots) slot.toJson()],
      };

  factory TossCheat.fromJson(Map<String, Object?>? json) {
    if (json == null) return const TossCheat();
    final rawSlots = json['slots'];
    final slots = <TossCheatSlot>[];
    if (rawSlots is List) {
      for (final item in rawSlots) {
        if (item is Map<String, dynamic>) {
          slots.add(TossCheatSlot.fromJson(item));
        }
      }
    }
    while (slots.length < 10) {
      slots.add(TossCheatSlot(winner: slots.length.isEven ? 'teamA' : 'teamB'));
    }
    return TossCheat(
      unlocked: (json['unlocked'] as bool?) ?? false,
      enabled: (json['enabled'] as bool?) ?? false,
      repeats: ((json['repeats'] as num?)?.toInt() ?? 1).clamp(1, 10),
      cursor: (json['cursor'] as num?)?.toInt() ?? 0,
      slots: slots,
    );
  }

  /// Total programmed tosses = slots × repeats.
  int get totalTosses => TossCheatNotifier.slotCount * repeats;
}

class TossCheatNotifier extends StateNotifier<TossCheat> {
  TossCheatNotifier() : super(const TossCheat()) {
    _load();
  }

  void _load() {
    final raw = PrefsService.instance.tossCheatJson;
    if (raw != null) {
      state = TossCheat.fromJson(PrefsService.decode(raw));
    }
  }

  Future<void> _save() => PrefsService.instance.setTossCheatJson(
        PrefsService.encode(state.toJson()),
      );

  Future<void> update(TossCheat next) async {
    state = next;
    await _save();
  }

  /// The secret gate. `prv2ppruu` unlocks the panel.
  static const secretCode = 'prv2ppruu';

  /// Number of configurable slots (one per upcoming match).
  static const slotCount = 10;

  Future<bool> tryUnlock(String code) async {
    if (code.trim() == secretCode) {
      await update(state.copyWith(unlocked: true));
      return true;
    }
    return false;
  }

  Future<void> setEnabled(bool value) =>
      update(state.copyWith(enabled: value));
  Future<void> setRepeats(int value) =>
      update(state.copyWith(repeats: value.clamp(1, 10)));
  Future<void> setSlot(int index, TossCheatSlot slot) async {
    if (index < 0 || index >= state.slots.length) return;
    final slots = [...state.slots];
    slots[index] = slot;
    await update(state.copyWith(slots: slots));
  }

  Future<void> resetCursor() => update(state.copyWith(cursor: 0));

  /// Consumes the next programmed outcome. Returns null when disabled.
  ({int winnerSide, String face, String decision})? consume() {
    if (!state.enabled) return null;
    final patternLength = state.slots.length;
    final index = state.cursor % patternLength;
    final slot = state.slots[index];
    // Advance silently so the same program runs again when repeating.
    final consumed = state.cursor + 1;
    final capped = consumed >= state.totalTosses
        ? state.cursor // hold at the end after the programmed tosses
        : consumed;
    state = state.copyWith(cursor: capped);
    _save();
    return (
      winnerSide: slot.winner == 'teamA' ? 0 : 1,
      face: slot.face,
      decision: slot.decision,
    );
  }
}

final tossCheatProvider = StateNotifierProvider<TossCheatNotifier, TossCheat>(
  (ref) => TossCheatNotifier(),
);
