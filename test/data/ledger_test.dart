import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:purseleaf/data/ledger.dart';
import 'package:purseleaf/data/settings.dart';

import '../helpers.dart';

/// These tests write real files, as the application does.
void main() {
  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('purseleaf_test');
    Hive.init(directory.path);
  });

  tearDown(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  Future<Ledger> open() async =>
      Ledger(await Hive.openBox<String>(Ledger.boxName));

  Future<Ledger> restart() async {
    await Hive.close();
    return open();
  }

  test('entries, changes and deletions are kept after a restart', () async {
    var ledger = await open();
    final rent = entry('Rent', 80000, note: 'December café قهوة');
    final food = entry('Food', 2510);
    await ledger.save(rent);
    await ledger.save(food);

    ledger = await restart();
    expect(
      {for (final e in ledger.entries) e.id: e.toJson()},
      {rent.id: rent.toJson(), food.id: food.toJson()},
    );

    await ledger.save(entry('Rent', 90000, id: rent.id));
    await ledger.remove(food);
    ledger = await restart();
    expect(ledger.entries.single.minorUnits, 90000);
  });

  test('merging adds what is missing and never overwrites', () async {
    final ledger = await open();
    await ledger.save(entry('Changed since the backup', 1, id: 'a'));

    final backup = [entry('Old', 1, id: 'a'), entry('Lost', 2, id: 'b')];
    expect(await ledger.merge(backup), 1);
    expect(await ledger.merge(backup), 0);
    expect(ledger.entries.map((e) => e.title), [
      'Changed since the backup',
      'Lost',
    ]);
  });

  test('listeners hear about every change', () async {
    final ledger = await open();
    var changes = 0;
    ledger.addListener(() => changes++);
    final rent = entry('Rent', 1);
    await ledger.save(rent);
    await ledger.remove(rent);
    await ledger.merge([rent]);
    expect(changes, 3);
  });

  test('settings have safe defaults and are kept after a restart', () async {
    var settings = Settings(await Hive.openBox<String>(Settings.boxName));
    expect(settings.themeMode, ThemeMode.system);
    expect(settings.currency, 'GBP');
    expect(settings.automaticUpdates, isFalse);
    expect(settings.lastUpdateCheck, isNull);

    settings
      ..themeMode = ThemeMode.dark
      ..currency = 'JMD'
      ..automaticUpdates = true
      ..lastUpdateCheck = DateTime(2026, 12, 31);
    await Hive.close();
    settings = Settings(await Hive.openBox<String>(Settings.boxName));
    expect(settings.themeMode, ThemeMode.dark);
    expect(settings.currency, 'JMD');
    expect(settings.automaticUpdates, isTrue);
    expect(settings.lastUpdateCheck, DateTime(2026, 12, 31));
  });
}
