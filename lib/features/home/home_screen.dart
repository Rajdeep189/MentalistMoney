import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/app_shell.dart';
import 'date_hero_card.dart';
import 'insight_panels.dart';
import 'overview_cards.dart';

/// Home tab: date hero card, insight tiles and the overview section.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 130),
        children: const [
          HomeTopBar(title: 'Cricket Scorer'),
          SizedBox(height: 12),
          DateHeroCard(),
          SizedBox(height: 12),
          InsightTiles(),
          SectionHeaderText('Overview'),
          OverviewSection(),
        ],
      ),
    );
  }
}

/// Local header without action button.
class SectionHeaderText extends StatelessWidget {
  final String title;

  const SectionHeaderText(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 22, 4, 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
    );
  }
}
