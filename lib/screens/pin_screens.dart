import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purseleaf/data/app_lock.dart';
import 'package:purseleaf/services.dart';
import 'package:purseleaf/widgets/messages.dart';
import 'package:purseleaf/widgets/pin_pad.dart';

/// Covers the application until the right PIN is entered. The screens below
/// stay as they were, so an unfinished entry is not lost.
class LockGate extends StatelessWidget {
  const LockGate({super.key, required this.lock, required this.child});

  final AppLock lock;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: lock,
    builder: (context, child) => Stack(
      fit: StackFit.expand,
      children: [
        Offstage(
          offstage: lock.isLocked,
          child: ExcludeFocus(excluding: lock.isLocked, child: child!),
        ),
        if (lock.isLocked)
          // A separate messenger and navigator keep messages about entries
          // off this screen and the application's screens as they are.
          ScaffoldMessenger(
            child: HeroControllerScope.none(
              child: Navigator(
                key: lockNavigator,
                onGenerateRoute: (settings) => MaterialPageRoute<void>(
                  builder: (context) => Scaffold(
                    body: SafeArea(
                      child: PinCheck(lock: lock, title: 'Enter PIN'),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
    child: child,
  );
}

/// Asks for the current PIN and says how many attempts are left.
class PinCheck extends StatefulWidget {
  const PinCheck({
    super.key,
    required this.lock,
    required this.title,
    this.onRight,
    this.onRemoved,
  });

  final AppLock lock;
  final String title;
  final VoidCallback? onRight;

  /// Called if the user forgot the PIN and has removed it.
  final VoidCallback? onRemoved;

  @override
  State<PinCheck> createState() => _PinCheckState();
}

class _PinCheckState extends State<PinCheck> {
  late final Timer _clock;
  bool _wasWrong = false;

  @override
  void initState() {
    super.initState();
    // Counts down the wait after too many incorrect PIN attempts.
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_wait > Duration.zero) {
        setState(() {});
      } else if (_wasWaiting) {
        // Over: refreshing also removes the stored wait.
        setState(() {});
        unawaited(widget.lock.refreshWait());
      }
    });
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  Duration get _wait => widget.lock.waitLeft;
  bool _wasWaiting = false;

  Future<void> _submit(String pin) async {
    final isRight = await widget.lock.unlock(pin);
    if (isRight) {
      widget.onRight?.call();
    } else if (mounted) {
      setState(() => _wasWrong = true);
    }
  }

  Future<void> _forgotten() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ForgottenPinScreen(lock: widget.lock),
      ),
    );
    if (mounted && !widget.lock.isOn) widget.onRemoved?.call();
  }

  @override
  Widget build(BuildContext context) {
    final wait = _wait;
    if (_wasWaiting && wait == Duration.zero) _wasWrong = false;
    _wasWaiting = wait > Duration.zero;
    final left = widget.lock.attemptsLeft;
    final attempts = '$left ${left == 1 ? 'attempt' : 'attempts'} remaining';
    final seconds = (wait.inMilliseconds / 1000).ceil();

    return PinPad(
      title: widget.title,
      message: _wasWaiting
          ? 'Too many incorrect PIN attempts. Try again in '
                '${seconds ~/ 60}:${'${seconds % 60}'.padLeft(2, '0')}'
          : _wasWrong
          ? 'Incorrect PIN. $attempts'
          : attempts,
      isError: _wasWaiting || _wasWrong,
      isEnabled: !_wasWaiting,
      onSubmit: _submit,
      footer: TextButton(
        onPressed: _forgotten,
        child: const Text('Forgotten your PIN?'),
      ),
    );
  }
}

/// Asks for the current PIN before it is changed or turned off. Returns true if
/// it was right.
class PinCheckScreen extends StatelessWidget {
  const PinCheckScreen({super.key, required this.lock});

  final AppLock lock;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: PinCheck(
      lock: lock,
      title: 'Enter current PIN',
      onRight: () => Navigator.of(context).pop(true),
      onRemoved: () => Navigator.of(context).pop(false),
    ),
  );
}

/// Asks for a new PIN twice and shows its recovery code. Nothing is saved until
/// the user says that the code is safe.
class NewPinScreen extends StatefulWidget {
  const NewPinScreen({super.key, required this.lock});

  final AppLock lock;

  @override
  State<NewPinScreen> createState() => _NewPinScreenState();
}

class _NewPinScreenState extends State<NewPinScreen> {
  final String _code = AppLock.newRecoveryCode();
  String? _pin;
  bool _isConfirmed = false;
  bool _differed = false;
  bool _isCodeSaved = false;
  bool _isBusy = false;

