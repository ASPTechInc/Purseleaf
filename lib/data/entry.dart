import 'package:purseleaf/data/category.dart';
import 'package:purseleaf/data/currency.dart';
import 'package:purseleaf/data/new_id.dart';

enum EntryKind { expense, income }

/// One line in the ledger: money spent or received on a day.
class Entry {
  Entry({
    String? id,
    required this.title,
    required this.kind,
    required this.minorUnits,
    required this.currency,
    required DateTime date,
    this.category = Categories.otherId,
    this.note = '',
  }) : id = id ?? newId(),
       date = DateTime(date.year, date.month, date.day);

  /// Throws a [FormatException] if anything is missing or invalid, because the
  /// data may come from a file that was edited by hand.
  factory Entry.fromJson(Map<String, Object?> json) {
    T field<T>(String name) => switch (json[name]) {
      final T value => value,
      _ => throw FormatException('"$name" is missing or invalid.'),
    };
    T choice<T extends Enum>(String name, List<T> values) =>
        values.asNameMap()[field<String>(name)] ??
        (throw FormatException('"$name" is not a known value.'));

    final currency = field<String>('currency');
    final minorUnits = Money.parse(field<String>('amount'), currency);
    final date = parseDate(field<String>('date'));
    if (!currencyNames.containsKey(currency)) {
      throw FormatException('The currency "$currency" is not known.');
    }
    if (minorUnits == null) throw const FormatException('Invalid amount.');
    if (date == null) throw const FormatException('Invalid date.');
    final id = field<String>('id');
    final title = field<String>('title');
    if (id.isEmpty || title.trim().isEmpty) {
      throw const FormatException('The title or id is empty.');
    }

    return Entry(
      id: id,
      title: title,
      kind: choice('kind', EntryKind.values),
      minorUnits: minorUnits,
      currency: currency,
      date: date,
      category: field<String>('category'),
      note: field<String>('note'),
    );
  }

  final String id;
  final String title;
  final EntryKind kind;

  /// Always positive; [kind] says which way the money went.
  final int minorUnits;
  final String currency;
  final DateTime date;

  /// The id of a `Category`.
  final String category;
  final String note;

  int get signedMinorUnits =>
      kind == EntryKind.income ? minorUnits : -minorUnits;

  Entry copyWith({String? id, DateTime? date}) => Entry(
    id: id ?? this.id,
    title: title,
    kind: kind,
    minorUnits: minorUnits,
    currency: currency,
    date: date ?? this.date,
    category: category,
    note: note,
  );

  Map<String, String> toJson() => {
    'id': id,
    'date': formatDate(date),
    'kind': kind.name,
    'title': title,
    'amount': Money.plain(minorUnits, currency),
    'currency': currency,
    'category': category,
    'note': note,
  };

  /// ISO 8601, e.g. `2026-12-31`.
  static String formatDate(DateTime date) =>
      '${'${date.year}'.padLeft(4, '0')}-${'${date.month}'.padLeft(2, '0')}'
      '-${'${date.day}'.padLeft(2, '0')}';

  /// Null unless [text] is a real date: `2026-02-30` is refused.
  static DateTime? parseDate(String text) {
    final date = DateTime.tryParse(text);
    return date != null && formatDate(date) == text ? date : null;
  }
}
