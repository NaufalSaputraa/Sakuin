<div align="center">

# ⛩️ Sakuin (索引)
### *Next-Gen Local-First Personal Finance Tracker with Dual-Wallet Hierarchy, Selective Liquid Glass UI & Multi-Model AI*

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![Riverpod](https://img.shields.io/badge/Riverpod-2.x-blueviolet?style=for-the-badge)](https://riverpod.dev)
[![Drift](https://img.shields.io/badge/Drift-ORM-00B4D8?style=for-the-badge)](https://drift.simonbinder.eu)
[![License](https://img.shields.io/badge/License-MIT-success?style=for-the-badge)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS-lightgrey?style=for-the-badge)](#)

<p align="center">
  <a href="#-screenshots">Screenshots</a> •
  <a href="#-key-features">Features</a> •
  <a href="#-architecture-system">Architecture</a> •
  <a href="#-smart-input--ai-engine">AI Engine</a> •
  <a href="#-quick-start">Quick Start</a> •
  <a href="#-documentation">Documentation</a>
</p>

</div>

---

## 💡 What is Sakuin?

**Sakuin (索引)** is a fast, tactile, privacy-first personal finance application tailored for Indonesian financial ecosystems. Built with **Flutter**, **Drift (SQLite)**, and **Riverpod 2.x**, Sakuin pairs a structured **Dual-Wallet Hierarchy** (`Physical` + `Digital` sub-wallets) with an **Offline-First 3-Tier Smart Capture Pipeline** and a **Dual-Mode AI Assistant** (On-device **Gemma 4** or **BYOK Cloud** across Gemini, OpenAI, Anthropic, and OpenRouter).

> 🔒 **Local-First & Private by Default**: All financial records live strictly in your on-device SQLite database. Cloud AI is strictly opt-in via your own encrypted API key (`flutter_secure_storage`).

---

## 📱 Screenshots

Captured directly on **Android 14 (`Pixel_8_API_34`)** via ARTEMIS:

### Core Ledger & Tactile Capture
<table>
  <tr>
    <td align="center" width="33%">
      <img src="docs/screenshots/home_light.jpg" width="230" alt="Sakuin Home Light Mode" /><br />
      <sub><b>Home — Light Mode</b><br/>Cobalt Hero Card, Sakuin Index Notch & Floating Liquid Glass</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/home_dark.jpg" width="230" alt="Sakuin Home Dark Mode" /><br />
      <sub><b>Home — Dark Mode</b><br/>Obsidian Slate Canvas & Deep Cobalt Midnight</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/quick_entry_dark.jpg" width="230" alt="Sakuin Quick Entry Numpad" /><br />
      <sub><b>Quick Entry — Zero-Jump Numpad</b><br/>Inline Calculator (<code>000</code>, <code>+ - × ÷</code>) & Smart Text</sub>
    </td>
  </tr>
</table>

### Insights & Multi-Model AI
<table>
  <tr>
    <td align="center" width="33%">
      <img src="docs/screenshots/analytics_light.jpg" width="230" alt="Sakuin Analytics Screen" /><br />
      <sub><b>Analytics & Health Score</b><br/>Runway Projection, Burn Rate & Slice Drill-Down</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/ai_chat_light.jpg" width="230" alt="Sakuin AI Chat Assistant" /><br />
      <sub><b>Sakuin AI Assistant</b><br/>Natural Expense Logging & Financial Q&A</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/ai_byok_cloud.jpg" width="230" alt="Sakuin AI Engine and BYOK Config" /><br />
      <sub><b>Dual AI Engine & BYOK</b><br/>Offline Gemma 4 or Cloud (Gemini, OpenAI, Claude)</sub>
    </td>
  </tr>
</table>

<details>
<summary><b>🧾 More Screenshots (Transactions & Search)</b></summary>
<br/>
<p align="center">
  <img src="docs/screenshots/transactions_light.jpg" width="230" alt="All Transactions and Search" /><br/>
  <sub><b>All Transactions & Smart Search</b> — Instant search, type/wallet filters & net cashflow summary</sub>
</p>
</details>

---

## ✨ Key Features

<table>
  <tr>
    <td width="50%">
      <h3>💳 Dual-Wallet Architecture</h3>
      <ul>
        <li><b>Physical vs Digital Hierarchy</b>: Track cash on hand alongside sub-wallets for <i>GoPay, OVO, DANA, ShopeePay, Bank BCA</i>, plus custom wallets.</li>
        <li><b>Sakuin Index Notch</b>: Live proportional ratio bar comparing Physical vs Digital liquidity at a glance.</li>
        <li><b>Atomic Transfers</b>: Double-entry debit/credit transactions between any wallets.</li>
      </ul>
    </td>
    <td width="50%">
      <h3>🤖 Dual-Mode AI (Local + BYOK)</h3>
      <ul>
        <li><b>On-Device Offline AI</b>: Run <b>Gemma 4 E2B / E4B</b> locally with zero internet or API fees.</li>
        <li><b>BYOK Cloud Multi-Provider</b>: Plug in your own API key for <b>Google Gemini</b> (<code>gemini-3.8-flash</code>, <code>gemini-4-argon</code>, <code>gemini-4-neon</code>), <b>OpenAI</b>, <b>Anthropic Claude</b>, <b>OpenRouter</b>, or custom OpenAI-compatible endpoints.</li>
        <li><b>Encrypted Key Storage</b>: Keys stay on-device via <code>flutter_secure_storage</code> with live <code>GET /models</code> refresh.</li>
      </ul>
    </td>
  </tr>
  <tr>
    <td width="50%">
      <h3>⚡ Smart Capture & Tactile Numpad</h3>
      <ul>
        <li><b>Floating Liquid Glass Capsule</b>: Natural text, receipt OCR scan, voice input, and <code>+</code> numpad trigger in one capsule.</li>
        <li><b>Zero-Jump Quick Entry</b>: Switch seamlessly between inline arithmetic numpad (<code>000</code>, <code>+ - × ÷</code>) and Smart Text parsing.</li>
        <li><b>Indonesian Shorthands</b>: Parses <code>"kopi 25rb gopay"</code>, <code>"1.5jt gaji bca"</code>, <code>"ceban parkir"</code>.</li>
      </ul>
    </td>
    <td width="50%">
      <h3>📊 Analytics, Mutations & Security</h3>
      <ul>
        <li><b>Financial Health & Runway</b>: Burn rate, monthly budget pace marker, and interactive category drill-down sheets.</li>
        <li><b>Mutation Inbox</b>: Auto-detects incoming bank & e-wallet notifications for one-tap logging.</li>
        <li><b>Goals, Debts & PIN Lock</b>: Sinking funds, debt tracking, tactile glass PIN keypad, and EN/ID localization.</li>
      </ul>
    </td>
  </tr>
</table>

---

## 🏛️ Architecture System

Sakuin strictly follows **Clean Architecture** with a **Feature-Driven** layout, abstract repository interfaces, Riverpod 2.x `Notifier` / `AsyncNotifier` state management, and Drift DAOs.

```mermaid
graph TD
    subgraph UI ["Presentation Layer (Flutter)"]
        V[Screens & Tactile Widgets]
        P[Riverpod 2.x Notifiers / AsyncNotifiers]
    end

    subgraph Domain ["Domain Layer (Pure Dart)"]
        UC[Evaluators & Domain Logic]
        M[Domain Models / Entities]
        IR[Abstract Repository Interfaces]
    end

    subgraph Data ["Data & Services Layer"]
        R[Repositories]
        DAO[Drift DAOs]
        DB[(Local SQLite Database)]
        ML[ML / OCR / BYOK & Gemma AI]
    end

    V -->|watches / reads| P
    P -->|interacts with| UC
    UC -->|depends on| IR
    R -.->|implements| IR
    R -->|queries| DAO
    DAO -->|reads/writes| DB
    P -->|calls| ML
```

<details>
<summary><b>📂 Detailed Directory Structure</b></summary>

```text
lib/
├── core/
│   ├── constants/             # App tokens, default Indonesian categories
│   ├── database/              # Drift DB schema, tables, migrations & DAOs
│   ├── providers/             # Navigation dock clearance, privacy & user profile
│   ├── routing/               # GoRouter configuration & shell tabs
│   ├── theme/                 # V2-B ThemeExtension, Cobalt Hero & WCAG AA palettes
│   ├── utils/                 # RupiahFormatter, Result<T, E>, extensions
│   └── widgets/               # SakuinGlassContainer, SakuinPressScale, IndexNotch, MoneyText
├── features/
│   ├── analytics/             # Financial Health Score, Runway & category drill-down
│   ├── budget/                # Monthly budget limits & pace tracking
│   ├── categories/            # Category management & icons
│   ├── chat/                  # Sakuin AI Assistant (Local Gemma 4 + BYOK Cloud)
│   ├── debts/                 # Receivable & payable debt tracker
│   ├── goals/                 # Saving goals & sinking funds
│   ├── home/                  # Cobalt Hero Card, Quick Hub, Smart Input & Floating Dock
│   ├── mutations/             # Auto-detected bank/e-wallet mutation inbox
│   ├── onboarding/            # Initial balance, custom wallets & budget wizard
│   ├── security/              # Tactile Liquid Glass PIN Lock
│   ├── settings/              # Theme Mode, EN/ID language, AI Engine & BYOK Config
│   ├── smart_rules/           # Merchant auto-categorization rules
│   ├── subscriptions/         # Recurring bills & reminders
│   ├── transactions/          # Quick Entry Numpad, Search, Filter & CRUD
│   └── wallets/               # Physical / Digital wallet hierarchy
├── services/
│   ├── llm/                   # On-device Gemma 4 repository & ByokChatService
│   ├── ml/                    # Indonesian Regex, Naive Bayes & TextParserService
│   ├── notifications/         # Budget alerts, reminders & mutation listener
│   ├── ocr/                   # ML Kit receipt scanning pipeline
│   ├── shortcuts/             # Native Quick Action shortcuts
│   └── widgets/               # Android Home Widget update service
└── main.dart
```
</details>

---

## 🧠 Smart Input & AI Engine

Sakuin processes natural language input through a local-first fallback chain, and routes conversational Q&A / multi-item logging to either **Gemma 4 (Offline)** or your chosen **BYOK Cloud** model:

```text
[ User Input Text ]
        │
        ▼
┌─────────────────────────────────┐
│ Level 1: Indonesian Regex Engine│ ──► Instant match ("25rb", "1.5jt", "goceng")
└─────────────────────────────────┘
        │ Fallback
        ▼
┌─────────────────────────────────┐
│ Level 2: Naive Bayes Classifier │ ──► Predicts category from past history
└─────────────────────────────────┘
        │ Fallback
        ▼
┌─────────────────────────────────┐
│ Level 3: Dual AI Engine         │ ──► Local Gemma 4 E2B/E4B OR BYOK Cloud
└─────────────────────────────────┘
```

---

## 🚀 Quick Start

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (`>= 3.3.0`)
- [Dart SDK](https://dart.dev/get-dart) (`>= 3.3.0`)
- Android Studio / VS Code with Flutter extension

### 1. Clone & Install Dependencies
```bash
git clone https://github.com/NaufalSaputraa/Sakuin.git
cd Sakuin
flutter pub get
```

### 2. Generate Drift Database Code
```bash
dart run build_runner build --delete-conflicting-outputs
```

### 3. Run the App
```bash
flutter run
```

### 4. Run Test Suite & Analyzer
```bash
flutter analyze
flutter test
```

---

## 📖 Documentation

Comprehensive architecture, design specifications, and security practices live in [`/docs`](docs/):

| Document | Description |
| :--- | :--- |
| 📐 [**Architecture Guide**](docs/ARCHITECTURE.md) | Clean Architecture, DAO pattern, and Riverpod 2.x lifecycle rules |
| 📋 [**Product Requirements (PRD)**](docs/PRD.md) | Feature matrix, user personas, and Indonesian fintech context |
| 🎨 [**Design System**](docs/DESIGN.md) | V2-B & Cobalt Hero tokens, Selective Liquid Glass, and WCAG AA specs |
| 🗺️ [**UI/UX Implementation Plan**](docs/ui-ux-implementation-plan.md) | Phased redesign & BYOK rollout blueprint |
| 🛡️ [**Security & Privacy**](docs/SECURITY.md) | Local SQLite storage, encrypted BYOK keys, and data validation |
| 🧪 [**Testing Strategy**](docs/TESTING.md) | Unit tests, widget tests, DAO tests, and ARTEMIS visual QA |
| 🚀 [**Deployment Guide**](docs/DEPLOYMENT.md) | Release signing, Proguard rules, and CI/CD instructions |

---

## 🤝 Contributing

Contributions, issues, and feature requests are welcome!
Feel free to check the [issues page](https://github.com/NaufalSaputraa/Sakuin/issues).

---

## 📄 License

Distributed under the MIT License. See `LICENSE` for more information.

<div align="center">
  <sub>Built with ❤️ for Indonesian personal finance management.</sub>
</div>
