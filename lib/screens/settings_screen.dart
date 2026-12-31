import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:purseleaf/app_info.dart';
import 'package:purseleaf/data/app_lock.dart';
import 'package:purseleaf/data/backup.dart';
import 'package:purseleaf/data/backup_cipher.dart';
import 'package:purseleaf/data/currency.dart';
import 'package:purseleaf/data/entry.dart';
import 'package:purseleaf/data/spreadsheet.dart';
import 'package:purseleaf/screens/categories_screen.dart';
import 'package:purseleaf/screens/currency_screen.dart';
import 'package:purseleaf/screens/document_screen.dart';
import 'package:purseleaf/screens/pin_screens.dart';
import 'package:purseleaf/screens/recurring_screen.dart';
import 'package:purseleaf/services.dart';
import 'package:purseleaf/updates/updater.dart';
import 'package:purseleaf/widgets/messages.dart';
import 'package:purseleaf/widgets/password_dialog.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const String _nothingToSave = 'There are no entries to save yet';

  static String _count(int entries) =>
      '$entries ${entries == 1 ? 'entry' : 'entries'}';

  Future<void> _export(
    BuildContext context, {
    required String extension,
    required Uint8List Function(Iterable<Entry> entries) encode,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final Services(:ledger, :files) = Services.of(context);
    if (ledger.isEmpty) {
      showMessage(messenger, _nothingToSave);
      return;
    }
    final count = ledger.entries.length;
    final date = Entry.formatDate(DateTime.now());
    try {
      if (await files.save(
        'purseleaf-$date.$extension',
        encode(ledger.entries),
      )) {
        showMessage(messenger, 'Saved ${_count(count)}');
      }
    } on Exception {
      showMessage(messenger, 'The file could not be saved');
    }
  }

  Future<void> _backUp(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final Services(:ledger, :categories, :recurring, :cipher) = Services.of(
      context,
    );
    if (ledger.isEmpty) {
      showMessage(messenger, _nothingToSave);
      return;
    }
    final file = await PasswordDialog.show<Uint8List>(
      context,
      isNew: true,
      work: (password) async {
        final plain = Backup(
          entries: ledger.entries,
          categories: categories.changed,
          recurring: recurring.all,
        ).encode(now: DateTime.now());
        return password == null ? plain : cipher.encrypt(plain, password);
      },
    );
    if (file == null || !context.mounted) return;
    await _export(context, extension: Backup.extension, encode: (_) => file);
  }

  Future<void> _restore(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final Services(:ledger, :files, :categories, :recurring, :cipher) =
        Services.of(context);
    try {
      final bytes = await files.open();
      if (bytes == null) return;
      // Checks the whole file first, so a damaged one changes nothing below.
      final Backup? backup;
      if (!BackupCipher.isEncrypted(bytes)) {
        backup = Backup.decode(bytes);
      } else if (context.mounted) {
        backup = await PasswordDialog.show<Backup>(
          context,
          isNew: false,
          work: (password) async =>
              Backup.decode(await cipher.decrypt(bytes, password!)),
        );
      } else {
        return;
      }
      if (backup == null) return;
      await categories.merge(backup.categories);
      final added = await ledger.merge(backup.entries);
      final kept = backup.entries.length - added;
      await recurring.merge(backup.recurring);
      await recurring.addDue(DateTime.now());
      showMessage(
        messenger,
        'Restored ${_count(added)}'
        '${kept > 0 ? '. ${_count(kept)} already here' : ''}',
      );
    } on FormatException catch (error) {
      showMessage(messenger, 'Nothing was restored. ${error.message}');
    } on Exception {
      showMessage(messenger, 'The file could not be opened');
    }
  }

  Future<void> _openLink(BuildContext context, String link) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await Services.of(context).openLink(Uri.parse(link));
    } on Exception {
      // Reported below, as when there is no browser.
    }
    if (!opened) showMessage(messenger, 'Could not open $link');
  }

  /// Opens a PIN screen. Going back counts as no.
  Future<bool> _ask(BuildContext context, Widget screen) async =>
      await Navigator.of(context)
          .push(MaterialPageRoute<bool>(builder: (context) => screen)) ??
      false;

  Future<void> _switchLock(
    BuildContext context,
    AppLock lock, {
    required bool on,
  }) async {
    if (on) {
      await _ask(context, NewPinScreen(lock: lock));
    } else if (await _ask(context, PinCheckScreen(lock: lock))) {
      await lock.turnOff();
    }
  }

  Future<void> _changePin(BuildContext context, AppLock lock) async {
    final isRight = await _ask(context, PinCheckScreen(lock: lock));
    if (isRight && context.mounted) {
      await _ask(context, NewPinScreen(lock: lock));
    }
  }

  void _openScreen(BuildContext context, Widget screen) => unawaited(
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (context) => screen)),
  );

  @override
  Widget build(BuildContext context) {
    final Services(:settings, :updater, :categories, :recurring, :lock) =
        Services.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListenableBuilder(
        listenable: Listenable.merge([settings, lock]),
        builder: (context, _) => ListView(
          children: [
            const _Heading('Appearance'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: ThemeMode.system, label: Text('System')),
                  ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                ],
                selected: {settings.themeMode},
                onSelectionChanged: (modes) =>
                    settings.themeMode = modes.single,
              ),
            ),
            const _Heading('Entries'),
            ListTile(
              leading: const Icon(Icons.payments_outlined),
              title: const Text('Currency for new entries'),
              subtitle: Text(
                '${currencyNames[settings.currency]} (${settings.currency})',
              ),
              onTap: () async {
                final code = await CurrencyScreen.open(
                  context,
                  settings.currency,
                );
                if (code != null) settings.currency = code;
              },
            ),
            ListTile(
              leading: const Icon(Icons.category_outlined),
              title: const Text('Categories and limits'),
              subtitle: const Text('Add, rename and hide or set a limit'),
              onTap: () => _openScreen(context, const CategoriesScreen()),
            ),
            ListTile(
              leading: const Icon(Icons.event_repeat),
              title: const Text('Recurring entries'),
              subtitle: const Text('Rent, bills and salaries'),
              onTap: () => _openScreen(context, const RecurringScreen()),
            ),
            const _Heading('Security'),
            SwitchListTile(
              secondary: const Icon(Icons.lock_outline),
              title: const Text('Ask for a PIN'),
              subtitle: const Text('When the application opens'),
              value: lock.isOn,
              onChanged: (value) => _switchLock(context, lock, on: value),
            ),
            if (lock.isOn)
              ListTile(
                leading: const Icon(Icons.pin_outlined),
                title: const Text('Change the PIN'),
                onTap: () => _changePin(context, lock),
              ),
            const _Heading('Your data'),
            ListTile(
              leading: const Icon(Icons.save_outlined),
              title: const Text('Back up'),
              subtitle: const Text(
                'Save everything, encrypted, to a .backup file',
              ),
              onTap: () => _backUp(context),
            ),
            ListTile(
              leading: const Icon(Icons.restore),
              title: const Text('Restore a backup'),
              subtitle: const Text('Add the entries from a .backup file'),
              onTap: () => _restore(context),
            ),
            ListTile(
              leading: const Icon(Icons.table_chart_outlined),
              title: const Text('Export to a spreadsheet'),
              subtitle: const Text('Save every entry to a CSV file'),
              onTap: () => _export(
                context,
                extension: 'csv',
                encode: (entries) => encodeCsv(
                  entries,
                  categoryName: (id) => categories.byId(id).name,
                ),
              ),
            ),
            // Missing from application store builds; see updatesBuiltIn.
            if (updater != null) ...[
              const _Heading('Updates'),
              SwitchListTile(
                secondary: const Icon(Icons.system_update),
                title: const Text('Update automatically'),
                subtitle: const Text(
                  'Checks GitHub once a day, then downloads and installs new '
                  'versions',
                ),
                value: settings.automaticUpdates,
                onChanged: (value) {
                  settings.automaticUpdates = value;
                  if (value) unawaited(updater.check());
                },
              ),
              _UpdateTile(updater),
            ],
            const _Heading('About'),
            ListTile(
              leading: const Icon(Icons.new_releases_outlined),
              title: const Text("What's new"),
              onTap: () =>
                  _openScreen(context, const DocumentScreen.whatsNew()),
            ),
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: const Text('Privacy policy'),
              onTap: () =>
                  _openScreen(context, const DocumentScreen.privacyPolicy()),
            ),
            ListTile(
              leading: const Icon(Icons.balance),
              title: const Text('Licence'),
              subtitle: const Text('Free and open source (MIT)'),
              onTap: () => _openScreen(context, const DocumentScreen.licence()),
            ),
            ListTile(
              leading: const Icon(Icons.description_outlined),
              title: const Text('Open-source packages'),
              subtitle: const Text('Licences of the software Purseleaf uses'),
              onTap: () => showLicensePage(
                context: context,
                applicationName: AppInfo.name,
                applicationVersion: AppInfo.version,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.code),
              title: const Text('Source code'),
              trailing: const Icon(
                Icons.open_in_new,
                semanticLabel: 'Opens your browser',
              ),
              onTap: () => _openLink(context, AppInfo.sourceUrl),
            ),
            ListTile(
              leading: const Icon(Icons.bug_report_outlined),
              title: const Text('Report a problem'),
              trailing: const Icon(
                Icons.open_in_new,
                semanticLabel: 'Opens your browser',
              ),
              onTap: () => _openLink(context, AppInfo.issuesUrl),
            ),
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                '${AppInfo.name} ${AppInfo.version}',
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(color: Theme.of(context).colorScheme.primary),
      ),
    ),
  );
}

/// Shows how an update is going and checks or installs when tapped.
class _UpdateTile extends StatelessWidget {
  const _UpdateTile(this.updater);

  final Updater updater;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: updater,
    builder: (context, _) {
      final ready = updater.status == UpdateStatus.ready;
      return ListTile(
        leading: updater.isBusy
            ? const SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 3),
              )
            : Icon(ready ? Icons.download_done : Icons.refresh),
        title: Text(
          ready ? 'Install version ${updater.version}' : 'Check for updates',
        ),
        subtitle: switch (updater.status) {
          UpdateStatus.idle => null,
          UpdateStatus.checking => const Text('Checking GitHub…'),
          UpdateStatus.upToDate => const Text('You have the latest version'),
          UpdateStatus.downloading => Text(
            'Downloading version ${updater.version}…',
          ),
          UpdateStatus.ready => const Text(
            'Purseleaf will close to install it',
          ),
          UpdateStatus.failed => Text(updater.problem!),
        },
        onTap: updater.isBusy
            ? null
            : () => unawaited(ready ? updater.install() : updater.check()),
      );
    },
  );
}
