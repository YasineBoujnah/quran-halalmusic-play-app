import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:quran_app/core/l10n/app_strings.dart';
import 'package:quran_app/core/theme/app_theme.dart';
import 'package:quran_app/services/qibla_compass_service.dart';
import 'package:quran_app/services/settings_service.dart';
import 'package:quran_app/widgets/qibla_compass_card.dart';

void main() {
  group('QiblaCompassService math', () {
    test('calculates accurate Qibla bearings for Moknine, Tunis, New York, and Tokyo', () {
      // Moknine, Tunisia (~112°)
      final moknine = calculateQiblaBearing(35.6297, 10.9008);
      expect(moknine, inInclusiveRange(110.0, 114.5));

      // Tunis, Tunisia (~112.7°)
      final tunis = calculateQiblaBearing(36.8065, 10.1815);
      expect(tunis, inInclusiveRange(111.0, 114.5));

      // New York, USA (~58.5°)
      final newYork = calculateQiblaBearing(40.7128, -74.0060);
      expect(newYork, inInclusiveRange(57.0, 60.0));

      // Tokyo, Japan (~293.0°)
      final tokyo = calculateQiblaBearing(35.6762, 139.6503);
      expect(tokyo, inInclusiveRange(292.0, 294.5));
    });

    test('calculates accurate distance to Makkah', () {
      final atKaaba = distanceToMakkahKm(
        QiblaCompassService.kaabaLatitude,
        QiblaCompassService.kaabaLongitude,
      );
      expect(atKaaba, closeTo(0.0, 0.01));

      final fromTunis = distanceToMakkahKm(36.8065, 10.1815);
      expect(fromTunis, inInclusiveRange(3150.0, 3450.0));
    });

    test('angularDifference wraps cleanly across 0°/360° boundary', () {
      expect(angularDifference(350.0, 10.0), closeTo(20.0, 1e-6));
      expect(angularDifference(10.0, 350.0), closeTo(-20.0, 1e-6));
      expect(angularDifference(112.5, 112.5), closeTo(0.0, 1e-6));
      expect(angularDifference(359.0, 2.0), closeTo(3.0, 1e-6));
      expect(angularDifference(2.0, 359.0), closeTo(-3.0, 1e-6));
      expect(angularDifference(0.0, 180.0).abs(), closeTo(180.0, 1e-6));
    });
  });

  group('QiblaCompassCard widget', () {
    testWidgets('shows static calibration hint, unaligned guidance, and aligned emerald badge', (tester) async {
      final controller = StreamController<double>.broadcast();
      addTearDown(controller.close);

      final settings = SettingsService(skipPrefsInit: true);
      await settings.init();

      await tester.pumpWidget(
        ChangeNotifierProvider<SettingsService>.value(
          value: settings,
          child: MaterialApp(
            theme: AppTheme.darkTheme(),
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: QiblaCompassCard(
                  latitude: 36.8065,
                  longitude: 10.1815,
                  cityName: 'Tunis',
                  headingStreamOverride: controller.stream,
                ),
              ),
            ),
          ),
        ),
      );

      // Static state before any live sensor heading arrives
      expect(find.text('Qibla Compass'), findsOneWidget);
      expect(find.textContaining('Move phone in a figure-8 to calibrate'), findsOneWidget);
      expect(find.textContaining('113° ESE'), findsWidgets);
      expect(find.text('Facing Qibla!'), findsNothing);

      // Emit unaligned heading (40° vs ~112.7° Qibla -> turn right)
      controller.add(40.0);
      await tester.pumpAndSettle();
      expect(find.text('Facing Qibla!'), findsNothing);
      expect(find.textContaining('Right'), findsOneWidget);

      // Emit aligned heading within ±5° (112.5° vs ~112.7°)
      controller.add(112.5);
      await tester.pumpAndSettle();
      expect(find.text('Facing Qibla!'), findsOneWidget);
      expect(find.text('Aligned with the Kaaba in Makkah'), findsOneWidget);

      // Verify Arabic localization renders cleanly in RTL
      await settings.setLanguage(AppLanguage.ar);
      await tester.pumpAndSettle();
      expect(find.text('اتجاه القبلة'), findsOneWidget);
      expect(find.text('أنت باتجاه القبلة!'), findsOneWidget);
    });
  });
}
