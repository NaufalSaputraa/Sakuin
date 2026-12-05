# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Users

Indonesian individuals and young professionals managing daily cash and multi-e-wallet spending (GoPay, OVO, DANA, ShopeePay) on Android smartphones, who want fast, private, zero-account expense tracking without spreadsheets or cloud logins.

## Product Purpose

Sakuin (索引, pocket index) is a local-first Indonesian personal finance tracker that captures everyday transactions in seconds via natural Indonesian text, voice, receipt OCR, or banking notification interception, while keeping Physical cash and Digital sub-wallets synchronized in one offline ledger.

## Positioning

Unlike cloud-dependent finance apps that require bank linking or accounts, Sakuin runs 100% on-device using Drift SQLite, supports Indonesian currency shorthand (`25rb`, `1.5jt`, `500k`) and e-wallet sub-wallets natively, and parses transactions offline via a 3-tier pipeline (on-device LiteRT Gemma 4, Naive Bayes fallback, and Indonesian regex).

## Operating Context

- **Quick Capture**: Sticky smart input bar above navigation, manual numpad entry, voice-to-transaction, camera/gallery receipt OCR, and Android Share Intent from banking/e-wallet apps.
- **Dual-Wallet Ledger**: Two root wallets created on first launch (`Physical` cash + `Digital` root containing GoPay, OVO, DANA, ShopeePay, and custom sub-wallets); transfers record paired debit and credit entries.
- **Mutation Inbox**: Persistent queue (`PendingMutations`) intercepting incoming banking/e-wallet notifications for 1-tap `Record`, `Edit`, or `Dismiss`.
- **Financial Oversight**: Monthly budget progress with 80% and 100% threshold alerts, Financial Health Score & Daily Burn Rate, 6-month cashflow analytics, 7-day activity heatmap, saving goals (`Goals`), debts/receivables (`Debts`) with partial installments, recurring bills (`Subscriptions`), and auto-categorization (`Smart Rules`).

## Capabilities and Constraints

- **Framework & Stack**: Flutter (`sdk: ^3.8.0`), Riverpod (`flutter_riverpod: ^3.4.2`), Drift v6 SQLite (`drift: ^2.24.2`), GoRouter (`go_router: ^17.5.0`), `easy_localization` (English primary, Indonesian secondary).
- **Privacy & Security**: Zero cloud accounts, zero telemetry; optional 6-digit SHA-256 PIN (`FlutterSecureStorage`) + biometric unlock (`local_auth`) with auto-lock after 5 seconds in background; persistent global privacy mask (`hideBalanceProvider`).
- **Currency**: Locked to Indonesian Rupiah (`Rp 50.000`, dot thousand separator, no decimals).
- **Platform Target**: Android (`FlutterFragmentActivity` for biometrics), Material 3 adaptive surfaces.

## Brand Commitments

- **Name**: Sakuin (索引).
- **Theme Support**: Both Light and Dark modes supported and actively maintained.
- **Tone**: Calm, exact, tactile Indonesian/English interface copy without hype, exclamation marks, or fabricated claims.

## Evidence on Hand

- Implemented Flutter codebase under `d:\Coding\Sakuin\lib\` (17 feature modules, Drift DB v6, 90/90 passing tests in prior session).
- Localization files at `d:\Coding\Sakuin\assets\translations\en.json` and `id.json`.
- **Absences**: No real user testimonials, no cloud analytics benchmarks, and no live production telemetry. All Rupiah figures and transaction entries shown in design comps are illustrative Indonesian sample data.

## Product Principles

1. **Speed of Capture Over Form Friction**: Logging a coffee or ride-hailing trip must take one natural phrase, voice clip, or tap.
2. **Local Sovereignty**: Financial records never leave the device unless explicitly exported by the user.
3. **Dual-Wallet Clarity**: Physical cash and Digital e-wallets remain distinct yet unified in total net worth.
4. **Honest Signals**: Health scores, burn rates, and budget alerts reflect actual recorded ledger math, never decorative deltas.
5. **Accessible Legibility**: Tabular Rupiah figures and WCAG AA contrast hold across both Light and Dark themes.
