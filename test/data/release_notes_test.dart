import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:purseleaf/app_info.dart';
import 'package:purseleaf/data/release_notes.dart';
import 'package:purseleaf/widgets/markdown_view.dart';

void main() {
  test('splits a changelog into versions', () {
    final releases = parseChangelog(
      '# Changelog\r\n\r\nIntroduction.\r\n\r\n'
      '## v2.0.0 (unreleased)\r\n\r\n### Added\r\n\r\n- One\r\n\r\n'
      '# [v1.0.0](https://example.com) (2026-12-31)\n\nFirst.\n\n'
      '## v0.1.0',
    );

    expect(releases.map((r) => r.title), [
      'v2.0.0 (unreleased)',
      'v1.0.0 (2026-12-31)',
      'v0.1.0',
    ]);
    expect(releases.map((r) => r.body), ['### Added\n\n- One', 'First.', '']);
    expect(parseChangelog('No versions'), isEmpty);
  });

  test("this project's changelog starts with the current version", () {
    final releases = parseChangelog(File('CHANGELOG.md').readAsStringSync());
    expect(releases.first.title, startsWith('v${AppInfo.version}'));
    expect(releases.every((r) => r.body.isNotEmpty), isTrue);
  });

  test('joins wrapped Markdown lines', () {
    expect(
      MarkdownView.blocks(
        '## Title\nSome\ntext\n\n- one\n  more\n- two\n\nEnd',
      ),
      ['## Title', 'Some text', '- one more', '- two', 'End'],
    );
  });
}
