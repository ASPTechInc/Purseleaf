import 'dart:math';

final Random _random = Random.secure();

/// An id that no other device or entry has. It starts with the time, so ids
/// sort in the order they were made.
String newId() =>
    '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-'
    // Written out because `1 << 32` is 0 in a browser.
    '${_random.nextInt(0x100000000).toRadixString(36)}';
