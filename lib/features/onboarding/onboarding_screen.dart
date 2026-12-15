import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_themes.dart';
import '../../core/theme/mesh_background.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/haptics.dart';
import '../../core/utils/id_generator.dart';
import '../../core/widgets/dot_matrix.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/bank_account.dart';
import '../../models/virtual_card.dart';
import '../../providers/accounts_provider.dart';
import '../../providers/cards_provider.dart';
import '../../providers/settings_provider.dart';

/// Three-step onboarding: welcome → profile → first account.
///
/// The app starts completely clean — everything the user sees afterwards
/// is data they entered here (or later in Settings / Sandbox).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _step = 0;
  bool _saving = false;

  final _nameController = TextEditingController();
  String _currency = 'INR';

  final _accountNameController = TextEditingController();
  AccountType _accountType = AccountType.savings;
  final _balanceController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _accountNameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  void _next() {
    Haptics.light();
    setState(() => _step = (_step + 1).clamp(0, 2));
  }

  void _back() {
    Haptics.selection();
    setState(() => _step = (_step - 1).clamp(0, 2));
  }

  Future<void> _finish() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _toast('Please enter your name to continue.');
      return;
    }
    final accountName = _accountNameController.text.trim();
    if (accountName.isEmpty) {
      _toast('Give your first account a name.');
      return;
    }
    final balance = CurrencyFormatter.parse(_balanceController.text) ?? 0;

    setState(() => _saving = true);
    try {
      final account = await ref.read(accountsProvider.notifier).add(
            BankAccount(
              name: accountName,
              type: _accountType,
              balance: balance,
              accountNumber: IdGenerator.accountNumber(),
              ifsc: 'VLTN0000001',
              tagColor: 0xFF2F74FF,
              isPrimary: true,
            ),
          );

      // Every account gets a virtual card so the Cards tab is alive.
      await ref.read(cardsProvider.notifier).add(
            VirtualCard(
              linkedAccountId: account.id!,
              holderName: name.toUpperCase(),
              cardNumber: IdGenerator.cardNumber('visa'),
              expiry: IdGenerator.expiry(),
              cvv: IdGenerator.cvv(),
              network: CardNetwork.visa,
              cardType: CardType.debit,
              balanceOrUsed: balance,
              monthlyLimit: 3600,
              overallLimit: 3600,
              wifiLimit: 1000,
              atmLimit: 500,
              pin: IdGenerator.pin(),
            ),
          );

      await ref
          .read(settingsProvider.notifier)
          .completeOnboarding(userName: name, currencyCode: _currency);

      await Haptics.success();
      if (mounted) context.go('/home');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(vaultaThemeProvider);

    return Scaffold(
      body: Stack(
        children: [
          MeshBackground(theme: theme),
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 12),
                _ProgressDots(step: _step, theme: theme),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 320),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    child: KeyedSubtree(
                      key: ValueKey(_step),
                      child: _step == 0
                          ? _WelcomeStep(theme: theme, onNext: _next)
                          : _step == 1
                              ? _ProfileStep(
                                  theme: theme,
                                  nameController: _nameController,
                                  currency: _currency,
                                  onCurrency: (c) => setState(() => _currency = c),
                                  onNext: _next,
                                  onBack: _back,
                                )
                              : _AccountStep(
                                  theme: theme,
                                  accountNameController: _accountNameController,
                                  balanceController: _balanceController,
                                  accountType: _accountType,
                                  onType: (t) => setState(() => _accountType = t),
                                  onFinish: _finish,
                                  onBack: _back,
                                  saving: _saving,
                                ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressDots extends StatelessWidget {
  final int step;
  final VaultaTheme theme;

  const _ProgressDots({required this.step, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < 3; i++) ...[
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            width: i == step ? 26 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == step ? theme.accent : theme.border,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          if (i < 2) const SizedBox(width: 8),
        ],
      ],
    );
  }
}

class _WelcomeStep extends StatelessWidget {
  final VaultaTheme theme;
  final VoidCallback onNext;

  const _WelcomeStep({required this.theme, required this.onNext});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 28),
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [theme.accent, theme.accentSoft],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Text(
                'Vaulta',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: theme.ink,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 36),
          Center(
            child: DotMatrix(
              accent: theme.accent,
              faint: theme.border,
              size: 240,
            ),
          ),
          const SizedBox(height: 36),
          Text(
            'Bank smarter.\nSend anywhere.',
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w900,
              color: theme.ink,
              height: 1.12,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'A 100% offline banking simulator. No cloud, no APIs — your money lives only on this device.',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              color: theme.inkMuted,
              height: 1.5,
            ),
          ),
          const Spacer(),
          PrimaryButton(label: 'Get started', theme: theme, onPressed: onNext, icon: Icons.arrow_forward_rounded),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _ProfileStep extends StatelessWidget {
  final VaultaTheme theme;
  final TextEditingController nameController;
  final String currency;
  final ValueChanged<String> onCurrency;
  final VoidCallback onNext;
  final VoidCallback onBack;

  const _ProfileStep({
    required this.theme,
    required this.nameController,
    required this.currency,
    required this.onCurrency,
    required this.onNext,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 28),
      children: [
        const SizedBox(height: 24),
        Text(
          'What should we\ncall you?',
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w900,
            color: theme.ink,
            height: 1.15,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 28),
        TextField(
          controller: nameController,
          textCapitalization: TextCapitalization.words,
          style: TextStyle(color: theme.ink, fontWeight: FontWeight.w600),
          decoration: const InputDecoration(
            labelText: 'Your name',
            hintText: 'e.g. Vikas Morvadiya',
            prefixIcon: Icon(Icons.person_rounded),
          ),
        ),
        const SizedBox(height: 28),
        Text(
          'Display currency',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: theme.ink),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final code in CurrencyFormatter.supportedCodes)
              ChoiceChip(
                label: Text('${CurrencyFormatter.symbolFor(code)}  $code'),
                selected: currency == code,
                onSelected: (_) {
                  Haptics.selection();
                  onCurrency(code);
                },
                selectedColor: theme.accent,
                labelStyle: TextStyle(
                  color: currency == code ? theme.onAccent : theme.inkMuted,
                  fontWeight: FontWeight.w700,
                ),
                backgroundColor: theme.card,
                side: BorderSide(color: theme.border),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
              ),
          ],
        ),
        const SizedBox(height: 48),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onBack,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 54),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  side: BorderSide(color: theme.border),
                ),
                child: const Text('Back'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: PrimaryButton(label: 'Continue', theme: theme, onPressed: onNext, expand: false),
            ),
          ],
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _AccountStep extends StatelessWidget {
  final VaultaTheme theme;
  final TextEditingController accountNameController;
  final TextEditingController balanceController;
  final AccountType accountType;
  final ValueChanged<AccountType> onType;
  final VoidCallback onFinish;
  final VoidCallback onBack;
  final bool saving;

  const _AccountStep({
    required this.theme,
    required this.accountNameController,
    required this.balanceController,
    required this.accountType,
    required this.onType,
    required this.onFinish,
    required this.onBack,
    required this.saving,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 28),
      children: [
        const SizedBox(height: 24),
        Text(
          'Create your first\naccount',
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w900,
            color: theme.ink,
            height: 1.15,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 28),
        TextField(
          controller: accountNameController,
          textCapitalization: TextCapitalization.words,
          style: TextStyle(color: theme.ink, fontWeight: FontWeight.w600),
          decoration: const InputDecoration(
            labelText: 'Account name',
            hintText: 'e.g. Main Savings',
            prefixIcon: Icon(Icons.account_balance_rounded),
          ),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final type in AccountType.values)
              ChoiceChip(
                label: Text(type.label),
                selected: accountType == type,
                onSelected: (_) {
                  Haptics.selection();
                  onType(type);
                },
                selectedColor: theme.accent,
                labelStyle: TextStyle(
                  color: accountType == type ? theme.onAccent : theme.inkMuted,
                  fontWeight: FontWeight.w700,
                ),
                backgroundColor: theme.card,
                side: BorderSide(color: theme.border),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
              ),
          ],
        ),
        const SizedBox(height: 20),
        TextField(
          controller: balanceController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(color: theme.ink, fontWeight: FontWeight.w600),
          decoration: const InputDecoration(
            labelText: 'Opening balance',
            hintText: '0.00',
            prefixIcon: Icon(Icons.payments_rounded),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'A virtual card is issued for this account automatically. You can add more accounts and cards later.',
          style: TextStyle(fontSize: 12.5, color: theme.inkMuted, height: 1.45),
        ),
        const SizedBox(height: 48),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onBack,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 54),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  side: BorderSide(color: theme.border),
                ),
                child: const Text('Back'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: PrimaryButton(
                label: 'Open Vaulta',
                theme: theme,
                onPressed: onFinish,
                loading: saving,
                expand: false,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
