import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:purseleaf/app_info.dart';

/// True only in builds made with `--dart-define=GITHUB_UPDATES=true`.
///
/// It is off by default and then the compiler leaves the updater out and the
/// Android build adds none of its permissions. Application stores such as
/// F-Droid update applications themselves and do not accept applications that
/// do it by themselves.
const bool updatesBuiltIn = bool.fromEnvironment('GITHUB_UPDATES');

class UpdateException implements Exception {
  const UpdateException(this.message);

  /// Shown to the user.
  final String message;

  @override
  String toString() => message;
}

/// A version that can be downloaded.
class AvailableUpdate {
  const AvailableUpdate({
    required this.version,
    required this.url,
    required this.sha256,
  });

  final String version;
  final Uri url;
  final String sha256;
}

/// Compares versions such as `1.10.0` and `1.9.2` number by number.
bool isNewerVersion(String candidate, String current) {
  List<int> parts(String version) => [
    for (final part in version.split('.')) int.parse(part),
  ];
  final a = parts(candidate);
  final b = parts(current);
  for (var i = 0; i < 3; i++) {
    if (a[i] != b[i]) return a[i] > b[i];
  }
  return false;
}

/// Reads GitHub's description of the latest release. Returns null if it has no
/// APK that can be checked.
AvailableUpdate? parseRelease(Object? json) {
  if (json case {
    'tag_name': final String tag,
    'assets': final List<Object?> assets,
  }) {
    final version = RegExp(r'^v(\d+\.\d+\.\d+)$').firstMatch(tag)?[1];
    for (final asset in assets) {
      if (asset
          case {
            'name': final String name,
            'browser_download_url': final String link,
            'digest': final String digest,
          }
          when version != null && name == '${AppInfo.name}-v$version.apk') {
        final hash = RegExp(r'^sha256:([0-9a-f]{64})$').firstMatch(digest)?[1];
        final url = Uri.tryParse(link);
        if (hash != null &&
            url != null &&
            url.isScheme('https') &&
            url.host == 'github.com' &&
            url.path.startsWith('/${AppInfo.repository}/releases/')) {
          return AvailableUpdate(version: version, url: url, sha256: hash);
        }
      }
    }
  }
  return null;
}

/// Finds and downloads new versions. Tests replace it with a fake.
class UpdateSource {
  const UpdateSource();

  static const int _maxBytes = 200 * 1024 * 1024;

  Future<AvailableUpdate?> latest() => _request(
    Uri.https('api.github.com', '/repos/${AppInfo.repository}/releases/latest'),
    (response) async =>
        parseRelease(jsonDecode(await utf8.decodeStream(response))),
  );

  /// Returns the path of the downloaded APK after checking its SHA-256 hash.
  Future<String> download(AvailableUpdate update) =>
      _request(update.url, (response) async {
        final file = File('${Directory.systemTemp.path}/purseleaf-update.apk');
        final sink = file.openWrite();
        var bytes = 0;
        try {
          await for (final chunk in response) {
            bytes += chunk.length;
            if (bytes > _maxBytes) {
              throw const UpdateException('The update is too large.');
            }
            sink.add(chunk);
          }
        } finally {
          await sink.close();
        }
        await verifyDownload(file, update.sha256);
        return file.path;
      });

  Future<T> _request<T>(
    Uri url,
    Future<T> Function(HttpClientResponse response) read,
  ) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20)
      // GitHub requires a user agent. Say nothing about the user or device.
      ..userAgent = AppInfo.name;
    try {
      final response = await (await client.getUrl(url)).close();
      if (response.statusCode != HttpStatus.ok) {
        throw UpdateException('GitHub answered ${response.statusCode}.');
      }
      return await read(response);
    } on IOException {
      throw const UpdateException('Could not reach GitHub.');
    } on FormatException {
      throw const UpdateException('GitHub sent an unexpected answer.');
    } finally {
      client.close(force: true);
    }
  }
}

/// Deletes [file] and throws if its SHA-256 hash is not [expected].
Future<void> verifyDownload(File file, String expected) async {
  final actual = await sha256.bind(file.openRead()).first;
  if ('$actual' != expected) {
    await file.delete();
    throw const UpdateException('The download was damaged and was deleted.');
  }
}
