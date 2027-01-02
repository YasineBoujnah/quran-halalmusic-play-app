import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:quran_app/models/quran_reader_models.dart';
import 'package:quran_app/screens/quran_reader_screen.dart';
import 'package:quran_app/services/audio_player_service.dart';
import 'package:quran_app/services/catalog_provider.dart';
import 'package:quran_app/services/quran_reader_service.dart';
import 'package:quran_app/services/settings_service.dart';

class _FakeReaderAudioBackend implements AudioBackend {
  final _posCtrl = StreamController<Duration>.broadcast();
  final _durCtrl = StreamController<Duration>.broadcast();
  final _stateCtrl = StreamController<PlayerState>.broadcast();
  final _completeCtrl = StreamController<void>.broadcast();

  double lastRate = 1.0;
  Duration? lastSeek;

  @override
  Stream<Duration> get onPositionChanged => _posCtrl.stream;
  @override
  Stream<Duration> get onDurationChanged => _durCtrl.stream;
  @override
  Stream<PlayerState> get onPlayerStateChanged => _stateCtrl.stream;
  @override
  Stream<void> get onPlayerComplete => _completeCtrl.stream;

  @override
  Future<void> playUrl(String url) async {
    _stateCtrl.add(PlayerState.playing);
  }

  @override
  Future<void> playFile(String filePath) async {}

  @override
  Future<void> pause() async {
    _stateCtrl.add(PlayerState.paused);
  }

  @override
  Future<void> resume() async {
    _stateCtrl.add(PlayerState.playing);
  }

  @override
  Future<void> stop() async {
    _stateCtrl.add(PlayerState.stopped);
  }

  @override
  Future<void> seek(Duration position) async {
    lastSeek = position;
  }

  @override
  Future<void> setPlaybackRate(double rate) async {
    lastRate = rate;
  }

  @override
  Future<void> dispose() async {
    await _posCtrl.close();
    await _durCtrl.close();
    await _stateCtrl.close();
    await _completeCtrl.close();
  }
}

class _OfflineFatihahReaderService extends QuranReaderService {
  _OfflineFatihahReaderService() : super(skipPrefs: true);

  @override
  Future<SyncedSurahData> loadSurah({
    required int surahNumber,
    required ReaderReciter reciter,
  }) async {
    return QuranReaderService.offlineFatihahFallback(reciter);
  }
}

void main() {
  test('HifzAyahLoopController repeats an Ayah 3x, 5x, and infinitely with clean advance', () {
    final data = QuranReaderService.offlineFatihahFallback(
      QuranReaderService.reciters.first,
    );
    final controller = HifzAyahLoopController();
    final verse1Timing = data.timingForVerse(1)!;

    // 3x mode: repeats twice, then advances to Ayah 2 on the 3rd pass.
    controller.setMode(HifzLoopMode.x3, activeVerse: 1);
    final pass1 = controller.onPosition(verse1Timing.endMs - 30, data);
    expect(pass1.shouldSeekBack, isTrue);
    expect(pass1.seekTargetMs, verse1Timing.startMs);
    expect(controller.completedRepeats, 1);

    final pass2 = controller.onPosition(verse1Timing.endMs - 20, data);
    expect(pass2.shouldSeekBack, isTrue);
    expect(controller.completedRepeats, 2);

    final pass3 = controller.onPosition(verse1Timing.endMs - 10, data);
    expect(pass3.shouldSeekBack, isFalse);
    expect(pass3.advancedToVerse, 2);
    expect(controller.lockedVerse, 2);
    expect(controller.completedRepeats, 0);

    // Infinite mode keeps repeating the same Ayah indefinitely.
    controller.setMode(HifzLoopMode.infinite, activeVerse: 2);
    final v2Timing = data.timingForVerse(2)!;
    for (var i = 1; i <= 7; i++) {
      final act = controller.onPosition(v2Timing.endMs - 10, data);
      expect(act.shouldSeekBack, isTrue);
      expect(act.seekTargetMs, v2Timing.startMs);
      expect(controller.lockedVerse, 2);
    }
  });

  testWidgets(
    'QuranReaderScreen renders Quick Surah Mini-Jump, Speed (0.75x/1.0x/1.25x), and Hifz Loop (3x/5x/∞)',
    (tester) async {
      QuranReaderService.clearMemoryCache();
      final backend = _FakeReaderAudioBackend();
      final reader = _OfflineFatihahReaderService();
      final settings = SettingsService(skipPrefsInit: true);
      final catalog = CatalogProvider();
      await Future.wait([settings.init(), catalog.init()]);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<SettingsService>.value(value: settings),
            ChangeNotifierProvider<CatalogProvider>.value(value: catalog),
          ],
          child: MaterialApp(
            home: QuranReaderScreen(
              initialSurahNumber: 1,
              readerService: reader,
              audioBackend: backend,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Quick Surah Mini-Jump bar & Ayah quick-jump pill exist.
      expect(find.byKey(const Key('reader-mini-jump-bar')), findsOneWidget);
      expect(find.byKey(const Key('reader-jump-ayah-btn')), findsOneWidget);
      expect(find.byKey(const Key('reader-next-surah')), findsOneWidget);

      // Speed pill cycles 1.0x -> 1.25x -> 0.75x -> 1.0x and calls setPlaybackRate.
      final speedPill = find.byKey(const Key('reader-speed-pill'));
      expect(speedPill, findsOneWidget);
      expect(find.text('1.0x'), findsOneWidget);

      await tester.tap(speedPill);
      await tester.pump();
      expect(backend.lastRate, closeTo(1.25, 0.01));
      expect(find.text('1.25x'), findsOneWidget);

      await tester.tap(speedPill);
      await tester.pump();
      expect(backend.lastRate, closeTo(0.75, 0.01));
      expect(find.text('0.75x'), findsOneWidget);

      // Hifz Loop pill cycles Off -> 3x -> 5x -> ∞ -> Off.
      final loopPill = find.byKey(const Key('reader-hifz-loop-pill'));
      expect(loopPill, findsOneWidget);
      expect(find.text('Hifz: Off'), findsOneWidget);

      await tester.tap(loopPill);
      await tester.pump();
      expect(find.textContaining('1/3'), findsOneWidget);

      await tester.tap(loopPill);
      await tester.pump();
      expect(find.textContaining('1/5'), findsOneWidget);

      await tester.tap(loopPill);
      await tester.pump();
      expect(find.textContaining('∞'), findsOneWidget);

      await tester.tap(loopPill);
      await tester.pump();
      expect(find.text('Hifz: Off'), findsOneWidget);

      await backend.dispose();
      settings.dispose();
      catalog.dispose();
    },
  );
}
