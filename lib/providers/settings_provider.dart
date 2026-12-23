import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/prefs_service.dart';

/// Match rules + data settings.
class MatchSettings {
  final int defaultOvers;
  final int playersPerTeam;
  final int maxOversPerBowler;
  final bool wideReball;
  final bool noBallReball;
  final String defaultVenue;

  const MatchSettings({
    this.defaultOvers = 20,
    this.playersPerTeam = 11,
    this.maxOversPerBowler = 4,
    this.wideReball = true,
    this.noBallReball = true,
    this.defaultVenue = '',
  });

  MatchSettings copyWith({
    int? defaultOvers,
    int? playersPerTeam,
    int? maxOversPerBowler,
    bool? wideReball,
    bool? noBallReball,
    String? defaultVenue,
  }) {
    return MatchSettings(
      defaultOvers: defaultOvers ?? this.defaultOvers,
      playersPerTeam: playersPerTeam ?? this.playersPerTeam,
      maxOversPerBowler: maxOversPerBowler ?? this.maxOversPerBowler,
      wideReball: wideReball ?? this.wideReball,
      noBallReball: noBallReball ?? this.noBallReball,
      defaultVenue: defaultVenue ?? this.defaultVenue,
    );
  }

  Map<String, Object?> toJson() => {
        'defaultOvers': defaultOvers,
        'playersPerTeam': playersPerTeam,
        'maxOversPerBowler': maxOversPerBowler,
        'wideReball': wideReball,
        'noBallReball': noBallReball,
        'defaultVenue': defaultVenue,
      };

  factory MatchSettings.fromJson(Map<String, Object?>? json) {
    if (json == null) return const MatchSettings();
    const defaults = MatchSettings();
    return MatchSettings(
      defaultOvers: (json['defaultOvers'] as num?)?.toInt() ?? defaults.defaultOvers,
      playersPerTeam:
          (json['playersPerTeam'] as num?)?.toInt() ?? defaults.playersPerTeam,
      maxOversPerBowler: (json['maxOversPerBowler'] as num?)?.toInt() ??
          defaults.maxOversPerBowler,
      wideReball: (json['wideReball'] as bool?) ?? defaults.wideReball,
      noBallReball: (json['noBallReball'] as bool?) ?? defaults.noBallReball,
      defaultVenue: (json['defaultVenue'] as String?) ?? defaults.defaultVenue,
    );
  }
}

class SettingsNotifier extends StateNotifier<MatchSettings> {
  SettingsNotifier() : super(const MatchSettings()) {
    _load();
  }

  void _load() {
    final raw = PrefsService.instance.matchSettingsJson;
    if (raw != null) {
      state = MatchSettings.fromJson(PrefsService.decode(raw));
    }
  }

  Future<void> _save() => PrefsService.instance.setMatchSettingsJson(
        PrefsService.encode(state.toJson()),
      );

  Future<void> update(MatchSettings next) async {
    state = next;
    await _save();
  }
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, MatchSettings>(
  (ref) => SettingsNotifier(),
);

/// Whether the sample data set is currently loaded.
final sampleDataActiveProvider = StateProvider<bool>(
  (ref) => PrefsService.instance.sampleDataActive,
);
