// Opens every screen in turn with example data, for
// scripts/take_screenshots.sh. It is not part of the application.

import 'dart:typed_data';

import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purseleaf/app.dart';
import 'package:purseleaf/british_english.dart';
import 'package:purseleaf/data/app_lock.dart';
import 'package:purseleaf/data/backup.dart';
import 'package:purseleaf/data/backup_cipher.dart';
import 'package:purseleaf/data/category.dart';
import 'package:purseleaf/data/entry.dart';
import 'package:purseleaf/data/files.dart';
import 'package:purseleaf/data/ledger.dart';
import 'package:purseleaf/data/recurring.dart';
import 'package:purseleaf/data/settings.dart';
import 'package:purseleaf/services.dart';
import 'package:purseleaf/updates/update_source.dart';
import 'package:purseleaf/updates/updater.dart';

import 'screenshot_helpers.dart';

const _pin = '12345678';
const _password = 'correct horse battery';

/// What to do on the home screen, by the name of the picture.
final _screens = <String, Future<void> Function()>{
  'home-screen': () async {},
  'search-and-sort': () => enterText('gift'),
  'new-entry': () async {
    await tapText('New entry');
    await enterText('18.50');
    await enterText('Birthday card and cake', index: 1);
  },
  'spending': () => tapTooltip('Spending'),
  'limits': () async {
    await tapTooltip('Spending');
    await scrollDown(70);
  },
  'by-category': () async {
    await tapTooltip('Spending');
    await scrollToText('Monthly limits');
  },
  'settings': () => tapTooltip('Settings'),
  'updates': () async {
    await tapTooltip('Settings');
    await scrollToText('Your data');
  },
  'about': () async {
    await tapTooltip('Settings');
    await scrollDown();
  },
  'choose-currency': () => _openSetting('Currency for new entries'),
  'categories': () => _openSetting('Categories and limits'),
  'edit-category': () async {
    await _openSetting('Categories and limits');
    await tapText('Food');
  },
  'recurring': () => _openSetting('Recurring entries'),
  'backup-password': () async {
    await _openSetting('Back up');
    await enterText(_password);
    await enterText(_password, index: 1);
  },
  'restore-password': () async {
    await _openSetting('Restore a backup');
    await enterText(_password);
  },
  'whats-new': () => _openSetting("What's new"),
  'recovery-code': () async {
    await _openSetting('Ask for a PIN');
    // It has to be entered twice
    for (var i = 0; i < 2; i++) {
      await _typePin(_pin);
      await tapIcon(Icons.check);
    }
  },
  'pin-lock': () => _typePin(_pin.substring(0, 5)),
  'forgotten-pin': () => tapText('Forgotten your PIN?'),
};

/// The screens that are only seen while the application is locked.
const _locked = {'pin-lock', 'forgotten-pin'};

Future<void> _openSetting(String name) async {
  await tapTooltip('Settings');
  await tapText(name);
}

Future<void> _typePin(String pin) async {
  for (final digit in pin.split('')) {
    await tapText(digit);
  }
}

/// Kept in memory, so every start begins with the same data.
Future<Box<String>> _box(String name) =>
    Hive.openBox<String>(name, bytes: Uint8List(0));

Entry _spent(
  String title,
  int pence,
  String category,
  int month,
  int day, {
  String currency = 'GBP',
}) => Entry(
  title: title,
  kind: EntryKind.expense,
  minorUnits: pence,
  currency: currency,
  category: category,
  date: DateTime(2026, month, day),
);

Entry _received(String title, int pence, String category, int day) => Entry(
  title: title,
  kind: EntryKind.income,
  minorUnits: pence,
  currency: 'GBP',
  category: category,
  date: DateTime(2026, 12, day),
);

final _entries = [
  _received('Sold old bike', 6500, 'other', 31),
  _spent('Cinema', 1100, 'leisure', 12, 30),
  _spent('Weekly food shop', 4875, 'food', 12, 30),
  _spent('Train to Leeds', 3150, 'transport', 12, 29),
  _received('Salary', 184000, 'work', 23),
  _spent('Weekly food shop', 5210, 'food', 12, 22),
  _spent('Christmas presents', 8640, 'gifts', 12, 20),
  _spent('Hotel in Lisbon', 14200, 'travel', 12, 18, currency: 'EUR'),
  _spent('Weekly food shop', 4430, 'food', 12, 14),
  _spent('Weekly food shop', 3570, 'food', 12, 7),
  _spent('Gym membership', 2499, 'health', 12, 5),
  _spent('Rent', 72000, 'home', 12, 1),
  // The months before, for the chart and the comparisons
  _spent('Food', 20640, 'food', 11, 20),
  _spent('Bus pass', 4200, 'transport', 11, 10),
  _spent('Board game', 2600, 'leisure', 11, 8),
  for (final month in [7, 8, 9, 10, 11])
    _spent('Rent', 72000, 'home', month, 1),
  for (final (month, pence) in [
    (7, 30000),
    (8, 34000),
    (9, 30000),
    (10, 28000),
  ])
    _spent('Food', pence, 'food', month, 15),
];

