import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/theme/app_theme.dart';
import 'package:quran_app/data/daily_verses_catalog.dart';
import 'package:quran_app/widgets/daily_verse_card.dart';

void main() {
  group('DailyVersesCatalog', () {
    test('contains at least 20 authentic verses', () {
      expect(DailyVersesCatalog.verses.length, greaterThanOrEqualTo(20));
      for (final v in DailyVersesCatalog.verses) {
        expect(v.arabicText.trim(), isNotEmpty);
        expect(v.englishTranslation.trim(), isNotEmpty);
        expect(v.surahNumber, inInclusiveRange(1, 114));
      }
    });

    test('verseForDate is deterministic and verseAtOffset wraps cleanly', () {
      final date = DateTime(2027, 4, 15);
      final first = DailyVersesCatalog.verseForDate(date);
      final second = DailyVersesCatalog.verseForDate(date);
      expect(first.surahNumber, second.surahNumber);
      expect(first.ayahNumber, second.ayahNumber);

      final wrapped = DailyVersesCatalog.verseAtOffset(
        date,
        DailyVersesCatalog.verses.length,
      );
      expect(wrapped.surahNumber, first.surahNumber);
      expect(wrapped.ayahNumber, first.ayahNumber);

      final next = DailyVersesCatalog.verseAtOffset(date, 1);
      final prev = DailyVersesCatalog.verseAtOffset(date, -1);
      expect(next.arabicText, isNot(equals(prev.arabicText)));
    });
  });

  group('DailyVerseCard', () {
    testWidgets('renders verse, cycles on next tap, triggers Read Surah, and opens Share Poster', (
      tester,
    ) async {
      final fixedDate = DateTime(2027, 1, 1);
      final initial = DailyVersesCatalog.verseForDate(fixedDate);
      final next = DailyVersesCatalog.verseAtOffset(fixedDate, 1);
      int? readSurah;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: DailyVerseCard(
                referenceDate: fixedDate,
                onReadSurah: (surah) => readSurah = surah,
              ),
            ),
          ),
        ),
      );

      expect(find.text(initial.arabicText), findsOneWidget);
      expect(find.textContaining(initial.surahNameEn), findsOneWidget);

      await tester.tap(find.byKey(const Key('daily-verse-read')));
      await tester.pump();
      expect(readSurah, initial.surahNumber);

      await tester.tap(find.byKey(const Key('daily-verse-next')));
      await tester.pumpAndSettle();
      expect(find.text(next.arabicText), findsOneWidget);

      await tester.tap(find.byKey(const Key('daily-verse-share')));
      await tester.pumpAndSettle();

      expect(find.text('Share Verse Poster'), findsOneWidget);
      expect(find.text('Emerald Night'), findsOneWidget);
      expect(find.text('Gold Royal'), findsOneWidget);
      expect(find.text('Warm Parchment'), findsOneWidget);
      expect(find.text('sakinah-download.vercel.app'), findsOneWidget);

      await tester.tap(find.text('Gold Royal'));
      await tester.pump();
      await tester.tap(find.text('Warm Parchment'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });
}
