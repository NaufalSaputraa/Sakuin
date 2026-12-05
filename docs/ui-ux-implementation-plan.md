# Sakuin (索引) — Deep UI/UX Benchmark Teardown & Implementation Blueprint

> **Status**: Blueprint siap eksekusi (belum ada kode aplikasi di `lib/` yang diubah).
> **Cakupan**: Fase 1 (Teardown 5 Aplikasi Referensi), Fase 2 (Matriks Sintesis & Anti AI-Slop Guardrails), Fase 3 (Design System Specification, Arsitektur Layar, & Phased Implementation Roadmap).
> **Selaras dengan**: [PRODUCT.md](../PRODUCT.md), [DESIGN.md](DESIGN.md), dan prototipe FigCraft [sakuin_ui_redesign.figcraft](../design/sakuin_ui_redesign.figcraft).

---

## Fase 1: Deep UI/UX Teardown per Aplikasi Referensi

### 1. Dime (`github.com/rafsoh/dimeApp` — SwiftUI & Android Jetpack Compose)

#### 1.1 Information Architecture & Navigation
- **Struktur Tab (`CustomTabBar.swift` / `CustomTabBar.kt`)**: 4 tab utama (`Log`, `Insights`, `Budget`, `Settings`) mengapit 1 tombol `+` sirkular di tengah atau di dock bawah.
- **Kecepatan Transisi (`HomeScreen.kt`)**: Perpindahan antar tab utama bersifat **instan (`0ms`, tanpa animasi slide)** seperti perilaku native iOS, sehingga terasa langsung responsif saat berpindah antara log transaksi dan analitik. Layar detail sekunder (`Categories`, `Accounts`) menggunakan `slideInHorizontally(tween(350))`.
- **Jumlah Klik ke Aksi Utama**: **1 tap** pada tombol `+` langsung membuka `TransactionScreen`; **long-press** pada `+` langsung membuka `ReceiptCameraView` untuk pindai struk.

#### 1.2 Visual System & Tokens (`Colors.kt`, `Fonts.kt`)
- **Light Mode**: `primaryBackground #FFFFFF`, `secondaryBackground #F6F6F6`, `budgetBackground #FBFBFB`, `outline #ECF0F4`, `primaryText #010101`, `subtitleText #A6A6A6`, `incomeGreen #03CD86`, `alertRed #FE473A`, `budgetRed #F17879`.
- **Dark Mode**: OLED pure black `primaryBackground #000000`, surface bertingkat `budgetBackground/tertiaryBackground #1C1C1E` dan `secondaryBackground #2C2C2E`, `outline #38383A`, `primaryText #FFFFFF`, `subtitleText #8E8E93`, `incomeGreen #0FFFA9`, `percentageLightGreen #1D3021`.
- **Budget Pace Gradient (`BudgetGradientStops`)**: 6 titik warna progresif dari merah ke mint (`#EB485D` → `#FE8155` → `#FDAE58` → `#9DE862` → `#51DC99` → `#5EECD5`).
- **Tipografi**: 1 keluarga font geometris-humanist (`SF Rounded` di iOS, `Allo` di Android) dengan 4 bobot (`400`, `500`, `600`, `700`).

#### 1.3 Core User Flows
- **Quick Add (`NumberPad.swift` / `NumberPad.kt`)**:
  - **Keyboard-Height-Matched Numpad**: `NumberPad` dan `CalculatorOperatorRow` (`+ - × ÷ =`) dirancang dengan tinggi yang **persis menyamai estimasi tinggi keyboard OS**. Saat pengguna mengetuk kolom catatan (*Note*) lalu kembali ke nominal, keyboard sistem menutup area numpad secara persis **tanpa menggeser posisi kartu atau header di atasnya** (zero layout jump).
  - Mendukung entry desimal maupun mode kasir (*till/cent shift*), serta `SuggestedTransactions` + `AutoCategoryGlimmer` untuk 1-tap isi otomatis dari riwayat.
- **Home Dashboard (`HomeView.swift`)**: Menampilkan ringkasan periode aktif di atas, lalu daftar transaksi berkelompok per tanggal dengan whitespace lapang.
- **Multi-Wallet & Budgeting**: `AccountsView` terpisah di Settings/sheet; `BudgetView` fokus pada sisa anggaran harian dan bar progres warna dinamis.

#### 1.4 Micro-interactions & Feedback
- Haptic ringan (`UIImpactFeedbackGenerator(.light)`) di setiap ketukan tombol angka dan tab.
- Toast ringan di bagian atas (`Toast.swift`) tanpa memblokir interaksi di bawahnya.

---

### 2. Cashew (`github.com/jameskokoska/Cashew` — Flutter + `cashewapp.web.app`)

#### 2.1 Information Architecture & Navigation
- **Bottom Navigation (`bottomNavBar.dart`)**: 4 destinasi inti; mengetuk ulang tab yang sedang aktif memicu `scrollToTop()` otomatis.
- **Container Transform (`openContainerNavigation.dart`)**: Menggunakan `OpenContainer` (package `animations`) sehingga kartu atau tombol `+` bermorfosis mulus menjadi halaman penuh. Secara cerdas, Cashew menurunkan transisi menjadi `pushRoute` biasa saat `batterySaver == true` atau `appAnimations` dimatikan.

