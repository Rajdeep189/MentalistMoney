import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/local_prefs.dart';
import '../utils/currency_formatter.dart';

enum BankStyle {
  minimalistLight('Minimalist Light'),
  amoledDark('AMOLED Dark'),
  obsidianGlass('Obsidian Glass'),
  materialDynamic('Material 3 Dynamic');
  const BankStyle(this.label);
  final String label;
}

enum BankAccent {
  royalBlue('Royal Blue', Color(0xFF3267E3)),
  emeraldMint('Emerald Mint', Color(0xFF13A77D)),
  obsidianGold('Obsidian Gold', Color(0xFFC29A46)),
  deepIndigo('Deep Indigo', Color(0xFF5546B8)),
  crimsonRose('Crimson Rose', Color(0xFFD44369)),
  tealCyan('Teal Cyan', Color(0xFF009BAA));
  const BankAccent(this.label, this.color);
  final String label;
  final Color color;
}

class BankAppearance {
  const BankAppearance({this.style = BankStyle.minimalistLight, this.accent = BankAccent.royalBlue, this.bankName = 'Aura Private Bank', this.currency = AppCurrency.inr});
  final BankStyle style;
  final BankAccent accent;
  final String bankName;
  final AppCurrency currency;
  BankAppearance copyWith({BankStyle? style, BankAccent? accent, String? bankName, AppCurrency? currency}) => BankAppearance(style: style ?? this.style, accent: accent ?? this.accent, bankName: bankName ?? this.bankName, currency: currency ?? this.currency);
}

final localPrefsProvider = Provider<LocalPrefs>((ref) => throw StateError('LocalPrefs must be initialized at startup'));
final themeControllerProvider = StateNotifierProvider<ThemeController, BankAppearance>((ref) => ThemeController(ref.watch(localPrefsProvider)));

class ThemeController extends StateNotifier<BankAppearance> {
  ThemeController(this._prefs) : super(_load(_prefs));
  final LocalPrefs _prefs;
  static T _parse<T extends Enum>(List<T> values, String? name, T fallback) => values.where((v) => v.name == name).firstOrNull ?? fallback;
  static BankAppearance _load(LocalPrefs prefs) => BankAppearance(
    style: _parse(BankStyle.values, prefs.getString('bank.style'), BankStyle.minimalistLight),
    accent: _parse(BankAccent.values, prefs.getString('bank.accent'), BankAccent.royalBlue),
    bankName: prefs.getString('bank.name') ?? 'Aura Private Bank',
    currency: AppCurrency.values.where((v) => v.symbol == prefs.getString('bank.currency')).firstOrNull ?? AppCurrency.inr,
  );
  Future<void> setStyle(BankStyle value) async { await _prefs.setString('bank.style', value.name); state = state.copyWith(style: value); }
  Future<void> setAccent(BankAccent value) async { await _prefs.setString('bank.accent', value.name); state = state.copyWith(accent: value); }
  Future<void> setBankName(String value) async { final name = value.trim(); if (name.isEmpty) return; await _prefs.setString('bank.name', name); state = state.copyWith(bankName: name); }
  Future<void> setCurrency(AppCurrency value) async { await _prefs.setString('bank.currency', value.symbol); state = state.copyWith(currency: value); }
}
