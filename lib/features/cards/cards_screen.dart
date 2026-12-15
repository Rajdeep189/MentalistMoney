import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_themes.dart';
import '../../core/theme/mesh_background.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/haptics.dart';
import '../../core/utils/id_generator.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/virtual_card.dart';
import '../../providers/accounts_provider.dart';
import '../../providers/cards_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/transactions_provider.dart';
import '../home/widgets/card_visual.dart';

/// Cards tab: swipeable card stack, control actions, usage meters,
/// and the card statement shortcut.
class CardsScreen extends ConsumerStatefulWidget {
  const CardsScreen({super.key});

  @override
  ConsumerState<CardsScreen> createState() => _CardsScreenState();
}

class _CardsScreenState extends ConsumerState<CardsScreen> {
  final _pageController = PageController(viewportFraction: 0.88);
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(vaultaThemeProvider);
    final cards = ref.watch(cardsProvider);
    final currencyCode = ref.watch(settingsProvider).currencyCode;

    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Cards',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: theme.ink,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  Haptics.light();
                  _openIssueCard(context);
                },
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: theme.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: theme.border),
                  ),
                  child: Icon(Icons.add_rounded, color: theme.ink, size: 24),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (cards.isEmpty)
            EmptyState(
              icon: Icons.credit_card_rounded,
              title: 'No cards yet',
              subtitle: 'Virtual cards are issued with every account. Open an account on the home screen to get started.',
              theme: theme,
              actionLabel: 'Go to Home',
              onAction: () => context.go('/home'),
            )
          else ...[
            SizedBox(
              height: 220,
              child: PageView.builder(
                controller: _pageController,
                physics: const BouncingScrollPhysics(),
                itemCount: cards.length,
                onPageChanged: (index) {
                  Haptics.selection();
                  setState(() => _currentPage = index);
                },
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
                    child: CardVisual(card: cards[index], height: 196),
                  );
                },
              ),
            ),
            if (cards.length > 1)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < cards.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _currentPage ? 18 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: i == _currentPage ? theme.accent : theme.border,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 22),
            _CardControls(theme: theme, card: cards[_currentPage.clamp(0, cards.length - 1)]),
            const SizedBox(height: 22),
            _UsageMeters(
              theme: theme,
              card: cards[_currentPage.clamp(0, cards.length - 1)],
              currencyCode: currencyCode,
              monthlyUsed: ref.watch(monthlyCardUsageProvider(cards[_currentPage.clamp(0, cards.length - 1)].id ?? 0)),
            ),
            const SizedBox(height: 22),
            GlassCard(
              theme: theme,
              onTap: () {
                Haptics.light();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Card statement PDF generated.')),
                );
              },
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: theme.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(Icons.description_rounded, color: theme.accent, size: 21),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Card Statement',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: theme.ink),
                    ),
                  ),
                  Text(
                    'View',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: theme.accent),
                  ),
                  Icon(Icons.chevron_right_rounded, color: theme.accent, size: 20),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _openIssueCard(BuildContext context) {
    final theme = ref.read(vaultaThemeProvider);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Consumer(
        builder: (context, ref, _) {
          final accounts = ref.watch(accountsProvider);
          if (accounts.isEmpty) {
            return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Open an account first — cards need a linked account.',
                      style: TextStyle(fontSize: 15, color: theme.ink),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    PrimaryButton(
                      label: 'Go to Home',
                      theme: theme,
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        context.go('/home');
                      },
                    ),
                  ],
                ),
              ),
            );
          }

          return SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: _IssueCardForm(theme: theme),
            ),
          );
        },
      ),
    );
  }
}

class _IssueCardForm extends ConsumerStatefulWidget {
  final VaultaTheme theme;

  const _IssueCardForm({required this.theme});

  @override
  ConsumerState<_IssueCardForm> createState() => _IssueCardFormState();
}

class _IssueCardFormState extends ConsumerState<_IssueCardForm> {
  CardNetwork _network = CardNetwork.visa;
  CardType _cardType = CardType.debit;
  int _stylePreset = 0;
  bool _saving = false;

