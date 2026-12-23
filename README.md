# 🏏 Cricket Scorer Pro

A complete, offline-first cricket scoring app for Android — ball-by-ball scoring,
toss, scorecards, stats and deep Material You customization. Built with Flutter.

## Features

- **Ball-by-ball scoring** — runs (0–6), wides, no-balls, byes, leg-byes, all
  wicket types, run-outs with completed runs, instant undo, this-over strip,
  CRR/RRR, innings break with target, results with trophy + share.
- **Coin toss** — animated flip, caller chooses heads/tails, winner picks bat/bowl.
- **Home** — calendar picker card (day-wise played/won/lost with trophy & loss
  visuals), live/recent match, Runs/Wickets/Matches insight tiles with sliding
  panels, Top batters/bowlers with corner expand buttons, team panel, and
  colorized analytics bars (match-wise and date-wise).
- **Matches / Teams / Stats** — search, filters, month grouping, "load more"
  pagination (no infinite scroll), squad management by role, player profiles,
  career leaderboards, best scores/spells, team standings.
- **Full customization** — 9 color styles (Monochrome…Fruit Salad), System/Light/Dark
  + Just black AMOLED, dynamic color, corners slider (sharp→extra round), blur
  effects with sigma control, card styles (tonal/elevated/blur glass/outlined) +
  card animations, and a completely stylable navigation bar (Liquid glass style,
  alignment, action button position, tab content/labels, indicator shape,
  selected tab, background, opacity, height).
- **Sample data** — one tap loads a demo season; an "Exit sample data" banner
  stays at the top until removed.
- **Extras (Pro)** — a locked premium area behind a long-press lock + license
  code.
- **What's new** — update catalog with Material "(New)" badges and fixes list.

## Privacy

100% offline. No internet permission, no accounts, no tracking — everything
lives in a local SQLite database.

## Build

```bash
flutter pub get
flutter test
flutter build apk --release
```

Every push builds `app-release.apk` via GitHub Actions (`.github/workflows/build-apk.yml`).
Fonts are bundled locally (Poppins, OFL) so the build needs no font downloads.

## Tech

Flutter + Riverpod (manual StateNotifiers), SQLite (sqflite), go_router,
custom Material You theming. No code generation anywhere — everything is
hand-written and CI-friendly.
