import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:purseleaf/updates/update_source.dart';

/// Sends every request to a server on this computer instead of to GitHub.
class _LocalClient implements HttpClient {
  _LocalClient(this._client, this._port, this._asked);

  final HttpClient _client;
  final int _port;
  final List<Uri> _asked;

  @override
  Future<HttpClientRequest> getUrl(Uri url) {
    _asked.add(url);
    return _client.getUrl(
      Uri(scheme: 'http', host: 'localhost', port: _port, path: url.path),
    );
  }

  @override
  set connectionTimeout(Duration? value) => _client.connectionTimeout = value;

  @override
  set userAgent(String? value) => _client.userAgent = value;

  @override
  void close({bool force = false}) => _client.close(force: force);

  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName}');
}

class _LocalOverrides extends HttpOverrides {
  _LocalOverrides(this._port, this._asked);

  final int _port;
  final List<Uri> _asked;

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      _LocalClient(super.createHttpClient(context), _port, _asked);
}

void main() {
  const source = UpdateSource();
  final apk = utf8.encode('pretend APK');
  late HttpServer server;
  late int port;
  late List<Uri> asked;
  late List<HttpHeaders> headers;
  late void Function(HttpResponse response) answer;

  setUp(() async {
    asked = [];
    headers = [];
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    port = server.port;
    server.listen((request) async {
      headers.add(request.headers);
      answer(request.response);
      await request.response.close();
    });
  });
  tearDown(() => server.close(force: true));

  Future<T> local<T>(Future<T> Function() body) =>
      HttpOverrides.runWithHttpOverrides(body, _LocalOverrides(port, asked));

  Matcher problem(String message) => throwsA(
    isA<UpdateException>().having((e) => '$e', 'message', contains(message)),
  );

  AvailableUpdate update(String hash) => AvailableUpdate(
    version: '2.0.0',
    url: Uri.https('github.com', '/ASPTechInc/Purseleaf/releases/x.apk'),
    sha256: hash,
  );

  test('asks GitHub for the latest release and tells it nothing', () async {
    answer = (response) => response.write(
      jsonEncode({
        'tag_name': 'v2.0.0',
        'assets': [
          {
            'name': 'Purseleaf-v2.0.0.apk',
            'digest': 'sha256:${'a' * 64}',
            'browser_download_url':
                'https://github.com/ASPTechInc/Purseleaf/releases/x.apk',
          },
        ],
      }),
    );
    final latest = await local(source.latest);
    expect(latest!.version, '2.0.0');
    expect(
      '${asked.single}',
      'https://api.github.com/repos/ASPTechInc/Purseleaf/releases/latest',
    );
    expect(headers.single.value('user-agent'), 'Purseleaf');
    expect(headers.single.value('cookie'), isNull);
  });

  test('downloads the APK and checks it', () async {
    answer = (response) => response.add(apk);
    final path = await local(
      () => source.download(update('${sha256.convert(apk)}')),
    );
    addTearDown(() => File(path).delete());
    expect(await File(path).readAsBytes(), apk);

    await expectLater(
      local(() => source.download(update('0' * 64))),
      problem('damaged'),
    );
    expect(File(path).existsSync(), isFalse);
    await File(path).writeAsString('');
  });

  test('explains what went wrong', () async {
    answer = (response) => response.statusCode = 404;
    await expectLater(local(source.latest), problem('GitHub returned 404'));

    answer = (response) => response.write('<html>');
    await expectLater(local(source.latest), problem('unexpected answer'));

    await server.close(force: true);
    await expectLater(local(source.latest), problem('Could not reach GitHub'));
  });
}
