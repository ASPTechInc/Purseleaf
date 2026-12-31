import 'package:purseleaf/data/category.dart';
import 'package:purseleaf/data/entry.dart';

enum EntryOrder {
  newest('Newest first'),
  oldest('Oldest first'),
  largest('Largest amount'),
  title('Title (A–Z)');

  const EntryOrder(this.label);

  final String label;
}

/// Money in and out in one currency, in its smallest unit.
class Balance {
  int income = 0;
  int spent = 0;

  int get net => income - spent;
}

/// Entries in the month of [month] or all of them if it is null.
Iterable<Entry> entriesInMonth(Iterable<Entry> entries, DateTime? month) =>
    month == null
    ? entries
    : entries.where(
        (entry) =>
            entry.date.year == month.year && entry.date.month == month.month,
      );

/// One balance for each currency, in alphabetical order of its code. Different
/// currencies are never added together.
Map<String, Balance> balances(Iterable<Entry> entries) {
  final result = <String, Balance>{};
  // Whole pence and cents, so there are no rounding errors to add up.
  for (final entry in entries) {
    final balance = result.putIfAbsent(entry.currency, Balance.new);
    switch (entry.kind) {
      case EntryKind.income:
        balance.income += entry.minorUnits;
      case EntryKind.expense:
        balance.spent += entry.minorUnits;
    }
  }
  return {
    for (final currency in result.keys.toList()..sort())
      currency: result[currency]!,
  };
}

/// Entries with [query] in their title, note or category, in the given [order].
List<Entry> findEntries(
  Iterable<Entry> entries, {
  String query = '',
  EntryOrder order = EntryOrder.newest,
  required String Function(String id) categoryName,
}) {
  final words = query.trim().toLowerCase();
  final found = entries.where(
    (entry) => '${entry.title}\n${entry.note}\n${categoryName(entry.category)}'
        .toLowerCase()
        .contains(words),
  );

  // Ids start with the time they were made, which settles ties within a day.
  int byAge(Entry a, Entry b) {
    final days = a.date.compareTo(b.date);
    return days != 0 ? days : a.id.compareTo(b.id);
  }

  return found.toList()..sort((a, b) {
    final result = switch (order) {
      EntryOrder.newest => 0,
      EntryOrder.oldest => byAge(a, b),
      EntryOrder.largest => b.minorUnits.compareTo(a.minorUnits),
      EntryOrder.title => a.title.toLowerCase().compareTo(
        b.title.toLowerCase(),
      ),
    };
    // Equal amounts or titles and "newest first", fall back to age.
    return result != 0 ? result : byAge(b, a);
  });
}

/// What was spent on each category in [month] in one [currency], by category
/// id, with the largest amount first.
Map<String, int> spendingByCategory(
  Iterable<Entry> entries, {
  required DateTime month,
  required String currency,
}) {
  final totals = <String, int>{};
  for (final entry in entriesInMonth(entries, month)) {
    if (entry.kind != EntryKind.expense || entry.currency != currency) continue;
    totals.update(
      entry.category,
      (total) => total + entry.minorUnits,
      ifAbsent: () => entry.minorUnits,
    );
  }
  return Map.fromEntries(
    totals.entries.toList()..sort((a, b) {
      final order = b.value.compareTo(a.value);
      return order != 0 ? order : a.key.compareTo(b.key);
    }),
  );
}

/// How much of [category]'s limit is left in [month]: below zero if more was
/// spent or null if it has no limit.
int? leftOfLimit(
  Category category,
  Iterable<Entry> entries, {
  required DateTime month,
}) {
  final limit = category.limit;
  if (limit == null) return null;
  final spent = spendingByCategory(
    entries,
    month: month,
    currency: limit.currency,
  );
  return limit.minorUnits - (spent[category.id] ?? 0);
}

/// The [count] months up to and including [last], oldest first.
List<DateTime> monthsUpTo(DateTime last, int count) => [
  for (var i = count - 1; i >= 0; i--) DateTime(last.year, last.month - i),
];
