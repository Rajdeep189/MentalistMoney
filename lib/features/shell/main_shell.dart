import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../dashboard/dashboard_screen.dart';
import '../services/action_screen.dart';
import '../transfer/send_money_hub.dart';
import '../cards/cards_home_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override State<MainShell> createState() => _MainShellState();
}
class _MainShellState extends State<MainShell> {
  int index = 0;
  final labels = const ['Home', 'Cards', 'Pay', 'Services', 'Analytics'];
  final icons = const [Icons.home_rounded, Icons.credit_card_rounded, Icons.swap_horiz_rounded, Icons.grid_view_rounded, Icons.bar_chart_rounded];
  @override Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    final pages = [const DashboardScreen(), const CardsHomeScreen(), const SendMoneyHub(), const ActionScreen(title: 'Services'), const ActionScreen(title: 'Statement')];
    return Scaffold(extendBody: true, body: AnimatedSwitcher(duration: const Duration(milliseconds: 220), child: KeyedSubtree(key: ValueKey(index), child: pages[index])), bottomNavigationBar: SafeArea(child: Container(margin: const EdgeInsets.fromLTRB(14, 0, 14, 10), padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 7), decoration: BoxDecoration(color: color.surface, borderRadius: BorderRadius.circular(28), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .12), blurRadius: 22, offset: const Offset(0, 6))], border: Border.all(color: color.outlineVariant)), child: Row(children: List.generate(5, (i) => Expanded(child: InkWell(borderRadius: BorderRadius.circular(24), onTap: () { HapticFeedback.selectionClick(); setState(() => index = i); }, child: Column(mainAxisSize: MainAxisSize.min, children: [AnimatedContainer(duration: const Duration(milliseconds: 250), padding: EdgeInsets.symmetric(horizontal: i == index ? 16 : 10, vertical: 7), decoration: BoxDecoration(color: i == 2 ? color.primary : i == index ? color.secondaryContainer : Colors.transparent, borderRadius: BorderRadius.circular(24)), child: Icon(icons[i], color: i == 2 ? color.onPrimary : i == index ? color.onSecondaryContainer : color.onSurfaceVariant)), Text(labels[i], maxLines: 1, style: Theme.of(context).textTheme.labelSmall)]))))))));
  }
}
