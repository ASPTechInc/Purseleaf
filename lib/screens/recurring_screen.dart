import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purseleaf/data/currency.dart';
import 'package:purseleaf/data/recurring.dart';
import 'package:purseleaf/screens/entry_screen.dart';
import 'package:purseleaf/services.dart';
import 'package:purseleaf/widgets/category_icon.dart';
import 'package:purseleaf/widgets/tile_amount.dart';

/// Lists the entries that are added automatically.
class RecurringScreen extends StatelessWidget {
  const RecurringScreen({super.key});

  void _open(BuildContext context, [RecurringEntry? item]) => unawaited(
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EntryScreen(
          recurring: item,
          currency: Services.of(context).settings.currency,
          repeat: item?.repeat ?? Repeat.monthly,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final Services(:recurring, :categories) = Services.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Recurring entries')),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('New recurring entry'),
        onPressed: () => _open(context),
      ),
      body: ListenableBuilder(
        listenable: recurring,
        builder: (context, _) {
          final items = recurring.all;
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Add rent, bills or a salary here and Purseleaf will enter '
                  'them for you when they are due.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              for (final item in items)
                ListTile(
                  leading: CircleAvatar(
                    child: Icon(
                      categoryIcon(
                        categories.byId(item.template.category).icon,
                      ),
                    ),
                  ),
                  title: Text(item.template.title),
                  subtitle: Text(
                    '${item.repeat.label}, next on '
                    '${DateFormat.yMMMd().format(item.next)}',
                  ),
                  trailing: TileAmount(
                    Money.format(
                      item.template.signedMinorUnits,
                      item.template.currency,
                    ),
                  ),
                  onTap: () => _open(context, item),
                ),
            ],
          );
        },
      ),
    );
  }
}
