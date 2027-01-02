import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:purseleaf/data/category.dart';
import 'package:purseleaf/data/currency.dart';
import 'package:purseleaf/screens/currency_screen.dart';
import 'package:purseleaf/services.dart';
import 'package:purseleaf/widgets/category_icon.dart';

/// Lists the categories, with their monthly limits.
class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  void _open(BuildContext context, [Category? category]) => unawaited(
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => CategoryScreen(original: category),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final categories = Services.of(context).categories;
    return Scaffold(
      appBar: AppBar(title: const Text('Categories and limits')),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('New category'),
        onPressed: () => _open(context),
      ),
      body: ListenableBuilder(
        listenable: categories,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            for (final category in categories.alphabetical)
              ListTile(
                leading: Opacity(
                  opacity: category.isHidden ? 0.4 : 1,
                  child: CircleAvatar(child: Icon(categoryIcon(category.icon))),
                ),
                title: Text(category.name),
                subtitle: switch (category.limit) {
                  final limit? => Text(
                    '${Money.format(limit.minorUnits, limit.currency)} a month',
                  ),
                  null => null,
                },
                trailing: category.isHidden ? const Text('Hidden') : null,
                onTap: () => _open(context, category),
              ),
          ],
        ),
      ),
    );
  }
}

/// Adds a category or changes [original].
class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key, this.original});

  final Category? original;

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  final _form = GlobalKey<FormState>();
  late final Category? _original = widget.original;
  late String _icon = _original?.icon ?? categoryIcons.keys.first;
  late bool _isHidden = _original?.isHidden ?? false;
  late String _currency =
      _original?.limit?.currency ?? Services.of(context).settings.currency;
  late final _name = TextEditingController(text: _original?.name);
  late final _limit = TextEditingController(
    text: switch (_original?.limit) {
      final limit? => Money.plain(limit.minorUnits, limit.currency),
      null => '',
    },
  );

  @override
  void dispose() {
    _name.dispose();
    _limit.dispose();
    super.dispose();
  }

  String? _checkName(String? text) {
    final name = (text ?? '').trim();
    if (name.isEmpty) return 'Enter a name';
    return Services.of(context).categories
            .isNameTaken(name, except: _original?.id)
        ? 'There is already a category with this name'
        : null;
  }

  Future<void> _chooseCurrency() async {
    final code = await CurrencyScreen.open(context, _currency);
    if (code != null && mounted) setState(() => _currency = code);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final navigator = Navigator.of(context);
    final limit = Money.parse(_limit.text, _currency);
    await Services.of(context).categories.save(
      Category(
        id: _original?.id,
        name: _name.text.trim(),
        icon: _icon,
        isHidden: _isHidden,
        limit: limit == null ? null : Limit(limit, _currency),
      ),
    );
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_original == null ? 'New category' : 'Edit category'),
      actions: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: FilledButton(onPressed: _save, child: const Text('Save')),
        ),
      ],
    ),
    body: Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Name'),
            textCapitalization: TextCapitalization.sentences,
            validator: _checkName,
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _limit,
                  decoration: const InputDecoration(
                    labelText: 'Monthly limit (optional)',
                    errorMaxLines: 2,
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (text) => (text ?? '').trim().isEmpty
                      ? null
                      : Money.problem(text!, _currency),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 56,
                child: OutlinedButton(
                  onPressed: _chooseCurrency,
                  child: Text(
                    _currency,
                    semanticsLabel: 'Currency: ${currencyNames[_currency]}',
                  ),
                ),
              ),
            ],
          ),
          // Entries whose category is unknown fall back to this one.
          if (_original?.id != Categories.otherId)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Hide'),
              subtitle: const Text(
                'Do not offer it for new entries. Existing entries should '
                'keep it.',
              ),
              value: _isHidden,
              onChanged: (value) => setState(() => _isHidden = value),
            ),
          const SizedBox(height: 16),
          Text('Icon', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final MapEntry(key: key, value: icon)
                  in categoryIcons.entries)
                IconButton(
                  tooltip: key,
                  isSelected: key == _icon,
                  style: key == _icon
                      ? IconButton.styleFrom(
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .secondaryContainer,
                        )
                      : null,
                  icon: Icon(icon),
                  onPressed: () => setState(() => _icon = key),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}
