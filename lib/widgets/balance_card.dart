import 'package:material_ui/material_ui.dart';
import 'package:purseleaf/data/currency.dart';
import 'package:purseleaf/data/overview.dart';

/// What came in, what went out and what is left, in one currency.
class BalanceCard extends StatelessWidget {
  const BalanceCard({super.key, required this.currency, required this.balance});

  final String currency;
  final Balance balance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    Widget part(String label, int amount) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelMedium),
          Text(Money.format(amount, currency)),
        ],
      ),
    );

    return Card.filled(
      color: colors.primaryContainer,
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: colors.onPrimaryContainer),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Balance in $currency', style: theme.textTheme.labelLarge),
              FittedBox(
                child: Text(
                  Money.format(balance.net, currency),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: balance.net < 0
                        ? colors.error
                        : colors.onPrimaryContainer,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  part('Received', balance.income),
                  part('Spent', balance.spent),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
