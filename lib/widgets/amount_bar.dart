import 'package:material_ui/material_ui.dart';

/// A thin horizontal bar, filled to [fraction] of its width.
class AmountBar extends StatelessWidget {
  const AmountBar({super.key, required this.fraction, this.color});

  final double fraction;
  final Color? color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: LinearProgressIndicator(
      value: fraction.clamp(0, 1),
      minHeight: 8,
      borderRadius: BorderRadius.circular(4),
      color: color,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
    ),
  );
}
