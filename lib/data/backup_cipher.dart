import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';

class WrongPasswordException implements Exception {
  const WrongPasswordException();
}

/// Protects `.backup` files with a password.
///
/// Argon2id turns the password into a key, slowly and with a lot of memory, so
/// that guessing passwords is expensive. AES-256-GCM then encrypts the file and
/// notices any change to it. See "Backup file format" in DEVELOPER_NOTES.md.
class BackupCipher {
  const BackupCipher({
    this.memory = 19456,
    this.iterations = 2,
    this.inBackground = true,
  });

  static const int minPasswordLength = 8;

  /// More than any version of the application writes. A file that asks for more
  /// was made to freeze the application.
  static const int _maxMemory = 262144;
  static const int _maxIterations = 10;

  /// In kibibytes.
  final int memory;
  final int iterations;

  /// Whether to keep the work off the main thread. Tests turn it off.
  final bool inBackground;

  static final AesGcm _aes = AesGcm.with256bits();

  /// The encrypted part of [file] or null if it is not encrypted.
  static Map<String, Object?>? _envelope(Uint8List file) {
    try {
      if (jsonDecode(utf8.decode(file)) case {
        'app': 'purseleaf',
        'encrypted': final Map<String, Object?> envelope,
      }) {
        return envelope;
      }
    } on FormatException {
      // Not JSON. Backup.decode explains the problem to the user.
    }
    return null;
  }

  static bool isEncrypted(Uint8List file) => _envelope(file) != null;

  Future<Uint8List> encrypt(Uint8List file, String password) => _run(_encrypt, (
    file: file,
    password: password,
    memory: memory,
    iterations: iterations,
  ));

  /// Throws a [WrongPasswordException] if [password] is wrong or the file was
  /// changed, which cannot be told apart and a [FormatException] if it is not
  /// a file that this version can read.
  Future<Uint8List> decrypt(Uint8List file, String password) => _run(_decrypt, (
    file: file,
    password: password,
    memory: memory,
    iterations: iterations,
  ));

  Future<Uint8List> _run(
    Future<Uint8List> Function(_Work work) task,
    _Work work,
  ) async {
    // A browser does the work on its only thread, so first give the screen time
    // to show that it is busy.
    if (kIsWeb) await Future<void>.delayed(const Duration(milliseconds: 100));
    return inBackground ? compute(task, work) : task(work);
  }

  static Future<SecretKey> _key(
    String password,
    List<int> salt,
    int memory,
    int iterations,
  ) => Argon2id(
    memory: memory,
    iterations: iterations,
    parallelism: 1,
    hashLength: 32,
  ).deriveKeyFromPassword(password: password, nonce: salt);

  static Future<Uint8List> _encrypt(_Work work) async {
    // New for every file, so equal backups or passwords cannot be recognised.
    final salt = SecretKeyData.random(length: 16).bytes;
    final box = await _aes.encrypt(
      work.file,
      secretKey: await _key(work.password, salt, work.memory, work.iterations),
    );
    return utf8.encode(
      const JsonEncoder.withIndent('  ').convert({
        'app': 'purseleaf',
        'encrypted': {
          'cipher': 'AES-256-GCM',
          'kdf': 'Argon2id',
          'memory': work.memory,
          'iterations': work.iterations,
          'salt': base64.encode(salt),
          'nonce': base64.encode(box.nonce),
          'tag': base64.encode(box.mac.bytes),
          'data': base64.encode(box.cipherText),
        },
      }),
    );
  }

  static Future<Uint8List> _decrypt(_Work work) async {
    if (_envelope(work.file)
        case {
          'cipher': 'AES-256-GCM',
          'kdf': 'Argon2id',
          'memory': final int memory,
          'iterations': final int iterations,
          'salt': final String salt,
          'nonce': final String nonce,
          'tag': final String tag,
          'data': final String data,
        }
        when memory >= 8 &&
            memory <= _maxMemory &&
            iterations >= 1 &&
            iterations <= _maxIterations) {
      try {
        final plain = await _aes.decrypt(
          SecretBox(
            base64.decode(data),
            nonce: base64.decode(nonce),
            mac: Mac(base64.decode(tag)),
          ),
          secretKey: await _key(
            work.password,
            base64.decode(salt),
            memory,
            iterations,
          ),
        );
        return Uint8List.fromList(plain);
      } on SecretBoxAuthenticationError {
        throw const WrongPasswordException();
      } on ArgumentError {
        // A nonce or tag of the wrong length.
        throw const FormatException('The backup file is damaged.');
      }
    }
    throw const FormatException(
      'This version of Purseleaf cannot read this encrypted backup.',
    );
  }
}

typedef _Work = ({Uint8List file, String password, int memory, int iterations});
