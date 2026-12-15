import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/local_prefs.dart';
import '../utils/currency_formatter.dart';
import 'app_themes.dart';

enum BankStyle {
  midnightGlass('Vaulta Midnight Glass'),
  minimalistLight('Pure Minimalist Light'),
  amoledObsidian('AMOLED Obsidian'),
  customAccent('Custom Accent Studio');

  const BankStyle(this.label);
  final String label;
}

enum BankAccent {
  cobaltBlue('Cobalt Blue', Color(0xFF2F74FF)),
  emeraldMint('Emerald Mint', Color(0xFF24C78E)),
  coralRose('Coral Rose', Color(0xFFEF6577)),
  obsidianGold('Obsidian Gold', Color(0xFFC6A15B)),
  deepViolet('Deep Violet', Color(0xFF8B6CFF));

  const BankAccent(this.label, this.color);
  final String label;
  final Color color;
}

class BankAppearance {
  const BankAppearance({
    this.style = BankStyle.midnightGlass,
    this.accent = BankAccent.cobaltBlue,
    this.bankName = 'Vaulta',
    this.currency = AppCurrency.inr,
  });

  final BankStyle style;
  final BankAccent accent;
  final String bankName;
  final AppCurrency currency;

  BankAppearance copyWith({
    BankStyle? style,
    BankAccent? accent,
    String? bankName,
    AppCurrency? currency,
  }) => BankAppearance(
        style: style ?? this.style,
        accent: accent ?? this.accent,
        bankName: bankName ?? this.bankName,
        currency: currency ?? this.currency,
      );
}

final localPrefsProvider = Provider<LocalPrefs>(
  (ref) => throw StateError('Local preferences must be initialized at startup'),
);

final themeControllerProvider =
    StateNotifierProvider<ThemeController, BankAppearance>(
  (ref) => ThemeController(ref.watch(localPrefsProvider)),
);

class ThemeController extends StateNotifier<BankAppearance> {
  ThemeController(this._prefs) : super(_load(_prefs));

  final LocalPrefs _prefs;

  static BankAppearance _load(LocalPrefs prefs) {
    final savedStyle = prefs.getString('bank.style');
    final style = switch (savedStyle) {
      'minimalistLight' => BankStyle.minimalistLight,
      'amoledObsidian' || 'amoledDark' => BankStyle.amoledObsidian,
      'customAccent' || 'materialDynamic' => BankStyle.customAccent,
      'midnightGlass' || 'obsidianGlass' => BankStyle.midnightGlass,
      _ => BankStyle.midnightGlass,
    };
    final savedAccent = prefs.getString('bank.accent');
    final accent = BankAccent.values
            .where((value) => value.name == savedAccent)
            .firstOrNull ??
        switch (savedAccent) {
          'royalBlue' => BankAccent.cobaltBlue,
          'crimsonRose' => BankAccent.coralRose,
          'deepIndigo' => BankAccent.deepViolet,
          _ => BankAccent.cobaltBlue,
        };
    final savedCurrency = prefs.getString('bank.currency');
    return BankAppearance(
      style: style,
      accent: accent,
      bankName: prefs.getString('bank.name') ?? 'Vaulta',
      currency: AppCurrency.values
              .where((value) => value.code == savedCurrency || value.symbol == savedCurrency)
              .firstOrNull ??
          AppCurrency.inr,
    );
  }

  Future<void> setStyle(BankStyle value) async {
    await _prefs.setString('bank.style', value.name);
    state = state.copyWith(style: value);
  }

  Future<void> setAccent(BankAccent value) async {
    await _prefs.setString('bank.accent', value.name);
    state = state.copyWith(accent: value);
  }

  Future<void> setBankName(String value) async {
    final name = value.trim();
    if (name.isEmpty) return;
    await _prefs.setString('bank.name', name);
    state = state.copyWith(bankName: name);
  }

  Future<void> setCurrency(AppCurrency value) async {
    await _prefs.setString('bank.currency', value.code);
    state = state.copyWith(currency: value);
  }

  ThemeData get theme => AppThemes.build(state.style, state.accent);
}