#### 2.2 Visual System & Tokens (`colors.dart`)
- **Dynamic Pastel Engine (`ThemeExtension<AppColors>`)**: Permukaan kartu diwarnai lembut berdasarkan warna aksen/kategori aktif via `lightenPastel(accent, 0.92)` di Light Mode dan `darkenPastel(accent, 0.83)` di Dark Mode, atau `#FFFFFF` / `#242424` saat mode netral.
- **Muted Semantic Colors (Nyaman di Mata)**:
  - Light: `incomeAmount #59A849`, `expenseAmount #CA5A5A`, `warningOrange #CA995A`, `unPaidUpcoming #58A4C2`, `canvasContainer #EBEBEB`.
  - Dark: `incomeAmount #62CA77`, `expenseAmount #DA7272`, `warningOrange #DA9C72`, `canvasContainer #242424`.
- **Aksesibilitas Kontras**: Menyediakan opsi `increaseTextContrast` yang menaikkan opasitas teks sekunder dari `0.40 → 0.70` (Light) dan `0.25 → 0.65` (Dark).

#### 2.3 Core User Flows
- **Quick Add (`selectAmount.dart`)**: Mengintegrasikan parser ekspresi matematika (`math_expressions`) langsung di numpad serta preferensi susunan numpad (`NumberPadFormat.format123` ala telepon vs `format789` ala kalkulator).
- **Home Dashboard & Budgeting (`budgetContainer.dart`)**: Kartu budget (`height: 183`) menampilkan **garis indikator hari berjalan** (*today pace marker*) di atas bar progres sehingga pengguna langsung tahu apakah belanjanya lebih cepat atau lebih lambat dari hari kalender.
- **Analytics & Heatmap**: Grafik garis riwayat anggaran (`budgetHistoryLineGraph.dart`) + `AnimatedCircularProgress` + heatmap aktivitas harian.

#### 2.4 Micro-interactions & Feedback
- `CountNumber` (`countNumber.dart`) untuk animasi angka berputar (*rolling number*).
- `GhostTransactions` (`ghostTransactions.dart`) sebagai *skeleton loading* yang bentuknya identik dengan baris transaksi asli, serta `noResults.dart` untuk *empty state* yang menjelaskan sebab dan langkah lanjutan.

---

### 3. Ivy Wallet (`github.com/Ivy-Apps/ivy-wallet` — Kotlin/Compose)

#### 3.1 Information Architecture & Navigation
- **Thumb-Zone Ergonomics**: Kontrol navigasi, modal pemilihan kategori/akun, dan tombol konfirmasi utama seluruhnya diletakkan di **60% area bawah layar** agar mudah dijangkau satu ibu jari.
- **Bottom Sheet Terstruktur (`AmountModal.kt`, `CalculatorModal.kt`)**: Entry nominal, pemilihan dompet sumber, dan konfirmasi transaksi hidup di dalam modal bawah tanpa memaksa pengguna berpindah halaman penuh.

#### 3.2 Visual System & Tokens (`Colors.kt`, `IvyTypography.kt`, `AmountCurrency.kt`)
- **Dual Typography Track**: Memisahkan gaya tipografi teks prosa (`h1, h2, b1, b2, c`) dari gaya khusus angka (`nH1, nH2, nB1, nB2, nC`).
- **Amount vs Currency Visual Split (`AmountCurrencyB1Row`)**: Nominal angka dicetak tebal (`FontWeight.Bold` / `ExtraBold`), diberi jarak `4.dp`, lalu kode mata uang dicetak `FontWeight.Normal`. Hasilnya, mata langsung menangkap besarnya nominal sebelum membaca satuan mata uang.
- **Neutral Surface & Pelajaran Kontras**: Latar Light `#FAFAFA` dan Dark `#111114`. Ivy menggunakan aksen jenuh (`Ivy #6B4DFF`, `Green #14CC9E`, `Red #FF4060`) yang mencolok, namun menjadi catatan penting bahwa warna secerah itu cepat melelahkan mata bila dipakai terlalu sering pada daftar panjang.

#### 3.3 Core User Flows
- **Multi-Wallet (`AccountsTab.kt`)**: Kartu dompet mendukung gestur *horizontal swipe*, dilengkapi `IncomeExpensesRow` berpasangan di bagian atas dan tombol cepat *Adjust Balance* maupun *Transfer* antar dompet dalam 1–2 tap.

#### 3.4 Micro-interactions & Feedback
- Modal kalkulator inline untuk penjumlahan cepat sebelum menyimpan nominal.
- *Customer Journey Cards* di Home untuk *onboarding* progresif tanpa memblokir akses ke aplikasi.

---

### 4. Copilot Money (`copilot.money` — Commercial iOS Reference)

#### 4.1 Information Architecture & Navigation
- **Filosofi "Tell Me What Changed"**: 4–5 tab inti (`Dashboard`, `Transactions`, `Categories`, `Recurring`, `Accounts`) yang tidak sekadar membuang tabel mutasi, melainkan menyoroti perubahan signifikan.

#### 4.2 Visual System & Tokens
- **Dark-First Navy Canvas**: Latar obsidian navy dalam (`~#000814`) dengan kartu elevasi biru-abu gelap bertingkat tanpa *drop shadow* berat.
- **Aturan "90% White"**: Teks utama di dark mode tidak memakai putih murni `#FFFFFF` yang menyilaukan di layar OLED, melainkan off-white `~90%` (`#E8ECF2` / `#F1F3F5`) untuk mengurangi *eye strain*.
- **Strict Semantic Semiotics**: Hijau khusus untuk arus aman/surplus, Amber untuk kecepatan belanja mendekati batas, Merah khusus untuk melebihi batas/defisit, Biru untuk *net worth*.

