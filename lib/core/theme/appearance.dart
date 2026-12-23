import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/prefs_service.dart';

/// ── Appearance system ──────────────────────────────────────────────────────
/// Everything the user can customize (Paisa-style): theme mode, AMOLED black,
/// dynamic color styles, corners, blur, card style + animations, and the
/// navigation bar look. Persisted as one JSON blob.

enum ThemeModePref { system, light, dark }

enum CardStyle { tonal, elevated, glass, outlined }

enum BarStyle { glass, floating, solid }

enum NavAlign { left, center }

enum ActionPos { defaultFab, centerTab, hidden }

enum TabContent { iconLabel, icon, label }

enum LabelMode { always, selected }

enum LabelPos { right, bottom }

enum IndicatorShape { pill, underline, none }

enum SelectedTabStyle { translucent, tonal, solid }

enum BarBg { blur, solid, none }

/// The nine Material "Color style" palettes from the reference design.
class ColorStyle {
  final String id;
  final String name;
  final Color seed;

  /// Two extra chart/accent hues so palettes feel genuinely different.
  final Color alt1;
  final Color alt2;

  const ColorStyle(
    this.id,
    this.name,
    this.seed, {
    this.alt1 = const Color(0xFF00B8D9),
    this.alt2 = const Color(0xFFF59E0B),
  });

  const ColorStyle.withAlts(
    this.id,
    this.name,
    this.seed,
    this.alt1,
    this.alt2,
  );
}

class ColorStyles {
  static const all = <ColorStyle>[
    ColorStyle('monochrome', 'Monochrome', Color(0xFF9C9C9C)),
    ColorStyle('neutral', 'Neutral', Color(0xFF8E9AAF)),
    ColorStyle('tonal_spot', 'Tonal Spot', Color(0xFF4F6BF5)),
    ColorStyle('vibrant', 'Vibrant', Color(0xFF00B8D9)),
    ColorStyle('expressive', 'Expressive', Color(0xFFFF7A45)),
    ColorStyle('content', 'Content', Color(0xFF22C55E)),
    ColorStyle('fidelity', 'Fidelity', Color(0xFF3B82F6)),
    ColorStyle.withAlts('rainbow', 'Rainbow', Color(0xFF8B5CF6),
        Color(0xFFF43F5E), Color(0xFFF59E0B)),
    ColorStyle.withAlts('fruit_salad', 'Fruit Salad', Color(0xFF10B981),
        Color(0xFF14B8A6), Color(0xFFEF4444)),
  ];

  static ColorStyle byId(String? id) {
    for (final style in all) {
      if (style.id == id) return style;
    }
    return all[2]; // Tonal Spot default
  }
}

class AppearanceState {
  final ThemeModePref themeMode;
  final bool justBlack;
  final bool dynamicColor;
  final String colorStyleId;
  final double cornerRadius;
  final bool roundActionButton;
  final bool blurEnabled;
  final double blurSigma;
  final CardStyle cardStyle;
  final bool cardAnimations;

  // Navigation bar
  final BarStyle barStyle;
  final NavAlign navAlign;
  final ActionPos actionPos;
  final TabContent tabContent;
  final LabelMode labelMode;
  final LabelPos labelPos;
  final IndicatorShape indicatorShape;
  final SelectedTabStyle selectedTab;
  final BarBg barBg;
  final double barOpacity;
  final double navBlurSigma;
  final double barHeight;

  const AppearanceState({
    this.themeMode = ThemeModePref.system,
    this.justBlack = false,
    this.dynamicColor = true,
    this.colorStyleId = 'tonal_spot',
    this.cornerRadius = 24,
    this.roundActionButton = true,
    this.blurEnabled = true,
    this.blurSigma = 4,
    this.cardStyle = CardStyle.tonal,
    this.cardAnimations = true,
    this.barStyle = BarStyle.glass,
    this.navAlign = NavAlign.left,
    this.actionPos = ActionPos.defaultFab,
    this.tabContent = TabContent.iconLabel,
    this.labelMode = LabelMode.always,
    this.labelPos = LabelPos.right,
    this.indicatorShape = IndicatorShape.pill,
    this.selectedTab = SelectedTabStyle.translucent,
    this.barBg = BarBg.blur,
    this.barOpacity = 20,
    this.navBlurSigma = 4,
    this.barHeight = 60,
  });

