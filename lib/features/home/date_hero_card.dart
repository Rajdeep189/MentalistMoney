import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../models/match.dart';
import '../../providers/matches_provider.dart';
import 'calendar_sheet.dart';

/// The big top card: calendar date picker (top-left), day-wise runs +
/// win/loss, live match or recent matches when no date is chosen.
class DateHeroCard extends ConsumerWidget {
  const DateHeroCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final selectedDate = ref.watch(homeDateProvider);
    final data = ref.watch(matchesProvider);

    final dayMatches =
        selectedDate == null ? const <MatchModel>[] : data.matchesOn(selectedDate);
    int dayRuns = 0, dayWickets = 0, dayWon = 0, dayLost = 0;
    for (final match in dayMatches) {
      final summary = data.summaryOf(match);
      dayRuns += summary.totalRuns;
      dayWickets += summary.totalWickets;
      if (match.status == MatchStatus.finished) {
        if (match.winnerTeamId != null &&
            (match.winnerTeamId == match.teamAId ||
                match.winnerTeamId == match.teamBId)) {
          // Count from the perspective of both teams — wins listed below.
          dayWon++;
        } else {
          dayLost++;
        }
      }
    }

    final live = data.liveMatch;
    final recent = data.matches
        .where((match) => match.status == MatchStatus.finished)
        .take(3)
        .toList();

    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Top row: calendar pill (top-left) + status chip ──────────
          Row(
            children: [
              GestureDetector(
                onTap: () {
                  Haptics.light();
                  showCalendarSheet(context);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 13, vertical: 8),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.calendar_month_rounded,
                          size: 17, color: scheme.primary),
                      const SizedBox(width: 7),
                      Text(
                        selectedDate == null
                            ? 'Pick a date'
                            : Fmt.dateShort(selectedDate),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Icon(Icons.expand_more_rounded,
                          size: 17, color: scheme.onSurfaceVariant),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: selectedDate == null
                      ? scheme.surfaceContainerHighest
                      : scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  selectedDate == null
                      ? (live != null ? '● Live' : 'All time')
                      : '${dayMatches.length} match${dayMatches.length == 1 ? '' : 'es'}',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: selectedDate == null
                        ? (live != null ? scheme.primary : scheme.onSurfaceVariant)
                        : scheme.onPrimaryContainer,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Big number ───────────────────────────────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                selectedDate == null
                    ? '${data.matches.fold<int>(0, (sum, m) => sum + data.summaryOf(m).totalRuns)}'
                    : '$dayRuns',
                style: const TextStyle(
                  fontSize: 46,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.6,
                  height: 1.0,
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  selectedDate == null ? 'total runs' : 'runs that day',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ── Win-rate chip row ────────────────────────────────────────
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 11, vertical: 7),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.emoji_events_rounded,
                        size: 15, color: scheme.primary),
                    const SizedBox(width: 6),
                    Text(
                      selectedDate == null
                          ? '${data.matches.length} matches'
                          : 'Won $dayWon · Lost $dayLost',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                selectedDate == null
                    ? '${recent.length} completed'
                    : '$dayWickets wickets fell',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Body: day results / live / recent ────────────────────────
          if (selectedDate != null)
            if (dayMatches.isEmpty)
              _BodyNote(
                icon: Icons.event_busy_rounded,
                text: 'No matches were played on this date.',
              )
            else
              for (final match in dayMatches)
                _DayMatchRow(match: match, data: data)
          else if (live != null) ...[
            _LiveMatchRow(match: live, data: data),
            const SizedBox(height: 10),
          ] else if (recent.isEmpty)
            _BodyNote(
              icon: Icons.sports_cricket_rounded,
              text: 'No matches yet — start your first match below.',
            )
          else
            for (final match in recent) _DayMatchRow(match: match, data: data),

          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                Haptics.medium();
                context.go('/new-match');
              },
              icon: const Icon(Icons.add_rounded, size: 20),
              label: const Text('Start new match'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                textStyle: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BodyNote extends StatelessWidget {
  final IconData icon;
  final String text;

  const _BodyNote({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: scheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One match result row with trophy / loss styling.
class _DayMatchRow extends StatelessWidget {
  final MatchModel match;
  final MatchesData data;

  const _DayMatchRow({required this.match, required this.data});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final summary = data.summaryOf(match);
    final finished = match.status == MatchStatus.finished;
    final tied = finished && match.winnerTeamId == null;
    final line = summary.scoreLine;

    return GestureDetector(
      onTap: () {
        Haptics.light();
        context.push('/match/${match.id}');
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: finished
                    ? (tied
                        ? scheme.surfaceContainerHighest
                        : scheme.primaryContainer)
                    : scheme.tertiaryContainer,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                !finished
                    ? Icons.sports_score_rounded
                    : tied
                        ? Icons.handshake_rounded
                        : Icons.emoji_events_rounded,
                size: 21,
                color: !finished
                    ? scheme.onTertiaryContainer
                    : tied
                        ? scheme.onSurfaceVariant
                        : scheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Match #${match.id} · ${Fmt.dateShort(match.scheduledAt)}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    line.isEmpty ? 'In progress' : line,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                  if (finished && match.resultSummary.isNotEmpty)
                    Text(
                      match.resultSummary,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: scheme.onSurfaceVariant, size: 20),
          ],
        ),
      ),
    );
  }
}

/// Live match row with a pulsing badge and resume affordance.
class _LiveMatchRow extends StatelessWidget {
  final MatchModel match;
  final MatchesData data;

  const _LiveMatchRow({required this.match, required this.data});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final summary = data.summaryOf(match);
    final current = summary.second ?? summary.first;

    return GestureDetector(
      onTap: () {
        Haptics.medium();
        context.go('/scoring');
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              scheme.primary.withValues(alpha: 0.22),
              scheme.primary.withValues(alpha: 0.06),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: scheme.primary.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: scheme.primary,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(Icons.play_arrow_rounded,
                  color: scheme.onPrimary, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: scheme.error,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'LIVE',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        summary.scoreLine,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    current == null
                        ? 'Tap to resume scoring'
                        : 'Tap to resume · ${Fmt.overs(current.legalBalls)} overs',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: scheme.onSurfaceVariant, size: 20),
          ],
        ),
      ),
    );
  }
}