#### 4.3 Core User Flows
- **Above-the-Fold Dashboard**:
  1. **"Free to Spend"**: Angka sisa anggaran aman yang langsung menjawab *"Masih boleh jajan berapa?"*.
  2. **Monthly Spending Pacing Line Graph**: Garis solid (belanja aktual) vs garis putus-putus (laju ideal harian), dengan warna garis berubah otomatis mengikuti posisi pacing.
  3. **Queue "To Review"**: Antrean transaksi baru yang menunggu verifikasi 1-tap (sangat relevan untuk **Mutation Inbox** di Sakuin).
- **Transactions Tab**: Menampilkan **Running Totals** (`Spent`, `Income`, `Net`) yang otomatis dihitung ulang secara *live* setiap kali pengguna mengetik pencarian atau memasang filter.
- **Categories Tab**: Bar progres membedakan **isian solid** (uang sudah keluar) vs **segmen bergaris/outlined** (tagihan berulang yang belum jatuh tempo).

#### 4.4 Micro-interactions & Feedback
- **Scrubbable Interactive Charts**: Menyeret jari di sepanjang grafik langsung mengunci tooltip angka ke titik data terdekat disertai *haptic tick* lembut.

---

### 5. Monarch Money (`monarch.com` — Commercial Mobile Reference)

#### 5.1 Information Architecture & Navigation
- **Modular Card Grouping**: Dashboard tersusun dari kartu-kartu ringkas (*Net Worth*, *Recent Transactions*, *Budgets*, *Recurring*) yang memakai prinsip *progressive disclosure* (ringkasan di depan, detail di sub-halaman).

#### 5.2 Visual System & Tokens
- **Balanced Information Density**: Pembaruan mobile terbaru Monarch memperketat tinggi baris dan padding internal kartu agar lebih banyak data penting masuk di area *above the fold* tanpa terasa sesak, memakai netral hangat dan garis pemisah *hairline* yang tipis.

#### 5.3 Core User Flows
- **Cash Flow**: Mengunci 3 metrik KPI di bagian atas (`Total Income`, `Total Spent`, `Savings Rate`) tepat di atas grafik batang multi-bulan yang ringkas.
- **Recurring**: Memisahkan tagihan berulang dan pemasukan tetap dari belanja harian acak, lengkap dengan ringkasan total bulanan dan jadwal jatuh tempo.
- **Accounts**: Mengelompokkan dompet/rekening ke dalam **grup akordion yang bisa dilipat** (*collapsible groups* — di Sakuin: `Kas Fisik` vs `Dompet Digital`) sehingga daftar akun panjang tetap rapi.

#### 5.4 Micro-interactions & Feedback
- Aksi massal seperti *"Mark all as reviewed"* selalu disertai dialog konfirmasi atau *snackbar Undo* untuk mencegah kehilangan data akibat sentuhan tidak sengaja.

---

## Fase 2: Matriks Perbandingan, Sintesis & Anti AI-Slop Guardrails

### 2.1 Matriks Perbandingan 5 Aplikasi

| Dimensi UX | Dime | Cashew | Ivy Wallet | Copilot Money | Monarch Money |
|---|---|---|---|---|---|
| **Navigasi Inti** | 4 tab + `+` tengah, switch instan `0ms` | 4 tab + `OpenContainer` morph + `scrollToTop` | Bottom bar thumb-zone + modal bawah | 4–5 tab fokus anomali & pacing | Modular dashboard + drill-down |
| **Target Quick Add** | `< 3 detik`, Numpad setinggi keyboard OS + kalkulator | Numpad + `math_expressions` + pilih layout `123`/`789` | `AmountModal` 60% bawah + kalkulator inline | Inline edit cepat + antrean *To Review* | Swipe-to-review transaksi masuk |
| **Strategi Warna** | Minimalist `#FFFFFF`/`#000000` + gradient budget 6-stop | `ThemeExtension` pastel dinamis + muted `#59A849`/`#CA5A5A` | Vivid neon `#6B4DFF` (terlalu jenuh untuk list padat) | Dark-first `#000814` + teks 90% white + semiotik ketat | Netral hangat + kontras bersih kepadatan tinggi |
| **Tipografi Angka** | Single font humanist-rounded | Font konsisten + `CountNumber` rolling | Pemisahan `nH1/nB1` + weight split nominal vs mata uang | Header monumental + metadata kecil ultra-rapi | Hierarki tebal-tipis ringkas & padat |
| **Pola Grafik & Budget** | Ring & bar progres gradien | Pace marker hari ini + heatmap + history line | Ringkas per kategori & dompet | Scrubbable chart + solid vs outlined recurring bar | 3 KPI Cash Flow + bar bulanan + Sankey |
| **Multi-Wallet** | Terpisah di modal/settings | Tab/filter per wallet dengan warna kartu | Horizontal swipe cards + adjust/transfer cepat | Net worth terkelompok aset vs liabilitas | Grup akun *collapsible* (Cash/Digital/Bills) |

### 2.2 Pola yang Diadopsi untuk Sakuin

Mengingat arsitektur Sakuin (Flutter + Riverpod + Drift v6, hierarki ganda **Kas Fisik + Sub-dompet Digital** GoPay/OVO/DANA/ShopeePay, mata uang **Rupiah tanpa desimal**, *on-device* AI parser + **BYOK Cloud AI** + Voice + OCR, **Mutation Inbox**, serta identitas **V2-B Indigo Ink & Vermilion Seal + Selective Liquid Glass**), pola terbaik yang kita adopsi adalah:

