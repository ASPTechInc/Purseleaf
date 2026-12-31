import 'dart:convert';
import 'dart:typed_data';

import 'package:purseleaf/data/category.dart';
import 'package:purseleaf/data/entry.dart';
import 'package:purseleaf/data/recurring.dart';

/// Everything in a `.backup` file. The files are JSON text, so the data stays
/// readable without the application. See "Backup file format" in
/// DEVELOPER_NOTES.md.
class Backup {
  const Backup({
    required this.entries,
    this.categories = const [],
    this.recurring = const [],
  });

  /// Throws a [FormatException] with a message for the user if any part of the
  /// file is invalid, so a damaged backup is never restored in part.
  factory Backup.decode(Uint8List bytes) {
    final Object? json;
    try {
      json = jsonDecode(utf8.decode(bytes));
    } on FormatException {
      throw const FormatException('This is not a Purseleaf backup file.');
    }
    if (json case {
      'app': 'purseleaf',
      'format': final int format,
      'entries': final List<Object?> entries,
      'categories': final List<Object?> categories,
      'recurring': final List<Object?> recurring,
    }) {
      // An older application might misread a newer file, so do not even try.
      if (format > formatVersion) {
        throw const FormatException(
          'This backup was made by a newer version of Purseleaf.',
        );
      }
      return Backup(
        entries: _items(entries, 'Entry', Entry.fromJson),
        categories: _items(categories, 'Category', Category.fromJson),
        recurring: _items(
          recurring,
          'Recurring entry',
          RecurringEntry.fromJson,
        ),
      );
    }
    throw const FormatException('This is not a Purseleaf backup file.');
  }

  static const String extension = 'backup';
  static const int formatVersion = 1;

  final Iterable<Entry> entries;

  /// Includes the monthly limits.
  final Iterable<Category> categories;
  final Iterable<RecurringEntry> recurring;

  Uint8List encode({required DateTime now}) => utf8.encode(
    const JsonEncoder.withIndent('  ').convert({
      'app': 'purseleaf',
      'format': formatVersion,
      'created': now.toUtc().toIso8601String(),
      'entries': [for (final entry in entries) entry.toJson()],
      'categories': [for (final category in categories) category.toJson()],
      'recurring': [for (final item in recurring) item.toJson()],
    }),
  );

  static List<T> _items<T>(
    List<Object?> list,
    String kind,
    T Function(Map<String, Object?> json) read,
  ) {
    T item(Object? json, int number) {
      try {
        if (json is! Map<String, Object?>) throw const FormatException();
        return read(json);
      } on FormatException catch (error) {
        throw FormatException(
          '$kind $number is damaged. ${error.message}'.trim(),
        );
      }
    }

    return [for (final (index, json) in list.indexed) item(json, index + 1)];
  }
}
