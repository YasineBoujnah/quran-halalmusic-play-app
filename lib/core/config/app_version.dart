/// Centralized application version metadata matching `pubspec.yaml` and GitHub Releases.
class AppVersion {
  AppVersion._();

  static const String current = '1.0.6';
  static const int buildNumber = 7;
  static const String githubRepo = 'YasineBoujnah/quran-halalmusic-play-app';
  static const String latestReleaseApiUrl =
      'https://api.github.com/repos/$githubRepo/releases/latest';
  static const String downloadPageUrl = 'https://sakinah-download.vercel.app';
  static const String latestApkUrl =
      'https://github.com/$githubRepo/releases/latest/download/Sakinah-Android.apk';
}