1. **Dari Dime**:
   - **Keyboard-Height-Matched Custom Numpad** di `QuickEntrySheet` sehingga beralih antara mode ketik teks AI (`"kopi 28rb gopay"`) dan mode Numpad Manual menghasilkan **0px pergeseran layout**.
   - Switch tab utama instan (`0ms` atau crossfade cepat `120ms`) agar perpindahan `Home ↔ Transaksi ↔ Analitik ↔ Chat` terasa secepat aplikasi native.
2. **Dari Cashew**:
   - **`ThemeExtension<SakuinThemeColors>`** untuk token warna semantik yang bersih di Light & Dark mode, serta warna semantik *muted* yang tidak menyilaukan mata.
   - **Today Pace Marker** pada kartu `BudgetProgressWidget` + **Skeleton Shimmer** (`GhostTransactions`) yang bentuknya sama persis dengan baris transaksi.
3. **Dari Ivy Wallet**:
   - **Amount vs Currency Weight Split**: `Rp` dengan ukuran/bobot lebih ringan (`400`/`500`) di samping nominal angka utama (`600`, `tabular-nums`) agar pembacaan jutaan Rupiah instan.
   - **Thumb-Zone Bottom Ergonomics**: Semua kontrol input cepat berada di 60% area bawah layar.
4. **Dari Copilot Money**:
   - **Pacing & "Sisa Aman Belanja"**: Menampilkan sisa aman harian/bulanan di dashboard, **Scrubbable Charts** di `AnalyticsScreen` dengan *haptic tick*, serta **Live Running Totals** (`Masuk · Keluar · Bersih`) di `TransactionSearchScreen` yang mengikuti filter aktif.
   - Pola **To Review** disatukan dengan **Mutation Inbox** Sakuin (1-tap `Catat`, `Edit`, `Abaikan`).
5. **Dari Monarch Money**:
   - **Collapsible Dual-Wallet Groups** (`Kas Fisik` vs `Dompet Digital`) di `WalletsScreen`, **3 KPI Header** di Analitik Arus Kas, serta pemisahan tegas **Tagihan Berulang** dengan konfirmasi/Undo pada aksi destruktif.

### 2.3 Pola yang Dihindari (Anti AI-Slop Guardrails)

| Larangan | Alasan & Pengganti di Sakuin |
|---|---|
| **Ungu/Biru AI generik (`#6B5CE7`) & Glow Neon** | Mengganti aksen utama ke **Indigo Ink (`#1A2B49` Light / `#7AB8FF` Dark)** + **Vermilion Seal (`#C83E24`)** yang berkarakter buku kas arsip dan nyaman di mata. |
| **Glassmorphism di Semua Kartu (R-10 Violation)** | Efek **Liquid Glass** dibatasi maksimal **1–2 elemen mengambang** per layar (Floating Smart Capture Capsule + Floating 4-Tab Nav Dock, Sheet Rim, PIN Keypad). Kartu saldo & transaksi wajib **solid matte** agar angka Rupiah tajam `>= 4.5:1`. |
| **Warna Income/Expense Neon (`#0FFFA9`, `#FF4060`)** | Menggunakan hijau & merah teredam (*muted semantic*) yang lolos WCAG AA di kedua tema (`#157A4B` / `#B93228` Light; `#56C291` / `#EE6E67` Dark — pengeluaran selalu merah). |
| **Emoji sebagai Ikon (`🟢 🟣 📱 ✨`)** | Semua ikon memakai ikon vektor stroke konsisten + **monogram geometris** untuk e-wallet (`GP`, `OV`, `DN`, `SP`, `KF`). |
| **3 Kontrol Bertumpuk di Bawah (FAB + Bar + Nav)** | Disatukan menjadi **2 kapsul mengambang rapi**: *Floating Liquid Glass Smart Capture Capsule* (dengan tombol `+` numpad terintegrasi) di atas *Floating Liquid Glass 4-Tab Nav Dock*. |
| **Layout Loncat Saat Ganti Keyboard** | Tinggi panel Numpad dikunci agar sepadan dengan tinggi keyboard sistem (`~268–280dp`). |

---

## Fase 3: Rencana Implementasi Terbaik (Design System + Architecture Blueprint)

### 3.1 Ringkasan Eksekutif & Arah Desain Terpilih

- **Identitas Visual**: **V2-B Indigo Ink & Vermilion Seal** — memadukan ketenangan buku kas kertas hangat (*Warm Paper* `#F7F6F2`) / tinta obsidian (*Deep Ink Obsidian* `#0E1117`) dengan kartu hero Indigo Ink (`#1A2B49`), aksen segel Vermilion (`#C83E24`), serta lensa *Selective Liquid Glass* untuk kontrol input & navigasi yang mengambang.
- **Motif Khas (*Signature Detail*)**: **Sakuin Index Notch** — bilah rasio proporsional 2-segmen (`Kas Fisik` vs `Dompet Digital`) + tag indeks monospace (`FISIK 18% · DIGITAL 82%`) yang muncul konsisten di `BalanceHeroCard` dan header `WalletsScreen`.

### 3.2 Design System Specification

#### A. Palet Warna Lengkap (WCAG AA Verified)

