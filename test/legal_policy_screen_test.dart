import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/config/legal_config.dart';
import 'package:quran_app/core/theme/app_theme.dart';
import 'package:quran_app/screens/legal_policy_screen.dart';

void main() {
  testWidgets('LegalPolicyScreen shows Privacy Policy and Terms sections', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme(),
        home: const LegalPolicyScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1. Information We Collect'), findsOneWidget);
    expect(find.text('2. Advertising (Google AdMob)'), findsOneWidget);

    await tester.tap(find.text('Terms & Billing'));
    await tester.pumpAndSettle();
    expect(find.text('1. Sakinah Plus Subscriptions'), findsOneWidget);
    expect(find.text('2. Auto-Renewal & Cancellation'), findsOneWidget);
  });

  test('LegalConfig exposes Sakinah brand and public GitHub Pages compliance URLs', () {
    expect(LegalConfig.appName, 'Sakinah');
    expect(
      LegalConfig.privacyPolicyUrl,
      'https://yasineboujnah.github.io/quran-halalmusic-play-app/privacy-policy.html',
    );
    expect(
      LegalConfig.deleteAccountUrl,
      'https://yasineboujnah.github.io/quran-halalmusic-play-app/delete-account.html',
    );
  });
}