final _categories = [
  Category(
    id: 'food',
    name: 'Food',
    icon: 'restaurant',
    limit: const Limit(25000, 'GBP'),
  ),
  Category(
    id: 'leisure',
    name: 'Leisure',
    icon: 'game',
    limit: const Limit(6000, 'GBP'),
  ),
  Category(
    id: 'gifts',
    name: 'Gifts',
    icon: 'gift',
    limit: const Limit(8000, 'GBP'),
  ),
  Category(id: 'education', name: 'Education', icon: 'school', isHidden: true),
  Category(name: 'Pets', icon: 'pet'),
];

RecurringEntry _repeat(
  String title,
  int pence,
  String category,
  Repeat repeat,
  DateTime next, {
  EntryKind kind = EntryKind.expense,
}) => RecurringEntry(
  repeat: repeat,
  template: Entry(
    title: title,
    kind: kind,
    minorUnits: pence,
    currency: 'GBP',
    category: category,
    date: next,
  ),
);

final _recurring = [
  _repeat('Rent', 72000, 'home', Repeat.monthly, DateTime(2027)),
  _repeat(
    'Gym membership',
    2499,
    'health',
    Repeat.monthly,
    DateTime(2027, 1, 5),
  ),
  _repeat(
    'Swimming lesson',
    950,
    'leisure',
    Repeat.weekly,
    DateTime(2027, 1, 7),
  ),
  _repeat(
    'Salary',
    184000,
    'work',
    Repeat.monthly,
    DateTime(2027, 1, 23),
    kind: EntryKind.income,
  ),
  _repeat(
    'Car insurance',
    41200,
    'transport',
    Repeat.yearly,
    DateTime(2027, 4, 18),
  ),
];

/// Stands in for Android's file screen: always picks an encrypted backup.
class _Files extends Files {
  const _Files();

  @override
  Future<Uint8List?> open() => const BackupCipher(
    memory: 8,
    iterations: 1,
  ).encrypt(Backup(entries: _entries).encode(now: DateTime.now()), 'x' * 8);
}

/// Stands in for GitHub: there is never a newer version.
class _NoUpdates extends UpdateSource {
  const _NoUpdates();

  @override
  Future<AvailableUpdate?> latest() async => null;
}

Future<Services> _services(ThemeMode theme, {required bool isLocked}) async {
  final settings = Settings(await _box(Settings.boxName))
    ..themeMode = theme
    ..automaticUpdates = true;
  final ledger = Ledger(await _box(Ledger.boxName));
  await ledger.saveAll(_entries);
  final categories = Categories(await _box(Categories.boxName));
  await categories.merge(_categories);
  final recurring = RecurringEntries(
    await _box(RecurringEntries.boxName),
    ledger,
  );
  await recurring.merge(_recurring);
  // A quick hash is enough for an example PIN
  final lock = AppLock(await _box(AppLock.boxName), rounds: 1);
  if (isLocked) {
    await lock.setPin(_pin, recoveryCode: AppLock.newRecoveryCode());
    lock.lock();
  }
  return Services(
    ledger: ledger,
    categories: categories,
    recurring: recurring,
    lock: lock,
    settings: settings,
    updater: Updater(settings, source: const _NoUpdates()),
    files: const _Files(),
  );
}

Future<void> main() => runScreenshots(() async {
  await useBritishDates();
  for (final theme in [ThemeMode.light, ThemeMode.dark]) {
    for (final MapEntry(key: name, value: prepare) in _screens.entries) {
      runApp(const SizedBox.shrink());
      await wait(100);
      await Hive.close();
      final services = await _services(theme, isLocked: _locked.contains(name));
      await open(PurseleafApp(services: services));
      // The logo is shown for a moment first
      await wait(1000);
      await prepare();
      await takePicture('${theme.name}-theme/$name-${theme.name}');
    }
  }
});