| Token (`SakuinThemeColors`) | Light (`Warm Paper`) | Dark (`Deep Ink Obsidian`) | Peran Semantik |
|---|---|---|---|
| `bgCanvas` | `#F7F6F2` | `#0E1117` | Latar utama `Scaffold` (Warm Paper / Obsidian) |
| `bgSurface` (`Surface 1`) | `#FFFFFF` | `#151A23` | Kartu ledger utama, grup pengaturan |
| `bgElevated` (`Surface 2`) | `#FAF9F5` | `#1B2230` | Baris aktif, field input, preview parser |
| `bgSubtle` (`Surface 3`) | `#ECE9E1` | `#202735` | Track progress bar, chip non-aktif, tombol sekunder |
| `heroSurface` | `#1A2B49` | `#182438` | Latar kartu Hero Saldo & sparkline `#F07256` |
| `borderHairline` | `#14182014` | `#EEF2F614` | Garis tepi `1dp` pengganti *drop shadow* |
| `borderStrong` | `#14182026` | `#EEF2F626` | Garis input fokus & pembatas sheet |
| `textPrimary` | `#141820` | `#EEF2F6` | Teks utama & nominal Rupiah (anti-silau) |
| `textSecondary` | `#4D5564` | `#A9B3C4` | Subjudul, nama dompet, keterangan (`>= 7.4:1`) |
| `textMuted` | `#646E7E` | `#8490A3` | Timestamp, label sumbu grafik (`>= 5.0:1`) |
| `accentPrimary` | `#1A2B49` | `#7AB8FF` | **Indigo Ink** (Light) / **Luminous Sky Ink** (Dark) |
| `accentOnPrimary` | `#FFFFFF` | `#0B1526` | Teks di atas `accentPrimary` |
| `accentContainer` | `#E4EAF4` | `#1D2C44` | Latar pill aktif & ikon Quick Hub |
| `accentOnContainer` | `#1A2B49` | `#B8D8FF` | Teks/ikon di dalam `accentContainer` |
| `sealPrimary` | `#C83E24` | `#EEF2F6` | Aksen **Vermilion Seal** (Light) / Ink highlight (Dark) |
| `income` / `incomeBg` | `#157A4B` / `#E4F4EC` | `#56C291` / `#13261E` | Khusus pemasukan (`+Rp`) & skor kesehatan baik |
| `expense` / `expenseBg` | `#B93228` / `#FBEAE8` | `#EE6E67` / `#2B1818` | Pengeluaran (selalu merah) & peringatan melebihi anggaran |
| `warning` / `warningBg` | `#A65E08` / `#FDF3E3` | `#E5B052` / `#282013` | Peringatan 80% budget & H-1 jatuh tempo |
| `catFood` / `catFoodBg` | `#B8321A` / `#FBEAE6` | `#F07256` / `#2E1C18` | Kategori Makan & Minum (`>= 5.0:1` kontras) |
| `glassFill` | `#FFFFFF8C` | `#151A239E` | Badan *Selective Liquid Glass* (`BackdropFilter` blur `14`) |
| `glassStroke` | `#FFFFFFD9` | `#EEF2F62E` | Garis tepi spekular `1dp` kapsul kaca |

#### B. Skala Tipografi & Aturan `tabular-nums`
- **Font Pairing**: `Poppins` (judul & nominal Hero; bobot `600`/`700`), `Inter` (UI & nominal baris; bobot `400`, `500`, `600`), + `IBM Plex Mono` (khusus metadata indeks `11–12sp`).
- **Aturan Angka (`tnum`)**: Wajib menyertakan `fontFeatures: [FontFeature.tabularFigures()]` pada seluruh nominal `RupiahFormatter`, KPI, dan label grafik.
- **Rasio Mata Uang vs Angka (Ivy Pattern)**: Simbol `Rp ` memakai `fontWeight: w400` (`0.72x` skala atau `textSecondary`), sedangkan digit nominal memakai `fontWeight: w600` (`textPrimary`) untuk pemindaian instan.

| Role | Ukuran / Line Height | Bobot | Tracking | Penggunaan |
|---|---|---|---|---|
| `displayBalance` | `32sp / 40sp` | `w600` | `0` | Saldo Hero & Nominal Numpad |
| `screenTitle` | `20sp / 28sp` | `w600` | `-0.2` | Judul AppBar kontekstual (`Desember 2026`) |
| `sectionTitle` | `16sp / 22sp` | `w600` | `0` | Header section kartu |
| `bodyRow` | `14sp / 20sp` | `w400 / w500` | `0` | Judul transaksi, chat, pengaturan |
| `metaLabel` | `12sp / 16sp` | `w400 / w500` | `0` | Tanggal, sub-label, chip |
| `microIndex` | `11sp / 14sp` | `w500` (Mono) | `0` | `FISIK 18% · DIGITAL 82%`, tag notifikasi |

#### C. Spacing, Border-Radius & Elevasi
- **Grid 4dp**: `4, 8, 12, 16, 20, 24, 32`. Margin horizontal halaman `20dp`. Tinggi minimum tap target `44dp`.
- **Nested Radius**:
  - Kapsul Liquid Glass mengambang: `28dp` → Pill tab aktif di dalamnya: `20dp`.
  - Kartu konten (`Surface 1`): `16dp` → Ikon/item di dalamnya: `12dp`.
  - Tombol & input: `12dp`; Chip & badge: `8dp`.
