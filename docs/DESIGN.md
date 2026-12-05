# Sakuin (索引) — Design & UI/UX Specification

> **V2-B Indigo Ink & Vermilion Seal** — A calm, tactile Indonesian personal finance ledger on warm paper (`#F7F6F2`) and obsidian ink (`#0E1117`), paired with deep Indigo Ink hero surfaces (`#1A2B49`), Vermilion Seal accents (`#C83E24`), and Selective Liquid Glass floating controls.

---

## 1. Visual Direction & Design Read

> **Design Read**: Reading this as: Indonesian personal finance Operate mobile app for daily expense capture and dual-wallet tracking, in a V2-B Indigo Ink & Vermilion Seal + Selective Liquid Glass visual language, dial **ENERGY 2 / RHYTHM 2 / MOTION 2**.

| Dimension | Decision | One-Line Rationale (R-31) |
|---|---|---|
| **Product Character** | Calm, exact, tactile | Financial ledgers demand clarity and trust over noisy visual spectacle. |
| **World** | Pocket archival index (*Sakuin* / 索引) + optical glass lens | Warm paper and crisp indigo ink keep numbers readable, while a floating glass lens handles instant input. |
| **Primary Accent** | Indigo Ink (`#1A2B49` Light / `#7AB8FF` Dark) + Vermilion Seal (`#C83E24`) | Replaces generic AI violet with an authoritative archival ink-and-seal palette that stays comfortable in both light and dark modes. |
| **Signature Motif** | **Sakuin Index Notch** (`FISIK · DIGITAL` proportional ratio bar) + **Hero Indigo Card** | Makes the dual-wallet architecture immediately scannable at the top of the ledger without extra cards. |
| **Liquid Glass Policy** | **Selective Liquid Glass** (max 1–2 floating elements per screen, R-10) | Keeps glass as an optical foreground layer for capture & navigation while ledger cards stay solid matte for razor-sharp WCAG AA contrast. |
| **Typography** | `Poppins` (headings/display 600) + `Inter` (UI/body 400/500/600) + `IBM Plex Mono` / `Liberation Mono` (`11–12px`) | Geometric-humanist pairing with `tabular-nums` (`tnum`) aligns Rupiah columns cleanly; mono is reserved strictly for index metadata. |

---

## 2. Color Palette & Variable Tokens

Defined in FigCraft Variable Collection `Theme` with `Light` and `Dark` modes. Every text/surface pairing meets **WCAG AA** (`>= 4.5:1` normal text, `>= 3:1` large text & UI borders).

### 2.1 Surface, Text, Accent & Semantic Tokens

