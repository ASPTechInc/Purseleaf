import 'package:material_ui/material_ui.dart';

/// Displays the small part of Markdown that this project's documents use:
/// headings, paragraphs, bullets, bold, code and links. Links are shown as
/// plain text, because only two links in the application lead outside it.
class MarkdownView extends StatelessWidget {
  const MarkdownView(this.markdown, {super.key});

  final String markdown;

  /// Joins wrapped lines, so that each result is one heading, bullet or
  /// paragraph.
  static List<String> blocks(String markdown) {
    final blocks = <String>[];
    var continues = false;
    for (final line in markdown.split('\n')) {
      final text = line.trim();
      if (text.isEmpty) {
        continues = false;
      } else if (text.startsWith(RegExp('#+ '))) {
        blocks.add(text);
        continues = false;
      } else if (text.startsWith('- ') || !continues) {
        blocks.add(text);
        continues = true;
      } else {
        blocks.last = '${blocks.last} $text';
      }
    }
    return blocks;
  }

  static List<InlineSpan> _inline(String text) {
    final plain = text.replaceAllMapped(
      RegExp(r'\[([^\]]*)\]\([^)]*\)'),
      (match) => match[1]!,
    );
    final spans = <InlineSpan>[];
    // Where the last bold or code part ended. The text between them is plain.
    var end = 0;
    for (final match in RegExp(r'\*\*(.+?)\*\*|`(.+?)`').allMatches(plain)) {
      spans
        ..add(TextSpan(text: plain.substring(end, match.start)))
        ..add(
          TextSpan(
            text: match[1] ?? match[2],
            style: match[1] != null
                ? const TextStyle(fontWeight: FontWeight.bold)
                : const TextStyle(fontStyle: FontStyle.italic),
          ),
        );
      end = match.end;
    }
    return spans..add(TextSpan(text: plain.substring(end)));
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final block in blocks(markdown))
          if (RegExp('^(#+) (.*)').firstMatch(block) case final heading?)
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 4),
              child: Semantics(
                header: true,
                child: Text.rich(
                  TextSpan(children: _inline(heading[2]!)),
                  style: heading[1]!.length < 3
                      ? styles.titleLarge
                      : styles.titleMedium,
                ),
              ),
            )
          else if (block.startsWith('- '))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('  •  '),
                  Expanded(
                    child: Text.rich(
                      TextSpan(children: _inline(block.substring(2))),
                    ),
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text.rich(TextSpan(children: _inline(block))),
            ),
      ],
    );
  }
}
