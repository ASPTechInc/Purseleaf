import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:purseleaf/data/app_lock.dart';

import '../helpers.dart';

void main() {
  late Box<String> box;
  late FakeClock clock;
  const pin = '12345678';
  const code = '7K4M-QX2P-9TRA-HW6C';

  AppLock open() => AppLock(box, rounds: 1, hash: quickHash, clock: clock);

  setUp(() async {
    box = await memoryBox(AppLock.boxName);
    clock = FakeClock();
  });
  tearDown(Hive.close);

  test('hashes as PBKDF2-HMAC-SHA256 does', () {
    // From RFC 7914, section 11, cut to one block.
    String hex(String pin, String salt, int rounds) => [
      for (final byte in base64.decode(
        hashPin((pin: pin, salt: utf8.encode(salt), rounds: rounds)),
      ))
        byte.toRadixString(16).padLeft(2, '0'),
    ].join();
    expect(
      hex('passwd', 'salt', 1),
      '55ac046e56e3089fec1691c22544b605f94185216dde0465e68b9d57c20dacbc',
    );
    expect(
      hex('Password', 'NaCl', 80000),
      '4ddcd8f60b98be21830cee5ef22701f9641a4418d04c0414aeff08876b34ab56',
    );
  });

  test('accepts 8 to 16 digits only', () {
    for (final (text, isValid) in [
      ('1234567', false),
      ('12345678', true),
      ('1234567890123456', true),
      ('12345678901234567', false),
      ('1234567a', false),
      ('', false),
    ]) {
      expect(AppLock.isValidPin(text), isValid, reason: text);
    }
    expect(open().setPin('123', recoveryCode: code), throwsArgumentError);
  });

  test(
    'is off until a PIN is set and locked when the application opens',
    () async {
      final lock = open();
      expect(lock.isOn, isFalse);
      expect(lock.isLocked, isFalse);
      lock.lock();
      expect(lock.isLocked, isFalse);

      await lock.setPin(pin, recoveryCode: code);
      expect(lock.isLocked, isFalse, reason: 'the user is already in');
      expect(box.values, isNot(contains(contains(pin))));

      final reopened = open();
      expect(reopened.isLocked, isTrue);
      expect(await reopened.unlock(pin), isTrue);
      expect(reopened.isLocked, isFalse);

      await reopened.turnOff();
      expect(open().isLocked, isFalse);
    },
  );

  test('makes you wait after three wrong PINs', () async {
    await open().setPin(pin, recoveryCode: code);
    final lock = open();
    for (final left in [2, 1]) {
      expect(await lock.unlock('00000000'), isFalse);
      expect(lock.attemptsLeft, left);
      expect(lock.waitLeft, Duration.zero);
    }
    expect(await lock.unlock('00000000'), isFalse);
    expect(lock.waitLeft, const Duration(minutes: 1));

    expect(await lock.unlock(pin), isFalse, reason: 'even the right PIN');
    expect(open().waitLeft, const Duration(minutes: 1), reason: 'reopened');

    clock.pass(const Duration(minutes: 1));
    expect(lock.waitLeft, Duration.zero);
    expect(await lock.unlock(pin), isTrue);
    expect(lock.attemptsLeft, 3);
  });

  test('waits longer each time, up to an hour', () async {
    await open().setPin(pin, recoveryCode: code);
    final lock = open();
    for (final minutes in [1, 5, 15, 60, 60]) {
      for (var i = 0; i < AppLock.maxAttempts; i++) {
        await lock.unlock('00000000');
      }
      expect(lock.waitLeft, Duration(minutes: minutes));
      clock.pass(lock.waitLeft);
    }
  });

  test('restarting the phone starts the wait again', () async {
    await open().setPin(pin, recoveryCode: code);
    for (var i = 0; i < AppLock.maxAttempts; i++) {
      await open().unlock('00000000');
    }
    clock.pass(const Duration(seconds: 50));
    expect(open().waitLeft, const Duration(seconds: 10));

    clock.restartPhone();
    final lock = open();
    expect(lock.waitLeft, const Duration(minutes: 1));
    expect(await lock.unlock(pin), isFalse);
    clock.pass(const Duration(minutes: 1));
    expect(await lock.unlock(pin), isTrue);
  });

  test('a wait that is over does not come back', () async {
    await open().setPin(pin, recoveryCode: code);
    final lock = open();
    for (var i = 0; i < AppLock.maxAttempts; i++) {
      await lock.unlock('00000000');
    }
    clock.pass(const Duration(minutes: 1));
    await lock.refreshWait();
    clock.restartPhone();
    expect(open().waitLeft, Duration.zero);
  });

  test('makes recovery codes that are easy to copy and hard to guess', () {
    final codes = {for (var i = 0; i < 500; i++) AppLock.newRecoveryCode()};
    expect(codes, hasLength(500));
    for (final code in codes) {
      expect(code, matches(r'^([2-9A-HJKMNP-Z]{4}-){3}[2-9A-HJKMNP-Z]{4}$'));
    }
  });

  test('the recovery code removes the PIN, even during a wait', () async {
    await open().setPin(pin, recoveryCode: code);
    final lock = open();
    for (var i = 0; i < AppLock.maxAttempts; i++) {
      await lock.unlock('00000000');
    }
    for (final wrong in ['', '7K4M', '7K4M-QX2P-9TRA-HW6D', pin]) {
      expect(await lock.recover(wrong), isFalse, reason: wrong);
    }
    expect(lock.isLocked, isTrue);

    // As someone might type it from paper.
    expect(await lock.recover(' 7k4m qx2p 9tra hw6c '), isTrue);
    expect(lock.isLocked, isFalse);
    expect(open().isOn, isFalse);
    expect(await lock.recover(code), isFalse, reason: 'it works once');
  });

  test('changing the PIN replaces the recovery code', () async {
    final lock = open();
    await lock.setPin(pin, recoveryCode: code);
    await lock.setPin(pin, recoveryCode: 'AAAA-BBBB-CCCC-DDDD');
    expect(await lock.recover(code), isFalse);
    expect(await lock.recover('AAAA-BBBB-CCCC-DDDD'), isTrue);
  });

  test('stores neither the PIN nor the code', () async {
    await open().setPin(pin, recoveryCode: code);
    final stored = box.values.join(' ');
    expect(stored, isNot(contains(pin)));
    expect(stored, isNot(contains('7K4M')));
  });
}
