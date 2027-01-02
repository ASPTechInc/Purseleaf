# Developer notes

## Table of Contents

- [Overview](#overview)
- [FOSS and privacy principles](#foss-and-privacy-principles)
- [Architecture](#architecture)
- [Useful commands for developers](#useful-commands-for-developers)
- [Git hooks](#git-hooks)
- [Using a different GitHub account from VS Code](#using-a-different-github-account-from-vs-code)
- [Upgrading dependencies](#upgrading-dependencies)
- [Android permissions](#android-permissions)
- [Publishing on F-Droid](#publishing-on-f-droid)
- [Updating application version notes](#updating-application-version-notes)
- [Releasing the application](#releasing-the-application)
- [Application icon](#application-icon)
  - [Generating the launcher icons](#generating-the-launcher-icons)
  - [Adaptive icon safe zone](#adaptive-icon-safe-zone)
  - [Using GIMP to resize the logo](#using-gimp-to-resize-the-logo)
- [Testing GitHub workflows locally](#testing-github-workflows-locally)
- [Stop tracking files in Git](#stop-tracking-files-in-git)
- [Convert MP4 to GIF](#convert-mp4-to-gif)

---

## Overview

This document describes how Purseleaf is put together and the day-to-day tasks needed to work on
and release it. It complements the [README](/README.md) and [CONTRIBUTING](/CONTRIBUTING.md).

Purseleaf is a **Flutter** application written in **Dart** for Android, iOS and the web. The native
projects in `android/`, `ios/`, `macos/` and `web/` are committed.

---

## FOSS and privacy principles

Purseleaf is free and open-source software and keeps users' financial data on their device. Keep
these properties when changing the application; the FOSS audit enforces the ones marked (audited).

- **Offline** No feature may use the network, except the [GitHub updater](#github-updater), which is
  off by default both in the build and in the application. Other builds have no `INTERNET` permission.
- **No lock-in** Users can take all their data out in an open format. Include new fields in the
  [backup](#backup-file-format) and the CSV export.
- **No tracking** No analytics, crash reporting, adverts or update checks.
- **No proprietary code** (audited) No Google Play Services, Firebase or closed-source SDKs and every Dart
  dependency must have a free/open-source licence. Run `./scripts/foss_audit.sh` to check.
- **Minimal permissions** The application needs no Android permissions. Think twice before adding one.

---

## Architecture

| Folder or file      | Responsibility                                                             |
| ------------------- | -------------------------------------------------------------------------- |
| `lib/main.dart`     | Opens the database and creates the services                                |
| `lib/services.dart` | Passes the ledger, settings, files, links and updater to screens and tests |
| `lib/data/`         | Everything that can be tested without a screen                             |
| `lib/screens/`      | One file for each screen                                                   |
| `lib/updates/`      | The optional GitHub updater                                                |

`Ledger` and `Settings` are `ChangeNotifier`s. Screens listen to them with `ListenableBuilder` and
never touch the database themselves.

### Storage

Entries are kept in a [Hive](https://pub.dev/packages/hive_ce) box called `ledger`, as JSON text under
their id. No generated code is needed. The other boxes are:

| Box          | Contents                                                                        |
| ------------ | ------------------------------------------------------------------------------- |
| `categories` | New and changed categories, with their limits. The built-in ones are in the code |
| `recurring`  | Recurring entries and how many times each has been added                       |
| `settings`   | Theme, currency and update settings                                             |
| `lock`       | Salted hashes of the PIN and recovery code, wrong attempts, how long to wait    |

- **Never break existing users' data.** Do not rename the boxes, a JSON field, an `EntryKind`, a
  `Repeat`, the id of a built-in category, a key of `categoryIcons` or a currency code: all of them are
  saved.
- A new field must be optional in `Entry.fromJson`, because older entries and backups lack it.

### Money

Amounts are whole numbers of the currency's smallest unit (pence, cents), so adding them never causes
rounding errors. `Money` in `lib/data/currency.dart` knows how many decimals each currency has. Never
lower that number for a currency: saved amounts such as `12.50` could no longer be read.

### Backup file format

A `.backup` file is UTF-8 JSON:

```json
{
  "app": "purseleaf",
  "format": 1,
  "created": "2026-12-31T09:00:00.000Z",
  "entries": [
    {
      "id": "mjt3x0k1-1a2b3c",
      "date": "2026-12-31",
      "kind": "expense",
      "title": "Rent",
      "amount": "800.00",
      "currency": "GBP",
      "category": "home",
      "note": ""
    }
  ],
  "categories": [
    {
      "id": "food",
      "name": "Groceries",
      "icon": "restaurant",
      "hidden": false,
      "limit": { "amount": "250.00", "currency": "GBP" }
    }
  ],
  "recurring": [{ "entry": {}, "repeat": "monthly", "added": 3 }]
}
```

`entry` has the same fields as an item of `entries`. Only categories that are new or changed are listed.
The PIN is never in a backup.

With a password, the whole of the above is encrypted and the file looks like this instead. All but the
numbers are Base64:

```json
{
  "app": "purseleaf",
  "encrypted": {
    "cipher": "AES-256-GCM",
    "kdf": "Argon2id",
    "memory": 19456,
    "iterations": 2,
    "salt": "...",
    "nonce": "...",
    "tag": "...",
    "data": "..."
  }
}
```

Argon2id (one lane, 32-byte output) turns the password and salt into the key. Its memory, in KiB and
iterations are stored in the file, so they can be raised in `BackupCipher` without breaking old backups.
The password is not stored anywhere. Any standard library can decrypt the file, so users are not tied to
the application. The encryption itself comes from the [`cryptography`](https://pub.dev/packages/cryptography)
package; never write one yourself.

Restoring adds the items whose `id` is not in the application yet and leaves the others alone. If any item is
invalid, nothing is restored. Raise `Backup.formatVersion` only if older versions of the application
could not read the new files and keep reading every older format.

### Recurring entries

`RecurringEntries.addDue` runs when the application opens, when it comes back to the front and after a recurring
entry is saved. Nothing runs in the background, so entries that fell due while the application was closed are
added, with the right dates, the next time it opens. The number already added is stored, so an entry the
user deletes does not come back.

### PIN lock

`AppLock` stores a PBKDF2-HMAC-SHA256 hash of the PIN with a random salt. After every three wrong PINs
the user has to wait 1, 5, 15 and then 60 minutes; closing the application does not reset this. The application locks
when it opens and after a minute in the background.

A user who forgets the PIN can remove it with the recovery code, which is shown once when the PIN is
set and stored only as a hash. It has 16 random characters, so it cannot be guessed. Without it, the
only way on is to erase everything and restore a backup. There is deliberately no other way in: in an
open-source application, everyone could read how it works.

Know the limits before relying on it. The database is not encrypted, so the lock does not protect
against someone who can read the application's files, for example on a rooted phone.

The wait does not use the time of day, which anyone can change. `BootClock` reads the time since the phone
was started instead. Restarting the phone resets that, so the wait then starts again. Outside Android, it
counts the time since the application was opened.

### GitHub updater

One switch, `--dart-define=GITHUB_UPDATES=true`, controls it. It is off by default because F-Droid and
Google Play do not accept applications that update themselves.

| Part                                | With the switch                  | Without it (default)               |
| ----------------------------------- | -------------------------------- | ---------------------------------- |
| `updatesBuiltIn` in `lib/updates/`  | True                             | False; the compiler drops the code |
| Kotlin folder in `android/app/src/` | `githubUpdates` (installer)      | `noUpdates` (an empty function)    |
| Android manifest                    | Internet and install permissions | No permissions                     |

`release.yml` turns it on for the APK attached to GitHub releases and not for the AAB. The FOSS audit
and the tests check that it stays off in the F-Droid recipe.

The updater reads the latest GitHub release and needs an asset called `Purseleaf-v<version>.apk`, for
which GitHub publishes a SHA-256 hash. Every release must be signed with the same key or Android
refuses it. The application installs an update only while the home screen is open, so it never interrupts
writing an entry.

### In-application documents

`CHANGELOG.md`, `PRIVACY_POLICY.md` and `LICENSE` are bundled as assets and shown under Settings.
What's new makes one card from each version heading in the changelog, such as
`# [v1.0.0](link) (2026-12-31)`. `MarkdownView` understands headings, paragraphs, bullets, bold, code
and links only, so keep those files to that.

### Web version

`web/flutter_bootstrap.js` serves the CanvasKit renderer with the application and Roboto is bundled in
`assets/fonts/`, so that the page does not load them from Google. Flutter still downloads a font from
Google Fonts if text contains characters that Roboto lacks.

---

## Useful commands for developers

| Command                          | What it does                                     |
| -------------------------------- | ------------------------------------------------ |
| `flutter run`                    | Run on the connected device                      |
| `./scripts/run-android.sh`       | Run on a phone or start an emulator if none      |
| `flutter test`                   | Run the tests                                    |
| `flutter analyze`                | Static analysis                                  |
| `dart format .`                  | Format the code                                  |
| `dart fix --dry-run` / `--apply` | Preview / apply automatic lint fixes             |
| `flutter pub outdated`           | List packages with newer versions                |
| `./scripts/foss_audit.sh`        | FOSS audit of the dependencies and Android build |
| `reuse lint`                     | Check licensing metadata                         |

---

## Git hooks

The hooks live in `.husky/`. They are plain shell scripts, so Node.js is not needed. Turn them on
once per clone:

```bash
git config core.hooksPath .husky
```

- **pre-commit** (when Dart files are staged): checks the formatting of the staged Dart files and
  analyses the project.
- **pre-push**: checks the formatting of all Dart files, analyses the project and runs all tests.

In an emergency, skip them with `git commit --no-verify` or `git push --no-verify`; CI still runs
every check.

---

## Using a different GitHub account from VS Code

The GitHub CLI (`gh`) and VS Code store their logins separately, so `gh` and Git can use one account while VS Code
stays signed in to another.

1. In your browser, sign in to GitHub as the account that has access to this repository. Then log in with `gh` and make
   Git use that login:

   ```bash
   gh auth login --hostname github.com --git-protocol https --web
   gh auth setup-git
   ```

2. Check the account. The remote should start with `https://github.com/`; with `git@github.com:`, your SSH key decides
   the account instead.

   ```bash
   gh auth status
   git remote -v
   ```

3. Set the commit author for this repository only, because logging in does not change it:

   ```bash
   git config user.name "Your Name"
   git config user.email "you@example.com"
   ```

If Git still uses the wrong account:

- **VS Code supplies a separate login:** add these to your VS Code _user_ settings (not `.vscode/`) and open a new
  terminal. Extensions stay signed in.

  ```json
  "github.gitAuthentication": false,
  "git.terminalAuthentication": false
  ```

- **A token overrides `gh`:** if `gh auth status` mentions `GH_TOKEN` or `GITHUB_TOKEN`, run
  `unset GH_TOKEN GITHUB_TOKEN` and remove it from your shell's startup file.
- **`gh` has several accounts:** choose one with `gh auth switch --user USERNAME`.

---

## Upgrading dependencies

```bash
flutter pub outdated
flutter pub upgrade --major-versions
flutter analyze && flutter test
./scripts/foss_audit.sh
```

Commit `pubspec.lock` with `pubspec.yaml`, so that everyone, including F-Droid, builds with the same
versions. Dependabot opens weekly pull requests for Dart packages, Gradle and GitHub Actions.

The workflows name each action by its commit, because a tag can be moved to other code. Dependabot
updates these too.

When upgrading Flutter, change the version in `.github/workflows/*.yml` and in
`metadata/com.asptech.purseleaf.yml` too.

---

## Android permissions

The main manifest requests no permissions. `INTERNET` is in the debug and profile manifests, where
Flutter needs it for hot reload and debugging and in the one for the [GitHub updater](#github-updater).

To see the permissions of a release build:

```bash
flutter build apk --release
$ANDROID_HOME/build-tools/<version>/aapt2 dump permissions build/app/outputs/flutter-apk/app-release.apk
```

`DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` may be listed. AndroidX adds it for the application's own internal
use; it gives no access to anything.

If a new feature needs a permission, update [PRIVACY_POLICY.md](/PRIVACY_POLICY.md) as well.

---

## Publishing on F-Droid

- **Store listing**: F-Droid reads the title, descriptions, changelogs and images from
  [`fastlane/metadata/android/en-GB/`](/fastlane/metadata/android/en-GB/).
- **Build recipe**: [`metadata/com.asptech.purseleaf.yml`](/metadata/com.asptech.purseleaf.yml).
  To submit the application, open a merge request that adds this file to
  [fdroiddata](https://gitlab.com/fdroid/fdroiddata).
- **Versioning**: F-Droid detects new versions from git tags (`v1.0.0`) and the version line in
  `pubspec.yaml`.
- **Signing**: F-Droid signs the APK with its key unless the build is reproducible. Users cannot
  switch between F-Droid and GitHub builds without uninstalling, which deletes their data.

---

## Updating application version notes

To release a new version:

1. Add an entry for the new version to [CHANGELOG.md](/CHANGELOG.md). Users read it in the application.
2. Update `version` in [pubspec.yaml](/pubspec.yaml), e.g. `1.0.1+2` and `appVersion` in
   `lib/app_info.dart`; a test checks that they match. The number after `+` is the
   Android `versionCode` and must go up with every release.
3. Add a changelog text file for the store listing in
   [fastlane/metadata/android/en-GB/changelogs](/fastlane/metadata/android/en-GB/changelogs).
   Name it after the new **versionCode** (e.g. `2.txt`) and keep it under 500 characters.

---

## Releasing the application

The [release.yml](/.github/workflows/release.yml) workflow signs the release build with your upload
key and attaches the APK and AAB to a GitHub release.

### Create a keystore file

> Replace `keystore.jks` and `key-alias` with your desired values. Keep the keystore and its
> passwords safe; you need the same key for every future update.

```bash
keytool -genkeypair \
  -v \
  -keystore keystore.jks \
  -alias key-alias \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000
```

### Encode the keystore file

The workflow decodes this value back into a keystore on the runner.

```bash
base64 -i keystore.jks | tr -d '\n' > keystore.base64
```

### Create environment secrets in the GitHub repository

In **Settings --> Environments**, create an environment called `release` and add these secrets to it. Do
not add them as repository secrets because the approval described in the next section only protects
secrets stored in the `release` environment.

```txt
KEYSTORE_FILE_NAME # e.g. keystore.jks
KEYSTORE_CONTENT   # contents of keystore.base64
KEYSTORE_PASSWORD
KEY_ALIAS
KEY_PASSWORD
```

### Require approval for each release

With this, the signing key cannot be used until a reviewer agrees, even if someone manages to push a tag. In
**Settings --> Environments --> release**:

1. Tick **Required reviewers**, add yourself (and anyone else who may approve) and save.
2. Leave **Prevent self-review** off if you are the only maintainer. Otherwise, you could not approve your
   releases.
3. Untick **Allow administrators to bypass configured protection rules**.
4. Under **Deployment branches and tags**, choose **Selected branches and tags** and add a tag rule `v*`.

After you push a version tag, the workflow stops at **Waiting for review**. Open it under **Actions**,
check that the tag and commit are yours, then choose **Review deployments --> release --> Approve and
deploy**.

### Create an application release

Push a tag `v<version>` that matches the version in `pubspec.yaml` and points at a commit on `main`.
The workflow fails if they disagree.

```bash
git checkout main
git tag v1.0.0
git push origin v1.0.0
```

#### Rebuild an existing tag

> Replace v1.0.0 with the actual tag version. Make sure all commits have been pushed to GitHub
> first so that the tag includes the latest changes.

If there are new commits on `main` since the tag was created, move the tag to the latest commit:

```bash
git tag -f v1.0.0 && git push origin v1.0.0 --force
```

If the tag already points at the latest commit, the force push does nothing ("Everything
up-to-date") and the release workflow does not run. Delete the tag on GitHub and push it again
instead, so GitHub sees a new tag:

```bash
git push origin :refs/tags/v1.0.0
git tag -f v1.0.0
git push origin v1.0.0
```

The existing GitHub release for the tag is updated with the new build; you do not need to delete
it first.

### Building without GitHub Actions

Copy `android/app/keystore.properties.example` to `android/app/keystore.properties`, fill in your
keystore details and run `flutter build apk --release`. Git ignores both the properties file and the
keystore. Use one signing key consistently, whichever route you choose.

---

## Application icon

### Generating the launcher icons

[`flutter_launcher_icons`](https://pub.dev/packages/flutter_launcher_icons) creates every launcher
icon size from the image set under `flutter_launcher_icons` in `pubspec.yaml`. Run it after changing
the logo:

```bash
dart run flutter_launcher_icons
```

### Adaptive icon safe zone

Android launchers apply their mask to adaptive icons:

```text
       square
    ┌───────────┐
    │           │
    │   LOGO    │
    │           │
    └───────────┘

       circle
       ╭───────╮
      /         \
     |   LOGO    |
      \         /
       ╰───────╯

    rounded square
    ╭───────────╮
    │           │
    │   LOGO    │
    │           │
    ╰───────────╯
```

Keep the important part of the logo within roughly the central two-thirds of the canvas (about
680 × 680 of a 1024 × 1024 image or 350 × 350 of a 512 × 512 one) so that no mask cuts it off.
The steps below work for any canvas size.

### Using GIMP to resize the logo

A 512×512 size logo or of any other size can be resized with GIMP while keeping the canvas at
512×512 while making the actual logo smaller by adding transparent padding around it. It can be
done using GIMP.

#### Expected result

Start with:

```text
512 × 512 PNG
┌──────────────────────────────┐
│                              │
│      ██████████████████      │
│      ██████████████████      │
│      ██████████████████      │
│                              │
└──────────────────────────────┘
```

Make it something like:

```text
512 × 512 PNG
┌──────────────────────────────┐
│                              │
│                              │
│          ████████            │
│          ████████            │
│          ████████            │
│                              │
│                              │
└──────────────────────────────┘
```

The area around the logo remains **transparent**.

Then Android puts that foreground over the background colour.

#### Step 1. Open your logo in GIMP

In GIMP:

**File --> Open**

Select your 512×512 PNG.

First check:

**Image --> Image Properties**

You should see:

```text
Width: 512 px
Height: 512 px
```

---

#### Step 2. Make sure the image has transparency

Look at the Layers panel.

Right-click your logo layer.

If you see:

**Add Alpha Channel**

click it.

If you instead see:

**Remove Alpha Channel**

then the layer already has transparency.

---

#### Step 3. Duplicate the original layer

Before changing anything, duplicate the layer to have a backup if anything goes wrong:

**Layer --> Duplicate Layer**

You'll now have something like:

```text
Layers
────────────────────
Logo copy       ← work on this
Logo            ← original backup
────────────────────
```

You can hide the original layer by clicking its eye icon.

---

#### Step 4. Scale the logo itself using Layer

Select the logo layer and use:

**Layer --> Scale Layer**

You'll get a dialogue.

If your current logo layer is 512×512, you can change it to something smaller.
350 px x 350 px is the recommended resize option.

For example:

```text
Width: 350 px
Height: 350 px
```

Make sure the **chain/link icon is locked**, so the aspect ratio stays correct.

Then click:

**Scale**

Now your logo layer is 350×350.

---

#### Step 5. Centre the smaller logo

Use:

**Layer --> Layer to Image Size**

This makes the layer's canvas 512×512 again while preserving the smaller logo.

Then use:

**Alignment Tool**

or manually position the logo in the centre.

An easier method in recent GIMP versions is:

**Tools --> Transform Tools --> Align**

Select the logo layer and align it:

```text
Horizontal: Centre
Vertical: Centre
```

You want:

```text
512 × 512 canvas

┌──────────────────────────────┐
│                              │
│                              │
│           ██████             │
│          ████████            │
│           ██████             │
│                              │
│                              │
└──────────────────────────────┘
```

---

#### Step 6. Alternatively, use GIMP's Scale Tool

Select the **Scale Tool**:

**Tools --> Transform Tools --> Scale**

Then click on your logo.

You can interactively shrink it.

For example, start with:

```text
512 × 512
```

and experiment with:

```text
400 × 400
350 × 350
300 × 300
```

until the visual size looks right.

Remember: **the actual logo doesn't necessarily need to be a particular pixel size**. What matters
is how large it appears once Android applies its launcher mask.

---

#### Step 7. Important: Don't make the white background part of the PNG

This is particularly important for adaptive icons.

Your final foreground PNG should look like:

```text
ic_launcher_foreground.png

512 × 512

┌──────────────────────────────┐
│                              │
│                              │
│           YOUR               │
│           LOGO               │
│                              │
│                              │
└──────────────────────────────┘

       transparent
```

**Not:**

```text
┌──────────────────────────────┐
│            WHITE             │
│                              │
│           LOGO               │
│                              │
│            WHITE             │
└──────────────────────────────┘
```

The background colour is set separately, with `adaptive_icon_background` in `pubspec.yaml`.

---

#### Step 8. Export it from GIMP

Once you're happy with the size:

**File --> Export As**

Name it:

```text
ic_launcher_foreground.png
```

Put it in `assets/images/` and reference it as `adaptive_icon_foreground` in `pubspec.yaml`, then
follow [Generating the launcher icons](#generating-the-launcher-icons).

When exporting, make sure you're keeping the **alpha/transparency**.

If GIMP shows an option related to saving transparency, don't remove it.

---

#### Step 9. What size should the logo be?

For a 512×512 foreground, start around:

##### Option A — moderately small

```text
Logo: ~350 × 350
Canvas: 512 × 512
```

##### Option B — noticeably smaller

```text
Logo: ~300 × 300
Canvas: 512 × 512
```

##### Option C — quite small

```text
Logo: ~250 × 250
Canvas: 512 × 512
```

---

## Testing GitHub workflows locally

[**`act`**](https://github.com/nektos/act) runs your `.github/workflows/` files locally inside
Docker containers, without pushing to GitHub or using Actions minutes.

### Installation

- **macOS (Homebrew)**
  ```bash
  brew install act
  ```
- **Linux**
  ```bash
  curl -s https://raw.githubusercontent.com/nektos/act/master/install.sh | sudo bash
  ```
- **Windows (Chocolatey / Scoop)**
  ```bash
  choco install act
  # or
  scoop install act
  ```

### Add to path

```bash
echo 'export PATH="$HOME/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

### Create hidden files

Create these files in the project root directory.

.secrets

```bash
# Contents of .secrets
GITHUB_TOKEN=<github-personal-access-token>
```

### Add your user to the docker group

```bash
# Add your user to the docker group
sudo usermod -aG docker $USER

# Install 'newgrp' command
sudo apt install util-linux-extra

# Apply the group changes
newgrp docker

# Verify the fix
docker ps
```

> If changes do not take effect, log out and log back in

### Common commands

> Alternatively, the `act` command can be executed as `~/bin/act`

```bash
# List all jobs in the workspace
act -l

# Run the CI lint job as for a pull request
act pull_request -j lint -W .github/workflows/ci.yml

# Run the tests job
act pull_request -j unit-test -W .github/workflows/ci.yml

# Dry run of the release workflow (shows steps without executing them)
act push --secret-file .secrets -n -W .github/workflows/release.yml

# If you get "DNS error" or "Name resolution failure", try host networking:
# act pull_request -j lint -W .github/workflows/ci.yml --network host
```

> [!NOTE]
> Given that `act` uses Docker containers to run workflows, you will need **Docker** (or an
> alternative like Podman) installed and running. A full release build also needs the Android SDK
> inside the container, so it is easier to test releases on GitHub with a throwaway tag.

---

## Stop tracking files in Git

The command, `git rm -r --cached <name-of-file-or-directory>` will remove the specified file or
folder from Git's index (the staging area) without deleting the actual files from your computer.

> The commands must be executed in the project root directory

```bash
# e.g. stop tracking the generated build/ folder if it was committed by mistake

git rm -r --cached build/

# Commit the change
git commit -m "Stop tracking generated build/ directory"
```

---

## Convert MP4 to GIF

### Install ffmpeg & gifsicle

- Linux (Ubuntu/Debian): `sudo apt update && sudo apt install ffmpeg gifsicle`
- macOS: `brew install ffmpeg gifsicle`
- Windows: Install via `winget install ffmpeg` or download from [ffmpeg.org](https://ffmpeg.org/).

```bash

ffmpeg -i input.mp4 -vf "fps=15,scale=720:-1:flags=lanczos,split[s0][s1];[s0]palettegen[p];[s1][p]paletteuse" output.gif

# Lossy compression
gifsicle -O3 --lossy=80 output.gif -o optimised.gif
```

### Insert GIF in README.md

```html
<p align="center">
  <img src="optimised.gif" width="600" alt="Application demo" />
</p>
```
