import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purseleaf/app.dart';
import 'package:purseleaf/british_english.dart';
import 'package:purseleaf/data/app_lock.dart';
import 'package:purseleaf/data/backup_cipher.dart';
import 'package:purseleaf/data/boot_clock.dart';
import 'package:purseleaf/data/category.dart';
import 'package:purseleaf/data/entry.dart';
import 'package:purseleaf/data/files.dart';
import 'package:purseleaf/data/ledger.dart';
import 'package:purseleaf/data/recurring.dart';
import 'package:purseleaf/data/settings.dart';
import 'package:purseleaf/services.dart';
import 'package:purseleaf/updates/update_source.dart';
import 'package:purseleaf/updates/updater.dart';

/// An entry with sensible values for everything a test does not mention.
Entry entry(
  String title,
  int minorUnits, {
  String? id,
  EntryKind kind = EntryKind.expense,
  String currency = 'GBP',
  DateTime? date,
  String category = Categories.otherId,
  String note = '',
}) => Entry(
  id: id,
  title: title,
  kind: kind,
  minorUnits: minorUnits,
  currency: currency,
  date: date ?? DateTime.now(),
  category: category,
  note: note,
);

/// Boxes kept in memory: file access does not complete inside testWidgets.
Future<Box<String>> memoryBox(String name) =>
    Hive.openBox<String>(name, bytes: Uint8List(0));

/// The code that goes with the PIN of a [TestApp].
const String recoveryCode = '7K4M-QX2P-9TRA-HW6C';

/// The real hash, but fast enough for tests.
Future<String> quickHash(PinInput input) async =>
    hashPin((pin: input.pin, salt: input.salt, rounds: 1));

/// A phone whose time since it was started is set by the test.
class FakeClock extends BootClock {
  @override
  String boot = 'first';

  @override
  Duration elapsed = const Duration(hours: 5);

  @override
  Future<void> refresh() async {}

  void pass(Duration time) => elapsed += time;

  void restartPhone() {
    boot = '$boot again';
    elapsed = const Duration(seconds: 20);
  }
}

/// The real encryption, but fast enough for tests.
const BackupCipher quickCipher = BackupCipher(
  memory: 8,
  iterations: 1,
  inBackground: false,
);

/// Stands in for the system's file picker.
class FakeFiles extends Files {
  FakeFiles({this.file, this.cancelled = false, this.fails = false});

  Uint8List? file;
  bool cancelled;
  bool fails;
  String? savedName;
  Uint8List? savedBytes;

  @override
  Future<bool> save(String name, Uint8List bytes) async {
    if (fails) throw Exception('disk full');
    if (cancelled) return false;
    savedName = name;
    savedBytes = bytes;
    return true;
  }

  @override
  Future<Uint8List?> open() async {
    if (fails) throw Exception('unreadable');
    return cancelled ? null : file;
  }
}

/// Stands in for GitHub.
class FakeSource extends UpdateSource {
  FakeSource({this.version, this.problem});

  /// Null means that there is no usable release.
  String? version;
  String? problem;
  int checks = 0;

  @override
  Future<AvailableUpdate?> latest() async {
    checks++;
    if (problem case final problem?) throw UpdateException(problem);
    return version == null
        ? null
        : AvailableUpdate(
            version: version!,
            url: Uri.https('github.com'),
            sha256: '',
          );
  }

  @override
  Future<String> download(AvailableUpdate update) async => '/tmp/update.apk';
}

/// Runs the whole application with fakes around it.
class TestApp {
  TestApp._(
    this.ledger,
    this.categories,
    this.recurring,
    this.lock,
    this.settings,
    this.updater,
    this.files,
  );

  final Ledger ledger;
  final Categories categories;
  final RecurringEntries recurring;
  final AppLock lock;
  final Settings settings;
  final Updater? updater;
  final FakeFiles files;
  final List<String> openedLinks = [];

  /// Whether the application asked Android to hide it from the recent
  /// applications, each time.
  final List<Object?> hidden = [];
  bool linksWork = true;

  static Future<TestApp> start(
    WidgetTester tester, {
    List<Entry> entries = const [],
    List<Category> categories = const [],
    List<RecurringEntry> recurring = const [],
    String? pin,
    FakeClock? clock,
    FakeFiles? files,
    UpdateSource? updates,
    void Function(Settings settings)? prepare,
    Size screen = const Size(412, 915),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = screen;
    addTearDown(tester.view.reset);
    addTearDown(Hive.close);
    await useBritishDates();
    final settings = Settings(await memoryBox(Settings.boxName));
    prepare?.call(settings);
    final ledger = Ledger(await memoryBox(Ledger.boxName));
    await ledger.merge(entries);
    final allCategories = Categories(await memoryBox(Categories.boxName));
    await allCategories.merge(categories);
    final allRecurring = RecurringEntries(
      await memoryBox(RecurringEntries.boxName),
      ledger,
    );
    await allRecurring.merge(recurring);
    final lock = AppLock(
      await memoryBox(AppLock.boxName),
      rounds: 1,
      hash: quickHash,
      clock: clock ?? FakeClock(),
    );
    if (pin != null) {
      await lock.setPin(pin, recoveryCode: recoveryCode);
      lock.lock();
    }
    final app = TestApp._(
      ledger,
      allCategories,
      allRecurring,
      lock,
      settings,
      updates == null ? null : Updater(settings, source: updates),
      files ?? FakeFiles(),
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      BootClock.channel,
      (call) async {
        app.hidden.add(call.arguments);
        return null;
      },
    );
    await tester.pumpWidget(
      PurseleafApp(
        services: Services(
          ledger: ledger,
          categories: allCategories,
          recurring: allRecurring,
          lock: lock,
          settings: settings,
          updater: app.updater,
          files: app.files,
          cipher: quickCipher,
          openLink: (link) async {
            app.openedLinks.add('$link');
            return app.linksWork;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    return app;
  }

  /// Opens the settings and scrolls to [item].
  static Future<void> openSettings(WidgetTester tester, String item) async {
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await scrollTo(tester, item);
  }

  static Future<void> scrollTo(WidgetTester tester, String item) async {
    await tester.scrollUntilVisible(
      find.text(item),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text(item));
    await tester.pumpAndSettle();
  }

  static Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }
}

/// Presses the keys of the PIN pad and then Done.
Future<void> enterPin(WidgetTester tester, String pin) async {
  for (final digit in pin.split('')) {
    await tester.tap(find.widgetWithText(FilledButton, digit));
    await tester.pump();
  }
  await tester.tap(find.byIcon(Icons.check));
  await tester.pumpAndSettle();
}

/// The theme that is on screen.
Brightness brightness(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(Scaffold).last)).brightness;
