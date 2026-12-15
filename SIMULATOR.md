# Aura offline banking simulator — foundation

The Android entry point now launches a **demo-only**, local simulator, not a real bank. It has no network integration, backend, real payments, authentication service, exchange rates or cloud synchronization. Do not enter real banking credentials. The previous MoneyMan implementation remains in the repository for reference; it is not the simulator's entry point.

## Included

- Dashboard with an empty local account list and Settings for four styles, six accents, bank name and display currency. Settings persist locally. Account balances retain their own currency: changing a display preference does not perform currency conversion.
- A separate `aura_simulator.db` SQLite database with accounts, transactions, cards, beneficiaries, FD/RD deposits and loans. `DbHelper` provides awaited insert, update, delete and query operations; foreign keys are enforced. Store money as integer minor units and timestamps as ISO 8601 strings. Use a SQLite transaction for future multi-row operations such as transfers.
- Handwritten model mapping, a Riverpod account notifier, preferences, formatter, and theme primitives. The other banking features, creation flows, onboarding and authentication are intentionally not implemented in this foundation.
- Fonts are bundled with the existing application; no runtime font fetching is used. No code generation is required.

## Development

Install Flutter stable with Dart 3.10 or later and the Android SDK, then run `flutter pub get`, `flutter analyze`, `flutter test`, and `flutter build apk --release`. The repository's existing release configuration uses a debug signing key; configure your own signing before distributing an APK. Back up the local database yourself; uninstalling the app removes its data.

## Onboarding and dashboard

New installations start with user-defined setup and a primary savings account. The optional launch MPIN uses a salted verifier in local preferences, not hardware-backed secure storage; a four-digit PIN is weak and must not protect real secrets. Biometrics use Android's enrolled biometrics when available and otherwise fall back to the PIN. There is currently no PIN recovery or rate limiting; keep the demo disposable and do not use a real banking PIN. The lock applies on app launch, not when returning from background.

The account editor and simulated debit/credit and same-currency self-transfer flows persist to SQLite. Balance adjustments and transfers are atomic with their ledger entries. Monthly cashflow includes only accounts in the currently selected display currency; no exchange rates or conversion are implied. Hiding the DEMO badge does not change the app's simulated nature. Scan & Pay currently accepts manual simulation only (no QR scanner). Card creation, FD/RD and loan creation, full analytics, statement export and dedicated bill workflows are not implemented yet; their screens identify these limitations.

## Transfers, QR and incoming-credit simulator

The transfer hub supports demo UPI/mobile, IMPS/NEFT/RTGS, and own-account transfers; entries and beneficiary contacts live in SQLite. All money changes and corresponding transaction rows commit in one SQLite transaction. Self transfers create matching debit and credit rows. The confirmation and MPIN gates run before writes; the optional sandbox overdraft control permits negative demo balances only when enabled. UPI IDs, bank details, transaction references, and incoming sender information are fictional local data and are never submitted to a payment rail.

My QR creates a UPI-format payload and can share the generated QR PNG. The scanner screen is intentionally simulated and offers contact selection or manual UPI entry rather than opening a camera. Incoming-credit simulation updates the balance immediately after confirmation and then shows or schedules a local Android notification for the selected delay; Android notification permission and exact-alarm availability may affect delivery. Receipt sharing exports a PDF through the system share sheet. None of these features represents a real payment or bank receipt.

## Virtual cards

Virtual cards are fictional local records. Card numbers and CVVs are generated for display only and never connect to a payment network. SQLite v3 adds card design, limits, freeze state, credit limit/due, and PIN settings while preserving earlier cards through migration. The simulator keeps card number, CVV and card PIN in local SQLite to support reveal and editing controls; do not enter real card credentials. Credit-card bill payment is an atomic local debit plus card-due reset and is blocked when frozen, on insufficient balance, or for currency mismatch. Spending limits and international usage are stored as demo controls; no terminal enforces them.