  ColorStyle get colorStyle => ColorStyles.byId(colorStyleId);

  AppearanceState copyWith({
    ThemeModePref? themeMode,
    bool? justBlack,
    bool? dynamicColor,
    String? colorStyleId,
    double? cornerRadius,
    bool? roundActionButton,
    bool? blurEnabled,
    double? blurSigma,
    CardStyle? cardStyle,
    bool? cardAnimations,
    BarStyle? barStyle,
    NavAlign? navAlign,
    ActionPos? actionPos,
    TabContent? tabContent,
    LabelMode? labelMode,
    LabelPos? labelPos,
    IndicatorShape? indicatorShape,
    SelectedTabStyle? selectedTab,
    BarBg? barBg,
    double? barOpacity,
    double? navBlurSigma,
    double? barHeight,
  }) {
    return AppearanceState(
      themeMode: themeMode ?? this.themeMode,
      justBlack: justBlack ?? this.justBlack,
      dynamicColor: dynamicColor ?? this.dynamicColor,
      colorStyleId: colorStyleId ?? this.colorStyleId,
      cornerRadius: cornerRadius ?? this.cornerRadius,
      roundActionButton: roundActionButton ?? this.roundActionButton,
      blurEnabled: blurEnabled ?? this.blurEnabled,
      blurSigma: blurSigma ?? this.blurSigma,
      cardStyle: cardStyle ?? this.cardStyle,
      cardAnimations: cardAnimations ?? this.cardAnimations,
      barStyle: barStyle ?? this.barStyle,
      navAlign: navAlign ?? this.navAlign,
      actionPos: actionPos ?? this.actionPos,
      tabContent: tabContent ?? this.tabContent,
      labelMode: labelMode ?? this.labelMode,
      labelPos: labelPos ?? this.labelPos,
      indicatorShape: indicatorShape ?? this.indicatorShape,
      selectedTab: selectedTab ?? this.selectedTab,
      barBg: barBg ?? this.barBg,
      barOpacity: barOpacity ?? this.barOpacity,
      navBlurSigma: navBlurSigma ?? this.navBlurSigma,
      barHeight: barHeight ?? this.barHeight,
    );
  }

  Map<String, Object?> toJson() => {
        'themeMode': themeMode.name,
        'justBlack': justBlack,
        'dynamicColor': dynamicColor,
        'colorStyleId': colorStyleId,
        'cornerRadius': cornerRadius,
        'roundActionButton': roundActionButton,
        'blurEnabled': blurEnabled,
        'blurSigma': blurSigma,
        'cardStyle': cardStyle.name,
        'cardAnimations': cardAnimations,
        'barStyle': barStyle.name,
        'navAlign': navAlign.name,
        'actionPos': actionPos.name,
        'tabContent': tabContent.name,
        'labelMode': labelMode.name,
        'labelPos': labelPos.name,
        'indicatorShape': indicatorShape.name,
        'selectedTab': selectedTab.name,
        'barBg': barBg.name,
        'barOpacity': barOpacity,
        'navBlurSigma': navBlurSigma,
        'barHeight': barHeight,
      };

  static T _enum<T extends Enum>(List<T> values, Object? raw, T fallback) {
    for (final value in values) {
      if (value.name == raw) return value;
    }
    return fallback;
  }

  static double _num(Object? raw, double fallback) {
    if (raw is num) return raw.toDouble();
    return fallback;
  }

