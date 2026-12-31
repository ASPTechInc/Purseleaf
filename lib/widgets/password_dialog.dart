import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purseleaf/data/backup_cipher.dart';

/// Asks for a password and does [work] with it, which can take a few seconds.
/// Returns the result of the work or null if the user cancels. Throws what
/// [work] throws.
///
/// If [isNew] is true, it asks for the password twice and also offers to go on
/// without one, which calls [work] with null.
class PasswordDialog<T extends Object> extends StatefulWidget {
  const PasswordDialog({super.key, required this.isNew, required this.work});

  final bool isNew;

  /// A [WrongPasswordException] lets the user try again.
  final Future<T> Function(String? password) work;

  static Future<T?> show<T extends Object>(
    BuildContext context, {
    required bool isNew,
    required Future<T> Function(String? password) work,
  }) async {
    // A dialogue can only return a value, so it hands back a function that
    // returns the result or throws the error.
    final result = await showDialog<T Function()>(
      context: context,
      barrierDismissible: false,
      builder: (context) => PasswordDialog<T>(isNew: isNew, work: work),
    );
    return result?.call();
  }

  @override
  State<PasswordDialog<T>> createState() => _PasswordDialogState<T>();
}

class _PasswordDialogState<T extends Object> extends State<PasswordDialog<T>> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _repeated = TextEditingController();
  bool _isVisible = false;
  bool _isBusy = false;
  bool _wasWrong = false;

  @override
  void dispose() {
    _password.dispose();
    _repeated.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_form.currentState!.validate()) await _work(_password.text);
  }

  Future<void> _work(String? password) async {
    setState(() => _isBusy = true);
    final navigator = Navigator.of(context);
    try {
      final result = await widget.work(password);
      navigator.pop(() => result);
    } on WrongPasswordException {
      setState(() {
        _isBusy = false;
        _wasWrong = true;
      });
    } on Object catch (error, trace) {
      T fail() => Error.throwWithStackTrace(error, trace);
      navigator.pop(fail);
    }
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    required String? Function(String text) check,
    String? error,
    bool isLast = false,
  }) => TextFormField(
    controller: controller,
    enabled: !_isBusy,
    obscureText: !_isVisible,
    autocorrect: false,
    enableSuggestions: false,
    textInputAction: isLast ? TextInputAction.done : TextInputAction.next,
    onFieldSubmitted: isLast ? (_) => _submit() : null,
    onChanged: (_) {
      if (_wasWrong) setState(() => _wasWrong = false);
    },
    decoration: InputDecoration(
      labelText: label,
      errorText: error,
      errorMaxLines: 3,
      suffixIcon: IconButton(
        tooltip: _isVisible ? 'Hide the password' : 'Show the password',
        icon: Icon(_isVisible ? Icons.visibility_off : Icons.visibility),
        onPressed: () => setState(() => _isVisible = !_isVisible),
      ),
    ),
    validator: (text) => check(text ?? ''),
  );

  @override
  Widget build(BuildContext context) => PopScope(
    // The work cannot be stopped halfway.
    canPop: !_isBusy,
    child: AlertDialog(
      scrollable: true,
      title: Text(
        widget.isNew ? 'Protect the backup' : 'Enter the backup password',
      ),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.isNew) ...[
              const Text(
                'A password encrypts the file, so that only you can read it. '
                'A few unrelated words work well.\n\n'
                'Keep it safe: without it, nobody can open the backup.',
              ),
              const SizedBox(height: 16),
            ],
            _field(
              _password,
              'Password',
              isLast: !widget.isNew,
              error: _wasWrong
                  ? 'The password is wrong or the file is damaged'
                  : null,
              check: (text) => !widget.isNew
                  ? (text.isEmpty ? 'Enter the password' : null)
                  : text.length < BackupCipher.minPasswordLength
                  ? 'Use at least ${BackupCipher.minPasswordLength} characters'
                  : null,
            ),
            if (widget.isNew) ...[
              const SizedBox(height: 12),
              _field(
                _repeated,
                'Password again',
                isLast: true,
                check: (text) => text != _password.text
                    ? 'The passwords are different'
                    : null,
              ),
            ],
            const SizedBox(height: 16),
            if (_isBusy) ...[
              const Center(child: CircularProgressIndicator()),
              const SizedBox(height: 12),
              const Text(
                kIsWeb
                    ? 'Please wait. This can take up to a minute in a browser.'
                    : 'Please wait a moment.',
                textAlign: TextAlign.center,
              ),
            ] else ...[
              FilledButton(
                onPressed: _submit,
                child: Text(widget.isNew ? 'Encrypt and save' : 'Restore'),
              ),
              if (widget.isNew)
                TextButton(
                  onPressed: () => _work(null),
                  child: const Text('Save without a password'),
                ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
