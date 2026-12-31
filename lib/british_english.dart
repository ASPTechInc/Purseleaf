import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' show Locale;

/// The application is written in British English. Dates and Flutter's own
/// buttons and labels follow it, e.g. `31 December 2026`, until there are
/// translations.
const Locale britishEnglish = Locale('en', 'GB');

/// Call once before the first screen is shown.
Future<void> useBritishDates() async {
  Intl.defaultLocale = '$britishEnglish';
  await initializeDateFormatting(Intl.defaultLocale);
}