- **Elevasi**: Kartu konten **0 shadow** (mengandalkan perbedaan tint `bgCanvas` vs `bgSurface` + `borderHairline 1dp`). Shadow lembut (`blurRadius: 24, offset: (0, 8), alpha: 8%`) hanya dipakai oleh elemen *Selective Liquid Glass* yang mengambang di atas konten.

---

### 3.3 Arsitektur Layar & Pohon Komponen Inti

#### 1. `Home Dashboard` (`lib/features/home/presentation/home_screen.dart`)
```text
Scaffold (bgCanvas)
└─ Stack
   ├─ CustomScrollView (paddingBottom: 156dp untuk ruang 2 kapsul kaca)
   │  ├─ ContextualHeader: "Desember 2026" + "INBOX 3 · MODE LOKAL" | [Inbox Badge] [Privacy Eye] [Settings]
   │  ├─ BalanceHeroCard (Surface 1, r=16)
   │  │  ├─ "Total saldo bersih" + Pill "FISIK 18% · DIGITAL 82%"
   │  │  ├─ SakuinMoneyText("Rp ", "14.850.000", 32sp, tnum)  <-- NumberFlow
   │  │  ├─ SakuinIndexNotch (2-segment proportional bar: Physical vs Digital)
   │  │  └─ CashflowPills ("+Rp 8.400.000" | "-Rp 3.120.000" | "Sisa Aman: Rp 142rb/hr")
   │  ├─ QuickHubRow (5 ikon 44x44: Dompet, Target, Tagihan, Kategori, Utang)
   │  ├─ BudgetStripCard (Anggaran Desember + Today Pace Marker + 64% pill)
   │  ├─ RecentTransactionsCard (3-5 baris tx_row + "Lihat semua")
   │  └─ FinancialPulseCard (Skor Kesehatan + Burn Rate + Proyeksi)
   ├─ Positioned(bottom: 84): LiquidGlassCapsule -> SmartCaptureBar ("Catat: kopi 28rb gopay" | [OCR] [Mic] [+ Numpad])
   └─ Positioned(bottom: 12): LiquidGlassCapsule -> FloatingNavDock (Home | Transaksi | Analitik | Chat)
```

#### 2. `Quick Input Sheet — AI Parse & Keyboard-Matched Numpad` (`lib/features/transactions/presentation/quick_entry_sheet.dart`)
```text
ModalBottomSheet (bgSurface, topRadius: 24)
└─ Column (mainAxisSize: min, paddingBottom: viewInsets.bottom)
   ├─ DragHandle (40x4) + Header ("Catat Cepat" | TogglePill "Numpad / Teks AI")
   ├─ TypeSegmentedControl (Keluar | Masuk | Transfer)
   ├─ Mode Switch Area (Zero-jump):
   │  ├─ [AI Mode]: SmartPromptField ("beli kopi kenangan 28rb gopay") + LiveParsedCard (-Rp 28.000, Kategori, Dompet)
   │  └─ [Manual Mode]: SakuinMoneyText("Rp ", "28.000", 34sp) + TitleField + WalletHorizontalPills
   ├─ CategoryChipStrip (Horizontal scroll, r=8)
   ├─ FixedHeightBottomZone (~276dp, sama dengan tinggi keyboard OS):
   │  ├─ [Saat Numpad aktif]: CalculatorOperatorRow (+ - × ÷ =) + Grid 3x4 (1-9, 000, 0, Backspace)
   │  └─ [Saat Note/AI fokus]: Keyboard OS menempati slot ~276dp yang sama tanpa menggeser header
   └─ PrimaryCTA ("Simpan Transaksi", height: 48dp, accentPrimary)
```

#### 3. `Transactions History + Filter & Running Totals` (`lib/features/transactions/presentation/transaction_search_screen.dart`)
```text
Scaffold (bgCanvas)
└─ Stack
   ├─ Column
   │  ├─ AppHeader ("Transaksi", "DESEMBER 2026")
   │  ├─ SearchBar (44dp, r=12) + FilterChips (Semua | Keluar | Masuk | Transfer | Dompet)
   │  ├─ DynamicSummaryStrip (Copilot Running Totals: Masuk | Keluar | Bersih mengikuti filter aktif)
   │  └─ GroupedTransactionList (Header tanggal sticky "Hari ini · 5 Des" + Dismissible tx_row w/ Undo)
   └─ Positioned(bottom: 12): LiquidGlassCapsule -> FloatingNavDock (Tab Transaksi aktif)
```

#### 4. `Wallets / Pockets` (`lib/features/wallets/presentation/wallets_screen.dart`)
```text
Scaffold (bgCanvas)
└─ ListView
   ├─ AppHeader ("Dompet Saya", "HIERARKI GANDA")
   ├─ NetWorthIndexHeader (Total Bersih + SakuinIndexNotch)
   ├─ CollapsibleGroup("Kas Fisik", expanded: true)
   │  └─ WalletRow(Monogram "KF", "Kas Fisik", "Rp 2.650.000")
   ├─ CollapsibleGroup("Dompet Digital (4)", expanded: true)
   │  └─ WalletRow("GP" GoPay, "OV" OVO, "DN" DANA, "SP" ShopeePay -> tap buka WalletDetailSheet)
   └─ ActionRow ("Transfer" secondary | "Tambah Dompet" primary)
```

