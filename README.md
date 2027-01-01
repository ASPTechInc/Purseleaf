<a id="top"></a>

# Purseleaf

<img alt="Purseleaf logo" src="assets/images/purseleaf_logo.png" width="120" />

[![Open Source](https://img.shields.io/badge/Open%20Source-MIT%20License-green.svg)](LICENSE)

![Continuous Integration](https://github.com/ASPTechInc/Purseleaf/actions/workflows/ci.yml/badge.svg)

## Table of contents

- [Overview](#overview)
- [Features](#features)
- [Future improvements](#future-improvements)
- [Screenshots](#screenshots)
  - [Dark mode](#dark-mode)
  - [Light mode](#light-mode)
  - [Demonstration](#demonstration)
- [Project structure](#project-structure)
- [Requirements](#requirements)
- [Running application](#running-application)
  - [Run on an Android phone](#run-on-an-android-phone)
  - [Run on an emulator](#run-on-an-emulator)
  - [Run in a web browser](#run-in-a-web-browser)
  - [Run the tests](#run-the-tests)
- [Build an installable APK](#build-an-installable-apk)
  - [Automatic updates](#automatic-updates)
- [Data and privacy](#data-and-privacy)
- [F-Droid metadata](#f-droid-metadata)
- [Contributing and documentation](#contributing-and-documentation)
- [Attribution](#attribution)
- [Licence](#licence)
- [Support](#support)

---

[Go to bottom](#bottom)

## Overview

Purseleaf is a private budget monitor and expense tracker. Write down what you spend and what you receive
and see where you stand each month in every currency you use. Your entries stay on your device.

It is a free and open-source (FOSS) application for Android, iOS and the web, built with Flutter.

[Download the latest version](https://github.com/ASPTechInc/Purseleaf/releases/latest)

---

## Features

- **Money in and out** - Add, edit and delete entries, each with a date, category and note. Deleting
  can be undone.
- **Balances** - What you received, spent and have left, for each month or for all time.
- **Many currencies** - Each currency has a separate balance. Different currencies are never added
  together.
- **Spending charts** - See what you spend on each category and compare it with earlier months.
- **Monthly limits** - Set a limit for a category and see how much is left.
- **Recurring entries** - Rent, bills and salaries are added for you every week, month or year.
- **Your categories** - Add, rename and hide categories and choose their icons.
- **PIN lock** - Optionally ask for a PIN of 8 to 16 digits when the application opens. After three wrong PINs
  you have to wait before trying again. A recovery code lets you back in if you
  forget the PIN.
- **Search and sort** - Find entries by title, note or category and sort them by date, amount or
  title.
- **Encrypted backups** - Save everything to a `.backup` file, protected by a password and restore it
  on any device.
- **Export to a spreadsheet** - Save your entries as a CSV file.
- **Themes** - Follow the system or choose light or dark.
- **Automatic updates** - Optional, off by default and only in the APK from GitHub. Application stores such
  as F-Droid get a build [without this feature](#automatic-updates).
- **About** - Read what's new, the privacy policy and the licences inside the application, open the source
  code or report a problem.

## Future improvements

- **Translations** - Move the application's text into translation files, so that anyone can add a language.
- **Import from other applications** - Read CSV files from banks and other budget applications.
- **Reproducible builds** - Let anyone check that the APK was built from this source code.
- **Linux desktop version** - Publish it on Flathub.

---

## Screenshots

### Dark mode

| **Home** | **New entry** | **Search and sort** |
| :---: | :---: | :---: |
| <img alt="Home screen with balances and entries, dark theme" src="assets/screenshots/dark-theme/home-screen-dark.png" width="220" /> | <img alt="Form for a new entry, dark theme" src="assets/screenshots/dark-theme/new-entry-dark.png" width="220" /> | <img alt="Searching the entries, dark theme" src="assets/screenshots/dark-theme/search-and-sort-dark.png" width="220" /> |

| **Compare months** | **Monthly limits** | **Spending by category** |
| :---: | :---: | :---: |
| <img alt="Bar chart of spending in six months, dark theme" src="assets/screenshots/dark-theme/spending-dark.png" width="220" /> | <img alt="How much of each monthly limit is left, dark theme" src="assets/screenshots/dark-theme/limits-dark.png" width="220" /> | <img alt="Spending on each category compared with the month before, dark theme" src="assets/screenshots/dark-theme/by-category-dark.png" width="220" /> |

| **Recurring entries** | **Categories** | **Edit a category** |
| :---: | :---: | :---: |
| <img alt="List of recurring entries, dark theme" src="assets/screenshots/dark-theme/recurring-dark.png" width="220" /> | <img alt="List of categories with their limits, dark theme" src="assets/screenshots/dark-theme/categories-dark.png" width="220" /> | <img alt="Form for a category with its name, limit and icon, dark theme" src="assets/screenshots/dark-theme/edit-category-dark.png" width="220" /> |

| **PIN lock** | **Recovery code** | **Forgotten PIN** |
| :---: | :---: | :---: |
| <img alt="Number keys for entering the PIN, dark theme" src="assets/screenshots/dark-theme/pin-lock-dark.png" width="220" /> | <img alt="The recovery code shown when a PIN is set, dark theme" src="assets/screenshots/dark-theme/recovery-code-dark.png" width="220" /> | <img alt="Ways back in without the PIN, dark theme" src="assets/screenshots/dark-theme/forgotten-pin-dark.png" width="220" /> |

| **Encrypt a backup** | **Restore a backup** | **Backup, export and updates** |
| :---: | :---: | :---: |
| <img alt="Choosing a password for a backup, dark theme" src="assets/screenshots/dark-theme/backup-password-dark.png" width="220" /> | <img alt="Entering the password of a backup, dark theme" src="assets/screenshots/dark-theme/restore-password-dark.png" width="220" /> | <img alt="Settings for backups, export and automatic updates, dark theme" src="assets/screenshots/dark-theme/updates-dark.png" width="220" /> |

| **Choose a currency** | **Settings and theme** | **What's new** |
| :---: | :---: | :---: |
| <img alt="List of currencies, dark theme" src="assets/screenshots/dark-theme/choose-currency-dark.png" width="220" /> | <img alt="Settings with the theme, categories and PIN, dark theme" src="assets/screenshots/dark-theme/settings-dark.png" width="220" /> | <img alt="Release notes in the app, dark theme" src="assets/screenshots/dark-theme/whats-new-dark.png" width="220" /> |

| **About** |
| :---: |
| <img alt="Links to the documents, source code and issue tracker, dark theme" src="assets/screenshots/dark-theme/about-dark.png" width="220" /> |

### Light mode

| **Home** | **New entry** | **Search and sort** |
| :---: | :---: | :---: |
| <img alt="Home screen with balances and entries, light theme" src="assets/screenshots/light-theme/home-screen-light.png" width="220" /> | <img alt="Form for a new entry, light theme" src="assets/screenshots/light-theme/new-entry-light.png" width="220" /> | <img alt="Searching the entries, light theme" src="assets/screenshots/light-theme/search-and-sort-light.png" width="220" /> |

| **Compare months** | **Monthly limits** | **Spending by category** |
| :---: | :---: | :---: |
| <img alt="Bar chart of spending in six months, light theme" src="assets/screenshots/light-theme/spending-light.png" width="220" /> | <img alt="How much of each monthly limit is left, light theme" src="assets/screenshots/light-theme/limits-light.png" width="220" /> | <img alt="Spending on each category compared with the month before, light theme" src="assets/screenshots/light-theme/by-category-light.png" width="220" /> |

| **Recurring entries** | **Categories** | **Edit a category** |
| :---: | :---: | :---: |
| <img alt="List of recurring entries, light theme" src="assets/screenshots/light-theme/recurring-light.png" width="220" /> | <img alt="List of categories with their limits, light theme" src="assets/screenshots/light-theme/categories-light.png" width="220" /> | <img alt="Form for a category with its name, limit and icon, light theme" src="assets/screenshots/light-theme/edit-category-light.png" width="220" /> |

| **PIN lock** | **Recovery code** | **Forgotten PIN** |
| :---: | :---: | :---: |
| <img alt="Number keys for entering the PIN, light theme" src="assets/screenshots/light-theme/pin-lock-light.png" width="220" /> | <img alt="The recovery code shown when a PIN is set, light theme" src="assets/screenshots/light-theme/recovery-code-light.png" width="220" /> | <img alt="Ways back in without the PIN, light theme" src="assets/screenshots/light-theme/forgotten-pin-light.png" width="220" /> |

| **Encrypt a backup** | **Restore a backup** | **Backup, export and updates** |
| :---: | :---: | :---: |
| <img alt="Choosing a password for a backup, light theme" src="assets/screenshots/light-theme/backup-password-light.png" width="220" /> | <img alt="Entering the password of a backup, light theme" src="assets/screenshots/light-theme/restore-password-light.png" width="220" /> | <img alt="Settings for backups, export and automatic updates, light theme" src="assets/screenshots/light-theme/updates-light.png" width="220" /> |

| **Choose a currency** | **Settings and theme** | **What's new** |
| :---: | :---: | :---: |
| <img alt="List of currencies, light theme" src="assets/screenshots/light-theme/choose-currency-light.png" width="220" /> | <img alt="Settings with the theme, categories and PIN, light theme" src="assets/screenshots/light-theme/settings-light.png" width="220" /> | <img alt="Release notes in the app, light theme" src="assets/screenshots/light-theme/whats-new-light.png" width="220" /> |

| **About** |
| :---: |
| <img alt="Links to the documents, source code and issue tracker, light theme" src="assets/screenshots/light-theme/about-light.png" width="220" /> |

### Demonstration

<img alt="Adding an entry and changing the theme in Purseleaf" src="appDemo.gif" width="300" />

### Retake the screenshots

After changing the interface, run this to replace the screenshots here and in the store listing:

```bash
./scripts/take_screenshots.sh
```

It installs a version of the application with example data on an Android emulator and removes it afterwards.
It needs the Android SDK, Python 3 and Pillow (`python3 -m pip install Pillow`). If a screen is added or
renamed, update the list in [`tool/screenshots_app.dart`](tool/screenshots_app.dart). The pictures for the
store are chosen in [`scripts/screenshots.conf`](scripts/screenshots.conf).

---

## Project structure

```
lib/main.dart             Opens the database and starts the application
lib/app.dart              Themes and first screen
lib/services.dart         What the screens use from outside, so that tests can replace it
lib/data/                 Entries, money, storage, backups, settings: no user interface
lib/screens/              Home, entry form, currency list, settings, documents
lib/widgets/              Smaller pieces of the screens
lib/updates/              Optional GitHub updater
test/                     Unit and widget tests, in the same folders as lib/
android/app/src/          main/ is always built, plus githubUpdates/ or noUpdates/
tool/                     Opens every screen, for the screenshots
scripts/                  FOSS audit, emulator, screenshot and Android run scripts
.husky/                   Git hooks run before each commit and push
fastlane/metadata/        Store listing text and images
metadata/                 F-Droid build recipe
```

---

## Requirements

- Any operating system Flutter supports (Linux, macOS or Windows)
- [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.50 or newer on the stable channel
  (includes Dart 3.14)
- Android Studio or the Android SDK and JDK 17 for Android builds
- A Mac with Xcode for iOS builds
- Any IDE with Flutter support (VS Code, Android Studio, IntelliJ, etc.)

New to Flutter? Start with
[Write your first Flutter application](https://docs.flutter.dev/get-started/codelab), the
[Flutter cookbook](https://docs.flutter.dev/cookbook) and the
[online documentation](https://docs.flutter.dev/).

## Running application

Navigate to the project's root directory and install the dependencies first:

```bash
flutter pub get
```

### Run on an Android phone

1. Turn on **USB debugging** in the phone's developer options and connect it by USB.
2. Run the application:

   ```bash
   flutter run
   ```

### Run on an emulator

This starts an emulator if no phone is connected, creating one the first time:

```bash
./scripts/run-android.sh
```

In VS Code, choose **Purseleaf (Emulator)** in the Run and Debug panel instead.

### Run in a web browser

```bash
flutter run -d chrome

# Or print a local address to open in any browser
flutter run -d web-server
```

### Run the tests

```bash
flutter test

# Also measure how much of the code is tested (written to coverage/lcov.info)
flutter test --coverage
```

## Build an installable APK

Purseleaf builds entirely from source with free tools:

```bash
flutter pub get
flutter build apk --release
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`. Without your keystore it
is signed with the debug key, which is fine for testing on your device.

Pushing a version tag (e.g. `v1.0.0`) runs the same steps in GitHub Actions, signs the APK and AAB
and attaches them to a GitHub release; see
[Releasing the application](docs/DEVELOPER_NOTES.md#releasing-the-application).

### Automatic updates

The updater is left out unless you ask for it:

```bash
flutter build apk --release --dart-define=GITHUB_UPDATES=true
```

| Build                               | Updater | Extra Android permissions                 |
| ----------------------------------- | ------- | ----------------------------------------- |
| `flutter build apk` (F-Droid)       | No      | None                                      |
| With `GITHUB_UPDATES=true` (GitHub) | Yes     | Internet and installing updates to itself |

Turn it on in the application under **Settings > Update automatically**. Once a day it asks GitHub for the
latest release, downloads the APK, checks its SHA-256 hash and hands it to Android, which only accepts
an APK signed with the same key. Android asks you to confirm the first time. See the
[developer notes](docs/DEVELOPER_NOTES.md#github-updater).

## Data and privacy

- The PIN keeps other people out of the application, but does not encrypt the data.
- Entries are stored on the device. There is no account, cloud sync, analytics or advertising.
- Your data is yours: back it up or export it in an open format whenever you like.
- The application has no internet permission, except in the APK from GitHub, which needs it for updates. That
  build makes no connection until you turn updates on or tap **Check for updates**.
- Uninstalling the application deletes its data, so back it up first if you want to keep it. The
  Android application is left out of Google's cloud backup.

See the [privacy policy](PRIVACY_POLICY.md) for details.

## F-Droid metadata

This project includes [Fastlane](https://docs.fastlane.tools/getting-started/android/metadata/)
compatible metadata. This ensures that the application's listing, descriptions and changelogs are
maintained directly within source control for FOSS repository compatibility.

- Store listing: `fastlane/metadata/android/en-GB/`
- Build recipe: [`metadata/com.asptech.purseleaf.yml`](metadata/com.asptech.purseleaf.yml)

## Contributing and documentation

- [CONTRIBUTING.md](CONTRIBUTING.md): how to set up, check and submit changes
- [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md): how we treat each other
- [docs/DEVELOPER_NOTES.md](docs/DEVELOPER_NOTES.md): architecture, dependency upgrades, releases, application icon
- [CHANGELOG.md](CHANGELOG.md), [SECURITY.md](SECURITY.md), [PRIVACY_POLICY.md](PRIVACY_POLICY.md)
- [Other FOSS projects](docs/FOSS_PROJECTS.md) by the same developer

## Attribution

Purseleaf was inspired by
[Johannes Milke's Hive Database project](https://github.com/JohannesMilke/hive_database_example).

The Roboto font by Google is used under the [Apache Licence 2.0](LICENSES/Apache-2.0.txt).

## Licence

Purseleaf is released under the [MIT Licence](LICENSE).

The project follows the [REUSE specification](https://reuse.software): files without SPDX
headers are covered by [REUSE.toml](REUSE.toml) and CI runs `reuse lint`.

---

## Support

Developed by
[**ASPTechnologies Incorporation**](https://github.com/ASPTechInc 'GitHub ASPTechInc').
If you find Purseleaf useful, star the repository or consider
[Supporting the Developer](https://www.buymeacoffee.com/asptechinc).

[!["Buy Me A Coffee"](https://www.buymeacoffee.com/assets/img/custom_images/orange_img.png)](https://buymeacoffee.com/asptechinc)


[Back to top](#top)

<a id="bottom"></a>
