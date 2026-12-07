import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/data/quran_catalog.dart';
import 'package:quran_app/models/audio_models.dart';
import 'package:quran_app/services/noor_ai_service.dart';

void main() {
  const ai = NoorAiService();
  final surahs = QuranCatalog.fallbackSurahs;

  group('NoorAiService', () {
    test('recommends Yasser Al-Dosari surahs when mentioned by name', () {
      final result = ai.recommend(
        prompt: 'Play relaxing Yasser Al-Dosari for sleep',
        surahs: surahs,
      );

      expect(result.playlist.tracks, isNotEmpty);
      expect(result.headline, contains('Yasser Al-Dosari'));
      expect(
        result.playlist.tracks.any(
          (t) => t.kind == AudioKind.quran && t.reciterId == 'yasser-dosari',
        ),
        isTrue,
      );
      expect(
        result.playlist.tracks.any((t) => t.surahNumber == 67),
        isTrue,
      );
    });

    test('filters to Halal Music only when requested', () {
      final result = ai.recommend(
        prompt: 'uplifting halal nasheed music for wedding',
        surahs: surahs,
      );

      expect(result.playlist.kind, AudioKind.halalMusic);
      expect(result.playlist.tracks, isNotEmpty);
      expect(
        result.playlist.tracks.every((t) => t.kind == AudioKind.halalMusic),
        isTrue,
      );
    });

    test('filters to Quran only when requested', () {
      final result = ai.recommend(
        prompt: 'quran only for anxiety and stress',
        surahs: surahs,
      );

      expect(result.playlist.kind, AudioKind.quran);
      expect(
        result.playlist.tracks.every((t) => t.kind == AudioKind.quran),
        isTrue,
      );
      expect(
        result.playlist.tracks.any((t) => t.surahNumber == 93 || t.surahNumber == 94),
        isTrue,
      );
    });
  });
}
