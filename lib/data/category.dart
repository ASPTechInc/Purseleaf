import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:purseleaf/data/currency.dart';
import 'package:purseleaf/data/new_id.dart';

/// The most to spend on a category in a month.
class Limit {
  const Limit(this.minorUnits, this.currency);

  final int minorUnits;
  final String currency;
}

/// What an entry was for.
class Category {
  Category({
    String? id,
    required this.name,
    this.icon = 'label',
    this.isHidden = false,
    this.limit,
  }) : id = id ?? newId();

  /// Throws a [FormatException] if anything is missing or invalid.
  factory Category.fromJson(Map<String, Object?> json) {
    if (json
        case {
          'id': final String id,
          'name': final String name,
          'icon': final String icon,
          'hidden': final bool isHidden,
        }
        when id.isNotEmpty && name.trim().isNotEmpty) {
      Limit? limit;
      if (json['limit'] case final Object value) {
        if (value
            case {
              'amount': final String amount,
              'currency': final String currency,
            }
            when currencyNames.containsKey(currency)) {
          final minorUnits = Money.parse(amount, currency);
          if (minorUnits != null) limit = Limit(minorUnits, currency);
        }
        if (limit == null) throw const FormatException('Invalid limit.');
      }
      return Category(
        id: id,
        name: name,
        icon: icon,
        isHidden: isHidden,
        limit: limit,
      );
    }
    throw const FormatException('Invalid category.');
  }

  /// Entries refer to this, so renaming a category renames it everywhere.
  final String id;
  final String name;

  /// A key of `categoryIcons`.
  final String icon;

  /// Hidden categories are not offered for new entries. Entries that already
  /// use them keep them.
  final bool isHidden;
  final Limit? limit;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'icon': icon,
    'hidden': isHidden,
    if (limit case final limit?)
      'limit': {
        'amount': Money.plain(limit.minorUnits, limit.currency),
        'currency': limit.currency,
      },
  };
}

/// The categories to choose from: the built-in ones, with the user's changes
/// and the user's own.
class Categories extends ChangeNotifier {
  Categories(this._box) {
    for (final text in _box.values) {
      final category = Category.fromJson(
        jsonDecode(text) as Map<String, Object?>,
      );
      _changed[category.id] = category;
    }
  }

  static const String boxName = 'categories';

  /// Always available and used when an entry's category is unknown.
  static const String otherId = 'other';

  static final List<Category> _builtIn = [
    Category(id: 'food', name: 'Food', icon: 'restaurant'),
    Category(id: 'home', name: 'Home', icon: 'home'),
    Category(id: 'transport', name: 'Transport', icon: 'bus'),
    Category(id: 'shopping', name: 'Shopping', icon: 'bag'),
    Category(id: 'health', name: 'Health', icon: 'heart'),
    Category(id: 'leisure', name: 'Leisure', icon: 'game'),
    Category(id: 'travel', name: 'Travel', icon: 'flight'),
    Category(id: 'education', name: 'Education', icon: 'school'),
    Category(id: 'work', name: 'Work', icon: 'work'),
    Category(id: 'gifts', name: 'Gifts', icon: 'gift'),
    Category(id: otherId, name: 'Other'),
  ];

  final Box<String> _box;

  /// Only what differs from [_builtIn] is stored.
  final Map<String, Category> _changed = {};

  /// Built-in categories first, then the user's own by name.
  List<Category> get all {
    final builtInIds = {for (final category in _builtIn) category.id};
    return [
      for (final category in _builtIn) _changed[category.id] ?? category,
      ..._changed.values.where((c) => !builtInIds.contains(c.id)).toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())),
    ];
  }

  /// Every category in alphabetical order.
  List<Category> get alphabetical =>
      all..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  /// The user's changes and own categories, for a backup.
  Iterable<Category> get changed => _changed.values;

  /// Falls back to "Other", because a backup may name a category that this
  /// phone does not have.
  Category byId(String id) =>
      all.where((category) => category.id == id).firstOrNull ??
      all.firstWhere((category) => category.id == otherId);

  /// Whether another category than [except] is already called [name].
  bool isNameTaken(String name, {String? except}) => all.any(
    (category) =>
        category.id != except &&
        category.name.toLowerCase() == name.trim().toLowerCase(),
  );

  Future<void> save(Category category) async {
    await _box.put(category.id, jsonEncode(category.toJson()));
    _changed[category.id] = category;
    notifyListeners();
  }

  /// Goes back to the built-in categories, without limits.
  Future<void> clear() async {
    await _box.clear();
    _changed.clear();
    notifyListeners();
  }

  /// Adds the categories that have not been changed here.
  Future<void> merge(Iterable<Category> incoming) async {
    for (final category in incoming) {
      if (!_changed.containsKey(category.id)) await save(category);
    }
  }
}
