import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purseleaf/data/currency.dart';

/// One bar for what was spent in each month. Tapping a bar selects its month.
class MonthChart extends StatelessWidget {
  const MonthChart({
    super.key,
    required this.amounts,
    required this.currency,
    required this.selected,
    required this.onSelected,
  });

  /// In the order to show them.
  final Map<DateTime, int> amounts;
  final String currency;
  final DateTime selected;
  final ValueChanged<DateTime> onSelected;

  static const double _barHeight = 120;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final largest = amounts.values.fold(0, (a, b) => a > b ? a : b);

    Widget bar(DateTime month, int amount) {
      final isSelected = month == selected;
      final style = theme.textTheme.labelSmall?.copyWith(
        fontWeight: isSelected ? FontWeight.bold : null,
      );
      return Expanded(
        child: Semantics(
          button: true,
          selected: isSelected,
          label:
              '${DateFormat.yMMMM().format(month)}: '
              '${Money.format(amount, currency)}',
          excludeSemantics: true,
          child: InkWell(
            onTap: () => onSelected(month),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  FittedBox(
                    child: Text(Money.short(amount, currency), style: style),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 24,
                    height: largest == 0 ? 0 : _barHeight * amount / largest,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colors.primary
                          : colors.primary.withValues(alpha: 0.35),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(4),
                      ),
                    ),
                  ),
                  Container(height: 1, color: colors.outlineVariant),
                  const SizedBox(height: 4),
                  FittedBox(
                    child: Text(DateFormat.MMM().format(month), style: style),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final MapEntry(key: month, value: amount) in amounts.entries)
            bar(month, amount),
        ],
      ),
    );
  }
}
