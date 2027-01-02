import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purseleaf/data/entry.dart';
import 'package:purseleaf/updates/updater.dart';

import '../helpers.dart';

void main() {
  testWidgets('the intro leads to an empty ledger', (tester) async {
    await TestApp.start(tester);

    expect(find.textContaining('Nothing has been added yet'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('shows a balance for each currency', (tester) async {
    await TestApp.start(
      tester,
      entries: [
        entry('Rent', 20000),
        entry('Salary', 35050, kind: EntryKind.income),
        entry('Hotel', 8000, currency: 'EUR'),
      ],
    );

    expect(find.text('Balance in GBP'), findsOneWidget);
    expect(find.text('£150.50'), findsOneWidget);
    expect(find.text('Balance in EUR'), findsOneWidget);
    expect(find.text('+£350.50'), findsOneWidget);
    expect(find.text('-£200.00'), findsOneWidget);
  });

  testWidgets('moves between months and all time', (tester) async {
    final now = DateTime.now();
    final lastMonth = DateTime(now.year, now.month - 1);
    await TestApp.start(
      tester,
      entries: [
        entry('Now', 100),
        entry('Before', 200, date: lastMonth),
      ],
    );
    expect(find.text('Now'), findsOneWidget);
    expect(find.text('Before'), findsNothing);

    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text(DateFormat.yMMMM().format(lastMonth)), findsOneWidget);
    expect(find.text('Before'), findsOneWidget);
    expect(find.text('Now'), findsNothing);

    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('No entries this month'), findsOneWidget);

    await TestApp.tap(tester, 'All time');
    expect(find.text('Now'), findsOneWidget);
    expect(find.text('Before'), findsOneWidget);

    await TestApp.tap(tester, 'By month');
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    expect(find.text('No entries this month'), findsOneWidget);
  });

  testWidgets('searches without changing the balance', (tester) async {
    await TestApp.start(
      tester,
      entries: [entry('Rent', 20000), entry('Food', 2000)],
    );

    await tester.enterText(find.byType(TextField), 'foo');
    await tester.pumpAndSettle();
    expect(find.text('Food'), findsOneWidget);
    expect(find.text('Rent'), findsNothing);
    expect(find.text('-£220.00'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'holiday');
    await tester.pumpAndSettle();
    expect(find.text('No entries match your search'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Rent'), findsOneWidget);
  });

  testWidgets('sorts the list', (tester) async {
    await TestApp.start(
      tester,
      entries: [
        entry('Apples', 100, id: '1'),
        entry('Zoo', 900, id: '2'),
      ],
    );
    bool zooIsFirst() =>
        tester.getTopLeft(find.text('Zoo')).dy <
        tester.getTopLeft(find.text('Apples')).dy;
    expect(zooIsFirst(), isTrue);

    await tester.tap(find.byTooltip('Sort'));
    await tester.pumpAndSettle();
    await TestApp.tap(tester, 'Title (A–Z)');
    expect(zooIsFirst(), isFalse);
  });

  testWidgets('fits a small phone, on its side and with large text', (
    tester,
  ) async {
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    // Each of these fails by itself if anything overflows.
    for (final size in const [Size(320, 568), Size(568, 320)]) {
      await TestApp.start(
        tester,
        screen: size,
        entries: [
          entry('A rather long title for a small phone ' * 3, 99999999999),
          entry('Hotel', 8000, currency: 'KES', note: 'A long note ' * 9),
        ],
      );
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('meets the accessibility guidelines', (tester) async {
    final semantics = tester.ensureSemantics();
    await TestApp.start(tester, entries: [entry('Rent', 20000)]);

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });

  group('automatic update', () {
    late List<MethodCall> calls;

    setUp(() {
      calls = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(Updater.channel, (call) async {
            calls.add(call);
            return null;
          });
    });

    testWidgets('installs when the application opens, if it is on', (
      tester,
    ) async {
      await TestApp.start(
        tester,
        updates: FakeSource(version: '9.0.0'),
        prepare: (settings) => settings.automaticUpdates = true,
      );
      expect(calls, hasLength(1));
      expect(find.text('Updating to Purseleaf 9.0.0'), findsOneWidget);
    });

    testWidgets('does nothing if it is off', (tester) async {
      final source = FakeSource(version: '9.0.0');
      await TestApp.start(tester, updates: source);
      expect(source.checks, 0);
      expect(calls, isEmpty);
    });

    testWidgets('waits until an open entry is finished', (tester) async {
      final app = await TestApp.start(
        tester,
        updates: FakeSource(version: '9.0.0'),
      );
      app.settings.automaticUpdates = true;
      await TestApp.tap(tester, 'New entry');
      await app.updater!.check();
      await tester.pumpAndSettle();
      expect(calls, isEmpty);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(calls, hasLength(1));
    });
  });
}
