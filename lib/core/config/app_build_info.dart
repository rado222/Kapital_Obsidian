/// Compile-time application version and CI build metadata.
///
/// Populated in CI via `--dart-define=APP_VERSION=...`,
/// `--dart-define=APP_BUILD_NUMBER=...`, and `--dart-define=APP_COMMIT_SHA=...`.
abstract final class AppBuildInfo {
  static const String versionName = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '1.2.0',
  );

  static const String buildNumber = String.fromEnvironment(
    'APP_BUILD_NUMBER',
    defaultValue: '1',
  );

  static const String commitShort = String.fromEnvironment(
    'APP_COMMIT_SHA',
    defaultValue: '',
  );

  /// Human-readable version label shown in Settings.
  static String get displayVersion {
    final base = 'v$versionName (build #$buildNumber)';
    if (commitShort.isEmpty) return base;
    return '$base • $commitShort';
  }
}
