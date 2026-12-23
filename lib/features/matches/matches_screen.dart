import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/common.dart';
import '../../models/match.dart';
import '../../providers/matches_provider.dart';
import '../../providers/teams_provider.dart';

/// Matches tab: search, status filters, month grouping and incremental
/// loading so huge archives never need endless scrolling.
class MatchesScreen extends ConsumerStatefulWidget {
  const MatchesScreen({super.key});

  @override
  ConsumerState<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends ConsumerState<MatchesScreen> {
  String _query = '';
  MatchStatus? _filter;
  int _visible = 12;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final data = ref.watch(matchesProvider);
    final teams = ref.watch(teamsProvider);

    String teamName(int id) {
      final found = teams.where((t) => t.id == id).toList();
      return found.isEmpty ? 'Team' : found.first.shortCode;
    }

    var matches = data.matches.where((match) {
      if (_filter != null && match.status != _filter) return false;
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        final names =
            '${teamName(match.teamAId)} ${teamName(match.teamBId)} ${match.venue}'
                .toLowerCase();
        return names.contains(q) || '${match.id}'.contains(q);
      }
      return true;
    }).toList();

    final visibleMatches = matches.take(_visible).toList();

    // Group headers by month.
    final tiles = <_Row>[];
    String? lastMonth;
    for (final match in visibleMatches) {
      final month = Fmt.monthYear(match.scheduledAt);
      if (month != lastMonth) {
        tiles.add(_Row.header(month));
        lastMonth = month;
      }
      tiles.add(_Row.match(match));
    }

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          const HomeTopBar(title: 'Matches'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() {
                _query = value;
                _visible = 12;
              }),
              decoration: InputDecoration(
                hintText: 'Search team, venue or #id…',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
              ),
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: [
                for (final entry in <({MatchStatus? value, String label})>[
                  (value: null, label: 'All'),
                  (value: MatchStatus.live, label: 'Live'),
                  (value: MatchStatus.finished, label: 'Finished'),
                  (value: MatchStatus.scheduled, label: 'Scheduled'),
                ]) ...[
                  GestureDetector(
                    onTap: () {
                      Haptics.selection();
                      setState(() {
                        _filter = entry.value;
                        _visible = 12;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: _filter == entry.value
                            ? scheme.primary
                            : scheme.surfaceContainer,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Text(
                        entry.label,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: _filter == entry.value
                              ? scheme.onPrimary
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: matches.isEmpty
                ? EmptyState(
                    icon: Icons.sports_cricket_outlined,
                    title: 'No matches found',
                    subtitle: _query.isNotEmpty || _filter != null
                        ? 'Try different filters.'
                        : 'Start your first match from the Home tab.',
                    actionLabel: 'New match',
                    onAction: () => context.go('/new-match'),
                  )
                : ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 130),
                    children: [
                      for (final tile in tiles)
                        if (tile.header != null)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
                            child: Text(
                              tile.header!,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: scheme.onSurfaceVariant,
                                letterSpacing: 0.3,
                              ),
                            ),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _MatchRow(
                              match: tile.match!,
                              summary: data.summaryOf(tile.match!),
                              teamName: teamName,
                            ),
                          ),
                      if (matches.length > _visible)
                        OutlinedButton(
                          onPressed: () {
                            Haptics.light();
                            setState(() => _visible += 12);
                          },
                          child: Text(
                              'Load more (${matches.length - _visible} left)'),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _Row {
  final String? header;
  final MatchModel? match;

  const _Row.header(this.header) : match = null;
  const _Row.match(this.match) : header = null;
}

class _MatchRow extends StatelessWidget {
  final MatchModel match;
  final MatchSummary summary;
  final String Function(int) teamName;

  const _MatchRow({
    required this.match,
    required this.summary,
    required this.teamName,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isLive = match.status == MatchStatus.live;

    return AppCard(
      animate: false,
      onTap: () {
        Haptics.light();
        if (isLive) {
          context.go('/scoring');
        } else {
          context.push('/match/${match.id}');
        }
      },
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isLive
                  ? scheme.error.withValues(alpha: 0.15)
                  : scheme.primaryContainer.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              isLive ? Icons.sports_score_rounded : Icons.emoji_events_rounded,
              size: 21,
              color: isLive ? scheme.error : scheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${teamName(match.teamAId)} vs ${teamName(match.teamBId)}',
                  style: const TextStyle(
                      fontSize: 14.5, fontWeight: FontWeight.w800),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${Fmt.dateShort(match.scheduledAt)} · ${match.oversLimit} ov${match.venue.isEmpty ? '' : ' · ${match.venue}'}',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                summary.scoreLine.isEmpty ? '—' : summary.scoreLine,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              Text(
                isLive
                    ? 'LIVE'
                    : match.status == MatchStatus.scheduled
                        ? 'Scheduled'
                        : match.resultSummary,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: isLive
                      ? scheme.error
                      : scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
