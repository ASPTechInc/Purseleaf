import 'package:flutter_test/flutter_test.dart';
import 'package:purseleaf/data/category.dart';
import 'package:purseleaf/data/entry.dart';
import 'package:purseleaf/data/overview.dart';

import '../helpers.dart';

void main() {
  final entries = [
    entry('rent', 20000, id: '1', date: DateTime(2026, 12)),
    entry(
      'Salary',
      35050,
      id: '2',
      date: DateTime(2026, 12, 3),
      kind: EntryKind.income,
    ),
    entry(
      'Bus',
      300,
      id: '3',
      date: DateTime(2026, 12, 3),
      category: 'transport',
      note: 'to the airport',
    ),
    entry(
      'Hotel',
      8000,
      id: '4',
      date: DateTime(2026, 11, 30),
      currency: 'EUR',
    ),
  ];

  test('each currency has a separate balance', () {
    final result = balances(entries);

    expect(result.keys, ['EUR', 'GBP']);
    expect(result['EUR']!.net, -8000);
    expect(result['GBP']!.income, 35050);
    expect(result['GBP']!.spent, 20300);
    expect(result['GBP']!.net, 14750);
    expect(balances([]), isEmpty);
  });

  test('a month includes its first and last day only', () {
    Iterable<String> titles(DateTime? month) =>
        entriesInMonth(entries, month).map((e) => e.title);

    expect(titles(DateTime(2026, 12)), ['rent', 'Salary', 'Bus']);
    expect(titles(DateTime(2026, 11)), ['Hotel']);
    expect(titles(DateTime(2025, 12)), isEmpty);
    expect(titles(null), hasLength(4));
  });

  test('sorts in every order', () {
    List<String> ids(EntryOrder order) => [
      for (final entry in findEntries(
        entries,
        order: order,
        categoryName: (id) => id,
      ))
        entry.id,
    ];

    // Entries on the same day are in the order they were made.
    expect(ids(EntryOrder.newest), ['3', '2', '1', '4']);
    expect(ids(EntryOrder.oldest), ['4', '1', '2', '3']);
    expect(ids(EntryOrder.largest), ['2', '1', '4', '3']);
    expect(ids(EntryOrder.title), ['3', '4', '1', '2']);
  });

  test('searches titles, notes and categories', () {
    List<String> titles(String query) => [
      for (final entry in findEntries(
        entries,
        query: query,
        categoryName: (id) => id,
      ))
        entry.title,
    ];

    expect(titles(' RENT '), ['rent']);
    expect(titles('airport'), ['Bus']);
    expect(titles('transport'), ['Bus']);
    expect(titles('nothing'), isEmpty);
  });

  test('adds up spending by category for one month and currency', () {
    final month = DateTime(2026, 12);
    final spending = spendingByCategory(
      [
        ...entries,
        entry('Shoes', 5000, date: DateTime(2026, 12, 9), category: 'clothes'),
        entry('Coat', 20000, date: DateTime(2026, 12, 8), category: 'clothes'),
      ],
      month: month,
      currency: 'GBP',
    );
    expect(spending, {'clothes': 25000, 'other': 20000, 'transport': 300});
    expect(spending.keys.first, 'clothes');
    expect(spendingByCategory(entries, month: month, currency: 'EUR'), isEmpty);
  });

  test('knows how much of a limit is left', () {
    int? left(Limit? limit) => leftOfLimit(
      Category(id: 'other', name: 'Other', limit: limit),
      entries,
      month: DateTime(2026, 12),
    );
    expect(left(null), isNull);
    expect(left(const Limit(25000, 'GBP')), 5000);
    expect(left(const Limit(15000, 'GBP')), -5000);
    // Spending in another currency does not count.
    expect(left(const Limit(15000, 'EUR')), 15000);
  });

  test('lists months across a new year', () {
    expect(monthsUpTo(DateTime(2027, 2), 4), [
      DateTime(2026, 11),
      DateTime(2026, 12),
      DateTime(2027),
      DateTime(2027, 2),
    ]);
  });
}
