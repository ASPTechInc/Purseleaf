import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purseleaf/app_info.dart';
import 'package:purseleaf/data/settings.dart';
import 'package:purseleaf/updates/update_source.dart';

enum UpdateStatus { idle, checking, upToDate, downloading, ready, failed }

/// Checks GitHub for a new version, downloads it and hands it to Android.
class Updater extends ChangeNotifier {
  Updater(this._settings, {this.source = const UpdateSource()});

  static const MethodChannel channel = MethodChannel('purseleaf/updates');
  static const Duration interval = Duration(days: 1);

  final Settings _settings;
  final UpdateSource source;
  String? _apkPath;

  UpdateStatus status = UpdateStatus.idle;

  /// The new version, once one has been found.
  String? version;

  /// Why [status] is [UpdateStatus.failed].
  String? problem;

  bool get isBusy =>
      status == UpdateStatus.checking || status == UpdateStatus.downloading;

  /// Checks if the user has allowed it and the last check was over a day ago.
  Future<void> checkIfDue({DateTime? now}) async {
    if (!_settings.automaticUpdates) return;
    final last = _settings.lastUpdateCheck;
    final time = now ?? DateTime.now();
    // A last check in the future means that the clock was changed.
    if (last != null &&
        !last.isAfter(time) &&
        time.difference(last) < interval) {
      return;
    }
    await check(now: time);
  }

  /// Looks for a new version and downloads it.
  Future<void> check({DateTime? now}) async {
    if (isBusy) return;
    _set(UpdateStatus.checking);
    try {
      final update = await source.latest();
      _settings.lastUpdateCheck = now ?? DateTime.now();
      if (update == null || !isNewerVersion(update.version, AppInfo.version)) {
        _set(UpdateStatus.upToDate);
        return;
      }
      version = update.version;
      _set(UpdateStatus.downloading);
      _apkPath = await source.download(update);
      _set(UpdateStatus.ready);
    } on UpdateException catch (error) {
      _fail(error.message);
    }
  }

  /// Asks Android to install the download. Android closes the application if it
  /// works and refuses an APK that was not signed with the same key as this
  /// one.
  Future<void> install() async {
    if (status != UpdateStatus.ready) return;
    _set(UpdateStatus.idle);
    try {
      await channel.invokeMethod<void>('install', {'path': _apkPath});
    } on PlatformException catch (error) {
      _fail(error.message ?? 'Android could not install the update.');
    }
  }

  void _fail(String message) {
    problem = message;
    _set(UpdateStatus.failed);
  }

  void _set(UpdateStatus value) {
    status = value;
    notifyListeners();
  }
}