| Variable Name | Light Mode | Dark Mode | Purpose & Contrast Note |
|---|---|---|---|
| `bg/canvas` | `#F7F6F2` | `#0E1117` | Main scaffold background (Warm Paper / Deep Ink Obsidian) |
| `bg/surface` | `#FFFFFF` | `#151A23` | Primary cards, ledger sheets, grouped settings |
| `bg/subtle` | `#ECE9E1` | `#202735` | Recessed chips, progress tracks, secondary buttons |
| `bg/elevated` | `#FAF9F5` | `#1B2230` | Nested surfaces and active list rows |
| `hero/surface` | `#1746D6` | `#142654` | Balance Hero card (Tema A Cobalt Royal Blue gradient `#1E50E8→#133CC0` Light / `#19306A→#101E42` Dark) |
| `hero/sparkline` | `#93C5FD` | `#7AB8FF` | Luminous sky highlight inside Balance Hero |
| `border/hairline` | `#14182014` | `#EEF2F614` | 1px subtle 8% hairline borders |
| `border/strong` | `#14182026` | `#EEF2F626` | Input borders and focused hairlines |
| `text/primary` | `#141820` | `#EEF2F6` | Primary ink & Rupiah figures (`16:1+` contrast) |
| `text/secondary` | `#4D5564` | `#A9B3C4` | Descriptions, subtitles (`7.4:1+` Light / `7.8:1+` Dark) |
| `text/muted` | `#646E7E` | `#8490A3` | Timestamps, meta, inactive icons (`5.0:1+`) |
| `accent/primary` | `#1A2B49` | `#7AB8FF` | Indigo Ink (Light) / Luminous Sky Ink (Dark) |
| `accent/onPrimary` | `#FFFFFF` | `#0B1526` | High-contrast label on primary accent |
| `accent/container` | `#E4EAF4` | `#1D2C44` | Active tab capsule, chip tint |
| `accent/onContainer` | `#1A2B49` | `#B8D8FF` | Label inside accent container |
| `seal/primary` | `#C83E24` | `#EEF2F6` | Vermilion Seal accent (Light) / Crisp Ink highlight (Dark) |
| `semantic/income` | `#157A4B` | `#56C291` | Income amounts (`+Rp`) & positive deltas |
| `semantic/incomeBg` | `#E4F4EC` | `#13261E` | Income badge tint |
| `semantic/expense` | `#B93228` | `#EE6E67` | Expense amounts & over-budget alerts (always Red) |
| `semantic/expenseBg` | `#FBEAE8` | `#2B1818` | Expense badge tint |
| `semantic/warning` | `#A65E08` | `#E5B052` | 80% budget threshold & upcoming due bills |
| `semantic/warningBg` | `#FDF3E3` | `#282013` | Warning badge tint |
| `cat/food` | `#B8321A` | `#F07256` | Category: Makan & Minum (`>= 5.0:1` on `cat/foodBg`) |
| `cat/foodBg` | `#FBEAE6` | `#2E1C18` | Category tint: Makan & Minum |
| `cat/trans` | `#1A2B49` | `#7AB8FF` | Category: Transportasi |
| `cat/util` | `#A65E08` | `#E5B052` | Category: Tagihan & Utilitas |
| `glass/fill` | `#FFFFFF8C` | `#151A239E` | Liquid Glass translucent body (~55–62% alpha) |
| `glass/stroke` | `#FFFFFFD9` | `#EEF2F62E` | Specular rim hairline (inside 1px) |
| `glass/pillActive` | `#1A2B491F` | `#7AB8FF26` | Active indicator pill inside glass dock |

---

## 3. Selective Liquid Glass Specification

Liquid Glass is treated as an **optical foreground lens**, never as wallpaper.

### 3.1 Dose Cap & Hierarchy Rules (R-10)
1. **Maximum 1–2 Liquid Glass elements per screen**:
   - **Home**: (1) Floating Smart Capture Capsule + (2) Floating 4-Tab Nav Dock.
   - **Transactions / Analytics / Chat**: (1) Floating 4-Tab Nav Dock (+ Floating Chat Input on Chat).
   - **Smart Entry Sheet**: (1) Sheet Glass Handle Rim.
   - **PIN Lock Screen**: (1) Tactile Circular Glass Keypad Group.
2. **Content cards NEVER use glass**: Balance Hero, Transactions, Wallets, Analytics charts, Goals, Debts, and Settings stay solid matte (`bg/surface`) with 1px `border/hairline` so Rupiah numbers remain effortless to scan.
3. **Must float over real content**: Glass capsules sit above scrollable ledger content (`y=696` and `y=768` on `390×844`) so edge refraction visibly bends underlying rows.

### 3.2 Native FigCraft `glass` Parameters

| Property | Light Mode | Dark Mode | Visual Role |
|---|---|---|---|
| `fill` | `glass/fill` (`#FFFFFF8C`) | `glass/fill` (`#1B212A99`) | Translucent crystal body |
| `stroke` | `glass/stroke` (`#FFFFFFD9`), 1px inside | `glass/stroke` (`#FFFFFF2E`), 1px inside | Specular top-left edge highlight |
| `refraction` | `0.65` | `0.72` | Edge optical bending |
| `depth` | `14` | `16` | Perceived lens thickness |
| `dispersion` | `0.22` | `0.28` | Subtle chromatic edge split |
| `frost` | `10` | `12` | Frosted diffusion keeping text legible |
| `lightAngle` | `-45` | `-45` | Top-left studio light source |
| `lightIntensity` | `0.78` | `0.68` | Rim highlight brightness |
| `splay` | `0.14` | `0.16` | Soft light spread |
| `dropShadow` | `offset [0,8]`, `radius 24`, `#14171A14` | `offset [0,10]`, `radius 28`, `#0000005C` | Clean separation above ledger |

