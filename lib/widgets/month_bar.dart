import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Names a month, with buttons to move to the one before or after.
class MonthBar extends StatelessWidget {
  const MonthBar({
    super.key,
    required this.month,
    required this.onChanged,
    this.trailing,
  });

  /// Null shows "All time", without the buttons.
  final DateTime? month;
  final ValueChanged<DateTime> onChanged;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final month = this.month;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          if (month != null)
            IconButton(
              tooltip: 'Previous month',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => onChanged(DateTime(month.year, month.month - 1)),
            ),
          Expanded(
            child: Text(
              month == null ? 'All time' : DateFormat.yMMMM().format(month),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          if (month != null)
            IconButton(
              tooltip: 'Next month',
              icon: const Icon(Icons.chevron_right),
              onPressed: () => onChanged(DateTime(month.year, month.month + 1)),
            ),
          ?trailing,
        ],
      ),
    );
  }
}
