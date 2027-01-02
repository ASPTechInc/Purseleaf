import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purseleaf/app_info.dart';
import 'package:purseleaf/data/backup.dart';
import 'package:purseleaf/updates/updater.dart';

import '../helpers.dart';

void main() {
  testWidgets('the theme follows the system until one is chosen', (
    tester,
  ) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    final app = await TestApp.start(tester);
    expect(brightness(tester), Brightness.dark);

    await TestApp.openSettings(tester, 'Light');
    await TestApp.tap(tester, 'Light');
    expect(brightness(tester), Brightness.light);
    await TestApp.tap(tester, 'Dark');
    expect(brightness(tester), Brightness.dark);
    expect(app.settings.themeMode, ThemeMode.dark);

    await TestApp.tap(tester, 'System');
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(brightness(tester), Brightness.light);
  });

  testWidgets('the currency for new entries can be changed', (tester) async {
    final app = await TestApp.start(tester);
    await TestApp.openSettings(tester, 'Currency');
    await TestApp.tap(tester, 'Currency');
    await tester.enterText(find.byType(TextField).last, 'jamaican');
    await tester.pumpAndSettle();
    await TestApp.tap(tester, 'Jamaican dollar');

    expect(app.settings.currency, 'JMD');
    expect(find.text('Jamaican dollar (JMD)'), findsOneWidget);
  });

  group('backup', () {
    const password = 'correct horse';

    Future<void> enterPassword(
      WidgetTester tester,
      String first, [
      String? second,
    ]) async {
      await tester.enterText(find.byType(TextFormField).first, first);
      if (second != null) {
        await tester.enterText(find.byType(TextFormField).last, second);
      }
      await TestApp.tap(
        tester,
        second == null ? 'Restore' : 'Encrypt and save',
      );
    }

    testWidgets('is encrypted and needs its password', (tester) async {
      final app = await TestApp.start(tester, entries: [entry('Rent', 100)]);
      await TestApp.openSettings(tester, 'Create a backup');
      await TestApp.tap(tester, 'Create a backup');
      await enterPassword(tester, 'short', 'short');
      expect(find.text('Use at least 8 characters'), findsOneWidget);
      await enterPassword(tester, password, 'different');
      expect(find.text('The passwords are different'), findsOneWidget);
      expect(app.files.savedBytes, isNull);

      await enterPassword(tester, password, password);
      expect(
        app.files.savedName,
        matches(r'^purseleaf-\d{4}-\d\d-\d\d\.backup$'),
      );
      expect(find.text('Saved 1 entry'), findsOneWidget);
      expect(utf8.decode(app.files.savedBytes!), isNot(contains('Rent')));

      await app.ledger.remove(app.ledger.entries.single);
      app.files.file = app.files.savedBytes;
      await TestApp.tap(tester, 'Restore backup');
      await enterPassword(tester, 'wrong password');
      expect(find.textContaining('The password is wrong'), findsOneWidget);
      expect(app.ledger.isEmpty, isTrue);
      await enterPassword(tester, password);
      expect(find.text('Restored 1 entry'), findsOneWidget);
      expect(app.ledger.entries.single.title, 'Rent');
    });

    testWidgets('the password can be shown and the dialogue cancelled', (
      tester,
    ) async {
      final app = await TestApp.start(tester, entries: [entry('Rent', 100)]);
      await TestApp.openSettings(tester, 'Create a backup');
      await TestApp.tap(tester, 'Create a backup');
      EditableText field() => tester.widget(find.byType(EditableText).first);
      expect(field().obscureText, isTrue);
      await tester.tap(find.byTooltip('Show the password').first);
      await tester.pump();
      expect(field().obscureText, isFalse);

      await TestApp.tap(tester, 'Cancel');
      expect(find.text('Protect the backup'), findsNothing);
      expect(app.files.savedBytes, isNull);
    });

    testWidgets('a file this version cannot read is explained', (tester) async {
      await TestApp.start(
        tester,
        files: FakeFiles(
          file: utf8.encode('{"app":"purseleaf","encrypted":{"cipher":"new"}}'),
        ),
      );
      await TestApp.openSettings(tester, 'Restore backup');
      await TestApp.tap(tester, 'Restore backup');
      await enterPassword(tester, password);
      expect(find.textContaining('Nothing was restored.'), findsOneWidget);
    });

    testWidgets('can be saved without a password', (tester) async {
      final app = await TestApp.start(tester, entries: [entry('Rent', 100)]);
      await TestApp.openSettings(tester, 'Create a backup');
      await TestApp.tap(tester, 'Create a backup');
      await TestApp.tap(tester, 'Save without a password');
      expect(find.text('Saved 1 entry'), findsOneWidget);

      app.files.file = app.files.savedBytes;
      await TestApp.tap(tester, 'Restore backup');
      expect(
        find.text('Restored 0 entries. 1 entry already here'),
        findsOneWidget,
      );
      expect(app.ledger.entries, hasLength(1));
    });

    testWidgets('a damaged file changes nothing', (tester) async {
      final app = await TestApp.start(
        tester,
        files: FakeFiles(file: utf8.encode('hello')),
      );
      await TestApp.openSettings(tester, 'Restore backup');
      await TestApp.tap(tester, 'Restore backup');
      expect(
        find.text('Nothing was restored. This is not a Purseleaf backup file.'),
        findsOneWidget,
      );
      expect(app.ledger.isEmpty, isTrue);
    });

    testWidgets('handles empty ledgers, cancelling and errors', (tester) async {
      final app = await TestApp.start(tester);
      await TestApp.openSettings(tester, 'Export to a spreadsheet');
      await TestApp.tap(tester, 'Create a backup');
      expect(find.text('There are no entries to save yet'), findsOneWidget);
      expect(app.files.savedName, isNull);

      await app.ledger.save(entry('Rent', 100));
      ScaffoldMessenger.of(tester.element(find.text('Create a backup')))
          .removeCurrentSnackBar();
      app.files.cancelled = true;
      await TestApp.tap(tester, 'Create a backup');
      await TestApp.tap(tester, 'Save without a password');
      await TestApp.tap(tester, 'Restore backup');
      expect(find.byType(SnackBar), findsNothing);

      app.files.fails = true;
      await TestApp.tap(tester, 'Create a backup');
      await TestApp.tap(tester, 'Save without a password');
      expect(find.text('The file could not be saved'), findsOneWidget);
      await TestApp.tap(tester, 'Restore backup');
      expect(find.text('The file could not be opened'), findsOneWidget);
    });

    testWidgets('exports a spreadsheet', (tester) async {
      final app = await TestApp.start(tester, entries: [entry('Rent', 100)]);
      await TestApp.openSettings(tester, 'Export to a spreadsheet');
      await TestApp.tap(tester, 'Export to a spreadsheet');
      expect(app.files.savedName, endsWith('.csv'));
      expect(utf8.decode(app.files.savedBytes!), contains(',Rent,1.00,GBP,'));
      expect(() => Backup.decode(app.files.savedBytes!), throwsFormatException);
    });
  });

  group('about', () {
    testWidgets("what's new, privacy and licence open in the application", (
      tester,
    ) async {
      final app = await TestApp.start(tester);
      for (final (item, text) in [
        ("What's new", 'v${AppInfo.version}'),
        ('Privacy policy', 'Data we process'),
        ('Licence', 'Permission is hereby granted'),
      ]) {
        await TestApp.openSettings(tester, item);
        await tester.runAsync(() async {
          await tester.tap(find.text(item));
          // Reading a bundled file needs real time to pass.
          await Future<void>.delayed(const Duration(milliseconds: 200));
        });
        await tester.pumpAndSettle();
        expect(find.textContaining(text), findsWidgets, reason: item);
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
      expect(app.openedLinks, isEmpty);
    });

    testWidgets(
      'only the source code and problem links leave the application',
      (tester) async {
        final app = await TestApp.start(tester);
        await TestApp.openSettings(tester, 'Source code');
        expect(find.byIcon(Icons.open_in_new), findsNWidgets(2));
        await TestApp.tap(tester, 'Source code');
        await TestApp.scrollTo(tester, 'Report a problem');
        await TestApp.tap(tester, 'Report a problem');
        expect(app.openedLinks, [
          'https://github.com/ASPTechInc/Purseleaf',
          'https://github.com/ASPTechInc/Purseleaf/issues',
        ]);

        app.linksWork = false;
        await TestApp.tap(tester, 'Report a problem');
        expect(find.textContaining('Could not open'), findsOneWidget);
      },
    );

    testWidgets('lists the open-source packages', (tester) async {
      await TestApp.start(tester);
      await TestApp.openSettings(tester, 'Open-source packages');
      await tester.tap(find.text('Open-source packages'));
      // Not pumpAndSettle: a spinner shows while the licences are read.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(LicensePage), findsOneWidget);
    });
  });

  group('updates', () {
    testWidgets('are not offered in builds without the updater', (
      tester,
    ) async {
      await TestApp.start(tester);
      await TestApp.openSettings(tester, 'Report a problem');
      expect(
        find.text('Update automatically', skipOffstage: false),
        findsNothing,
      );
    });

    testWidgets('turning them on checks at once', (tester) async {
      final app = await TestApp.start(
        tester,
        updates: FakeSource(version: AppInfo.version),
      );
      await TestApp.openSettings(tester, 'Check for updates');
      await TestApp.tap(tester, 'Update automatically');
      expect(app.settings.automaticUpdates, isTrue);
      expect(find.text('You have the latest version'), findsOneWidget);
    });

    testWidgets('a manual check offers the new version', (tester) async {
      final source = FakeSource(problem: 'Could not reach GitHub.');
      final app = await TestApp.start(tester, updates: source);
      await TestApp.openSettings(tester, 'Check for updates');
      await TestApp.tap(tester, 'Check for updates');
      expect(find.text('Could not reach GitHub.'), findsOneWidget);

      source
        ..problem = null
        ..version = '9.0.0';
      await TestApp.tap(tester, 'Check for updates');
      expect(find.text('Install version 9.0.0'), findsOneWidget);
      expect(app.updater!.status, UpdateStatus.ready);
    });
  });
}