#### 5. `Analytics & Budgeting` (`lib/features/analytics/presentation/analytics_screen.dart`)
```text
Scaffold (bgCanvas)
└─ Stack
   ├─ ListView (paddingBottom: 96dp)
   │  ├─ AppHeader ("Analitik", "JUN - DES 2026") + PeriodSelectorChips
   │  ├─ FinancialHealthCard (Skor 84/100 + Daily Burn Rate + Rasio Tabungan)
   │  ├─ DonutPieCard ("Proporsi pengeluaran", fl_chart PieChart, centerSpaceRadius: 40,
   │  │    sectionsSpace: 3, >= 3:1 neighbor contrast + interactive PieTouchData + legend tnum)
   │  ├─ ScrubbablePaceChartCard (Copilot style: Garis aktual vs ideal, drag jari -> tooltip + haptic tick)
   │  ├─ CashFlowBarCard (Monarch 3 KPI Header: Masuk/Keluar/Bersih + Tabungan 38% + Bar 6 Bulan)
   │  ├─ CategoryBudgetBarsCard (Solid terpakai vs Outlined tagihan berulang belum terbayar)
   │  └─ ActivityHeatmapCard (Grid 7x12 intensitas belanja Jade bertingkat)
   └─ Positioned(bottom: 12): LiquidGlassCapsule -> FloatingNavDock (Tab Analitik aktif)
```

#### 6. `Onboarding 3-Step (< 45 Detik)` & Perbandingan 5 Aplikasi (`lib/features/onboarding/presentation/onboarding_screen.dart`)

| Aplikasi | Pola Onboarding | Kelebihan | Kekurangan untuk Sakuin |
|---|---|---|---|
| **Dime** | 1-layar `WelcomeSheetView` dengan 3 fitur + CTA langsung | Nol friksi, bisa langsung masuk ke Home dalam 2 detik | Tidak menyiapkan saldo awal dompet fisik vs digital |
| **Cashew** | Multi-slide `onBoardingPage` + opsi `Preview Demo Data` + setup budget | Mengajarkan batas anggaran sejak menit pertama | Terlalu banyak slide konseptual sebelum transaksi pertama |
| **Ivy Wallet** | Step terpisah: Currency → Name → `OnboardingAccounts` (1-tap chips) → Categories | Chip 1-tap mempercepat pemilihan dompet tanpa mengetik | Langkah terlalu panjang jika semua dipaksa wajib |
| **Copilot / Monarch** | Hubungkan rekening bank (Plaid) → auto-sync transaksi historis | Nilai langsung terasa setelah sync | Tidak cocok untuk Sakuin yang **100% lokal & tanpa link bank** |

**Keputusan Terbaik untuk Sakuin (Sintesis Dime + Ivy + Cashew — Maksimal 3 Langkah `< 45 detik`)**:
1. **Step 1 (`01A Welcome`)**: Gaya `WelcomeSheetView` Dime — 3 nilai utama lokal-first + input nama panggilan opsional + tombol `Lewati Setup` yang selalu tersedia.
2. **Step 2 (`01B Dual Wallet`)**: Gaya `OnboardingAccounts` Ivy — input saldo awal `Kas Fisik` & `Dompet Digital` + chip 1-tap monogram Indonesia (`GP GoPay`, `OV OVO`, `DN DANA`, `SP ShopeePay`, `BC Bank BCA`) tanpa emoji.
3. **Step 3 (`01C Budget & Guard`)**: Gaya `Cashew` — batas anggaran bulanan dengan chip preset 1-tap (`Rp 2jt / 3jt / 5jt / Kustom`) + switch pengaman (`Peringatan 80%/100%` & `Kunci PIN 6-Digit`).

#### 7. `Settings Screen` (`lib/features/settings/presentation/settings_screen.dart`)
```text
Scaffold (bgCanvas)
└─ ListView (padding: 20dp, gap: 16dp)
   ├─ AppHeader ("Pengaturan", "PREFERENSI LOKAL", back: true)
   ├─ ProfileCard (Monogram Initial "N", Display Name, "Mode Lokal · v1.0.7", Pill "Batas Rp 4,85jt")
   ├─ GroupAppearance (TAMPILAN & BAHASA)
   │  ├─ Segmented Tema: Sistem | Terang | Gelap
   │  ├─ Bahasa: ID · Indonesia / EN · English
   │  └─ Switch: Sembunyikan Saldo (hideBalanceProvider)
   ├─ GroupSecurity (KEAMANAN & OTOMATISASI)
   │  ├─ Switch: Kunci PIN 6-Digit (appLockProvider)
   │  ├─ Switch: Buka dengan Biometrik
   │  ├─ Switch: Deteksi Mutasi Notifikasi
   │  └─ Switch: Peringatan Anggaran 80%/100%
   └─ GroupData (AI ENGINE, BYOK & CADANGAN)
      ├─ Mode AI: Lokal (Offline Gemma 4 E2B ~2.39 GB / E4B ~3.65 GB) atau BYOK Cloud
      ├─ Katalog BYOK (Terverifikasi Des 2026):
      │  ├─ Google Gemini: gemini-3.5-flash-lite | gemini-3.8-flash | gemini-4-argon | gemini-4-neon
      │  ├─ OpenAI: gpt-6-luna | gpt-6.2-sol | gpt-6.2-astra
      │  ├─ Anthropic Claude: claude-haiku-5-5 | claude-sonnet-5-5 | claude-opus-5-5
      │  └─ OpenRouter / Custom Endpoint (GET /models dinamis + simpan API key di flutter_secure_storage)
      └─ Ekspor & Impor Data (JSON / CSV)
```

