# Security Policy

Sakuin is a local-first personal finance app. It stores financial records on the
user's device and can handle sensitive material such as transaction history,
receipt images, bank/e-wallet notification text, exported backups, and
user-supplied AI provider API keys (BYOK). Security reports are taken
seriously, even though Sakuin is maintained by a single developer.

## Supported Versions

Security fixes are applied to the latest release only. If you are running an
older version, please upgrade to the newest release before reporting an issue,
unless the vulnerability itself prevents upgrading.

| Version | Supported |
| ------- | --------- |
| Latest release (1.1.x) | ✅ |
| Older releases | ❌ |

## Reporting a Vulnerability

**Please do not open a public issue for security vulnerabilities.**

Report privately through GitHub's private vulnerability reporting:

👉 https://github.com/NaufalSaputraa/Sakuin/security/advisories/new

A good report includes:

- The Sakuin version and Android version / device model
- A clear description of the issue and its impact
- Steps to reproduce, ideally with a minimal proof of concept
- Any relevant logs or screenshots, **with personal financial data, account
  numbers, and API keys redacted**

Never include real API keys, real transaction exports, or other people's
personal data in a report. Use dummy data whenever possible.

## What to Expect

- Acknowledgement of your report within **7 days**
- An initial assessment (valid / not valid, severity) within **14 days**
- A fix in the next release for confirmed issues, prioritized by severity
- Coordinated disclosure: please allow up to **90 days** for a fix before
  publishing details, or until a fixed release is available, whichever comes
  first
- Credit in the release notes if you would like it

## Scope

In scope:

- The Sakuin app code in this repository
- Handling and storage of BYOK API keys and other secrets
- Receipt OCR, share-intent, and bank/e-wallet notification parsing
- Import/export and backup encryption
- The in-app updater and GitHub release workflow
- Deep links (`sakuin://`) and Android intent handling

Out of scope:

- Issues that require a rooted device, physical access to an unlocked device,
  or malware already running with the user's privileges
- Vulnerabilities in third-party AI providers reached through BYOK, or in
  other third-party services
- Social engineering, phishing, or attacks against users rather than the app
- Denial of service against a user's own device with no data exposure
- Reports generated solely by automated scanners without a demonstrated
  impact

## Safe Harbor

Good-faith security research on your own device and your own data is welcome.
If you follow this policy, avoid accessing or modifying other people's data,
and give reasonable time for a fix, your research will be treated as
authorized and no legal action will be taken against you for it.

## Security Design

For background on Sakuin's local-first security model — on-device storage,
encrypted key storage via Android Keystore, and data-handling rules — see
[docs/SECURITY.md](docs/SECURITY.md).
