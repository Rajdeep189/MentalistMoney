import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../providers/matches_provider.dart';
import '../../providers/scoring_provider.dart';
import '../../providers/teams_provider.dart';

/// Match result celebration: winner, margin, trophy and share.
class ResultScreen extends ConsumerWidget {
  const ResultScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final scoring = ref.watch(scoringProvider);
    final teams = ref.watch(teamsProvider);
    final match = scoring.match;

    if (match == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Result')),
        body: const Center(child: Text('No completed match in this session.')),
      );
    }

    final winner =
        teams.where((t) => t.id == match.winnerTeamId).toList();
    final summary = ref.watch(matchesProvider).summaryOf(match);
    final tied = match.winnerTeamId == null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Match result'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () {
            ref.read(scoringProvider.notifier).reset();
            context.go('/home');
          },
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: Column(
          children: [
            const Spacer(),
            Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: tied
                      ? [scheme.surfaceContainerHighest, scheme.surfaceContainer]
                      : [
                          const Color(0xFFF5C542),
                          const Color(0xFFD19B22),
                          const Color(0xFFF8DE7E),
                        ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: (tied ? scheme.primary : const Color(0xFFD19B22))
                        .withValues(alpha: 0.45),
                    blurRadius: 34,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Icon(
                tied ? Icons.handshake_rounded : Icons.emoji_events_rounded,
                size: 62,
                color: tied ? scheme.onSurfaceVariant : const Color(0xFF7A5A12),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              tied
                  ? 'Match tied!'
                  : '${winner.isEmpty ? 'Team' : winner.first.name} ${match.resultSummary}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              summary.scoreLine,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${Fmt.date(match.scheduledAt)}${match.venue.isEmpty ? '' : ' · ${match.venue}'}',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const Spacer(),
            AppCard(
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    Haptics.light();
                    Share.share(
                      'Cricket Scorer — match result\n'
                      '${summary.scoreLine}\n'
                      '${tied ? 'Match tied' : '${winner.isEmpty ? '' : winner.first.name} ${match.resultSummary}'}',
                    );
                  },
                  icon: const Icon(Icons.share_rounded),
                  label: const Text('Share result'),
                  style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      ref.read(scoringProvider.notifier).reset();
                      context.go('/match/${match.id}');
                    },
                    child: const Text('Scorecard'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      ref.read(scoringProvider.notifier).reset();
                      context.go('/new-match');
                    },
                    child: const Text('New match'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
