import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:purseleaf/data/currency.dart';

/// The user's preferences.
class Settings extends ChangeNotifier {
  Settings(this._box);

  static const String boxName = 'settings';

  /// Settings are read straight from here, with a default for anything missing
  /// or unknown, so a damaged value cannot stop the application from opening.
  final Box<String> _box;

  /// Follows the device until the user chooses light or dark.
  ThemeMode get themeMode =>
      ThemeMode.values.asNameMap()[_box.get('theme')] ?? ThemeMode.system;

  set themeMode(ThemeMode value) => _put('theme', value.name);

  /// The currency new entries start with.
  String get currency {
    final saved = _box.get('currency');
    return currencyNames.containsKey(saved) ? saved! : 'GBP';
  }

  set currency(String value) => _put('currency', value);

  /// Off until the user turns it on, because it uses the network.
  bool get automaticUpdates => _box.get('automaticUpdates') == 'true';

  set automaticUpdates(bool value) => _put('automaticUpdates', '$value');

  DateTime? get lastUpdateCheck =>
      DateTime.tryParse(_box.get('lastUpdateCheck') ?? '');

  set lastUpdateCheck(DateTime? value) =>
      _put('lastUpdateCheck', value?.toIso8601String() ?? '');

  void _put(String key, String value) {
    // The box is updated at once; only writing it to disk is asynchronous.
    unawaited(_box.put(key, value));
    notifyListeners();
  }
}
