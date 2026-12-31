import 'package:material_ui/material_ui.dart';

/// An amount at the end of a list row. It shrinks rather than push the title
/// out, because amounts can be long and text can be large.
class TileAmount extends StatelessWidget {
  const TileAmount(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: MediaQuery.widthOf(context) * 0.4),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(color: color),
      ),
    ),
  );
}
