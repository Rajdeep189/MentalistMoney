# Vaulta — 100% offline banking simulator

**Vaulta** is a Flutter (Dart) Android demo banking simulator with a premium
fintech UI (dark glassmorphism + light analytics screens). Everything runs
**100% offline** on-device: local SQLite (sqflite) + SharedPreferences —
**zero cloud servers, zero external banking APIs, zero hardcoded demo data**.
The app starts clean after onboarding with exactly the name, accounts and
balances you enter yourself.

## Highlights

- **4 live-switchable themes** (persisted): Vaulta Midnight Glass (dark default,
  frosted `BackdropFilter` surfaces + radiant mesh gradient), Pure Minimalist
  Light, AMOLED Obsidian, and a Custom Accent Studio
  (Cobalt / Emerald / Coral / Gold / Violet).
- **Real local banking flows**: onboarding → home dashboard → virtual cards with
  freeze/PIN/limits → transfers between accounts or beneficiaries → receipts
  with QR + Code128 UTR barcode → insights with spending arcs → debts/EMIs,
  invoices with PDF export, FD/RD deposits, savings boxes.
- **Typography**: Plus Jakarta Sans (UI) + JetBrains Mono (card numbers, UTR,
  invoice IDs) with tabular figures — both font families are **bundled** in
  `google_fonts/` so rendering works fully offline.
- **Multi-currency**: ₹ INR (`en_IN` lakh/crore grouping) by default, with
  instant switch to USD $, EUR €, GBP £, NGN ₦ in Settings.
- **Zero code generation**: manual models, manual SQLite mappers, manual
  Riverpod StateNotifiers — `flutter pub get && flutter build apk` just works.
- **Security**: optional 4-digit PIN app lock (iterative FNV hash, demo-grade)
  + biometric unlock via `local_auth`.

## Feature-first structure

```
lib/
├── core/
│   ├── constants/   # category taxonomy
│   ├── database/    # DbHelper (8-table SQLite), PrefsService
│   ├── router/      # go_router graph (shell + branches)
│   ├── services/    # local notifications, PDF builders
│   ├── theme/       # app_themes, theme_controller, mesh_background
│   ├── utils/       # currency_formatter, id_generator, haptics
│   └── widgets/     # glass cards, progress rings, dot matrix, shell…
├── models/          # 8 manual models with SQLite mappers
├── providers/       # manual Riverpod StateNotifierProviders
└── features/        # onboarding, auth, home, cards, debts, invoices,
                     # transfer, receipt, insights, sandbox, settings
```

## Build

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release --split-per-abi
```

Or use the bundled GitHub Actions workflow
(`.github/workflows/build-apk.yml`) which analyzes, tests and uploads the APK
artifacts on every push.

## Sandbox

The **Sandbox** screen (More → Sandbox & demo tools) offers one-tap generators
for sample transactions, savings boxes, debts, invoices, deposits and
beneficiaries — entirely opt-in, and everything can be erased from
Settings → *Erase all data*.