  Future<void> _issue() async {
    final accounts = ref.read(accountsProvider);
    if (accounts.isEmpty) return;

    setState(() => _saving = true);
    final holder = ref.read(settingsProvider).userName.toUpperCase();
    await ref.read(cardsProvider.notifier).add(
          VirtualCard(
            linkedAccountId: accounts.first.id!,
            holderName: holder.isEmpty ? 'VAULTA MEMBER' : holder,
            cardNumber: IdGenerator.cardNumber(_network.name),
            expiry: IdGenerator.expiry(),
            cvv: IdGenerator.cvv(),
            network: _network,
            cardType: _cardType,
            balanceOrUsed: 0,
            monthlyLimit: 3600,
            overallLimit: 3600,
            wifiLimit: 1000,
            atmLimit: 500,
            pin: IdGenerator.pin(),
            stylePreset: _stylePreset,
          ),
        );
    await Haptics.success();
    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('New virtual card issued.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Issue new card',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: theme.ink),
        ),
        const SizedBox(height: 18),
        Text('Network', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: theme.inkMuted)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          children: [
            for (final network in CardNetwork.values)
              ChoiceChip(
                label: Text(network.label),
                selected: _network == network,
                onSelected: (_) {
                  Haptics.selection();
                  setState(() => _network = network);
                },
                selectedColor: theme.accent,
                labelStyle: TextStyle(
                  color: _network == network ? theme.onAccent : theme.inkMuted,
                  fontWeight: FontWeight.w700,
                ),
                backgroundColor: theme.card,
                side: BorderSide(color: theme.border),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Text('Type', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: theme.inkMuted)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          children: [
            for (final type in CardType.values)
              ChoiceChip(
                label: Text(type.label),
                selected: _cardType == type,
                onSelected: (_) {
                  Haptics.selection();
                  setState(() => _cardType = type);
                },
                selectedColor: theme.accent,
                labelStyle: TextStyle(
                  color: _cardType == type ? theme.onAccent : theme.inkMuted,
                  fontWeight: FontWeight.w700,
                ),
                backgroundColor: theme.card,
                side: BorderSide(color: theme.border),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Text('Style', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: theme.inkMuted)),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              GestureDetector(
                onTap: () {
                  Haptics.selection();
                  setState(() => _stylePreset = i);
                },
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(13),
                    gradient: LinearGradient(
                      colors: [
                        CardVisual.stylePresets[i][0],
                        CardVisual.stylePresets[i][2],
                      ],
                    ),
                    border: Border.all(
                      color: _stylePreset == i ? theme.accent : theme.border,
                      width: _stylePreset == i ? 2.5 : 1,
                    ),
                  ),
                  child: _stylePreset == i
                      ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
                      : null,
                ),
              ),
              const SizedBox(width: 10),
            ],
          ],
        ),
        const SizedBox(height: 22),
        PrimaryButton(
          label: 'Issue card',
          theme: theme,
          onPressed: _issue,
          loading: _saving,
        ),
      ],
    );
  }
}

class _CardControls extends ConsumerWidget {
  final VaultaTheme theme;
  final VirtualCard card;

