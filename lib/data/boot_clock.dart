import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purseleaf/data/new_id.dart';

/// Measures time in a way that changing the date or time cannot affect.
///
/// On Android it is the time since the phone was started. Elsewhere it is the
/// time since the application was opened.
class BootClock {
  /// Shared with MainActivity.kt.
  static const MethodChannel channel = MethodChannel('purseleaf/window');

  final Stopwatch _sinceRead = Stopwatch()..start();
  Duration _atRead = Duration.zero;
  String _boot = newId();

  /// Differs each time the phone is started. Two times can only be compared if
  /// this was the same for both.
  String get boot => _boot;

  Duration get elapsed => _atRead + _sinceRead.elapsed;

  /// Reads the phone's own counter. The stopwatch alone falls behind, because
  /// it stops while the phone is asleep.
  Future<void> refresh() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final Map<String, int>? values;
    try {
      values = await channel.invokeMapMethod<String, int>('bootClock');
    } on Exception {
      // Keep the stopwatch, which can only make a wait longer.
      return;
    }
    if (values case {'boot': final boot, 'elapsed': final elapsed}) {
      _boot = '$boot';
      _atRead = Duration(milliseconds: elapsed);
      _sinceRead.reset();
    }
  }
}
