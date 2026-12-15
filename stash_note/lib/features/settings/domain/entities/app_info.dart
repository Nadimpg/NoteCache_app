/// The installed app's version, as Android reports it.
class AppInfo {
  const AppInfo({required this.version, required this.buildNumber});

  /// The version name, e.g. `1.0.0`.
  final String version;

  /// The version code, e.g. `1`.
  final int buildNumber;

  /// `1.0.0 (1)`.
  String get label => '$version ($buildNumber)';

  @override
  bool operator ==(Object other) =>
      other is AppInfo &&
      other.version == version &&
      other.buildNumber == buildNumber;

  @override
  int get hashCode => Object.hash(version, buildNumber);
}
