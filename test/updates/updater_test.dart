import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:purseleaf/app_info.dart';
import 'package:purseleaf/data/settings.dart';
import 'package:purseleaf/updates/update_source.dart';
import 'package:purseleaf/updates/updater.dart';

import '../helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('is not built in unless asked for', () {
    expect(updatesBuiltIn, isFalse);
  });

  test('compares versions as numbers', () {
    expect(isNewerVersion('1.10.0', '1.9.9'), isTrue);
    expect(isNewerVersion('2.0.0', '1.9.9'), isTrue);
    expect(isNewerVersion('1.1.0', '1.1.0'), isFalse);
    expect(isNewerVersion('1.0.9', '1.1.0'), isFalse);
  });

  group('GitHub release', () {
    final hash = 'a' * 64;
    Map<String, Object?> release({
      String tag = 'v2.0.0',
      String name = 'Purseleaf-v2.0.0.apk',
      String? digest,
      String url =
          'https://github.com/ASPTechInc/Purseleaf/releases/download/v2.0.0/x',
    }) => {
      'tag_name': tag,
      'assets': [
        {'name': 'Purseleaf-v2.0.0.aab'},
        {
          'name': name,
          'digest': digest ?? 'sha256:$hash',
          'browser_download_url': url,
        },
      ],
    };

    test('gives the version, address and hash of the APK', () {
      final update = parseRelease(release())!;
      expect(update.version, '2.0.0');
      expect(update.sha256, hash);
      expect(update.url.host, 'github.com');
    });

    test('is ignored if the APK is missing or cannot be checked', () {
      for (final json in [
        null,
        <String, Object?>{},
        release(tag: 'nightly'),
        release(name: 'Other-v2.0.0.apk'),
        release(digest: 'md5:abc'),
        release(url: 'http://github.com/ASPTechInc/Purseleaf/releases/x'),
        release(url: 'https://example.com/ASPTechInc/Purseleaf/releases/x'),
        release(url: 'https://github.com/someone/else/releases/x'),
      ]) {
        expect(parseRelease(json), isNull, reason: '$json');
      }
    });
  });

  test('a download with the wrong hash is deleted', () async {
    final directory = await Directory.systemTemp.createTemp('purseleaf_test');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/a')..writeAsStringSync('hello');

    // sha256sum of "hello"
    await verifyDownload(
      file,
      '2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824',
    );
    expect(file.existsSync(), isTrue);

    await expectLater(
      verifyDownload(file, '0' * 64),
      throwsA(isA<UpdateException>()),
    );
    expect(file.existsSync(), isFalse);
  });

  group('Updater', () {
    late Settings settings;
    final now = DateTime(2026, 12, 31, 12);

    setUp(() async => settings = Settings(await memoryBox(Settings.boxName)));
    tearDown(Hive.close);

    test('never uses the network until it is turned on', () async {
      final source = FakeSource(version: '9.0.0');
      await Updater(settings, source: source).checkIfDue(now: now);
      expect(source.checks, 0);
    });

    test('checks once a day', () async {
      settings.automaticUpdates = true;
      final source = FakeSource(version: AppInfo.version);
      final updater = Updater(settings, source: source);

      await updater.checkIfDue(now: now);
      expect(updater.status, UpdateStatus.upToDate);
      await updater.checkIfDue(now: now.add(const Duration(hours: 23)));
      expect(source.checks, 1);
      await updater.checkIfDue(now: now.add(const Duration(hours: 24)));
      expect(source.checks, 2);
      // The clock was put back.
      await updater.checkIfDue(now: DateTime(2020));
      expect(source.checks, 3);
    });

    test('downloads a new version and gives it to Android', () async {
      final updater = Updater(settings, source: FakeSource(version: '9.0.0'));
      final seen = <UpdateStatus>[];
      updater.addListener(() => seen.add(updater.status));
      MethodCall? installed;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(Updater.channel, (call) async {
        installed = call;
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(Updater.channel, null),
      );

      await updater.install();
      expect(installed, isNull, reason: 'nothing has been downloaded');

      await updater.check(now: now);
      expect(seen, [
        UpdateStatus.checking,
        UpdateStatus.downloading,
        UpdateStatus.ready,
      ]);
      await updater.install();
      expect(installed!.method, 'install');
      expect(installed!.arguments, {'path': '/tmp/update.apk'});
    });

    test('reports problems and can try again', () async {
      final source = FakeSource(problem: 'Could not reach GitHub.');
      final updater = Updater(settings, source: source);
      await updater.check(now: now);
      expect(updater.status, UpdateStatus.failed);
      expect(updater.problem, 'Could not reach GitHub.');
      expect(settings.lastUpdateCheck, isNull);

      source.problem = null;
      await updater.check(now: now);
      expect(updater.status, UpdateStatus.upToDate);
    });

    test('reports when Android refuses the update', () async {
      final updater = Updater(settings, source: FakeSource(version: '9.0.0'));
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        Updater.channel,
        (call) async => throw PlatformException(
          code: 'cancelled',
          message: 'The update was not installed.',
        ),
      );
      addTearDown(
        () => messenger.setMockMethodCallHandler(Updater.channel, null),
      );
      await updater.check(now: now);
      await updater.install();
      expect(updater.problem, 'The update was not installed.');
    });
  });
}