  const _CardControls({required this.theme, required this.card});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GlassCard(
      theme: theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Card Control',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: theme.ink),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _ControlButton(
                icon: Icons.swap_horiz_rounded,
                label: 'Transfer',
                theme: theme,
                onTap: () => context.go('/transfer'),
              ),
              _ControlButton(
                icon: card.isFrozen ? Icons.play_arrow_rounded : Icons.ac_unit_rounded,
                label: card.isFrozen ? 'Unfreeze' : 'Freeze',
                theme: theme,
                onTap: () async {
                  Haptics.medium();
                  await ref.read(cardsProvider.notifier).setFrozen(card.id!, !card.isFrozen);
                },
              ),
              _ControlButton(
                icon: Icons.pin_rounded,
                label: 'Change PIN',
                theme: theme,
                onTap: () => _showPinSheet(context),
              ),
              _ControlButton(
                icon: Icons.wifi_rounded,
                label: 'Wi-Fi Limit',
                theme: theme,
                onTap: () => _showLimitSheet(context),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showPinSheet(BuildContext context) {
    final controller = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Consumer(
        builder: (context, ref, _) {
          return SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Change PIN',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: theme.ink),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    obscureText: true,
                    style: TextStyle(color: theme.ink, fontWeight: FontWeight.w700, fontSize: 20, letterSpacing: 8),
                    decoration: const InputDecoration(
                      labelText: 'New 4-digit PIN',
                      counterText: '',
                      prefixIcon: Icon(Icons.pin_rounded),
                    ),
                  ),
                  const SizedBox(height: 18),
                  PrimaryButton(
                    label: 'Save PIN',
                    theme: theme,
                    onPressed: () async {
                      final pin = controller.text.trim();
                      if (pin.length != 4) return;
                      await ref.read(cardsProvider.notifier).changePin(card.id!, pin);
                      await Haptics.success();
                      if (sheetContext.mounted) {
                        Navigator.of(sheetContext).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('PIN updated.')),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showLimitSheet(BuildContext context) {
    final controller = TextEditingController(text: card.wifiLimit.toStringAsFixed(0));
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Consumer(
        builder: (context, ref, _) {
          return SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Wi-Fi (contactless) limit',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: theme.ink),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    style: TextStyle(color: theme.ink, fontWeight: FontWeight.w700, fontSize: 18),
                    decoration: const InputDecoration(
                      labelText: 'Limit amount',
                      prefixIcon: Icon(Icons.wifi_rounded),
                    ),
                  ),
                  const SizedBox(height: 18),
                  PrimaryButton(
                    label: 'Save limit',
                    theme: theme,
                    onPressed: () async {
                      final limit = double.tryParse(controller.text.trim());
                      if (limit == null || limit < 0) return;
                      await ref.read(cardsProvider.notifier).setWifiLimit(card.id!, limit);
                      await Haptics.success();
                      if (sheetContext.mounted) {
                        Navigator.of(sheetContext).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Wi-Fi limit updated.')),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VaultaTheme theme;
  final VoidCallback onTap;

  const _ControlButton({
    required this.icon,
    required this.label,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [theme.accent, theme.accentSoft],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: theme.accent.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Icon(icon, color: theme.onAccent, size: 22),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: theme.inkMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _UsageMeters extends StatelessWidget {
  final VaultaTheme theme;
  final VirtualCard card;
  final String currencyCode;
  final double monthlyUsed;

  const _UsageMeters({
    required this.theme,
    required this.card,
    required this.currencyCode,
    required this.monthlyUsed,
  });

  @override
  Widget build(BuildContext context) {
    final monthPercent = card.monthlyLimit > 0
        ? (monthlyUsed / card.monthlyLimit).clamp(0.0, 1.0)
        : 0.0;
    final overallPercent = card.overallLimit > 0
        ? (card.balanceOrUsed / card.overallLimit).clamp(0.0, 1.0)
        : 0.0;

    return Row(
      children: [
        Expanded(
          child: _UsageCard(
            theme: theme,
            title: 'This Month Uses',
            used: monthlyUsed,
            limit: card.monthlyLimit,
            percent: monthPercent,
            currencyCode: currencyCode,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _UsageCard(
            theme: theme,
            title: 'Overall Uses',
            used: card.balanceOrUsed,
            limit: card.overallLimit,
            percent: overallPercent,
            currencyCode: currencyCode,
          ),
        ),
      ],
    );
  }
}

class _UsageCard extends StatelessWidget {
  final VaultaTheme theme;
  final String title;
  final double used;
  final double limit;
  final double percent;
  final String currencyCode;

  const _UsageCard({
    required this.theme,
    required this.title,
    required this.used,
    required this.limit,
    required this.percent,
    required this.currencyCode,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      theme: theme,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: theme.inkMuted),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                CurrencyFormatter.format(used, currencyCode),
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: theme.ink),
              ),
              const SizedBox(width: 3),
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  '/ ${limit.toStringAsFixed(0)}',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: theme.inkFaint),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 8,
              child: Stack(
                children: [
                  Container(color: theme.border),
                  FractionallySizedBox(
                    widthFactor: percent,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [theme.progressStart, theme.progressEnd],
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: theme.accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '${(percent * 100).toStringAsFixed(0)}%',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: theme.accent),
            ),
          ),
        ],
      ),
    );
  }
}
