import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:purseleaf/data/boot_clock.dart';

/// What to turn into a hash: a named type so that it can go to an isolate.
typedef PinInput = ({String pin, Uint8List salt, int rounds});

/// PBKDF2 with HMAC-SHA-256. Repeating the hash makes guessing PINs slow.
String hashPin(PinInput input) {
  final hmac = Hmac(sha256, utf8.encode(input.pin));
  var block = hmac.convert([...input.salt, 0, 0, 0, 1]).bytes;
  final result = Uint8List.fromList(block);
  for (var round = 1; round < input.rounds; round++) {
    block = hmac.convert(block).bytes;
    for (var i = 0; i < result.length; i++) {
      result[i] ^= block[i];
    }
  }
  return base64.encode(result);
}

/// Asks for a PIN before the application can be used.
///
/// This keeps other people out of the application. It does not encrypt the
/// database.
class AppLock extends ChangeNotifier {
  AppLock(
    this._box, {
    this.rounds = 100000,
    this.hash = _hashInBackground,
    BootClock? clock,
  }) : clock = clock ?? BootClock(),
       _isLocked = _box.containsKey('hash');

  static const String boxName = 'lock';
  static const int minLength = 8;
  static const int maxLength = 16;
  static const int maxAttempts = 3;

  /// How long to wait after each [maxAttempts] wrong PINs in a row. The last
  /// one is used from then on.
  static const List<Duration> waits = [
    Duration(minutes: 1),
    Duration(minutes: 5),
    Duration(minutes: 15),
    Duration(hours: 1),
  ];

  /// Letters and digits that are hard to confuse: no 0, 1, I, L or O.
  static const String _codeLetters = '23456789ABCDEFGHJKMNPQRSTUVWXYZ';
  static const int _codeLength = 16;

  final Box<String> _box;
  final int rounds;
  final Future<String> Function(PinInput input) hash;

  /// Not the time of day, which anyone can change in the phone's settings.
  final BootClock clock;

  bool _isLocked;

  /// Hashing takes a moment, so it runs off the main thread to keep the screen
  /// moving.
  static Future<String> _hashInBackground(PinInput input) =>
      compute(hashPin, input);

  static bool isValidPin(String pin) =>
      RegExp('^\\d{$minLength,$maxLength}\$').hasMatch(pin);

  bool get isOn => _box.containsKey('hash');

  bool get isLocked => _isLocked;

  /// Wrong PINs since the last right one. Stored, so that closing the
  /// application does not give more attempts.
  int get _wrong => int.tryParse(_box.get('wrong') ?? '') ?? 0;

  int get attemptsLeft => maxAttempts - _wrong % maxAttempts;

  /// How long until another PIN can be tried or zero.
  Duration get waitLeft {
    final from = int.tryParse(_box.get('waitFrom') ?? '');
    if (from == null) return Duration.zero;
    final passed = clock.elapsed - Duration(milliseconds: from);
    // After a restart nobody knows how long the phone was off, so the wait
    // starts again. Otherwise restarting it would be a way round.
    if (_box.get('waitBoot') != clock.boot || passed.isNegative) return _wait;
    return passed < _wait ? _wait - passed : Duration.zero;
  }

  /// Call when the application opens or comes back, as the clock may be behind.
  Future<void> refreshWait() async {
    await clock.refresh();
    if (!_box.containsKey('waitFrom')) return;
    if (waitLeft == Duration.zero) {
      // Forget it or it would start again if the phone is restarted.
      await _box.deleteAll(['waitFrom', 'waitBoot']);
    } else if (_box.get('waitBoot') != clock.boot) {
      await _startWait();
    }
    notifyListeners();
  }

  Future<void> _startWait() => _box.putAll({
    'waitFrom': '${clock.elapsed.inMilliseconds}',
    'waitBoot': clock.boot,
  });

  /// The wait that goes with the number of wrong PINs so far: the first three
  /// give the first one, the next three the second and so on.
  Duration get _wait =>
      waits[min(max(_wrong ~/ maxAttempts, 1), waits.length) - 1];

  void lock() {
    if (!isOn || _isLocked) return;
    _isLocked = true;
    notifyListeners();
  }

  /// Checks [pin] and unlocks the application if it is right.
  Future<bool> unlock(String pin) async {
    await refreshWait();
    if (waitLeft > Duration.zero) return false;
    // Count the attempt first, so closing the application cannot avoid it.
    final wrong = _wrong + 1;
    await _box.put('wrong', '$wrong');
    if (!await _matches('', pin)) {
      if (wrong % maxAttempts == 0) {
        await _startWait();
      }
      notifyListeners();
      return false;
    }
    await _box.deleteAll(['wrong', 'waitFrom', 'waitBoot']);
    _isLocked = false;
    notifyListeners();
    return true;
  }

  /// A code such as `7K4M-QX2P-9TRA-HW6C`, for a user who forgets the PIN. It
  /// is random and far too long to guess, so it needs no limit on attempts.
  static String newRecoveryCode() {
    final random = Random.secure();
    return [
      for (var i = 0; i < _codeLength; i++) ...[
        if (i > 0 && i % 4 == 0) '-',
        _codeLetters[random.nextInt(_codeLetters.length)],
      ],
    ].join();
  }

  /// Ignores case, spaces and dashes, which are easy to get wrong when copying
  /// a code from paper.
  static String _plainCode(String code) =>
      code.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');

  /// Removes the PIN if [code] is the recovery code. This works during a wait
  /// too, because that is when it is needed most.
  Future<bool> recover(String code) async {
    final plain = _plainCode(code);
    if (!isOn || plain.length != _codeLength) return false;
    if (!await _matches('code', plain)) return false;
    await turnOff();
    return true;
  }

  /// Turns the lock on or changes the PIN and its recovery code.
  Future<void> setPin(String pin, {required String recoveryCode}) async {
    if (!isValidPin(pin)) throw ArgumentError('Not a valid PIN');
    // Written in one go, so there is never a PIN without its recovery code.
    await _box.putAll({
      ...await _hashed('', pin),
      ...await _hashed('code', _plainCode(recoveryCode)),
    });
    notifyListeners();
  }

  /// The hash of [secret] and what is needed to repeat it. Only this is stored,
  /// never the PIN or the code.
  Future<Map<String, String>> _hashed(String prefix, String secret) async {
    final random = Random.secure();
    final salt = Uint8List.fromList([
      for (var i = 0; i < 16; i++) random.nextInt(256),
    ]);
    return {
      '${prefix}salt': base64.encode(salt),
      '${prefix}rounds': '$rounds',
      '${prefix}hash': await hash((pin: secret, salt: salt, rounds: rounds)),
    };
  }

  Future<bool> _matches(String prefix, String secret) async =>
      _box.get('${prefix}hash') ==
      await hash((
        pin: secret,
        salt: base64.decode(_box.get('${prefix}salt')!),
        // Stored with the hash, so that it can be raised in a later version.
        rounds: int.parse(_box.get('${prefix}rounds')!),
      ));

  Future<void> turnOff() async {
    await _box.clear();
    _isLocked = false;
    notifyListeners();
  }
}
