import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:purseleaf/data/entry.dart';
import 'package:purseleaf/data/ledger.dart';

enum Repeat {
  weekly('Every week'),
  monthly('Every month'),
  yearly('Every year');

  const Repeat(this.label);

  final String label;

  /// The date [count] weeks, months or years after [start]. A day that a month
  /// lacks becomes its last day: 31 January, 28 February, 31 March.
  DateTime date(DateTime start, int count) {
    if (this == weekly) {
      return DateTime(start.year, start.month, start.day + 7 * count);
    }
    final months = this == monthly ? count : 12 * count;
    // Day 0 of the next month is the last day of this one.
    final lastDay = DateTime(start.year, start.month + months + 1, 0);
    return start.day > lastDay.day
        ? lastDay
        : DateTime(lastDay.year, lastDay.month, start.day);
  }
}

/// An entry that is added again and again, such as rent or a salary.
class RecurringEntry {
  const RecurringEntry({
    required this.template,
    required this.repeat,
    this.added = 0,
  });

  /// Throws a [FormatException] if anything is missing or invalid.
  factory RecurringEntry.fromJson(Map<String, Object?> json) {
    if (json
        case {
          'entry': final Map<String, Object?> entry,
          'repeat': final String name,
          'added': final int added,
        }
        when added >= 0) {
      if (Repeat.values.asNameMap()[name] case final repeat?) {
        return RecurringEntry(
          template: Entry.fromJson(entry),
          repeat: repeat,
          added: added,
        );
      }
    }
    throw const FormatException('Invalid recurring entry.');
  }

  /// What to add. Its date is the first one.
  final Entry template;
  final Repeat repeat;

  /// How many have been added. Counting them, rather than looking at the
  /// ledger, means that one the user deletes does not come back.
  final int added;

  String get id => template.id;

  DateTime get next => repeat.date(template.date, added);

  Map<String, Object?> toJson() => {
    'entry': template.toJson(),
    'repeat': repeat.name,
    'added': added,
  };
}

/// The user's recurring entries.
class RecurringEntries extends ChangeNotifier {
  RecurringEntries(this._box, this._ledger) {
    for (final text in _box.values) {
      final item = RecurringEntry.fromJson(
        jsonDecode(text) as Map<String, Object?>,
      );
      _items[item.id] = item;
    }
  }

  static const String boxName = 'recurring';

  final Box<String> _box;
  final Ledger _ledger;
  final Map<String, RecurringEntry> _items = {};

  /// In the order they are due next.
  List<RecurringEntry> get all =>
      _items.values.toList()..sort((a, b) => a.next.compareTo(b.next));

  Future<void> save(RecurringEntry item) async {
    await _box.put(item.id, jsonEncode(item.toJson()));
    _items[item.id] = item;
    notifyListeners();
  }

  /// Entries that have been added already stay in the ledger.
  Future<void> remove(RecurringEntry item) async {
    await _box.delete(item.id);
    _items.remove(item.id);
    notifyListeners();
  }

  Future<void> clear() async {
    await _box.clear();
    _items.clear();
    notifyListeners();
  }

  Future<void> merge(Iterable<RecurringEntry> incoming) async {
    for (final item in incoming) {
      if (!_items.containsKey(item.id)) await save(item);
    }
  }

  /// Adds every entry that is due by [today] to the ledger, including those
  /// missed while the application was not opened. Returns how many were added.
  Future<int> addDue(DateTime today) async {
    var total = 0;
    for (final item in all) {
      final due = <Entry>[];
      var added = item.added;
      for (
        var date = item.next;
        !date.isAfter(today);
        date = item.repeat.date(item.template.date, ++added)
      ) {
        // The id depends on the date, so nothing is added twice if the
        // application is closed before the count below is saved.
        due.add(
          item.template.copyWith(
            id: '${item.id}-${Entry.formatDate(date)}',
            date: date,
          ),
        );
      }
      if (due.isEmpty) continue;
      await _ledger.saveAll(due);
      await save(
        RecurringEntry(
          template: item.template,
          repeat: item.repeat,
          added: added,
        ),
      );
      total += due.length;
    }
    return total;
  }
}
