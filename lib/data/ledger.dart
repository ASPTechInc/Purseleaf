import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:purseleaf/data/entry.dart';

/// Every entry the user has saved. Listeners are told about each change.
///
/// Entries are stored as JSON text under their id, in the same form as in a
/// backup file.
class Ledger extends ChangeNotifier {
  Ledger(this._box) {
    for (final text in _box.values) {
      final entry = Entry.fromJson(jsonDecode(text) as Map<String, Object?>);
      _entries[entry.id] = entry;
    }
  }

  /// Never rename this: users' entries are stored under it.
  static const String boxName = 'ledger';

  final Box<String> _box;

  /// Everything is read once and kept in memory: even years of entries
  /// are small and the screens can then search and add up without waiting.
  final Map<String, Entry> _entries = {};

  Iterable<Entry> get entries => _entries.values;

  bool get isEmpty => _entries.isEmpty;

  /// Adds [entry] or replaces the one with the same id.
  Future<void> save(Entry entry) => saveAll([entry]);

  Future<void> remove(Entry entry) async {
    await _box.delete(entry.id);
    _entries.remove(entry.id);
    notifyListeners();
  }

  Future<void> clear() async {
    await _box.clear();
    _entries.clear();
    notifyListeners();
  }

  /// Adds the entries that are not in the ledger yet and returns how many there
  /// were. Entries that are here already are left as they are, so restoring an
  /// old backup never undoes later changes.
  Future<int> merge(Iterable<Entry> incoming) async {
    final added = {
      for (final entry in incoming)
        if (!_entries.containsKey(entry.id)) entry.id: entry,
    };
    await saveAll(added.values);
    return added.length;
  }

  /// Like [save], but tells listeners only once.
  Future<void> saveAll(Iterable<Entry> entries) async {
    await _box.putAll({
      for (final entry in entries) entry.id: jsonEncode(entry.toJson()),
    });
    for (final entry in entries) {
      _entries[entry.id] = entry;
    }
    notifyListeners();
  }
}
