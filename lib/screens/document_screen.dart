import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purseleaf/data/release_notes.dart';
import 'package:purseleaf/widgets/markdown_view.dart';

/// Shows one of the project's own documents, which are bundled with the
/// application so that they can be read offline and always match the installed
/// version.
class DocumentScreen extends StatefulWidget {
  const DocumentScreen({
    super.key,
    required this.title,
    required this.asset,
    required this.builder,
  });

  /// Every version in CHANGELOG.md, each on a separate card.
  const DocumentScreen.whatsNew({super.key})
    : title = "What's new",
      asset = 'CHANGELOG.md',
      builder = _releases;

  const DocumentScreen.privacyPolicy({super.key})
    : title = 'Privacy policy',
      asset = 'PRIVACY_POLICY.md',
      builder = _markdown;

  const DocumentScreen.licence({super.key})
    : title = 'Licence',
      asset = 'LICENSE',
      builder = _markdown;

  final String title;
  final String asset;
  final List<Widget> Function(BuildContext context, String text) builder;

  static List<Widget> _releases(BuildContext context, String text) => [
    for (final release in parseChangelog(text))
      Card(
        margin: const EdgeInsets.only(bottom: 16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                release.title,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              MarkdownView(release.body),
            ],
          ),
        ),
      ),
  ];

  static List<Widget> _markdown(BuildContext context, String text) => [
    MarkdownView(text),
  ];

  @override
  State<DocumentScreen> createState() => _DocumentScreenState();
}

class _DocumentScreenState extends State<DocumentScreen> {
  late final Future<String> _text = rootBundle.loadString(widget.asset);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: FutureBuilder<String>(
      future: _text,
      builder: (context, snapshot) => switch (snapshot) {
        AsyncSnapshot(:final data?) => SelectionArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: widget.builder(context, data),
          ),
        ),
        AsyncSnapshot(hasError: true) => const Center(
          child: Text('This document could not be opened.'),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    ),
  );
}
