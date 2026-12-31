import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purseleaf/app_info.dart';
import 'package:purseleaf/british_english.dart';
import 'package:purseleaf/data/boot_clock.dart';
import 'package:purseleaf/screens/home_screen.dart';
import 'package:purseleaf/screens/pin_screens.dart';
import 'package:purseleaf/services.dart';
import 'package:purseleaf/widgets/intro.dart';

class PurseleafApp extends StatefulWidget {
  const PurseleafApp({super.key, required this.services});

  /// How long the application can be in the background before it asks for the
  /// PIN.
  static const Duration lockAfter = Duration(minutes: 1);

  final Services services;

  @override
  State<PurseleafApp> createState() => _PurseleafAppState();
}

class _PurseleafAppState extends State<PurseleafApp>
    with WidgetsBindingObserver {
  /// The green of the logo.
  static const Color _seed = Color(0xFF2E7D32);

  static ThemeData _theme(Brightness brightness) => ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: _seed, brightness: brightness),
    fontFamily: 'Roboto',
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
  );

  Services get services => widget.services;
  (DateTime, Duration)? _leftAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    services.lock.addListener(_hideFromRecentApps);
    _hideFromRecentApps();
    unawaited(services.recurring.addDue(DateTime.now()));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    services.lock.removeListener(_hideFromRecentApps);
    super.dispose();
  }

  /// Android shows a picture of each open application in its list of recent
  /// applications. With a PIN set, that picture must not show the user's money.
  void _hideFromRecentApps() {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    unawaited(
      BootClock.channel.invokeMethod<void>(
        'hideFromRecentApps',
        services.lock.isOn,
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden) {
      // This state comes both when leaving and when coming back.
      _leftAt ??= (DateTime.now(), services.lock.clock.elapsed);
    } else if (state == AppLifecycleState.resumed) {
      unawaited(_comeBack());
      unawaited(services.recurring.addDue(DateTime.now()));
    }
  }

  Future<void> _comeBack() async {
    final left = _leftAt;
    _leftAt = null;
    final lock = services.lock;
    if (left case (final time, final elapsed)) {
      // The time of day is known at once, so nothing is shown before locking.
      if (DateTime.now().difference(time).abs() >= PurseleafApp.lockAfter) {
        lock.lock();
      }
      // It can be changed, though, so check with the clock that cannot.
      await lock.refreshWait();
      if (lock.clock.elapsed - elapsed >= PurseleafApp.lockAfter) lock.lock();
    }
  }

  /// Without this, the back button would act on the screens behind the lock.
  @override
  Future<bool> didPopRoute() async {
    if (!services.lock.isLocked) return false;
    final navigator = lockNavigator.currentState;
    if (navigator?.canPop() ?? false) {
      navigator!.pop();
    } else {
      unawaited(SystemNavigator.pop());
    }
    return true;
  }

  @override
  Widget build(BuildContext context) => ServicesScope(
    services: services,
    child: ListenableBuilder(
      listenable: services.settings,
      builder: (context, _) => MaterialApp(
        navigatorKey: appNavigator,
        title: AppInfo.name,
        debugShowCheckedModeBanner: false,
        locale: britishEnglish,
        supportedLocales: const [britishEnglish],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        themeMode: services.settings.themeMode,
        builder: (context, child) =>
            LockGate(lock: services.lock, child: child!),
        home: const Intro(child: HomeScreen()),
      ),
    ),
  );
}
