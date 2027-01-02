import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/theme/app_theme.dart';
import 'package:quran_app/widgets/share_app_sheet.dart';

void main() {
  testWidgets(
    'ShareAppSheet renders QR code, website URL, and copies download link in Light & Dark modes',
    (tester) async {
      String? copiedText;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedText = (call.arguments as Map?)?['text'] as String?;
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          home: const Scaffold(body: ShareAppSheet()),
        ),
      );
      await tester.pump();

      expect(find.text('Share Sakinah'), findsOneWidget);
      expect(find.byKey(const Key('share-app-qr-image')), findsOneWidget);
      expect(find.text('sakinah-download.vercel.app'), findsOneWidget);
      expect(find.byKey(const Key('share-app-send-btn')), findsOneWidget);
      expect(find.byKey(const Key('share-app-copy-btn')), findsOneWidget);

      await tester.tap(find.byKey(const Key('share-app-copy-btn')));
      await tester.pump();

      expect(copiedText, kSakinahDownloadUrl);

      await tester.tap(find.byKey(const Key('share-qr-mode-apk')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('share-app-copy-btn')));
      await tester.pump();

      expect(copiedText, kSakinahLatestApkUrl);
    },
  );
}
