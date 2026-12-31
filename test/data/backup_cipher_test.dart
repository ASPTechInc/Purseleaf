import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:purseleaf/data/backup_cipher.dart';

import '../helpers.dart';

void main() {
  final plain = utf8.encode('{"app":"purseleaf","secret":"Rent قهوة"}');
  const password = 'pâté & 茶 – four words';

  Map<String, Object?> envelope(Uint8List file) =>
      (jsonDecode(utf8.decode(file)) as Map)['encrypted']
          as Map<String, Object?>;

  Uint8List changed(Uint8List file, String field, Object value) => utf8.encode(
    jsonEncode({
      'app': 'purseleaf',
      'encrypted': {...envelope(file), field: value},
    }),
  );

  test('the right password gives back the same file', () async {
    final file = await quickCipher.encrypt(plain, password);
    expect(BackupCipher.isEncrypted(file), isTrue);
    expect(utf8.decode(file), isNot(contains('Rent')));
    expect(await quickCipher.decrypt(file, password), plain);
  });

  test('works with the real settings, in the background', () async {
    const cipher = BackupCipher();
    final file = await cipher.encrypt(plain, password);
    expect(envelope(file)['memory'], 19456);
    expect(await cipher.decrypt(file, password), plain);
  });

  test('a file does not depend on the settings of this version', () async {
    const stronger = BackupCipher(
      memory: 64,
      iterations: 3,
      inBackground: false,
    );
    final file = await stronger.encrypt(plain, password);
    expect(await quickCipher.decrypt(file, password), plain);
  });

  test('the same backup never looks the same twice', () async {
    final one = envelope(await quickCipher.encrypt(plain, password));
    final two = envelope(await quickCipher.encrypt(plain, password));
    for (final field in ['salt', 'nonce', 'data']) {
      expect(one[field], isNot(two[field]), reason: field);
    }
  });

  test('refuses a wrong password', () async {
    final file = await quickCipher.encrypt(plain, password);
    for (final wrong in ['', 'four words', password.toUpperCase()]) {
      await expectLater(
        quickCipher.decrypt(file, wrong),
        throwsA(isA<WrongPasswordException>()),
      );
    }
  });

  test('notices any change to the file', () async {
    final file = await quickCipher.encrypt(plain, password);
    for (final field in ['salt', 'nonce', 'tag', 'data']) {
      final bytes = base64.decode(envelope(file)[field]! as String);
      bytes[0] ^= 1;
      await expectLater(
        quickCipher.decrypt(
          changed(file, field, base64.encode(bytes)),
          password,
        ),
        throwsA(isA<WrongPasswordException>()),
        reason: field,
      );
    }
  });

  test(
    'refuses files it cannot read or that would freeze the application',
    () async {
      final file = await quickCipher.encrypt(plain, password);
      for (final (field, value) in [
        ('cipher', 'ROT13'),
        ('kdf', 'none'),
        ('memory', 1 << 30),
        ('memory', 0),
        ('iterations', 1000000),
        ('data', 5),
        ('data', 'not base64!'),
      ]) {
        await expectLater(
          quickCipher.decrypt(changed(file, field, value), password),
          throwsFormatException,
          reason: '$field: $value',
        );
      }
    },
  );

  test('recognises files that are not encrypted', () {
    for (final text in [
      '',
      'hello',
      '[]',
      '{"app":"purseleaf","entries":[]}',
    ]) {
      expect(BackupCipher.isEncrypted(utf8.encode(text)), isFalse);
    }
    expect(BackupCipher.isEncrypted(Uint8List.fromList([0xFF, 0xD8])), isFalse);
  });
}