### 3.3 Flutter Implementation Pattern

```dart
// Selective Liquid Glass container for Smart Capture Capsule & Floating Nav Dock
ClipRRect(
  borderRadius: BorderRadius.circular(28),
  child: BackdropFilter(
    filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
    child: Container(
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0x991B212A)
            : const Color(0x8CFFFFFF),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: isDark
              ? const Color(0x2EFFFFFF)
              : const Color(0xD9FFFFFF),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? const Color(0x5C000000)
                : const Color(0x1414171A),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    ),
  ),
)
```

---

## 4. Typography & Indonesian Financial Formatting

- **Display & Headings**: `Poppins` (weights `600`, `700`) for Balance Hero, screen titles, and section headers.
- **Interface & Figures**: `Inter` (weights `400`, `500`, `600`) for ledger rows, chips, buttons, and body copy.
- **Technical Micro-Meta**: `IBM Plex Mono` (`Liberation Mono` in FigCraft) strictly at `11px–12px` for timestamps, index codes (`FISIK · DIGITAL 4`), and notification source IDs.
- **Tabular Figures (`tnum`)**: Mandatory on every balance, transaction amount, budget delta, and chart label.
- **Currency Format**: `Rp 14.850.000` (dot thousand separator, no decimals, consistent across all screens).
- **Copywriting Rules**: Sentence case everywhere, zero exclamation marks, zero em dashes (`—`), zero AI hype buzzwords (`AI-Powered`, `Seamless`, `Magic`), contextual period titles (`Desember 2026`) instead of greeting headlines.

| Role | Family | Size / Line Height | Weight | Tracking | Usage |
|---|---|---|---|---|---|
| `Display Balance` | Poppins | `32px / 40px` | 600 | `0px` | Hero net worth & numpad amount |
| `Screen Title` | Poppins | `20px / 28px` | 600 | `0px` | Top screen headers |
| `Section Title` | Poppins | `16px / 22px` | 600 | `0px` | Ledger section headers |
| `Body / Tx Row` | Inter | `14px / 20px` | 400 / 500 | `0px` | Transaction titles, chat bubbles, settings |
| `Meta / Label` | Inter | `12px / 16px` | 400 / 500 | `0px` | Subtitles, dates, category chips |
| `Micro Index` | Liberation Mono | `11px / 14px` | 500 | `0px` | `FISIK · DIGITAL 4`, timestamps, tags |

---

## 5. Spatial System, Radii & Signature Motif

- **4px Grid**: `4, 8, 12, 16, 20, 24, 32`. Mobile frame `390 × 844`, horizontal page margin `20px`.
- **Touch Targets**: All interactive buttons, chips, and list rows are `>= 44px` tall.
- **Nested Radius Hierarchy**:
  - Floating Liquid Glass Capsules: `28px` (`cornerSmoothing: 0.6`) -> Inner Active Pill: `22px`
  - Primary Ledger Cards: `16px` (`cornerSmoothing: 0.6`) -> Inner Rows/Icons: `10px–12px`
  - Buttons & Inputs: `12px`
  - Status & Category Chips: `8px`
- **Signature Detail (Sakuin Index Notch)**:
  - Proportional 2-segment bar (`Fisik` in neutral ink / `Digital` in Indigo Ink / Sky Ink) paired with mono tag `FISIK 18% · DIGITAL 82%`. Appears on the Balance Hero Card and Wallets overview header.

---

## 6. Component Catalog & Required UI States (R-27)

