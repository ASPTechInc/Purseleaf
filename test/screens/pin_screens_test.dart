import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purseleaf/data/app_lock.dart';
import 'package:purseleaf/data/category.dart';
import 'package:purseleaf/data/recurring.dart';

import '../helpers.dart';

/// Ticks the box on the screen with the recovery code and goes on.
Future<void> confirmCode(WidgetTester tester) async {
  final button = find.widgetWithText(FilledButton, 'Turn on the PIN');
  expect(tester.widget<FilledButton>(button).onPressed, isNull);
  await TestApp.tap(tester, 'I have saved this code');
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  const pin = '24681357';

  testWidgets('nothing is shown until the PIN is right', (tester) async {
    final app = await TestApp.start(
      tester,
      pin: pin,
      entries: [entry('Rent', 100)],
    );
    expect(find.text('Enter PIN'), findsOneWidget);
    expect(find.text('3 attempts remaining'), findsOneWidget);
    expect(find.text('Rent'), findsNothing);

    await enterPin(tester, '11111111');
    expect(find.text('Incorrect PIN. 2 attempts remaining'), findsOneWidget);
    expect(find.text('Rent'), findsNothing);

    await enterPin(tester, pin);
    expect(app.lock.isLocked, isFalse);
    expect(find.text('Rent'), findsOneWidget);
  });

  testWidgets('counts down after three wrong PINs', (tester) async {
    final clock = FakeClock();
    await TestApp.start(tester, pin: pin, clock: clock);
    for (var i = 0; i < AppLock.maxAttempts; i++) {
      await enterPin(tester, '11111111');
    }
    expect(
      find.text('Too many incorrect PIN attempts. Try again in 1:00'),
      findsOneWidget,
    );
    final key = find.widgetWithText(FilledButton, '1');
    expect(tester.widget<FilledButton>(key).onPressed, isNull);

    clock.pass(const Duration(seconds: 15));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Try again in 0:45'), findsOneWidget);

    clock.pass(const Duration(seconds: 45));
    await tester.pump(const Duration(seconds: 1));
    await enterPin(tester, pin);
    expect(find.text('Enter PIN'), findsNothing);
  });

  testWidgets('needs 8 digits and stops at 16', (tester) async {
    final app = await TestApp.start(tester, pin: pin);
    final done = find.widgetWithIcon(IconButton, Icons.check);
    Future<void> press(int times) async {
      for (var i = 0; i < times; i++) {
        await tester.tap(find.widgetWithText(FilledButton, '5'));
        await tester.pump();
      }
    }

    expect(tester.widget<IconButton>(done).onPressed, isNotNull);
    await press(7);
    await tester.tap(done);
    await tester.pump();
    expect(find.text('Enter 8 to 16 digits'), findsOneWidget);
    expect(find.text('\u2022' * 7), findsOneWidget, reason: 'digits are kept');
    expect(app.lock.attemptsLeft, 3, reason: 'it is not an attempt');

    await press(1);
    expect(find.text('3 attempts remaining'), findsOneWidget);
    await press(12);
    expect(find.text('\u2022' * 16), findsOneWidget);
    await tester.tap(find.byIcon(Icons.backspace_outlined));
    await tester.pump();
    expect(find.text('\u2022' * 15), findsOneWidget);
  });

  testWidgets('works with a physical keyboard', (tester) async {
    final app = await TestApp.start(tester, pin: '11111111');
    for (var i = 0; i < 9; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(app.lock.isLocked, isFalse);
  });

  testWidgets('locks again after a minute away and keeps an open form', (
    tester,
  ) async {
    final clock = FakeClock();
    final app = await TestApp.start(tester, clock: clock);
    await app.lock.setPin(pin, recoveryCode: recoveryCode);
    await TestApp.tap(tester, 'New entry');
    await tester.enterText(find.byType(TextFormField).at(1), 'Unfinished');

    Future<void> leaveFor(Duration time) async {
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      clock.pass(time);
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
    }

    await leaveFor(const Duration(seconds: 30));
    expect(app.lock.isLocked, isFalse);

    await leaveFor(const Duration(minutes: 2));
    expect(app.lock.isLocked, isTrue);
    expect(find.text('Unfinished'), findsNothing);

    // The back button must not close the form behind the lock.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await enterPin(tester, pin);
    expect(find.text('Unfinished'), findsOneWidget);
  });

  testWidgets('is set, changed and turned off in the settings', (tester) async {
    final app = await TestApp.start(tester);
    await TestApp.openSettings(tester, 'Set a PIN');
    expect(find.text('Change the PIN'), findsNothing);

    await TestApp.tap(tester, 'Set a PIN');
    await enterPin(tester, pin);
    await enterPin(tester, '11111111');
    expect(find.text('The PINs did not match. Try again.'), findsOneWidget);
    expect(app.lock.isOn, isFalse);
    await enterPin(tester, pin);
    await enterPin(tester, pin);
    expect(app.lock.isOn, isFalse, reason: 'the code is not saved yet');
    await confirmCode(tester);
    expect(app.lock.isOn, isTrue);

    await TestApp.scrollTo(tester, 'Change the PIN');
    await TestApp.tap(tester, 'Change the PIN');
    await enterPin(tester, pin);
    await enterPin(tester, '9999999999');
    await enterPin(tester, '9999999999');
    await confirmCode(tester);

    await tester.drag(find.byType(ListView), const Offset(0, 300));
    await tester.pumpAndSettle();
    await TestApp.tap(tester, 'Set a PIN');
    await enterPin(tester, pin);
    expect(find.textContaining('Incorrect PIN'), findsOneWidget);
    expect(app.lock.isOn, isTrue);
    await enterPin(tester, '9999999999');
    expect(app.lock.isOn, isFalse);
  });

  testWidgets('fits a small phone, on its side and with large text', (
    tester,
  ) async {
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    for (final size in const [Size(320, 568), Size(568, 320)]) {
      await TestApp.start(tester, pin: pin, screen: size);
      await tester.pumpWidget(const SizedBox());
    }
  });

  group('forgotten PIN', () {
    Finder field(String label) => find.widgetWithText(TextField, label);

    testWidgets('the recovery code lets the user back in', (tester) async {
      final app = await TestApp.start(
        tester,
        pin: pin,
        entries: [entry('Rent', 100)],
      );
      await TestApp.tap(tester, 'Forgotten your PIN?');
      await tester.enterText(field('Recovery code'), 'AAAA-BBBB-CCCC-DDDD');
      await tester.pump();
      await TestApp.tap(tester, 'Remove PIN');
      expect(find.text('This is not the recovery code'), findsOneWidget);
      expect(app.lock.isLocked, isTrue);

      await tester.enterText(field('Recovery code'), recoveryCode);
      await tester.pump();
      await TestApp.tap(tester, 'Remove PIN');
      expect(app.lock.isOn, isFalse);
      expect(find.text('Rent'), findsOneWidget);
      expect(find.textContaining('The PIN was removed.'), findsOneWidget);
    });

    testWidgets('the code shown when setting a PIN is the right one', (
      tester,
    ) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      final app = await TestApp.start(tester);
      await TestApp.openSettings(tester, 'Set a PIN');
      await TestApp.tap(tester, 'Set a PIN');
      await enterPin(tester, pin);
      await enterPin(tester, pin);
      await TestApp.tap(tester, 'Copy');
      await confirmCode(tester);
      expect(await app.lock.recover(copied!), isTrue);
    });

    testWidgets('erasing needs a typed word and leaves nothing behind', (
      tester,
    ) async {
      final clock = FakeClock();
      final app = await TestApp.start(
        tester,
        clock: clock,
        entries: [entry('Rent', 100)],
        categories: [Category(name: 'Pets')],
        recurring: [
          RecurringEntry(
            template: entry('Gym', 100, date: DateTime(2099)),
            repeat: Repeat.weekly,
          ),
        ],
      );
      await app.lock.setPin(pin, recoveryCode: recoveryCode);
      // Locked while an entry is open.
      await TestApp.tap(tester, 'Rent');
      app.lock.lock();
      clock.pass(const Duration(hours: 1));
      await tester.pumpAndSettle();

      await TestApp.tap(tester, 'Forgotten your PIN?');
      final button = find.widgetWithText(FilledButton, 'Erase content');
      await tester.ensureVisible(button);
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      await tester.enterText(field('Type ERASE to confirm'), 'erase');
      await tester.pump();
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(app.ledger.isEmpty, isTrue);
      expect(app.categories.changed, isEmpty);
      expect(app.recurring.all, isEmpty);
      expect(app.lock.isOn, isFalse);
      expect(find.text('Rent'), findsNothing);
      expect(find.textContaining('Nothing has been added yet'), findsOneWidget);
    });

    testWidgets('can be reached from the settings and with the back button', (
      tester,
    ) async {
      final app = await TestApp.start(tester);
      await app.lock.setPin(pin, recoveryCode: recoveryCode);
      await TestApp.openSettings(tester, 'Set a PIN');
      await TestApp.tap(tester, 'Set a PIN');
      await TestApp.tap(tester, 'Forgotten your PIN?');
      await tester.enterText(field('Recovery code'), recoveryCode);
      await tester.pump();
      await TestApp.tap(tester, 'Remove PIN');
      expect(app.lock.isOn, isFalse);
      expect(find.text('Settings'), findsOneWidget);

      await app.lock.setPin(pin, recoveryCode: recoveryCode);
      app.lock.lock();
      await tester.pumpAndSettle();
      await TestApp.tap(tester, 'Forgotten your PIN?');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Enter PIN'), findsOneWidget);
    });
  });

  testWidgets(
    'hides the application from the recent applications while a PIN is set',
    (tester) async {
      final app = await TestApp.start(tester);
      expect(app.hidden, [false]);
      await app.lock.setPin(pin, recoveryCode: recoveryCode);
      expect(app.hidden.last, isTrue);
      await app.lock.turnOff();
      expect(app.hidden.last, isFalse);
    },
  );
}
