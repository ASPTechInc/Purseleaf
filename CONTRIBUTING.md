# Contributing to Purseleaf

Thanks for your interest in contributing to **Purseleaf**!
Purseleaf is a free open source (FOSS) budget monitor and expense tracker and your contributions
help make it better for everyone. Please follow the [code of conduct](/CODE_OF_CONDUCT.md).

---

## How to contribute

1. **Fork the repository** to your GitHub account.
2. **Clone your fork** to your local machine.
3. **Install dependencies** and turn on the Git hooks (Flutter 3.50 or newer is required):
   ```bash
   flutter pub get
   git config core.hooksPath .husky
   ```
4. **Create a new branch** for your work:
   ```bash
   git checkout -b feature/your-feature-name
   ```
5. **Make your changes**. Follow the project's code style (see below).
6. **Run the checks** to make sure nothing is broken (see [Checks](#checks)).
7. **Commit your changes** with clear and descriptive messages.
8. **Push to your fork**:
   ```bash
   git push origin feature/your-feature-name
   ```
9. **Create a pull request** from your fork's branch to the `main` branch of the original
   repository.

---

## Good first issues

New to the project? Look for issues labelled
[`good first issue`](https://github.com/ASPTechInc/Purseleaf/issues?q=is%3Aissue+is%3Aopen+label%3A%22good+first+issue%22).
Comment on one to say you're working on it so nobody duplicates the effort. The
[possible future features](/README.md#future-improvements) in the README are also welcome.

---

## Technical stack

- **Language**: [Dart](https://dart.dev/)
- **Framework**: [Flutter](https://flutter.dev/) (Android, iOS and web)
- **Storage**: [Hive](https://pub.dev/packages/hive_ce), through the maintained `hive_ce` packages
- **User interface**: [`material_ui`](https://pub.dev/packages/material_ui), Material Design 3

See the [project structure in the README](/README.md#project-structure) and the
[developer notes](/docs/DEVELOPER_NOTES.md) for how the code is organised.

---

## Code style

- **Formatting**: `dart format` formats the code; don't format by hand. Markdown is wrapped by hand
  at about 100 characters.
- **Lints**: Keep `flutter analyze` clean. The rules are in `analysis_options.yaml`.
- **Themes**: Check UI changes in both light and dark mode.
- **Stored data**: Never break existing users' data. Do not rename anything that is saved; see
  [Storage](/docs/DEVELOPER_NOTES.md#storage).
- **FOSS and privacy**: Do not add network calls, analytics, crash reporting, adverts, Google Play
  Services/Firebase or any closed-source dependency and do not add Android permissions without
  discussion. The only exception is the optional
  [GitHub updater](/docs/DEVELOPER_NOTES.md#github-updater).
- **Accessibility**: Give icon-only buttons a tooltip or semantic label and try UI changes with
  TalkBack or VoiceOver and a large font size.
- **Keep PRs focused**: Small, single-purpose changes are easier to review and safer to merge.

---

## Checks

Before opening a pull request, run:

```bash
dart format .
flutter analyze
flutter test
flutter build apk --debug

# If you changed dependencies or the Android build
./scripts/foss_audit.sh

# If you added files (https://reuse.software)
reuse lint
```

The [Git hooks](/docs/DEVELOPER_NOTES.md#git-hooks) run the first three for you.

Add or update tests in `test/` when you change logic, stored data or what a screen shows or does.

---

## Reporting issues

If you find a bug or have a feature request, please
[open an issue](https://github.com/ASPTechInc/Purseleaf/issues) and include:

- a clear title and description
- steps to reproduce (for bugs)
- expected vs actual behaviour
- screenshots, recordings or logs if helpful
- your platform and its version

Please don't post your real entries; use made-up ones in screenshots. Report security problems
privately, as described in [SECURITY.md](/SECURITY.md).

---

## Pull request checklist

Before submitting your PR, please ensure:

- [ ] `dart format`, `flutter analyze` and `flutter test` pass and new logic has tests.
- [ ] No new network access, tracking, proprietary dependency or Android permission.
- [ ] Entries saved by earlier versions can still be read.
- [ ] You tested the change in the application (light and dark mode for UI changes).
- [ ] Your PR description clearly explains the change.
- [ ] You kept the scope focused and avoided unrelated edits.

---

## Questions or help

If you have questions or need help setting up the environment, please
[open an issue](https://github.com/ASPTechInc/Purseleaf/issues).
