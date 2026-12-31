import 'package:material_ui/material_ui.dart';

/// Shows [text] at the bottom of the screen in place of any earlier message.
void showMessage(
  ScaffoldMessengerState messenger,
  String text, {
  SnackBarAction? action,
}) => messenger
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text), action: action, persist: false));
