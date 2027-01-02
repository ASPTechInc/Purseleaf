import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purseleaf/data/category.dart';
import 'package:purseleaf/data/entry.dart';
import 'package:purseleaf/data/recurring.dart';
import 'package:purseleaf/widgets/amount_bar.dart';

import '../helpers.dart';

/// Tests for categories, limits, recurring entries and the spending charts.
void main() {
  Finder field(String label) => find.widgetWithText(TextFormField, label);
  final now = DateTime.now();
  final lastMonth = DateTime(now.year, now.month - 1);
  final lastMonthName = DateFormat.MMMM().format(lastMonth);

  group('categories', () {
    testWidgets('can be added, with an icon and a limit', (tester) async {
      final app = await TestApp.start(tester);
      await TestApp.openSettings(tester, 'Categories and limits');
      await TestApp.tap(tester, 'Categories and limits');
      await TestApp.tap(tester, 'New category');

      await TestApp.tap(tester, 'Save');
      expect(find.text('Enter a name'), findsOneWidget);
      await tester.enterText(field('Name'), 'food');
      await TestApp.tap(tester, 'Save');
      expect(
        find.text('There is already a category with this name'),
        findsOneWidget,
      );

      await tester.enterText(field('Name'), 'Pets');
      await tester.enterText(field('Monthly limit (optional)'), '-4');
      await tester.tap(find.byTooltip('pet'));
      await TestApp.tap(tester, 'Save');
      expect(find.textContaining('Enter an amount above zero'), findsOneWidget);
      await tester.enterText(field('Monthly limit (optional)'), '40');
      await TestApp.tap(tester, 'Save');

      final pets = app.categories.all.last;
      expect(pets.name, 'Pets');
      expect(pets.icon, 'pet');
      expect(pets.limit!.minorUnits, 4000);
      await tester.scrollUntilVisible(find.text('Pets'), 100);
      expect(find.text('£40.00 a month'), findsOneWidget);
    });

    testWidgets('are listed in alphabetical order', (tester) async {
      await TestApp.start(
        tester,
        categories: [Category(id: 'cats', name: 'cats')],
      );
      await TestApp.openSettings(tester, 'Categories and limits');
      await TestApp.tap(tester, 'Categories and limits');
      final names = [
        for (final tile in tester.widgetList<ListTile>(find.byType(ListTile)))
          (tile.title! as Text).data!,
      ];
      expect(names.take(4), ['cats', 'Education', 'Food', 'Gifts']);
    });

    testWidgets('renaming changes existing entries too', (tester) async {
      await TestApp.start(
        tester,
        entries: [entry('Bread', 100, category: 'food')],
      );
      expect(find.text('Food'), findsOneWidget);
      await TestApp.openSettings(tester, 'Categories and limits');
      await TestApp.tap(tester, 'Categories and limits');
      await TestApp.tap(tester, 'Food');
      await tester.enterText(field('Name'), 'Groceries');
      await TestApp.tap(tester, 'Save');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Groceries'), findsOneWidget);
    });

    testWidgets('hidden ones are only offered where they are used', (
      tester,
    ) async {
      final app = await TestApp.start(
        tester,
        entries: [entry('Bread', 100, category: 'food')],
      );
      await TestApp.openSettings(tester, 'Categories and limits');
      await TestApp.tap(tester, 'Categories and limits');
      await TestApp.tap(tester, 'Food');
      await TestApp.tap(tester, 'Hide');
      await TestApp.tap(tester, 'Save');
      expect(app.categories.byId('food').isHidden, isTrue);
      expect(find.text('Hidden'), findsOneWidget);

      await TestApp.tap(tester, 'Other');
      expect(find.text('Hide'), findsNothing, reason: 'Other is always needed');
      for (var i = 0; i < 3; i++) {
        await tester.pageBack();
        await tester.pumpAndSettle();
      }

      await TestApp.tap(tester, 'New entry');
      expect(find.widgetWithText(ChoiceChip, 'Food'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await TestApp.tap(tester, 'Bread');
      expect(find.widgetWithText(ChoiceChip, 'Food'), findsOneWidget);
    });
  });

  group('recurring entries', () {
    testWidgets('that are due are added when the application opens', (
      tester,
    ) async {
      final app = await TestApp.start(
        tester,
        recurring: [
          RecurringEntry(
            template: entry('Rent', 80000, date: now),
            repeat: Repeat.monthly,
          ),
        ],
      );
      expect(app.ledger.entries, hasLength(1));
      expect(find.text('Rent'), findsOneWidget);
    });

    testWidgets('can be added, changed and deleted', (tester) async {
      final app = await TestApp.start(tester);
      await TestApp.openSettings(tester, 'Recurring entries');
      await TestApp.tap(tester, 'Recurring entries');
      expect(find.textContaining('Add rent, bills'), findsOneWidget);

      await TestApp.tap(tester, 'New recurring entry');
      await TestApp.tap(tester, 'Received');
      await tester.enterText(field('Amount'), '1840');
      await tester.enterText(field('Title'), 'Salary');
      await TestApp.tap(tester, 'Save');
      expect(app.ledger.entries.single.title, 'Salary');
      final next = Repeat.monthly.date(app.ledger.entries.single.date, 1);
      expect(
        find.text('Monthly, next on ${DateFormat.yMMMd().format(next)}'),
        findsOneWidget,
      );

      await TestApp.tap(tester, 'Salary');
      expect(find.text('Edit recurring entry'), findsOneWidget);
      await tester.enterText(field('Amount'), '1900');
      await TestApp.tap(tester, 'Save');
      final changed = app.recurring.all.single;
      expect(changed.template.minorUnits, 190000);
      expect(changed.next, next, reason: 'the schedule is the same');
      expect(
        app.ledger.entries.single.minorUnits,
        184000,
        reason: 'entries that were added already do not change',
      );

      await TestApp.tap(tester, 'Salary');
      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      expect(app.recurring.all, isEmpty);
      expect(app.ledger.entries, hasLength(1));
    });
  });

  group('spending', () {
    Future<void> openSpending(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Spending'));
      await tester.pumpAndSettle();
    }

    double fraction(WidgetTester tester, int index) => tester
        .widgetList<AmountBar>(find.byType(AmountBar))
        .toList()[index]
        .fraction;

    testWidgets('explains itself when there is nothing to show', (
      tester,
    ) async {
      await TestApp.start(tester);
      await openSpending(tester);
      expect(find.textContaining('Add entries to see'), findsOneWidget);
    });

    testWidgets('compares categories and months', (tester) async {
      await TestApp.start(
        tester,
        entries: [
          entry('Bread', 5000, category: 'food'),
          entry('Bus', 2000, category: 'transport'),
          entry('Soap', 1000),
          entry('Pay', 99900, kind: EntryKind.income, category: 'work'),
          entry('Bread', 3000, category: 'food', date: lastMonth),
          entry('Bus', 2000, category: 'transport', date: lastMonth),
        ],
      );
      await openSpending(tester);

      expect(find.text('£80.00 spent'), findsOneWidget);
      expect(
        find.text('£30.00 more than in $lastMonthName'),
        findsOneWidget,
        reason: 'the whole month',
      );
      expect(find.text('£20.00 more than in $lastMonthName'), findsOneWidget);
      expect(find.text('The same as in $lastMonthName'), findsOneWidget);
      expect(find.text('Nothing in $lastMonthName'), findsOneWidget);
      expect(find.text('Work'), findsNothing, reason: 'income is not spending');
      expect(fraction(tester, 0), 1);
      expect(fraction(tester, 1), 0.4);

      // Tap last month's bar.
      await tester.tap(find.text(DateFormat.MMM().format(lastMonth)));
      await tester.pumpAndSettle();
      expect(find.text('£50.00 spent'), findsOneWidget);
    });

    testWidgets('shows how much of each limit is left', (tester) async {
      await TestApp.start(
        tester,
        categories: [
          Category(id: 'food', name: 'Food', limit: const Limit(20000, 'GBP')),
          Category(id: 'home', name: 'Home', limit: const Limit(1000, 'GBP')),
        ],
        entries: [
          entry('Bread', 5000, category: 'food'),
          entry('Lamp', 1500, category: 'home'),
        ],
      );
      await openSpending(tester);

      expect(find.text('£150.00 left'), findsOneWidget);
      expect(find.text('£50.00 of £200.00 spent'), findsOneWidget);
      expect(fraction(tester, 0), 0.25);
      expect(find.text('£5.00 over'), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber), findsOneWidget);
    });

    testWidgets('keeps currencies apart', (tester) async {
      await TestApp.start(
        tester,
        entries: [
          entry('Rent', 100),
          entry('Hotel', 900, currency: 'EUR'),
        ],
      );
      await openSpending(tester);
      expect(find.text('£1.00 spent'), findsOneWidget);
      await TestApp.tap(tester, 'EUR');
      expect(find.text('€9.00 spent'), findsOneWidget);
    });

    testWidgets('fits a small phone with large text', (tester) async {
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      await TestApp.start(
        tester,
        screen: const Size(320, 568),
        categories: [
          Category(
            id: 'food',
            name: 'A long category name',
            limit: const Limit(99999999, 'GBP'),
          ),
        ],
        entries: [entry('Bread', 999999999, category: 'food')],
      );
      await openSpending(tester);
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
    });
  });
}
