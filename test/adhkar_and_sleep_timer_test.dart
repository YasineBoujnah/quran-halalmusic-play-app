import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/theme/app_theme.dart';
import 'package:quran_app/data/adhkar_catalog.dart';
import 'package:quran_app/models/audio_models.dart';
import 'package:quran_app/screens/adhkar_tasbih_screen.dart';
import 'package:quran_app/services/audio_player_service.dart';
import 'package:quran_app/widgets/sleep_timer_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _VolumeRecordingBackend implements AudioBackend, AudioVolumeControl {
  final positionController = StreamController<Duration>.broadcast();
  final durationController = StreamController<Duration>.broadcast();
  final stateController = StreamController<PlayerState>.broadcast();
  final completeController = StreamController<void>.broadcast();

  final List<double> volumeHistory = [];
  bool paused = false;

  @override
  Stream<Duration> get onPositionChanged => positionController.stream;

  @override
  Stream<Duration> get onDurationChanged => durationController.stream;

  @override
  Stream<PlayerState> get onPlayerStateChanged => stateController.stream;

  @override
  Stream<void> get onPlayerComplete => completeController.stream;

  @override
  Future<void> playUrl(String url) async {
    paused = false;
    stateController.add(PlayerState.playing);
  }

  @override
  Future<void> playFile(String filePath) async {
    paused = false;
    stateController.add(PlayerState.playing);
  }

  @override
  Future<void> pause() async {
    paused = true;
    stateController.add(PlayerState.paused);
  }

  @override
  Future<void> resume() async {
    paused = false;
    stateController.add(PlayerState.playing);
  }

  @override
  Future<void> stop() async {
    stateController.add(PlayerState.stopped);
  }

  @override
  Future<void> seek(Duration position) async {}

  @override
  Future<void> setPlaybackRate(double rate) async {}

  @override
  Future<void> setVolume(double volume) async {
    volumeHistory.add(volume);
  }

  @override
  Future<void> dispose() async {
    await positionController.close();
    await durationController.close();
    await stateController.close();
    await completeController.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  const sampleTrack = AudioTrack(
    id: 'quran:yasser-dosari:1',
    title: '1. Surah Al-Faatiha',
    subtitle: 'The Opening • 7 Ayahs',
    artist: 'Yasser Al-Dosari',
    kind: AudioKind.quran,
    streamUrl: 'https://cdn.mp3quran.net/audio/yasser-dosari/r1/001.mp3',
    accentHex: 0xFF10B981,
  );

  group('AdhkarCatalog', () {
    test('contains authentic entries in all 3 categories and tasbih phrases', () {
      expect(AdhkarCatalog.forCategory(AdhkarCategory.morning), isNotEmpty);
      expect(AdhkarCatalog.forCategory(AdhkarCategory.evening), isNotEmpty);
      expect(AdhkarCatalog.forCategory(AdhkarCategory.sleep), isNotEmpty);
      expect(AdhkarCatalog.tasbihPhrases.length, greaterThanOrEqualTo(6));
      for (final item in AdhkarCatalog.items) {
        expect(item.id, isNotEmpty);
        expect(item.arabic, isNotEmpty);
        expect(item.targetCount, greaterThan(0));
      }
    });
  });

  group('AdhkarTasbihScreen', () {
    testWidgets('Adhkar tap increments toward completion and resets cleanly', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          darkTheme: AppTheme.darkTheme(),
          themeMode: ThemeMode.dark,
          home: const AdhkarTasbihScreen(initialTab: 0),
        ),
      );
      await tester.pumpAndSettle();

      // First morning item (Ayat al-Kursi) has target 1
      expect(find.text('0 / 1'), findsWidgets);
      await tester.tap(find.text('Surah Al-Baqarah 2:255'));
      await tester.pumpAndSettle();
      expect(find.text('1 / 1'), findsWidgets);

      // Reset category restores 0 / 1
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
      expect(find.text('1 / 1'), findsNothing);
    });

    testWidgets('Tasbih supports 33/99/infinity target modes, tapping and reset', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          darkTheme: AppTheme.darkTheme(),
          themeMode: ThemeMode.light,
          home: const AdhkarTasbihScreen(initialTab: 1),
        ),
      );
      await tester.pumpAndSettle();

      final orb = find.byKey(const Key('tasbih-orb-button'));
      await tester.ensureVisible(orb);
      await tester.tap(orb);
      await tester.tap(orb);
      await tester.pumpAndSettle();

      expect(
        tester.widget<Text>(find.byKey(const Key('tasbih-count-text'))).data,
        '2',
      );
      expect(find.text('of 33'), findsOneWidget);

      await tester.tap(find.text('99'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const Key('tasbih-count-text'))).data,
        '0',
      );
      expect(find.text('of 99'), findsOneWidget);

      await tester.tap(find.text('∞'));
      await tester.pumpAndSettle();
      expect(find.text('Tap to count'), findsOneWidget);

      await tester.ensureVisible(orb);
      await tester.tap(orb);
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const Key('tasbih-count-text'))).data,
        '1',
      );

      final resetBtn = find.byKey(const Key('tasbih-reset-button'));
      await tester.ensureVisible(resetBtn);
      await tester.tap(resetBtn);
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const Key('tasbih-count-text'))).data,
        '0',
      );
    });
  });

  group('Sleep timer & fade-out', () {
    testWidgets('ramps volume down during final 10s, pauses, and restores 1.0', (
      tester,
    ) async {
      final backend = _VolumeRecordingBackend();
      final player = AudioPlayerService(
        backend: backend,
        enableBackgroundService: false,
      );
      await player.playTrack(sampleTrack);

      player.setSleepTimer(const Duration(seconds: 12));
      expect(player.sleepRemaining, const Duration(seconds: 12));

      // First tick -> 11s left (no fade yet)
      await tester.pump(const Duration(seconds: 1));
      expect(backend.volumeHistory, isEmpty);

      // Next ticks -> 10s..1s fade down smoothly
      await tester.pump(const Duration(seconds: 10));
      expect(backend.volumeHistory, isNotEmpty);
      expect(backend.volumeHistory.first, closeTo(1.0, 0.01));
      expect(backend.volumeHistory.any((v) => v < 0.5), isTrue);

      // Final expiry pauses and restores volume to 1.0
      await tester.pump(const Duration(seconds: 1));
      expect(backend.paused, isTrue);
      expect(player.sleepRemaining, isNull);
      expect(backend.volumeHistory.last, 1.0);

      // Stop after current track
      await player.playTrack(sampleTrack);
      player.setSleepTimer(null, afterCurrentTrack: true);
      expect(player.stopAfterCurrent, isTrue);
      backend.completeController.add(null);
      await tester.pump();
      expect(player.stopAfterCurrent, isFalse);
      expect(player.isPlaying, isFalse);

      player.dispose();
    });

    testWidgets('showSleepTimerSheet applies 15m, End of Track, and Turn Off', (
      tester,
    ) async {
      final backend = _VolumeRecordingBackend();
      final player = AudioPlayerService(
        backend: backend,
        enableBackgroundService: false,
      );
      var callbackCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme(),
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => showSleepTimerSheet(
                  ctx,
                  player,
                  onStartedWithTimer: () => callbackCount++,
                ),
                child: const Text('Open Timer'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Timer'));
      await tester.pumpAndSettle();
      expect(find.text('15 min'), findsOneWidget);
      expect(find.text('30 min'), findsOneWidget);
      expect(find.text('45 min'), findsOneWidget);
      expect(find.text('End of Track'), findsOneWidget);

      await tester.tap(find.text('15 min'));
      await tester.pumpAndSettle();
      expect(player.sleepRemaining, isNotNull);
      expect(callbackCount, 1);

      await tester.tap(find.text('Open Timer'));
      await tester.pumpAndSettle();
      expect(find.text('Turn Off'), findsOneWidget);
      await tester.tap(find.text('End of Track'));
      await tester.pumpAndSettle();
      expect(player.stopAfterCurrent, isTrue);
      expect(callbackCount, 2);

      await tester.tap(find.text('Open Timer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Turn Off'));
      await tester.pumpAndSettle();
      expect(player.stopAfterCurrent, isFalse);
      expect(player.sleepRemaining, isNull);

      player.dispose();
    });
  });
}
