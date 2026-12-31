import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:purseleaf/data/boot_clock.dart';

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(BootClock.channel, null));

  test("uses Android's own counter", () async {
    messenger.setMockMethodCallHandler(BootClock.channel, (call) async {
      expect(call.method, 'bootClock');
      return {'boot': 7, 'elapsed': 90000};
    });
    final clock = BootClock();
    await clock.refresh();
    expect(clock.boot, '7');
    expect(clock.elapsed.inSeconds, 90);
  });

  test('without it, counts from when the application was opened', () async {
    messenger.setMockMethodCallHandler(
      BootClock.channel,
      (call) async => throw PlatformException(code: 'none'),
    );
    final clock = BootClock();
    final boot = clock.boot;
    await clock.refresh();
    expect(clock.boot, boot);
    expect(clock.elapsed, lessThan(const Duration(seconds: 10)));
    expect(BootClock().boot, isNot(boot));
  });
}
