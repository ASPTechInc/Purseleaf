import 'package:material_ui/material_ui.dart';
import 'package:purseleaf/data/currency.dart';

/// Lets the user pick a currency. Returns its code or null if they go back.
class CurrencyScreen extends StatefulWidget {
  const CurrencyScreen({super.key, required this.selected});

  final String selected;

  static Future<String?> open(BuildContext context, String selected) =>
      Navigator.of(context).push(
        MaterialPageRoute<String>(
          builder: (context) => CurrencyScreen(selected: selected),
        ),
      );

  @override
  State<CurrencyScreen> createState() => _CurrencyScreenState();
}

class _CurrencyScreenState extends State<CurrencyScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final matches = [
      for (final MapEntry(key: code, value: name) in currencyNames.entries)
        if ('$code $name'.toLowerCase().contains(_query.trim().toLowerCase()))
          (code, name),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Choose a currency')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(
                labelText: 'Search by name or code',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: matches.length,
              itemBuilder: (context, index) {
                final (code, name) = matches[index];
                return ListTile(
                  leading: SizedBox(
                    width: 48,
                    child: Text(
                      Money.symbol(code),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  title: Text(name),
                  subtitle: Text(code),
                  selected: code == widget.selected,
                  trailing: code == widget.selected
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () => Navigator.of(context).pop(code),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
