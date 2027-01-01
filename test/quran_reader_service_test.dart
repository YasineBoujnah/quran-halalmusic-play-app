import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quran_app/core/theme/app_theme.dart';
import 'package:quran_app/models/quran_reader_models.dart';
import 'package:quran_app/screens/quran_reader_screen.dart';
import 'package:quran_app/services/quran_reader_service.dart';

import 'audio_player_service_test.dart';

http.Client _mockQuranComClient() {
  return MockClient((request) async {
    final path = request.url.path;
    if (path.contains('/verses/by_chapter/')) {
      return http.Response(
        jsonEncode({
          'verses': [
            {
              'verse_number': 1,
              'verse_key': '1:1',
              'words': [
                {
                  'position': 1,
                  'char_type_name': 'word',
                  'text_uthmani': 'بِسْمِ',
                  'translation': {'text': 'In the name'},
                  'transliteration': {'text': "bis'mi"},
                },
                {
                  'position': 2,
                  'char_type_name': 'word',
                  'text_uthmani': 'ٱللَّهِ',
                  'translation': {'text': 'of Allah'},
                  'transliteration': {'text': 'l-lahi'},
                },
                {
                  'position': 3,
                  'char_type_name': 'end',
                  'text_uthmani': '١',
                },
              ],
            },
            {
              'verse_number': 2,
              'verse_key': '1:2',
              'words': [
                {
                  'position': 1,
                  'char_type_name': 'word',
                  'text_uthmani': 'ٱلْحَمْدُ',
                  'translation': {'text': 'All praise'},
                  'transliteration': {'text': 'al-hamdu'},
                },
                {
                  'position': 2,
                  'char_type_name': 'word',
                  'text_uthmani': 'لِلَّهِ',
                  'translation': {'text': 'be to Allah'},
                  'transliteration': {'text': 'lillahi'},
                },
              ],
            },
          ],
          'pagination': {'next_page': null, 'total_pages': 1},
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }
    if (path.contains('/chapter_recitations/')) {
      return http.Response(
        jsonEncode({
          'audio_file': {
            'audio_url': 'https://example.com/1.mp3',
            'timestamps': [
              {
                'verse_key': '1:1',
                'timestamp_from': 100,
                'timestamp_to': 1500,
                'segments': [
                  [1, 100, 700],
                  [2, 750, 1450],
                ],
              },
              {
                'verse_key': '1:2',
                'timestamp_from': 1600,
                'timestamp_to': 3200,
                'segments': [
                  [1, 1600, 2300],
                  [2, 2350, 3150],
                ],
              },
            ],
          },
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }
    return http.Response('Not found', 404);
  });
}

void main() {
  setUp(QuranReaderService.clearMemoryCache);

  test('toArabicIndicNumber converts Western numerals to Arabic-Indic', () {
    expect(toArabicIndicNumber(1), '١');
    expect(toArabicIndicNumber(17), '١٧');
    expect(toArabicIndicNumber(286), '٢٨٦');
  });

  test(
    'QuranReaderService parses Quran.com v4 word segments and finds active words',
    () async {
      final service = QuranReaderService(
        httpClient: _mockQuranComClient(),
        skipPrefs: true,
      );
      final reciter = QuranReaderService.reciterById('yasser-dosari');
      final data = await service.loadSurah(surahNumber: 1, reciter: reciter);

      expect(data.isOfflineFallback, isFalse);
      expect(data.audioUrl, 'https://example.com/1.mp3');
      expect(data.verses.length, 2);
      expect(data.hasWordSegments, isTrue);

      // Word 1 of verse 1
      expect(
        data.findActivePosition(400),
        const SyncedPosition(verseNumber: 1, wordPosition: 1),
      );
      // Small gap between word 1 and word 2 retains word 1
      expect(
        data.findActivePosition(725),
        const SyncedPosition(verseNumber: 1, wordPosition: 1),
      );
      // Word 2 of verse 1
      expect(
        data.findActivePosition(900),
        const SyncedPosition(verseNumber: 1, wordPosition: 2),
      );
      // Word 2 of verse 2
      expect(
        data.findActivePosition(2600),
        const SyncedPosition(verseNumber: 2, wordPosition: 2),
      );

      // Seek offsets
      expect(data.startMsFor(1, wordPosition: 2), 750);
      expect(data.startMsFor(2, wordPosition: 1), 1600);
    },
  );

  test('QuranReaderService falls back cleanly to offline Al-Fatihah', () async {
    final failingClient = MockClient(
      (_) async => throw Exception('offline'),
    );
    final service = QuranReaderService(
      httpClient: failingClient,
      skipPrefs: true,
    );
    final data = await service.loadSurah(
      surahNumber: 1,
      reciter: QuranReaderService.reciters.first,
    );
    expect(data.isOfflineFallback, isTrue);
    expect(data.verses.length, 7);
    expect(data.timings.length, 7);
    expect(data.verses.first.words.first.textUthmani, 'بِسْمِ');
    expect(
      data.findActivePosition(3500),
      const SyncedPosition(verseNumber: 2, wordPosition: 1),
    );
  });

  test(
    'QuranReaderService persists and restores exact Surah, verse, scroll & audio bookmark',
    () async {
      final service = QuranReaderService(
        httpClient: _mockQuranComClient(),
        skipPrefs: true,
      );
      await service.saveBookmark(
        const ReaderBookmark(
          surahNumber: 2,
          reciterId: 'mishary-alafasy',
          verseNumber: 17,
          scrollOffset: 640.5,
          positionMs: 227800,
          fontSize: 30.0,
          syncOffsetMs: 100,
        ),
      );
      final restored = await service.loadBookmark();
      expect(restored.surahNumber, 2);
      expect(restored.reciterId, 'mishary-alafasy');
      expect(restored.verseNumber, 17);
      expect(restored.scrollOffset, 640.5);
      expect(restored.positionMs, 227800);
      expect(restored.fontSize, 30.0);
      expect(restored.syncOffsetMs, 100);
    },
  );

  testWidgets(
    'QuranReaderScreen highlights active words and lets user switch reciter',
    (WidgetTester tester) async {
      final service = QuranReaderService(
        httpClient: _mockQuranComClient(),
        skipPrefs: true,
      );
      final fakeBackend = FakeAudioBackend();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme(),
          home: QuranReaderScreen(
            initialSurahNumber: 1,
            initialReciterId: 'yasser-dosari',
            readerService: service,
            audioBackend: fakeBackend,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Surah text and default reciter bar visible
      expect(find.text('Al-Faatiha'), findsOneWidget);
      expect(find.text('بِسْمِ'), findsOneWidget);
      expect(find.text('ٱللَّهِ'), findsOneWidget);
      expect(find.text('Yasser ad-Dossari'), findsOneWidget);

      // Tap Play and emit audio position for word 2 -> no exceptions
      await tester.tap(find.byIcon(Icons.play_arrow_rounded).first);
      await tester.pump();
      fakeBackend.positionController.add(const Duration(milliseconds: 900));
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);

      // Long press a word -> inspect card appears with translation
      await tester.longPress(find.text('بِسْمِ'));
      await tester.pumpAndSettle();
      expect(find.text('In the name'), findsOneWidget);

      // Tap Reciter button -> open Choose Reciter sheet -> switch to Mishary
      await tester.tap(find.text('Yasser ad-Dossari'));
      await tester.pumpAndSettle();
      expect(find.text('Choose Reciter'), findsOneWidget);

      await tester.tap(find.text('Mishary Rashid Alafasy'));
      await tester.pumpAndSettle();
      expect(find.text('Mishary Rashid Alafasy'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await fakeBackend.dispose();
    },
  );
}
