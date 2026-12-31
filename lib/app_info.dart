/// Facts about the application that are shown to users.
abstract final class AppInfo {
  static const String name = 'Purseleaf';

  /// Must match `version` in pubspec.yaml; a test checks that it does.
  static const String version = '1.0.0';

  static const String logo = 'assets/images/purseleaf_logo.png';
  static const String repository = 'ASPTechInc/Purseleaf';
  static const String sourceUrl = 'https://github.com/$repository';
  static const String issuesUrl = '$sourceUrl/issues';
}
