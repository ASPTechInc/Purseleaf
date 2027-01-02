import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purseleaf/data/category.dart';
import 'package:purseleaf/data/currency.dart';
import 'package:purseleaf/data/entry.dart';
import 'package:purseleaf/data/overview.dart';
import 'package:purseleaf/data/recurring.dart';
import 'package:purseleaf/screens/currency_screen.dart';
import 'package:purseleaf/services.dart';
import 'package:purseleaf/widgets/category_icon.dart';
import 'package:purseleaf/widgets/messages.dart';

/// Adds an entry or changes [original]. Returns the entry if it was deleted,
/// so that the home screen can offer to undo it.
///
/// Also adds and changes recurring entries, which need the same details.
class EntryScreen extends StatefulWidget {
  const EntryScreen({
    super.key,
    this.original,
    this.recurring,
    this.repeat,
    required this.currency,
  });

  final Entry? original;

  /// The recurring entry to change, instead of an entry in the ledger.
  final RecurringEntry? recurring;

  /// How often a new entry repeats, to start with. Null for just once.
  final Repeat? repeat;

  /// The currency a new entry starts with.
  final String currency;

  @override
  State<EntryScreen> createState() => _EntryScreenState();
}

class _EntryScreenState extends State<EntryScreen> {
  final _form = GlobalKey<FormState>();
  late final RecurringEntry? _recurring = widget.recurring;
  late final Entry? _original = widget.original ?? _recurring?.template;
  late Repeat? _repeat = widget.repeat;
  late String _currency = _original?.currency ?? widget.currency;
  late EntryKind _kind = _original?.kind ?? EntryKind.expense;
  late String _category = _original?.category ?? Categories.otherId;
  late DateTime _date = _recurring?.next ?? _original?.date ?? DateTime.now();
  late final _title = TextEditingController(text: _original?.title);
  late final _note = TextEditingController(text: _original?.note);
  late final _amount = TextEditingController(
    text: _original == null
        ? ''
        : Money.plain(_original.minorUnits, _original.currency),
  );

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _chooseCurrency() async {
    final code = await CurrencyScreen.open(context, _currency);
    if (code != null && mounted) setState(() => _currency = code);
  }

  Future<void> _chooseDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      // Dates that have passed were added already.
      firstDate: _recurring == null ? DateTime(1970) : DateTime.now(),
      lastDate: DateTime(2100),
    );
    if (date != null && mounted) setState(() => _date = date);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final Services(:ledger, :categories, :recurring) = Services.of(context);
    final entry = Entry(
      id: _original?.id,
      title: _title.text.trim(),
      kind: _kind,
      minorUnits: Money.parse(_amount.text, _currency)!,
      currency: _currency,
      date: _date,
      category: _category,
      note: _note.text.trim(),
    );
    if (_repeat case final repeat?) {
      // A new amount or title keeps the schedule going. A new date or interval
      // starts it again or the old count would point at the wrong date.
      final old = _recurring;
      final isSameSchedule =
          old != null && old.repeat == repeat && old.next == entry.date;
      await recurring.save(
        RecurringEntry(
          template: isSameSchedule
              ? entry.copyWith(date: old.template.date)
              : entry,
          repeat: repeat,
          added: isSameSchedule ? old.added : 0,
        ),
      );
      if (await recurring.addDue(DateTime.now()) == 0 && old == null) {
        showMessage(
          messenger,
          '${entry.title} will be added on '
          '${DateFormat.yMMMMd().format(entry.date)}',
        );
      }
    } else {
      await ledger.save(entry);
    }
    // Income never counts towards a limit.
    if (entry.kind == EntryKind.expense) {
      final category = categories.byId(entry.category);
      final left = leftOfLimit(category, ledger.entries, month: entry.date);
      if (left != null && left < 0 && category.limit!.currency == _currency) {
        showMessage(
          messenger,
          '${category.name} is ${Money.format(-left, _currency)} over its '
          'monthly limit',
        );
      }
    }
    navigator.pop();
  }

  Future<void> _delete() async {
    final navigator = Navigator.of(context);
    final Services(:ledger, :recurring) = Services.of(context);
    if (_recurring case final item?) {
      await recurring.remove(item);
      navigator.pop();
    } else {
      await ledger.remove(_original!);
      navigator.pop(_original);
    }
  }

  String get _screenTitle => _recurring != null
      ? 'Edit recurring entry'
      : _original != null
      ? 'Edit entry'
      : widget.repeat != null
      ? 'New recurring entry'
      : 'New entry';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_screenTitle),
      actions: [
        if (_original != null)
          IconButton(
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline),
            onPressed: _delete,
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: FilledButton(onPressed: _save, child: const Text('Save')),
        ),
      ],
    ),
    body: Form(
      key: _form,
      child: SingleChildScrollView(
        // Keeps the note clear of the system navigation bar.
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          32 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<EntryKind>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: EntryKind.expense, label: Text('Spent')),
                ButtonSegment(value: EntryKind.income, label: Text('Received')),
              ],
              selected: {_kind},
              onSelectionChanged: (kinds) =>
                  setState(() => _kind = kinds.single),
            ),
            const SizedBox(height: 24),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _amount,
                    decoration: const InputDecoration(
                      labelText: 'Amount',
                      errorMaxLines: 2,
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (text) => Money.problem(text ?? '', _currency),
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
            const SizedBox(height: 16),
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Title'),
              textCapitalization: TextCapitalization.sentences,
              validator: (text) =>
                  (text ?? '').trim().isEmpty ? 'Enter a title' : null,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _chooseDate,
              icon: const Icon(Icons.calendar_today),
              label: Text(
                '${_recurring == null ? '' : 'Next: '}'
                '${DateFormat.yMMMMEEEEd().format(_date)}',
              ),
            ),
            // An entry that is already in the ledger does not start repeating.
            if (_original == null || _recurring != null) ...[
              const SizedBox(height: 16),
              DropdownButtonFormField<Repeat?>(
                initialValue: _repeat,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Repeat'),
                items: [
                  if (widget.repeat == null)
                    const DropdownMenuItem(child: Text('Never')),
                  for (final repeat in Repeat.values)
                    DropdownMenuItem(value: repeat, child: Text(repeat.label)),
                ],
                onChanged: (repeat) => setState(() => _repeat = repeat),
              ),
            ],
            const SizedBox(height: 16),
            Text('Category', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final category in Services.of(
                  context,
                ).categories.alphabetical)
                  // Keep showing a hidden one that is already in use.
                  if (!category.isHidden || category.id == _category)
                    ChoiceChip(
                      avatar: Icon(categoryIcon(category.icon), size: 18),
                      showCheckmark: false,
                      label: Text(category.name),
                      selected: category.id == _category,
                      onSelected: (_) =>
                          setState(() => _category = category.id),
                    ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _note,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
              textCapitalization: TextCapitalization.sentences,
              minLines: 2,
              maxLines: 5,
            ),
          ],
        ),
      ),
    ),
  );
}
