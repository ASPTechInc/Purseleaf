import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purseleaf/data/category.dart';
import 'package:purseleaf/data/entry.dart';
import 'package:purseleaf/data/recurring.dart';

import '../helpers.dart';

void main() {
  Finder field(String label) => find.widgetWithText(TextFormField, label);

  testWidgets('adds an entry', (tester) async {
    final app = await TestApp.start(
      tester,
      prepare: (settings) => settings.currency = 'JMD',
    );
    await TestApp.tap(tester, 'New entry');
    await TestApp.tap(tester, 'Received');
    await tester.enterText(field('Amount'), '12,50');
    await tester.enterText(field('Title'), ' Refund ');
    await tester.enterText(field('Note (optional)'), 'Shoes');
    await TestApp.tap(tester, 'Shopping');
    await TestApp.tap(tester, 'Save');

    final saved = app.ledger.entries.single;
    expect(saved.title, 'Refund');
    expect(saved.kind, EntryKind.income);
    expect(saved.minorUnits, 1250);
    expect(saved.currency, 'JMD');
    expect(saved.category, 'shopping');
    expect(saved.note, 'Shoes');
    expect(Entry.formatDate(saved.date), Entry.formatDate(DateTime.now()));
    expect(find.text('Refund'), findsOneWidget);
  });

  testWidgets('lists the categories in alphabetical order', (tester) async {
    await TestApp.start(
      tester,
      categories: [
        Category(id: 'food', name: 'Supermarket'),
        Category(id: 'pets', name: 'pets'),
      ],
    );
    await TestApp.tap(tester, 'New entry');
    final names = [
      for (final chip in tester.widgetList<ChoiceChip>(find.byType(ChoiceChip)))
        (chip.label as Text).data!,
    ];
    expect(names, [
      'Education',
      'Gifts',
      'Health',
      'Home',
      'Leisure',
      'Other',
      'pets',
      'Shopping',
      'Supermarket',
      'Transport',
      'Travel',
      'Work',
    ]);
  });

  testWidgets('explains what is missing', (tester) async {
    final app = await TestApp.start(tester);
    await TestApp.tap(tester, 'New entry');
    await tester.enterText(field('Title'), '   ');
    await TestApp.tap(tester, 'Save');

    expect(find.text('Enter a title'), findsOneWidget);
    expect(
      find.text('Enter an amount above zero, with up to 2 decimals'),
      findsOneWidget,
    );
    expect(app.ledger.isEmpty, isTrue);
  });

  testWidgets('uses the decimals of the chosen currency', (tester) async {
    final app = await TestApp.start(tester);
    await TestApp.tap(tester, 'New entry');
    await tester.enterText(field('Amount'), '5.50');
    await tester.enterText(field('Title'), 'Ramen');

    await TestApp.tap(tester, 'GBP');
    await tester.enterText(find.byType(TextField).last, 'yen');
    await tester.pumpAndSettle();
    await TestApp.tap(tester, 'Japanese yen');
    await TestApp.tap(tester, 'Save');
    expect(find.text('Enter a whole number above zero'), findsOneWidget);

    await tester.enterText(field('Amount'), '550');
    await TestApp.tap(tester, 'Save');
    expect(app.ledger.entries.single.minorUnits, 550);
    expect(app.ledger.entries.single.currency, 'JPY');
  });

  testWidgets('changes an entry and its date', (tester) async {
    final now = DateTime.now();
    final original = entry('Rent', 80000, date: DateTime(now.year, now.month));
    final app = await TestApp.start(tester, entries: [original]);
    await TestApp.tap(tester, 'Rent');
    expect(find.text('Edit entry'), findsOneWidget);
    expect(find.text('800.00'), findsOneWidget);

    expect(
      find.textContaining(DateFormat('d MMMM y').format(original.date)),
      findsOneWidget,
      reason: 'dates are British',
    );
    await tester.enterText(field('Amount'), '850');
    await tester.tap(find.byIcon(Icons.calendar_today));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15'));
    await TestApp.tap(tester, 'OK');
    await TestApp.tap(tester, 'Save');

    final saved = app.ledger.entries.single;
    expect(saved.id, original.id);
    expect(saved.minorUnits, 85000);
    expect(saved.date.day, 15);
  });

  testWidgets('leaving without saving changes nothing', (tester) async {
    final app = await TestApp.start(tester, entries: [entry('Rent', 100)]);
    await TestApp.tap(tester, 'Rent');
    await tester.enterText(field('Title'), 'Other');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(app.ledger.entries.single.title, 'Rent');
  });

  testWidgets('a deleted entry can be brought back', (tester) async {
    final app = await TestApp.start(tester, entries: [entry('Rent', 100)]);
    await TestApp.tap(tester, 'Rent');
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    expect(app.ledger.isEmpty, isTrue);
    expect(find.text('Deleted Rent'), findsOneWidget);

    await TestApp.tap(tester, 'Undo');
    expect(app.ledger.entries.single.title, 'Rent');
  });

  testWidgets('can repeat a new entry', (tester) async {
    final app = await TestApp.start(tester);
    await TestApp.tap(tester, 'New entry');
    await tester.enterText(field('Amount'), '800');
    await tester.enterText(field('Title'), 'Rent');
    await TestApp.tap(tester, 'Never');
    await TestApp.tap(tester, 'Monthly');
    await TestApp.tap(tester, 'Save');

    expect(app.ledger.entries.single.title, 'Rent');
    expect(app.recurring.all.single.repeat, Repeat.monthly);
    expect(app.recurring.all.single.added, 1);
  });

  testWidgets('says when a limit is passed', (tester) async {
    await TestApp.start(
      tester,
      categories: [
        Category(id: 'other', name: 'Other', limit: const Limit(1000, 'GBP')),
      ],
    );
    for (final amount in ['10', '2.50']) {
      await TestApp.tap(tester, 'New entry');
      await tester.enterText(field('Amount'), amount);
      await tester.enterText(field('Title'), 'Thing $amount');
      await TestApp.tap(tester, 'Save');
      expect(
        find.text('Other is £2.50 over its monthly limit'),
        amount == '10' ? findsNothing : findsOneWidget,
      );
    }
  });
}
