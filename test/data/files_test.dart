import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:purseleaf/data/backup.dart';
import 'package:purseleaf/data/category.dart';
import 'package:purseleaf/data/entry.dart';
import 'package:purseleaf/data/recurring.dart';
import 'package:purseleaf/data/spreadsheet.dart';

import '../helpers.dart';

void main() {
  final now = DateTime.utc(2026, 12, 31, 9);
  final entries = [
    entry('Tea, "good"\nbiscuits', 250, note: ' قهوة café '),
    entry('Pay', 100000, kind: EntryKind.income, currency: 'JPY'),
  ];

  Matcher refuses(String message) => throwsA(
    isA<FormatException>().having((e) => e.message, 'message', message),
  );

  group('backup', () {
    Uint8List file({
      String app = 'purseleaf',
      int format = 1,
      List<Object> entries = const [],
    }) => utf8.encode(
      jsonEncode({
        'app': app,
        'format': format,
        'entries': entries,
        'categories': <Object>[],
        'recurring': <Object>[],
      }),
    );

    test('restores exactly what was saved', () {
      final read = Backup.decode(Backup(entries: entries).encode(now: now))
          .entries;
      expect(
        read.map((e) => e.toJson()),
        entries.map((e) => e.toJson()).toList(),
      );
      expect(
        Backup.decode(const Backup(entries: []).encode(now: now)).entries,
        isEmpty,
      );
    });

    test('includes categories, limits and recurring entries', () {
      final category = Category(
        id: 'c1',
        name: 'Pets',
        icon: 'pet',
        isHidden: true,
        limit: const Limit(5000, 'GBP'),
      );
      final rent = RecurringEntry(
        template: entries.last,
        repeat: Repeat.monthly,
        added: 3,
      );
      final read = Backup.decode(
        Backup(
          entries: [],
          categories: [category],
          recurring: [rent],
        ).encode(now: now),
      );
      expect(read.categories.single.toJson(), category.toJson());
      expect(read.recurring.single.toJson(), rent.toJson());
    });

    test('is readable text that says what it is', () {
      final json = jsonDecode(
        utf8.decode(Backup(entries: entries).encode(now: now)),
      ) as Map;
      expect(json['app'], 'purseleaf');
      expect(json['format'], 1);
      expect(json['created'], '2026-12-31T09:00:00.000Z');
    });

    test('refuses other files', () {
      const message = 'This is not a Purseleaf backup file.';
      for (final bytes in [
        Uint8List(0),
        Uint8List.fromList([0xFF, 0xD8, 0xFF]),
        utf8.encode('hello'),
        utf8.encode('[]'),
        file(app: 'other', format: 1, entries: []),
      ]) {
        expect(() => Backup.decode(bytes), refuses(message));
      }
    });

    test('refuses newer formats and damaged entries', () {
      expect(
        () => Backup.decode(file(app: 'purseleaf', format: 2, entries: [])),
        refuses('This backup was made by a newer version of Purseleaf.'),
      );
      final damaged = utf8
          .decode(Backup(entries: entries).encode(now: now))
          .replaceFirst('1000', 'lots');
      expect(
        () => Backup.decode(utf8.encode(damaged)),
        refuses('Entry 2 is damaged. Invalid amount.'),
      );
      expect(
        () => Backup.decode(file(app: 'purseleaf', format: 1, entries: [5])),
        refuses('Entry 1 is damaged.'),
      );
    });
  });

  test('CSV has a header, quotes awkward text and disarms formulas', () {
    final csv = utf8.decode(
      encodeCsv([
        entry('Tea, "good"', 250, date: DateTime(2026, 12, 31)),
        entry('=SUM(A1)', 100, date: DateTime(2026, 12, 30), note: '-x'),
      ], categoryName: (id) => 'My $id'),
    );
    expect(
      csv,
      'date,kind,title,amount,currency,category,note\r\n'
      '2026-12-31,expense,"Tea, ""good""",2.50,GBP,My other,\r\n'
      "2026-12-30,expense,'=SUM(A1),1.00,GBP,My other,'-x\r\n",
    );
  });
}