1. **Unified Floating Smart Capture Capsule**: Replaces the old stacked FAB + input bar. Combines natural text prompt (`"Catat: kopi 28rb gopay"`), OCR Scan icon, Voice Mic icon, and integrated `+` Numpad trigger in one `56px` Liquid Glass pill.
2. **Floating 4-Tab Nav Dock**: `60px` Liquid Glass pill with `Home`, `Transaksi`, `Analitik`, `Chat` (Settings accessed via Home gear icon). Active tab receives `glass/pillActive` pill + `accent/primary` vector icon & label.
3. **AI Engine (Local LiteRT-LM + Cloud BYOK)**: Supports offline **Gemma 4 E2B** (~2.39–2.58 GB) / **Gemma 4 E4B** (~3.65 GB) alongside **Bring Your Own Key (BYOK)** in `18B AI & BYOK Config` with selectable Dec 2026 models (`gemini-3.5-flash-lite`, `gemini-3.8-flash`, `gemini-4-argon`, `gemini-4-neon`, `gpt-6-luna`, `gpt-6.2-sol`, `gpt-6.2-astra`, `claude-haiku-5-5`, `claude-sonnet-5-5`, `claude-opus-5-5`, plus OpenRouter / Custom endpoint `GET /models`).
4. **E-Wallet Monogram Badges**: Clean geometric rounded squares (`36×36`, `r=10`) with 2-letter codes (`GP` GoPay, `OV` OVO, `DN` DANA, `SP` ShopeePay, `KF` Kas Fisik) — zero emoji.
5. **Mandatory States**:
   - **Empty State**: Explains why empty + provides 1 direct CTA (e.g., `"Belum ada transaksi bulan ini"` + `"Catat Transaksi Pertama"`).
   - **Loading State**: Matched shimmer placeholders mirroring exact card/row geometry.
   - **Error State**: Explains failure + offers recovery action (`"Gagal memuat data dompet"` + `"Coba Lagi"`).

---

## 7. Motion Choreography

- **Curve**: `cubic-bezier(0.22, 1, 0.36, 1)` (`Curves.easeOutCubic` in Flutter).
- **Durations**: `160ms` (tap/toggle), `240ms` (tab pill slide & sheet entrance), `320ms` (initial list stagger, max 5 items, `40ms` offset).
- **Number Transitions**: `NumberFlow` rolling tabular digits (`600ms`) on Hero Balance updates.
- **Reduced Motion**: Respect `MediaQuery.disableAnimationsOf(context)` by switching to instant crossfades and disabling backdrop blur animations.

---

## 8. FigCraft File & Audit Guide

- **Source File**: `design/sakuin_ui_redesign.figcraft`
- **Generator Script**: `design/build_figcraft.py` (compile-safe, variable-bound, prototype-linked, `high: 0` audit, `0` missing fonts)
- **Pages**:
  - `00 Design System — V2-B Indigo & Vermilion` — Light/Dark Variable Matrix, Typography, Liquid Glass Material Lab
  - `01 Core Flows — Light` — 12 screens (`01A/B/B-2/C Onboarding` -> `02 Home` -> `03 Transactions` -> `04/04B Analytics` -> `05 AI Chat` -> `06 Smart Entry AI` -> `07 Smart Entry Numpad` -> `08 Voice & Scan Struk`)
  - `02 Core Flows — Dark` — 9 flagship screens bound to `Theme: Dark` mode (`Home`, `Transactions`, `Analytics`, `Slice Detail`, `AI Chat`, `Smart Entry AI`, `Wallets`, `Settings`, `AI & BYOK Config`)
  - `03 Wallets, Inbox & Finance Modules` — 6 screens (`Wallets`, `Wallet Detail`, `Mutation Inbox`, `Goals`, `Debts`, `Subscriptions`)
  - `04 System, Settings, BYOK & States` — 6 screens (`Categories & Budget`, `Smart Rules`, `PIN Lock`, `Settings`, `AI & BYOK Config`, `UI States Audit`)
