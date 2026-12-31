import 'package:flutter/widgets.dart';
import 'package:purseleaf/data/app_lock.dart';
import 'package:purseleaf/data/backup_cipher.dart';
import 'package:purseleaf/data/category.dart';
import 'package:purseleaf/data/files.dart';
import 'package:purseleaf/data/ledger.dart';
import 'package:purseleaf/data/recurring.dart';
import 'package:purseleaf/data/settings.dart';
import 'package:purseleaf/updates/updater.dart';
import 'package:url_launcher/url_launcher.dart';

/// The application's own screens and those on top of them while the application
/// is locked.
final GlobalKey<NavigatorState> appNavigator = GlobalKey();
final GlobalKey<NavigatorState> lockNavigator = GlobalKey();

/// Everything the screens need from outside the widget tree. Tests pass fakes.
class Services {
  const Services({
    required this.ledger,
    required this.categories,
    required this.recurring,
    required this.lock,
    required this.settings,
    this.updater,
    this.files = const Files(),
    this.cipher = const BackupCipher(),
    this.openLink = openInBrowser,
  });

  final Ledger ledger;
  final Categories categories;
  final RecurringEntries recurring;
  final AppLock lock;
  final Settings settings;

  /// Null in builds without the GitHub updater, which is the default.
  final Updater? updater;
  final Files files;
  final BackupCipher cipher;

  /// Returns false if no application could open the link.
  final Future<bool> Function(Uri link) openLink;

  /// For someone who has lost both the PIN and the recovery code. The theme and
  /// currency stay, as they say nothing about the user's money.
  Future<void> eraseEverything() async {
    await ledger.clear();
    await categories.clear();
    await recurring.clear();
    // Close any open form too, because it may show an erased entry.
    appNavigator.currentState?.popUntil((route) => route.isFirst);
    // Last, so that the application stays locked if it is closed halfway.
    await lock.turnOff();
  }

  static Future<bool> openInBrowser(Uri link) =>
      launchUrl(link, mode: LaunchMode.externalApplication);

  static Services of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ServicesScope>()!.services;
}

class ServicesScope extends InheritedWidget {
  const ServicesScope({
    super.key,
    required this.services,
    required super.child,
  });

  final Services services;

  @override
  bool updateShouldNotify(ServicesScope oldWidget) =>
      services != oldWidget.services;
}
