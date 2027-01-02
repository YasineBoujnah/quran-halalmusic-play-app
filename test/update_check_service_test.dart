import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quran_app/services/update_check_service.dart';

void main() {
  test('UpdateCheckService compares semantic versions and ignores non-semver tags', () {
    expect(UpdateCheckService.isVersionNewer('v1.0.6', '1.0.5'), isTrue);
    expect(UpdateCheckService.isVersionNewer('1.1.0', '1.0.9'), isTrue);
    expect(UpdateCheckService.isVersionNewer('v1.0.5', '1.0.5'), isFalse);
    expect(UpdateCheckService.isVersionNewer('1.0.4', '1.0.5'), isFalse);
    expect(UpdateCheckService.isVersionNewer('dev-preview', '1.0.5'), isFalse);
  });

  test('UpdateCheckService detects newer GitHub release APK and handles dismiss', () async {
    final mockClient = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'tag_name': 'v1.0.6',
          'name': 'Sakinah v1.0.6 (Android)',
          'prerelease': false,
          'draft': false,
          'html_url': 'https://github.com/YasineBoujnah/quran-halalmusic-play-app/releases/tag/v1.0.6',
          'body': 'Widget + Muezzin + Khatmah',
          'assets': [
            {
              'name': 'Sakinah-Android.apk',
              'browser_download_url':
                  'https://github.com/YasineBoujnah/quran-halalmusic-play-app/releases/download/v1.0.6/Sakinah-Android.apk',
            },
          ],
        }),
        200,
      );
    });

    final service = UpdateCheckService(
      client: mockClient,
      currentVersion: '1.0.5',
      skipPrefsInit: true,
      skipPlatformChannel: true,
    );

    final found = await service.checkForUpdates(force: true);
    expect(found, isTrue);
    expect(service.hasUpdate, isTrue);
    expect(service.shouldShowBanner, isTrue);
    expect(service.availableUpdate?.latestVersion, '1.0.6');
    expect(
      service.availableUpdate?.apkDownloadUrl,
      endsWith('Sakinah-Android.apk'),
    );

    await service.dismissCurrentUpdate();
    expect(service.hasUpdate, isTrue);
    expect(service.shouldShowBanner, isFalse);

    service.dispose();
  });

  test('UpdateCheckService ignores dev-preview prereleases and reports upToDate', () async {
    final mockClient = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'tag_name': 'dev-preview',
          'prerelease': true,
          'draft': false,
          'assets': [],
        }),
        200,
      );
    });

    final service = UpdateCheckService(
      client: mockClient,
      currentVersion: '1.0.5',
      skipPrefsInit: true,
      skipPlatformChannel: true,
    );

    final found = await service.checkForUpdates(force: true);
    expect(found, isFalse);
    expect(service.status, UpdateCheckStatus.upToDate);
    expect(service.shouldShowBanner, isFalse);

    service.dispose();
  });
}
