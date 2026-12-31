import 'package:flutter_test/flutter_test.dart';
import 'package:purseleaf/data/entry.dart';

import '../helpers.dart';

void main() {
  final rent = entry(
    'Rent',
    80050,
    id: 'a',
    date: DateTime(2026, 12, 31, 23, 59),
    category: 'home',
    note: 'December',
  );

  test('keeps every field when written and read', () {
    final read = Entry.fromJson(rent.toJson());

    expect(read.toJson(), rent.toJson());
    expect(read.date, DateTime(2026, 12, 31));
    expect(read.signedMinorUnits, -80050);
  });

  test('new entries have different ids', () {
    final ids = {for (var i = 0; i < 1000; i++) entry('Tea', 1).id};
    expect(ids, hasLength(1000));
  });

  test('refuses missing and invalid fields', () {
    for (final field in rent.toJson().keys) {
      expect(
        () => Entry.fromJson({...rent.toJson()}..remove(field)),
        throwsFormatException,
        reason: 'without $field',
      );
    }
    for (final (field, value) in [
      ('id', ''),
      ('title', '  '),
      ('kind', 'gift'),
      ('amount', '-1.00'),
      ('amount', 5),
      ('currency', 'XXX'),
      ('date', '2026-02-30'),
      ('date', 'yesterday'),
      ('category', 5),
    ]) {
      expect(
        () => Entry.fromJson({...rent.toJson(), field: value}),
        throwsFormatException,
        reason: '$field: $value',
      );
    }
  });
}
