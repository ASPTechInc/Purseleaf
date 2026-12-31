import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:purseleaf/data/entry.dart';
import 'package:purseleaf/data/ledger.dart';
import 'package:purseleaf/data/recurring.dart';

import '../helpers.dart';

void main() {
  group('Repeat', () {
    List<String> dates(Repeat repeat, DateTime start) => [
      for (var i = 0; i < 4; i++) Entry.formatDate(repeat.date(start, i)),
    ];

    test('every week', () {
      expect(dates(Repeat.weekly, DateTime(2026, 12, 24)), [
        '2026-12-24',
        '2026-12-31',
        '2027-01-07',
        '2027-01-14',
      ]);
    });

    test('every month, on the last day if a month is too short', () {
      expect(dates(Repeat.monthly, DateTime(2027, 1, 31)), [
        '2027-01-31',
        '2027-02-28',
        '2027-03-31',
        '2027-04-30',
      ]);
    });

    test('every year, from a leap day', () {
      expect(dates(Repeat.yearly, DateTime(2028, 2, 29)), [
        '2028-02-29',
        '2029-02-28',
        '2030-02-28',
        '2031-02-28',
      ]);
    });
  });

  group('RecurringEntries', () {
    late Ledger ledger;
    late Box<String> box;
    late RecurringEntries recurring;
    final rent = RecurringEntry(
      template: entry('Rent', 80000, id: 'r', date: DateTime(2026, 10, 31)),
      repeat: Repeat.monthly,
    );

    setUp(() async {
      ledger = Ledger(await memoryBox(Ledger.boxName));
      box = await memoryBox(RecurringEntries.boxName);
      recurring = RecurringEntries(box, ledger);
      await recurring.save(rent);
    });
    tearDown(Hive.close);

    List<String> dates() => [
      for (final entry in ledger.entries) Entry.formatDate(entry.date),
    ];

    test('adds nothing early', () async {
      expect(await recurring.addDue(DateTime(2026, 10, 30, 23, 59)), 0);
      expect(ledger.isEmpty, isTrue);
    });

    test('catches up, once', () async {
      final today = DateTime(2026, 12, 31, 8);
      expect(await recurring.addDue(today), 3);
      expect(dates(), ['2026-10-31', '2026-11-30', '2026-12-31']);
      expect(ledger.entries.last.minorUnits, 80000);

      expect(await recurring.addDue(today), 0);
      // Also after the application was closed.
      expect(await RecurringEntries(box, ledger).addDue(today), 0);
      expect(recurring.all.single.next, DateTime(2027, 1, 31));
    });

    test('running twice at the same time adds nothing twice', () async {
      final today = DateTime(2026, 11, 30);
      await Future.wait([recurring.addDue(today), recurring.addDue(today)]);
      expect(dates(), ['2026-10-31', '2026-11-30']);
      expect(recurring.all.single.added, 2);
    });

    test('an entry the user deletes does not come back', () async {
      final today = DateTime(2026, 11, 30);
      await recurring.addDue(today);
      await ledger.remove(ledger.entries.first);
      await recurring.addDue(today);
      expect(dates(), ['2026-11-30']);
    });

    test('removing it keeps the entries it added', () async {
      await recurring.addDue(DateTime(2026, 10, 31));
      await recurring.remove(recurring.all.single);
      expect(await recurring.addDue(DateTime(2027, 12)), 0);
      expect(dates(), ['2026-10-31']);
    });

    test('refuses invalid data', () {
      for (final change in [
        {'entry': 5},
        {'repeat': 'hourly'},
        {'added': -1},
      ]) {
        expect(
          () => RecurringEntry.fromJson({...rent.toJson(), ...change}),
          throwsFormatException,
        );
      }
    });
  });
}
