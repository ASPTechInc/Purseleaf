import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:purseleaf/app_info.dart';

/// Checks details that are repeated in several files and the length limits
/// that F-Droid and Google Play set for store listings.
void main() {
  const listing = 'fastlane/metadata/android/en-GB';
  final version = RegExp(
    r'^version: (.+)\+(\d+)$',
    multiLine: true,
  ).firstMatch(File('pubspec.yaml').readAsStringSync())!;

  String read(String path) => File(path).readAsStringSync().trim();

  test('the version shown in the application matches pubspec.yaml', () {
    expect(AppInfo.version, version[1]);
  });

  test('this version has release notes', () {
    expect(read('CHANGELOG.md'), contains('v${version[1]}'));
    final notes = read('$listing/changelogs/${version[2]}.txt');
    expect(notes, isNotEmpty);
    expect(notes.length, lessThanOrEqualTo(500));
  });

  test('the store listing fits the length limits', () {
    expect(read('$listing/title.txt'), AppInfo.name);
    expect(
      read('$listing/short_description.txt').length,
      lessThanOrEqualTo(80),
    );
    expect(
      read('$listing/full_description.txt').length,
      lessThanOrEqualTo(4000),
    );
  });

  test('the F-Droid build leaves out the GitHub updater', () {
    final recipe = read('metadata/com.asptech.purseleaf.yml');
    expect(recipe, contains('flutter build apk'));
    expect(recipe, isNot(contains('GITHUB_UPDATES=true')));
  });

  test("Android does not copy the user's data to the cloud", () {
    expect(
      read('android/app/src/main/AndroidManifest.xml'),
      contains('android:allowBackup="false"'),
    );
  });

  test('workflows use exact versions of other people\'s actions', () {
    // A tag such as "v2" can be moved to other code; a commit cannot.
    for (final file in Directory('.github/workflows').listSync()) {
      final text = File(file.path).readAsStringSync();
      for (final use in RegExp(r'uses: (\S+)').allMatches(text)) {
        expect(use[1], matches(r'@[0-9a-f]{40}$'), reason: file.path);
      }
    }
  });

  test('release builds do not ask for any Android permission', () {
    expect(
      read('android/app/src/main/AndroidManifest.xml'),
      isNot(contains('<uses-permission')),
    );
  });
}
