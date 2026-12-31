import 'package:flutter/foundation.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purseleaf/app.dart';
import 'package:purseleaf/british_english.dart';
import 'package:purseleaf/data/app_lock.dart';
import 'package:purseleaf/data/category.dart';
import 'package:purseleaf/data/ledger.dart';
import 'package:purseleaf/data/recurring.dart';
import 'package:purseleaf/data/settings.dart';
import 'package:purseleaf/services.dart';
import 'package:purseleaf/updates/update_source.dart';
import 'package:purseleaf/updates/updater.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await useBritishDates();
  await Hive.initFlutter();
  final ledger = Ledger(await Hive.openBox<String>(Ledger.boxName));
  final settings = Settings(await Hive.openBox<String>(Settings.boxName));

  final lock = AppLock(await Hive.openBox<String>(AppLock.boxName));
  await lock.refreshWait();

  runApp(
    PurseleafApp(
      services: Services(
        ledger: ledger,
        categories: Categories(await Hive.openBox<String>(Categories.boxName)),
        recurring: RecurringEntries(
          await Hive.openBox<String>(RecurringEntries.boxName),
          ledger,
        ),
        lock: lock,
        settings: settings,
        updater:
            updatesBuiltIn &&
                !kIsWeb &&
                defaultTargetPlatform == TargetPlatform.android
            ? Updater(settings)
            : null,
      ),
    ),
  );
}
