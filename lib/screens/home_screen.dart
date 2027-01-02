import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purseleaf/app_info.dart';
import 'package:purseleaf/data/currency.dart';
import 'package:purseleaf/data/entry.dart';
import 'package:purseleaf/data/overview.dart';
import 'package:purseleaf/screens/entry_screen.dart';
import 'package:purseleaf/screens/settings_screen.dart';
import 'package:purseleaf/screens/spending_screen.dart';
import 'package:purseleaf/services.dart';
import 'package:purseleaf/updates/updater.dart';
import 'package:purseleaf/widgets/balance_card.dart';
import 'package:purseleaf/widgets/category_icon.dart';
import 'package:purseleaf/widgets/messages.dart';
import 'package:purseleaf/widgets/month_bar.dart';
import 'package:purseleaf/widgets/tile_amount.dart';

/// The ledger for one month or for all time.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final Services _services = Services.of(context);
  final _search = TextEditingController();
  EntryOrder _order = EntryOrder.newest;

  /// Null shows all time.
  DateTime? _month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  void initState() {
    super.initState();
    if (_services.updater case final updater?) {
      updater.addListener(_installWhenHome);
      unawaited(updater.checkIfDue());
    }
  }

  @override
  void dispose() {
    _services.updater?.removeListener(_installWhenHome);
    _search.dispose();
    super.dispose();
  }

  /// Installing closes the application, so wait until the user is on this
  /// screen and not in the middle of writing an entry.
  void _installWhenHome() {
    final updater = _services.updater;
    if (!mounted || updater?.status != UpdateStatus.ready) return;
    if (!_services.settings.automaticUpdates) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    showMessage(
      ScaffoldMessenger.of(context),
      'Updating to ${AppInfo.name} ${updater!.version}',
    );
    unawaited(updater.install());
  }

  Future<T?> _open<T>(Widget screen) async {
    final result = await Navigator.of(context)
        .push(MaterialPageRoute<T>(builder: (context) => screen));
    _installWhenHome();
    return result;
  }

  Future<void> _edit([Entry? entry]) async {
    final messenger = ScaffoldMessenger.of(context);
    final deleted = await _open<Entry>(
      EntryScreen(original: entry, currency: _services.settings.currency),
    );
    if (deleted == null) return;
    showMessage(
      messenger,
      'Deleted ${deleted.title}',
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () => unawaited(_services.ledger.save(deleted)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(AppInfo.logo, height: 32, excludeFromSemantics: true),
          const SizedBox(width: 12),
          const Flexible(child: Text(AppInfo.name)),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Spending',
          icon: const Icon(Icons.bar_chart),
          onPressed: () {
            final now = DateTime.now();
            unawaited(
              _open<void>(
                SpendingScreen(month: _month ?? DateTime(now.year, now.month)),
              ),
            );
          },
        ),
        IconButton(
          tooltip: 'Settings',
          icon: const Icon(Icons.settings_outlined),
          onPressed: () => _open<void>(const SettingsScreen()),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      icon: const Icon(Icons.add),
      label: const Text('New entry'),
      onPressed: _edit,
    ),
    body: ListenableBuilder(
      listenable: Listenable.merge([_services.ledger, _services.categories]),
      builder: (context, _) {
        final ledger = _services.ledger;
        // Balances cover the whole month; only the list is searched and sorted.
        final inMonth = entriesInMonth(ledger.entries, _month).toList();
        final found = findEntries(
          inMonth,
          query: _search.text,
          order: _order,
          categoryName: (id) => _services.categories.byId(id).name,
        );
        return CustomScrollView(
          slivers: [
            SliverList.list(
              children: [
                _monthBar(),
                for (final MapEntry(key: currency, value: balance) in balances(
                  inMonth,
                ).entries)
                  BalanceCard(currency: currency, balance: balance),
                if (inMonth.isNotEmpty) _searchBar(),
              ],
            ),
            if (found.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _nothingHere(
                  ledger.isEmpty
                      ? 'Nothing has been added yet. Add what you spend and '
                            'receive and see where you stand.'
                      : inMonth.isEmpty
                      ? 'No entries this month'
                      : 'No entries match your search',
                ),
              ),
            SliverPadding(
              // Lets the last entry scroll clear of the button.
              padding: const EdgeInsets.only(bottom: 96),
              sliver: SliverList.builder(
                itemCount: found.length,
                itemBuilder: (context, index) =>
                    _entry(found, index, Theme.of(context)),
              ),
            ),
          ],
        );
      },
    ),
  );

  Widget _monthBar() => MonthBar(
    month: _month,
    onChanged: (month) => setState(() => _month = month),
    trailing: TextButton(
      onPressed: () => setState(() {
        final now = DateTime.now();
        _month = _month == null ? DateTime(now.year, now.month) : null;
      }),
      child: Text(_month == null ? 'By month' : 'All time'),
    ),
  );

  Widget _searchBar() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Search entries',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(_search.clear),
                    ),
            ),
          ),
        ),
        PopupMenuButton<EntryOrder>(
          tooltip: 'Sort',
          icon: const Icon(Icons.sort),
          initialValue: _order,
          onSelected: (order) => setState(() => _order = order),
          itemBuilder: (context) => [
            for (final order in EntryOrder.values)
              PopupMenuItem(value: order, child: Text(order.label)),
          ],
        ),
      ],
    ),
  );

  Widget _nothingHere(String text) => Padding(
    padding: const EdgeInsets.all(32),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.receipt_long,
          size: 72,
          color: Theme.of(context).colorScheme.outline,
        ),
        const SizedBox(height: 16),
        Text(text, textAlign: TextAlign.center),
        const SizedBox(height: 64),
      ],
    ),
  );

  Widget _entry(List<Entry> entries, int index, ThemeData theme) {
    final entry = entries[index];
    final byDay = _order == EntryOrder.newest || _order == EntryOrder.oldest;
    // Headings with the day only make sense in date order.
    final startsDay =
        byDay && (index == 0 || entries[index - 1].date != entry.date);
    final category = _services.categories.byId(entry.category);
    final details = [
      if (!byDay) DateFormat.yMMMd().format(entry.date),
      category.name,
      if (entry.note.isNotEmpty) entry.note,
    ].join(' · ');

    return Column(
      key: ValueKey(entry.id),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (startsDay)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              DateFormat.MMMEd().format(entry.date),
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        ListTile(
          leading: CircleAvatar(child: Icon(categoryIcon(category.icon))),
          title: Text(
            entry.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(details, maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: TileAmount(
            '${entry.kind == EntryKind.income ? '+' : ''}'
            '${Money.format(entry.signedMinorUnits, entry.currency)}',
            color: entry.kind == EntryKind.income
                ? theme.colorScheme.primary
                : null,
          ),
          onTap: () => _edit(entry),
        ),
      ],
    );
  }
}
