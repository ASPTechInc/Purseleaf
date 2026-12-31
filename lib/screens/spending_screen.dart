import 'dart:math';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purseleaf/data/category.dart';
import 'package:purseleaf/data/currency.dart';
import 'package:purseleaf/data/overview.dart';
import 'package:purseleaf/services.dart';
import 'package:purseleaf/widgets/amount_bar.dart';
import 'package:purseleaf/widgets/category_icon.dart';
import 'package:purseleaf/widgets/month_bar.dart';
import 'package:purseleaf/widgets/month_chart.dart';

/// Where the money went in a month, compared with the month before and how
/// much of each limit is left.
class SpendingScreen extends StatefulWidget {
  const SpendingScreen({super.key, required this.month});

  final DateTime month;

  @override
  State<SpendingScreen> createState() => _SpendingScreenState();
}

class _SpendingScreenState extends State<SpendingScreen> {
  static const int _monthsShown = 6;

  late DateTime _month = widget.month;
  late String _currency = Services.of(context).settings.currency;

  @override
  Widget build(BuildContext context) {
    final Services(:ledger, :categories) = Services.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Spending')),
      body: ListenableBuilder(
        listenable: Listenable.merge([ledger, categories]),
        builder: (context, _) {
          final currencies = {
            for (final entry in ledger.entries) entry.currency,
            for (final category in categories.all)
              if (category.limit case final limit?) limit.currency,
          }.toList()..sort();
          if (currencies.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Add some entries and you will see here what you spend '
                  'your money on.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (!currencies.contains(_currency)) _currency = currencies.first;

          int total(DateTime month) => _spending(month).values.fold(0, _add);
          final now = _spending(_month);
          final before = _spending(DateTime(_month.year, _month.month - 1));
          // Keep the chart still while the user looks at the months in it.
          final today = DateTime.now();
          final thisMonth = DateTime(today.year, today.month);
          final age =
              (thisMonth.year - _month.year) * 12 +
              thisMonth.month -
              _month.month;
          final last = age >= 0 && age < _monthsShown ? thisMonth : _month;

          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              MonthBar(
                month: _month,
                onChanged: (month) => setState(() => _month = month),
              ),
              if (currencies.length > 1)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (final currency in currencies)
                        ChoiceChip(
                          label: Text(currency),
                          selected: currency == _currency,
                          onSelected: (_) =>
                              setState(() => _currency = currency),
                        ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Text(
                  '${_money(total(_month))} spent',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Text(
                  _comparison(
                    now.values.fold(0, _add),
                    before.values.fold(0, _add),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: MonthChart(
                  amounts: {
                    for (final month in monthsUpTo(last, _monthsShown))
                      month: total(month),
                  },
                  currency: _currency,
                  selected: _month,
                  onSelected: (month) => setState(() => _month = month),
                ),
              ),
              ..._limits(categories, now),
              ..._byCategory(categories, now, before),
            ],
          );
        },
      ),
    );
  }

  static int _add(int a, int b) => a + b;

  String _money(int minorUnits) => Money.format(minorUnits, _currency);

  Map<String, int> _spending(DateTime month) => spendingByCategory(
    Services.of(context).ledger.entries,
    month: month,
    currency: _currency,
  );

  /// E.g. `£20.00 more than in November`.
  String _comparison(int now, int before) {
    final month = DateFormat.MMMM().format(
      DateTime(_month.year, _month.month - 1),
    );
    if (before == 0) return 'Nothing in $month';
    if (now == before) return 'The same as in $month';
    return '${_money((now - before).abs())} '
        '${now > before ? 'more' : 'less'} than in $month';
  }

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(color: Theme.of(context).colorScheme.primary),
      ),
    ),
  );

  Widget _row({
    required Category category,
    required String amount,
    required double fraction,
    required Widget caption,
    Color? color,
  }) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: MergeSemantics(
      child: Row(
        children: [
          Icon(categoryIcon(category.icon)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: Text(category.name)),
                    const SizedBox(width: 8),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          amount,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                AmountBar(fraction: fraction, color: color),
                const SizedBox(height: 4),
                caption,
              ],
            ),
          ),
        ],
      ),
    ),
  );

  List<Widget> _limits(Categories categories, Map<String, int> spending) {
    final colors = Theme.of(context).colorScheme;
    final small = Theme.of(context).textTheme.bodySmall;
    final rows = <Widget>[];
    for (final category in categories.all) {
      final limit = category.limit;
      if (limit == null || limit.currency != _currency) continue;
      final spent = spending[category.id] ?? 0;
      // Below zero once the limit is passed.
      final left = limit.minorUnits - spent;
      rows.add(
        _row(
          category: category,
          amount: left < 0 ? '${_money(-left)} over' : '${_money(left)} left',
          fraction: spent / limit.minorUnits,
          color: left < 0 ? colors.error : null,
          caption: Row(
            children: [
              if (left < 0) ...[
                Icon(Icons.warning_amber, size: 16, color: colors.error),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(
                  '${_money(spent)} of ${_money(limit.minorUnits)} spent',
                  style: small,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return rows.isEmpty ? rows : [_heading('Monthly limits'), ...rows];
  }

  List<Widget> _byCategory(
    Categories categories,
    Map<String, int> now,
    Map<String, int> before,
  ) {
    // The largest category fills the width and the rest are in proportion.
    final largest = now.values.fold(0, max);
    return [
      _heading('By category'),
      if (now.isEmpty)
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'You spent nothing in ${DateFormat.yMMMM().format(_month)}',
          ),
        ),
      for (final MapEntry(key: id, value: spent) in now.entries)
        _row(
          category: categories.byId(id),
          amount: _money(spent),
          fraction: spent / largest,
          caption: Text(
            _comparison(spent, before[id] ?? 0),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
    ];
  }
}