  factory AppearanceState.fromJson(Map<String, Object?>? json) {
    if (json == null) return const AppearanceState();
    const defaults = AppearanceState();
    return AppearanceState(
      themeMode: _enum(
          ThemeModePref.values, json['themeMode'], defaults.themeMode),
      justBlack: (json['justBlack'] as bool?) ?? defaults.justBlack,
      dynamicColor: (json['dynamicColor'] as bool?) ?? defaults.dynamicColor,
      colorStyleId: (json['colorStyleId'] as String?) ?? defaults.colorStyleId,
      cornerRadius: _num(json['cornerRadius'], defaults.cornerRadius),
      roundActionButton:
          (json['roundActionButton'] as bool?) ?? defaults.roundActionButton,
      blurEnabled: (json['blurEnabled'] as bool?) ?? defaults.blurEnabled,
      blurSigma: _num(json['blurSigma'], defaults.blurSigma),
      cardStyle: _enum(CardStyle.values, json['cardStyle'], defaults.cardStyle),
      cardAnimations:
          (json['cardAnimations'] as bool?) ?? defaults.cardAnimations,
      barStyle: _enum(BarStyle.values, json['barStyle'], defaults.barStyle),
      navAlign: _enum(NavAlign.values, json['navAlign'], defaults.navAlign),
      actionPos: _enum(ActionPos.values, json['actionPos'], defaults.actionPos),
      tabContent: _enum(TabContent.values, json['tabContent'], defaults.tabContent),
      labelMode: _enum(LabelMode.values, json['labelMode'], defaults.labelMode),
      labelPos: _enum(LabelPos.values, json['labelPos'], defaults.labelPos),
      indicatorShape: _enum(
          IndicatorShape.values, json['indicatorShape'], defaults.indicatorShape),
      selectedTab:
          _enum(SelectedTabStyle.values, json['selectedTab'], defaults.selectedTab),
      barBg: _enum(BarBg.values, json['barBg'], defaults.barBg),
      barOpacity: _num(json['barOpacity'], defaults.barOpacity),
      navBlurSigma: _num(json['navBlurSigma'], defaults.navBlurSigma),
      barHeight: _num(json['barHeight'], defaults.barHeight),
    );
  }
}

class AppearanceNotifier extends StateNotifier<AppearanceState> {
  AppearanceNotifier() : super(const AppearanceState()) {
    _load();
  }

  void _load() {
    final raw = PrefsService.instance.appearanceJson;
    if (raw != null) {
      state = AppearanceState.fromJson(PrefsService.decode(raw));
    }
  }

  Future<void> _save() => PrefsService.instance.setAppearanceJson(
        PrefsService.encode(state.toJson()),
      );

  Future<void> update(AppearanceState next) async {
    state = next;
    await _save();
  }

  /// Typed convenience setters.
  Future<void> setThemeMode(ThemeModePref mode) =>
      update(state.copyWith(themeMode: mode));
  Future<void> setJustBlack(bool value) =>
      update(state.copyWith(justBlack: value));
  Future<void> setDynamicColor(bool value) =>
      update(state.copyWith(dynamicColor: value));
  Future<void> setColorStyle(String id) =>
      update(state.copyWith(colorStyleId: id));
  Future<void> setCornerRadius(double value) =>
      update(state.copyWith(cornerRadius: value));
  Future<void> setRoundActionButton(bool value) =>
      update(state.copyWith(roundActionButton: value));
  Future<void> setBlurEnabled(bool value) =>
      update(state.copyWith(blurEnabled: value));
  Future<void> setBlurSigma(double value) =>
      update(state.copyWith(blurSigma: value));
  Future<void> setCardStyle(CardStyle value) =>
      update(state.copyWith(cardStyle: value));
  Future<void> setCardAnimations(bool value) =>
      update(state.copyWith(cardAnimations: value));
  Future<void> setBarStyle(BarStyle value) =>
      update(state.copyWith(barStyle: value));
  Future<void> setNavAlign(NavAlign value) =>
      update(state.copyWith(navAlign: value));
  Future<void> setActionPos(ActionPos value) =>
      update(state.copyWith(actionPos: value));
  Future<void> setTabContent(TabContent value) =>
      update(state.copyWith(tabContent: value));
  Future<void> setLabelMode(LabelMode value) =>
      update(state.copyWith(labelMode: value));
  Future<void> setLabelPos(LabelPos value) =>
      update(state.copyWith(labelPos: value));
  Future<void> setIndicatorShape(IndicatorShape value) =>
      update(state.copyWith(indicatorShape: value));
  Future<void> setSelectedTab(SelectedTabStyle value) =>
      update(state.copyWith(selectedTab: value));
  Future<void> setBarBg(BarBg value) => update(state.copyWith(barBg: value));
  Future<void> setBarOpacity(double value) =>
      update(state.copyWith(barOpacity: value));
  Future<void> setNavBlurSigma(double value) =>
      update(state.copyWith(navBlurSigma: value));
  Future<void> setBarHeight(double value) =>
      update(state.copyWith(barHeight: value));

  /// Restores the Paisa-style defaults.
  Future<void> resetAppearance() => update(const AppearanceState());
}

final appearanceProvider =
    StateNotifierProvider<AppearanceNotifier, AppearanceState>(
  (ref) => AppearanceNotifier(),
);
