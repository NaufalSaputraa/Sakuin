# Contributing to Sakuin

Thanks for your interest in Sakuin — a local-first personal finance app built
with Flutter, Riverpod, and Drift SQLite, tailored for Indonesia's e-wallet
ecosystem. Contributions of all sizes are welcome: bug reports, fixes,
translations, documentation, and features.

Sakuin is maintained by a single developer, so reviews may take a few days.
Opening an issue before starting a large change helps avoid duplicated or
misaligned work.

## Ways to Contribute

- **Report a bug** — open an issue with your Sakuin version, Android version,
  device model, steps to reproduce, and screenshots if relevant. Please redact
  personal financial data.
- **Suggest a feature** — open an issue describing the problem it solves, not
  just the solution.
- **Fix or build something** — look for issues labeled `good first issue` or
  `help wanted`, or propose your own.
- **Improve translations** — English is primary, Indonesian secondary. Strings
  live in `assets/translations/en.json` and `assets/translations/id.json`.
- **Report a security issue** — please follow [SECURITY.md](SECURITY.md)
  instead of opening a public issue.

## Development Setup

Prerequisites:

- Flutter (stable channel) with Dart SDK `^3.8.0`
- Android Studio or VS Code with the Flutter extension
- An Android device or emulator for testing

```bash
git clone https://github.com/NaufalSaputraa/Sakuin.git
cd Sakuin
flutter pub get

# Generate Drift database code (required after schema changes)
dart run build_runner build --delete-conflicting-outputs

flutter run
```

## Before You Submit

Run the same checks CI runs:

```bash
flutter analyze --no-fatal-infos
flutter test
```

Both must pass. If you changed the database schema, also re-run
`build_runner` (see above) and commit the regenerated code.

## Project Conventions

Sakuin uses Clean Architecture with a feature-driven layout:

```
lib/features/<feature>/
├── data/          # Repositories (Drift DB operations only)
├── domain/        # Entities, repository interfaces, use cases
├── presentation/  # Screens and widgets (UI only)
├── providers/     # Riverpod providers
└── services/      # Parsing, ML inference, OCR, external APIs
```

Key rules:

- **Presentation** never imports `data/` directly — go through `providers/`.
- **Domain** is pure Dart: no Flutter or external packages.
- **Repositories** handle Drift CRUD only; **services** handle parsing, AI,
  and OCR, and must return structured types (models/classes), not raw
  `Map<String, dynamic>`.
- State management is Riverpod 2.x: use `NotifierProvider` /
  `AsyncNotifierProvider`. `StateNotifierProvider` and
  `ChangeNotifierProvider` are not used.
- Generated `.g.dart` files are never edited manually.
- Database schema changes increment `schemaVersion`, add a new guarded
  migration step in `onUpgrade`, and never modify existing migration steps.
  Back up data before destructive migrations.
- All user-facing strings use `.tr()` from easy_localization — no hardcoded
  strings in any language. Add new keys to both translation files.
- Colors come from `Theme.of(context).colorScheme` — no hardcoded colors.
- Currency formatting goes through `RupiahFormatter`
  (e.g. `Rp 50.000`, dot as thousands separator, no decimals).
- `print()` is treated as an error; use `debugPrint()`.

### Security and Privacy Rules

These are non-negotiable for a finance app:

- Financial data lives in Drift SQLite only — never in `SharedPreferences`.
- Never log sensitive data (amounts, account numbers, API keys, notification
  contents).
- API keys and secrets are stored only via `flutter_secure_storage`.
- Validate amounts: no negative values, enforce the existing maximum cap.
- Cloud AI is strictly opt-in BYOK; nothing financial leaves the device by
  default.

## Pull Request Process

1. Fork the repository and create a branch from `main`, named like
   `feat/short-description`, `fix/short-description`, or
   `docs/short-description`.
2. Keep the change focused. One PR, one concern.
3. Use conventional commit messages, matching the existing history:
   `feat(scope): ...`, `fix(scope): ...`, `docs: ...`, `chore: ...`.
4. Add or update tests for behavior changes — parsers, DAOs, and domain logic
   especially. See [docs/TESTING.md](docs/TESTING.md).
5. For UI changes, include before/after screenshots (light and dark mode).
6. Make sure `flutter analyze --no-fatal-infos` and `flutter test` pass.
7. Open the PR with a short description of what changed and why, and link any
   related issue.

## Code of Conduct

Be respectful and constructive. Harassment, discrimination, and personal
attacks are not tolerated in issues, pull requests, or discussions. The
maintainer may edit, hide, or remove contributions that violate this, and may
block repeat offenders.

## License

By contributing, you agree that your contributions will be licensed under the
[MIT License](LICENSE) that covers this project.
