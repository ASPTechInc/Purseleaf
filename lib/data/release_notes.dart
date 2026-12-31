/// One version's section of CHANGELOG.md.
class ReleaseNotes {
  const ReleaseNotes({required this.title, required this.body});

  /// E.g. `v1.0.0 (2026-12-31)`.
  final String title;

  /// Markdown.
  final String body;
}

/// Splits CHANGELOG.md into its versions, in the order they are written.
List<ReleaseNotes> parseChangelog(String markdown) {
  final releases = <ReleaseNotes>[];
  // Everything before the first version heading is an introduction.
  final sections = '\n${markdown.replaceAll('\r\n', '\n')}'
      .split(RegExp(r'\n##? (?=\[?v\d)'))
      .skip(1);
  for (final section in sections) {
    final end = section.indexOf('\n');
    final heading = end < 0 ? section : section.substring(0, end);
    releases.add(
      ReleaseNotes(
        // Turn "[v1.0.0](link)" into "v1.0.0".
        title: heading
            .replaceAllMapped(
              RegExp(r'\[([^\]]*)\]\([^)]*\)'),
              (match) => match[1]!,
            )
            .trim(),
        body: end < 0 ? '' : section.substring(end).trim(),
      ),
    );
  }
  return releases;
}