  Future<void> _submit(String pin) async => setState(() {
    if (_pin == null) {
      _pin = pin;
      _differed = false;
    } else if (_pin == pin) {
      _isConfirmed = true;
    } else {
      _pin = null;
      _differed = true;
    }
  });

  Future<void> _save() async {
    setState(() => _isBusy = true);
    final navigator = Navigator.of(context);
    await widget.lock.setPin(_pin!, recoveryCode: _code);
    navigator.pop(true);
  }

  Future<void> _copy() async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: _code));
    showMessage(messenger, 'Copied.');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: _isConfirmed ? const Text('Recovery code') : null),
    body: _isConfirmed
        ? _recoveryCode()
        : PinPad(
            title: _pin == null ? 'Choose PIN' : 'Enter PIN again',
            message: _differed
                ? 'The PINs did not match. Try again.'
                : _pin == null
                ? '${AppLock.minLength} to ${AppLock.maxLength} digits'
                : 'This confirmation step ensures that you typed what '
                      'you meant.',
            isError: _differed,
            onSubmit: _submit,
          ),
  );

  Widget _recoveryCode() => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      const Text(
        'If you forget your PIN, this code is the only way back to your '
        'entries. Purseleaf has no account and nobody can reset it for you.\n\n'
        'Write it down or keep it in a password manager, not only on this '
        'phone. It is shown once.',
      ),
      const SizedBox(height: 24),
      Card.filled(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FittedBox(
            child: SelectableText(
              _code,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 8),
      Align(
        child: TextButton.icon(
          onPressed: _copy,
          icon: const Icon(Icons.copy),
          label: const Text('Copy'),
        ),
      ),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        title: const Text('I have saved this code'),
        value: _isCodeSaved,
        onChanged: (value) => setState(() => _isCodeSaved = value!),
      ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: _isCodeSaved && !_isBusy ? _save : null,
        child: const Text('Turn on the PIN'),
      ),
    ],
  );
}

/// The ways back in without the PIN: the recovery code or starting again.
class ForgottenPinScreen extends StatefulWidget {
  const ForgottenPinScreen({super.key, required this.lock});

  final AppLock lock;

  @override
  State<ForgottenPinScreen> createState() => _ForgottenPinScreenState();
}

class _ForgottenPinScreenState extends State<ForgottenPinScreen> {
  /// Typed by the user, so that nobody erases everything with a stray tap.
  static const String _eraseWord = 'ERASE';

  final _code = TextEditingController();
  final _erase = TextEditingController();
  bool _isWrong = false;
  bool _isBusy = false;

  @override
  void dispose() {
    _code.dispose();
    _erase.dispose();
    super.dispose();
  }

  /// Says so on the application's own screens, as this one is about to go.
  void _tell(String message) {
    final app = appNavigator.currentContext;
    if (app != null) showMessage(ScaffoldMessenger.of(app), message);
  }

  Future<void> _recover() async {
    setState(() => _isBusy = true);
    final navigator = Navigator.of(context);
    final isRight = await widget.lock.recover(_code.text);
    if (isRight) {
      _tell('The PIN was removed. You can set a new one in the settings');
      // While the application is locked, unlocking it has closed this screen
      // already.
      if (navigator.mounted) navigator.pop();
    } else if (mounted) {
      setState(() {
        _isWrong = true;
        _isBusy = false;
      });
    }
  }

  Future<void> _eraseEverything() async {
    setState(() => _isBusy = true);
    await Services.of(context).eraseEverything();
    _tell('Everything was erased. You can restore a backup in the settings');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Forgotten PIN')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text('Use your recovery code', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          const Text(
            'You were shown it when you set the PIN. It removes the PIN and '
            'keeps your entries.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _code,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              labelText: 'Recovery code',
              errorText: _isWrong ? 'This is not the recovery code' : null,
            ),
            onChanged: (_) => setState(() => _isWrong = false),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _isBusy || _code.text.trim().isEmpty ? null : _recover,
            child: const Text('Remove PIN'),
          ),
          const Divider(height: 64),
          Text('Or start again', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          const Text(
            'Without the code, Purseleaf cannot open your entries. You can '
            'erase everything in the application and then restore a .backup '
            'file, if '
            'you have one. This cannot be undone.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _erase,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(
              labelText: 'Type $_eraseWord to confirm',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
            ),
            onPressed: _isBusy || _erase.text.trim().toUpperCase() != _eraseWord
                ? null
                : _eraseEverything,
            child: const Text('Erase content'),
          ),
        ],
      ),
    );
  }
}
