import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/prefs_service.dart';

/// ── Update catalog (What's new) ───────────────────────────────────────────
class UpdateItem {
  final String text;
  final bool isNew;
  final bool isFix;

  const UpdateItem(this.text, {this.isNew = false, this.isFix = false});
}

class UpdateEntry {
  final String version;
  final String date;
  final String title;
  final List<UpdateItem> items;

  const UpdateEntry({
    required this.version,
    required this.date,
    required this.title,
    required this.items,
  });
}

class UpdatesCatalog {
  /// Newest first. Items flagged [UpdateItem.isNew] show "(New)" badges
  /// until the user opens the catalog.
  static const List<UpdateEntry> entries = [
    UpdateEntry(
      version: '1.1.0',
      date: 'Dec 2026',
      title: 'Customization & Intelligence update',
      items: [
        UpdateItem('Calendar date card — day-wise scores, wins & losses',
            isNew: true),
        UpdateItem('Runs / Wickets / Matches insight popups', isNew: true),
        UpdateItem('Appearance studio: color styles, corners, blur, cards',
            isNew: true),
        UpdateItem('Navigation bar styling & positioning', isNew: true),
        UpdateItem('Settings reorganized into clear subcategories', isNew: true),
        UpdateItem('One-tap sample data with easy exit', isNew: true),
        UpdateItem('Extras: toss predictor (Pro)', isNew: true),
        UpdateItem('Top bat / Top ball / Teams panels rebuilt', isNew: true),
        UpdateItem('Richer analytics with match & date bars', isNew: true),
        UpdateItem('Search + smart grouping across lists', isNew: true),
        UpdateItem('Faster ball-by-ball undo', isFix: true),
        UpdateItem('Overs & economy rounding fixes', isFix: true),
      ],
    ),
    UpdateEntry(
      version: '1.0.0',
      date: 'Dec 2026',
      title: 'Launch',
      items: [
        UpdateItem('Ball-by-ball scoring with full extras & wickets'),
        UpdateItem('Toss with coin flip animation'),
        UpdateItem('Live scorecards & match results'),
        UpdateItem('Teams & player manager'),
        UpdateItem('Career stats & leaderboards'),
        UpdateItem('Offline-first — everything on your device'),
      ],
    ),
  ];

  static int get totalNew =>
      entries.first.items.where((item) => item.isNew).length;
}

class UpdatesNotifier extends StateNotifier<List<String>> {
  UpdatesNotifier() : super([]) {
    state = PrefsService.instance.seenUpdates;
  }

  bool get hasNew => !state.contains('seen');

  Future<void> markSeen() async {
    state = [...state, 'seen'];
    await PrefsService.instance.setSeenUpdates(state);
  }
}

final updatesProvider = StateNotifierProvider<UpdatesNotifier, List<String>>(
  (ref) => UpdatesNotifier(),
);

/// True while the current release has unseen "What's new" items.
final updatesHasNewProvider = Provider<bool>((ref) {
  return ref.watch(updatesProvider.notifier).hasNew;
});
