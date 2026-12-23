import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cricket_scorer_pro/core/utils/formatters.dart';
import 'package:cricket_scorer_pro/core/widgets/app_card.dart';
import 'package:cricket_scorer_pro/core/widgets/common.dart';

void main() {
  testWidgets('AppCard renders its child', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: AppCard(animate: false, child: const Text('Cricket Scorer Pro')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Cricket Scorer Pro'), findsOneWidget);
  });

  testWidgets('EmptyState shows title and subtitle', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: EmptyState(
              icon: Icons.sports_cricket_rounded,
              title: 'No matches',
              subtitle: 'Start one from Home.',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No matches'), findsOneWidget);
    expect(find.text('Start one from Home.'), findsOneWidget);
  });

  test('Formatters handle scoring math', () {
    expect(Fmt.overs(23), '3.5');
    expect(Fmt.overs(0), '0.0');
    expect(Fmt.economy(50, 24).toStringAsFixed(2), '12.50');
    expect(Fmt.strikeRate(45, 30).toStringAsFixed(1), '150.0');
    expect(Fmt.score(120, 7), '120/7');
    expect(Fmt.dateShort(DateTime(2026, 12, 23)), '23 Dec');
    expect(Fmt.monthYear(DateTime(2026, 12, 23)), 'Dec 2026');
  });
}
