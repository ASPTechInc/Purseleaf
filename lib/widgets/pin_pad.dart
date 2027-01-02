import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purseleaf/data/app_lock.dart';

/// Number keys for typing a PIN. A physical keyboard works too.
class PinPad extends StatefulWidget {
  const PinPad({
    super.key,
    required this.title,
    required this.message,
    required this.onSubmit,
    this.isError = false,
    this.isEnabled = true,
    this.footer,
  });

  final String title;
  final String message;

  /// Shows [message] as a problem.
  final bool isError;
  final bool isEnabled;

  /// Shown below the keys.
  final Widget? footer;

  /// Called with a PIN of a valid length. The keys are off until it is done.
  final Future<void> Function(String pin) onSubmit;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  final FocusNode _focus = FocusNode();
  String _pin = '';
  bool _isBusy = false;

  /// Whether a PIN of the wrong length was submitted. It is not an attempt.
  bool _isWrongLength = false;

  @override
  void initState() {
    super.initState();
    // Take over from whatever had the keyboard when the application was locked.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  bool get _isOn => widget.isEnabled && !_isBusy;

  void _add(String digit) {
    if (_isOn && _pin.length < AppLock.maxLength) {
      setState(() {
        _pin += digit;
        _isWrongLength = false;
      });
    }
  }

  void _erase() {
    if (_isOn && _pin.isNotEmpty) {
      setState(() {
        _pin = _pin.substring(0, _pin.length - 1);
        _isWrongLength = false;
      });
    }
  }

  Future<void> _submit() async {
    if (!_isOn) return;
    if (!AppLock.isValidPin(_pin)) {
      // Keep the digits, so that the rest can be added.
      setState(() => _isWrongLength = true);
      return;
    }
    // Clear the dots at once, ready for another try.
    final pin = _pin;
    setState(() {
      _isBusy = true;
      _isWrongLength = false;
      _pin = '';
    });
    await widget.onSubmit(pin);
    if (mounted) setState(() => _isBusy = false);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.backspace) {
      _erase();
    } else if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter) {
      unawaited(_submit());
    } else if (event.character case final key?
        when RegExp(r'^\d$').hasMatch(key)) {
      _add(key);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    // While the keys are off, the reason for that matters more.
    final isWrongLength = _isWrongLength && widget.isEnabled;

    Widget key(Widget child, VoidCallback? onPressed, {bool filled = true}) =>
        Padding(
          padding: const EdgeInsets.all(6),
          child: SizedBox.square(
            dimension: 68,
            child: filled
                ? FilledButton.tonal(
                    onPressed: _isOn ? onPressed : null,
                    style: FilledButton.styleFrom(padding: EdgeInsets.zero),
                    child: FittedBox(child: child),
                  )
                : IconButton(onPressed: _isOn ? onPressed : null, icon: child),
          ),
        );
    Widget digit(String digit) => key(
      Text(digit, style: const TextStyle(fontSize: 26)),
      () => _add(digit),
    );

    return Focus(
      focusNode: _focus,
      onKeyEvent: _onKey,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.title,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Semantics(
                liveRegion: true,
                child: Text(
                  isWrongLength
                      ? 'Enter ${AppLock.minLength} to ${AppLock.maxLength} '
                            'digits'
                      : widget.message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isWrongLength || widget.isError
                        ? colors.error
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // The number of digits that have been typed
              Semantics(
                label: '${_pin.length} digits entered',
                excludeSemantics: true,
                child: SizedBox(
                  height: 24,
                  child: _isBusy
                      ? const AspectRatio(
                          aspectRatio: 1,
                          child: CircularProgressIndicator(strokeWidth: 3),
                        )
                      : FittedBox(
                          child: Text(
                            _pin.isEmpty ? ' ' : '\u2022' * _pin.length,
                            style: const TextStyle(
                              fontSize: 28,
                              letterSpacing: 4,
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 8),
              for (final row in const ['123', '456', '789'])
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [for (final d in row.split('')) digit(d)],
                ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  key(
                    const Icon(
                      Icons.backspace_outlined,
                      semanticLabel: 'Delete the last digit',
                    ),
                    _pin.isEmpty ? null : _erase,
                    filled: false,
                  ),
                  digit('0'),
                  key(
                    const Icon(Icons.check, semanticLabel: 'Done'),
                    _submit,
                    filled: false,
                  ),
                ],
              ),
              ?widget.footer,
            ],
          ),
        ),
      ),
    );
  }
}
