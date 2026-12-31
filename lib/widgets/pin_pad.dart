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
      setState(() => _pin += digit);
    }
  }

  void _erase() {
    if (_isOn && _pin.isNotEmpty) {
      setState(() => _pin = _pin.substring(0, _pin.length - 1));
    }
  }

  Future<void> _submit() async {
    if (!_isOn || !AppLock.isValidPin(_pin)) return;
    // Clear the dots at once, ready for another try.
    final pin = _pin;
    setState(() {
      _isBusy = true;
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
                  widget.message,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: widget.isError ? colors.error : null),
                ),
              ),
              const SizedBox(height: 16),
              // How many digits have been typed, but not which.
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
                    AppLock.isValidPin(_pin) ? _submit : null,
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
