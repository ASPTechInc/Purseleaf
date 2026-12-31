import 'dart:convert';
import 'dart:typed_data';

import 'package:purseleaf/data/entry.dart';

/// Writes entries as CSV (RFC 4180, UTF-8) for use in any spreadsheet.
Uint8List encodeCsv(
  Iterable<Entry> entries, {
  required String Function(String id) categoryName,
}) {
  const columns = [
    'date',
    'kind',
    'title',
    'amount',
    'currency',
    'category',
    'note',
  ];
  String quote(String cell) {
    // A spreadsheet would run a cell that starts like this as a formula.
    final safe = cell.startsWith(RegExp('[=+@\t-]')) ? "'$cell" : cell;
    return safe.contains(RegExp('[",\r\n]'))
        ? '"${safe.replaceAll('"', '""')}"'
        : safe;
  }

  final rows = [
    columns.join(','),
    for (final entry in entries)
      if ({...entry.toJson(), 'category': categoryName(entry.category)}
          case final json)
        columns.map((column) => quote(json[column]!)).join(','),
  ];
  return utf8.encode('${rows.join('\r\n')}\r\n');
}