#### Komponen Reusable Inti (Dibangun Pertama di `lib/core/`)
| Komponen | Lokasi Target | Fungsi |
|---|---|---|
| `SakuinThemeColors` (`ThemeExtension`) | `lib/core/theme/sakuin_theme_colors.dart` | Menyediakan seluruh 22 token warna Light/Dark tanpa hardcode |
| `SakuinGlassContainer` | `lib/core/widgets/sakuin_glass_container.dart` | *Selective Liquid Glass* (`BackdropFilter` + specular border + `disableAnimations` fallback) |
| `SakuinMoneyText` | `lib/core/widgets/sakuin_money_text.dart` | Formatting `Rp` vs nominal (`w400` vs `w600`), `tnum`, & `hideBalanceProvider` mask |
| `SakuinIndexNotch` | `lib/core/widgets/sakuin_index_notch.dart` | Motif khas rasio Fisik vs Digital |
| `SakuinSkeleton` & `SakuinEmptyErrorState` | `lib/core/widgets/sakuin_state_views.dart` | Shimmer matching + Empty/Error state dengan tombol aksi pemulihan |
| `SakuinVectorIcon` & `WalletMonogramBadge` | `lib/core/widgets/wallet_monogram_badge.dart` | Lencana `GP/OV/DN/SP/KF` bebas emoji |

---

### 3.4 Phased Implementation Roadmap

#### Phase 1: Design Tokens, `ThemeExtension` & Base Primitives
- **Scope**:
  - Implementasi `SakuinThemeColors` (`ThemeExtension`), update `color_schemes.dart`, `typography.dart` (`Poppins` + `Inter` + `IBM Plex Mono` + `tabularFigures`), dan `app_theme.dart` ke palet **V2-B Indigo Ink & Vermilion Seal**.
  - Buat komponen dasar: `SakuinGlassContainer`, `SakuinMoneyText`, `SakuinIndexNotch`, `WalletMonogramBadge`, dan `SakuinStateViews`.
- **Definition of Done (DoD)**:
  - `flutter analyze` = 0 errors/warnings.
  - Seluruh pasangan warna Light & Dark lolos kontras WCAG AA (`>= 4.5:1`), tidak ada warna ungu `#6B5CE7` / `#0D0D1A` tersisa di tema default.
  - Unit/widget test untuk `SakuinMoneyText` (format `Rp`, `tnum`, mode privasi) & `SakuinGlassContainer` (`disableAnimations` fallback) lulus 100%.

#### Phase 2: Floating Liquid Glass Navigation Shell & Core Home/Ledger Cards
- **Scope**:
  - Refactor `MainScaffold` menjadi **Floating Liquid Glass 4-Tab Nav Dock** dengan switch tab instan & `scrollToTop()` saat tab aktif ditekan ulang.
  - Refactor `HomeScreen`, `BalanceHeroCard`, `SmartInputBar` (menjadi Floating Liquid Glass Smart Capture Capsule dengan tombol `+` terintegrasi), `BudgetProgressWidget` (+ *Today Pace Marker*), `RecentTransactionsSection`, dan `FinancialPulseCard`.
- **Definition of Done (DoD)**:
  - Maksimal 2 elemen Liquid Glass per layar (R-10 terjaga), kartu konten solid matte.
  - Tidak ada lagi 3 kontrol bertumpuk di bawah layar Home; scroll list memiliki `bottom` clearance aman.
  - Seluruh string menggunakan `.tr()` (`en.json` & `id.json`) tanpa tanda seru atau em dash.

#### Phase 3: Sub-3-Second Quick Input Flow (AI Parse + Keyboard-Matched Numpad)
- **Scope**:
  - Refactor `QuickEntrySheet` agar tinggi blok Numpad + baris operator kalkulator (`+ - × ÷ =`) menyamai tinggi keyboard OS (zero layout jump saat toggle Teks AI ↔ Numpad ↔ Note).
  - Integrasikan `HapticFeedback.selectionClick()` di tombol numpad, shortcut Voice & Scan Struk, dan 1-tap `MutationInboxScreen` review queue.
- **Definition of Done (DoD)**:
  - Input transaksi manual maupun teks AI (`"kopi 28rb gopay"`) selesai dalam `<= 3` langkah tanpa pergeseran layout vertikal.
  - Ekspresi kalkulator sederhana (`25000+3000`) terhitung akurat sebelum disimpan ke Drift DB.

#### Phase 4: Scrubbable Charts, Dual-Wallet Polish, Micro-interactions & Verification
- **Scope**:
  - Update `TransactionSearchScreen` (dynamic *Running Totals* bar), `WalletsScreen` (*collapsible* Fisik vs Digital + monogram bebas emoji), dan `AnalyticsScreen` (*scrubbable* pacing chart + haptic ticks, solid/outlined recurring budget bars, 3 KPI Cash Flow, 7×12 Jade heatmap).
  - Poles `CategoriesScreen`, `GoalsScreen`, `DebtsScreen`, `SubscriptionsScreen`, `SmartRulesScreen`, `PinLockScreen` (Glass Keypad), dan `SettingsScreen`.
- **Definition of Done (DoD)**:
  - `flutter analyze` & `flutter test` seluruh suite lulus.
  - Verifikasi visual langsung di emulator Android menggunakan **ARTEMIS** untuk Light Mode, Dark Mode, Privacy Mode, dan semua state Empty/Loading/Error.
