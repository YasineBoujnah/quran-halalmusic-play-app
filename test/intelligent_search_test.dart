import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/models/audio_models.dart';
import 'package:quran_app/services/catalog_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late CatalogProvider catalog;

  setUpAll(() async {
    catalog = CatalogProvider();
    await catalog.init();
  });

  group('Intelligent Multi-Entity Search Engine', () {
    test('normalizes Arabic diacritics, hamzas, and ta marbuta', () {
      final fatiha = catalog.searchIntelligent('الفاتحه');
      expect(fatiha.tracks, isNotEmpty);
      expect(fatiha.tracks.first.surahNumber, 1);

      final yasser = catalog.searchIntelligent('ياسر');
      expect(yasser.reciters, isNotEmpty);
      expect(yasser.reciters.first.id, 'yasser-dosari');

      final darbuna = catalog.searchIntelligent('دربنا');
      expect(darbuna.tracks, isNotEmpty);
      expect(darbuna.tracks.first.id, 'halal:darbuna-darbun-tawil');
    });

    test('matches transliteration variants and fuzzy typos', () {
      final fatiha = catalog.searchIntelligent('fatiha');
      expect(fatiha.tracks.any((t) => t.surahNumber == 1), isTrue);

      final alfatiha = catalog.searchIntelligent('alfatiha');
      expect(alfatiha.tracks.any((t) => t.surahNumber == 1), isTrue);

      final yaseen = catalog.searchIntelligent('yaseen');
      expect(yaseen.tracks.first.surahNumber, 36);

      final yasin = catalog.searchIntelligent('yasin');
      expect(yasin.tracks.first.surahNumber, 36);

      final dossary = catalog.searchIntelligent('dossary');
      expect(dossary.reciters.any((r) => r.id == 'yasser-dosari'), isTrue);

      final sudays = catalog.searchIntelligent('sudays');
      expect(sudays.reciters.any((r) => r.id == 'abdulrahman-sudais'), isTrue);

      final darbona = catalog.searchIntelligent('darbona');
      expect(
        darbona.tracks.any((t) => t.id == 'halal:darbuna-darbun-tawil'),
        isTrue,
      );

      final baqarah = catalog.searchIntelligent('baqarah');
      expect(baqarah.tracks.any((t) => t.surahNumber == 2), isTrue);

      final mishari = catalog.searchIntelligent('mishari');
      expect(mishari.reciters.any((r) => r.id == 'mishary-alafasy'), isTrue);

      final ramatun = catalog.searchIntelligent('ramatun');
      expect(
        ramatun.tracks.any((t) => t.id == 'halal:rahmatun-lil-alameen-vocal'),
        isTrue,
      );
    });

    test('looks up Surahs by exact number', () {
      final kahf = catalog.searchIntelligent('18');
      expect(kahf.tracks, isNotEmpty);
      expect(kahf.tracks.first.surahNumber, 18);

      final yasin = catalog.searchIntelligent('36');
      expect(yasin.tracks, isNotEmpty);
      expect(yasin.tracks.first.surahNumber, 36);

      final fatiha = catalog.searchIntelligent('1');
      expect(fatiha.tracks, isNotEmpty);
      expect(fatiha.tracks.first.surahNumber, 1);
    });

    test('detects intent synonyms and surfaces recommendations', () {
      final sleep = catalog.searchIntelligent('sleep');
      expect(sleep.intentLabel, 'Night & Sleep Recommendations');
      expect(sleep.tracks.any((t) => t.surahNumber == 67), isTrue);
      expect(
        sleep.playlists.any((p) => p.id == 'pl-night-sakina'),
        isTrue,
      );

      final friday = catalog.searchIntelligent('jumuah');
      expect(friday.intentLabel, isNotNull);
      expect(friday.tracks.any((t) => t.surahNumber == 18), isTrue);
      expect(
        friday.playlists.any((p) => p.id == 'pl-friday-kahf'),
        isTrue,
      );

      final wedding = catalog.searchIntelligent('wedding');
      expect(wedding.intentLabel, 'Halal Joy & Celebration');
      expect(
        wedding.playlists.any((p) => p.id == 'pl-halal-joy-wedding'),
        isTrue,
      );

      final epic = catalog.searchIntelligent('epic');
      expect(epic.intentLabel, 'Epic & Trending Halal Hits');
      expect(
        epic.tracks.any((t) => t.id == 'halal:darbuna-darbun-tawil'),
        isTrue,
      );
    });

    test('respects SearchScope filters strictly', () {
      final recitersOnly = catalog.searchIntelligent(
        'mishary',
        scope: SearchScope.reciters,
      );
      expect(recitersOnly.reciters, isNotEmpty);
      expect(recitersOnly.playlists, isEmpty);
      expect(recitersOnly.tracks, isEmpty);

      final halalOnly = catalog.searchIntelligent(
        'sleep',
        scope: SearchScope.halal,
      );
      expect(halalOnly.reciters, isEmpty);
      expect(halalOnly.playlists, isEmpty);
      expect(halalOnly.tracks, isNotEmpty);
      expect(
        halalOnly.tracks.every((t) => t.kind == AudioKind.halalMusic),
        isTrue,
      );

      final playlistsOnly = catalog.searchIntelligent(
        'sleep',
        scope: SearchScope.playlists,
      );
      expect(playlistsOnly.reciters, isEmpty);
      expect(playlistsOnly.tracks, isEmpty);
      expect(playlistsOnly.playlists, isNotEmpty);

      final surahsOnly = catalog.searchIntelligent(
        'sleep',
        scope: SearchScope.surahs,
      );
      expect(surahsOnly.reciters, isEmpty);
      expect(surahsOnly.playlists, isEmpty);
      expect(surahsOnly.tracks, isNotEmpty);
      expect(
        surahsOnly.tracks.every((t) => t.kind == AudioKind.quran),
        isTrue,
      );
    });

    test('searchTracks delegates to intelligent search cleanly', () {
      final tracks = catalog.searchTracks('fatiha');
      expect(tracks, isNotEmpty);
      expect(tracks.first.surahNumber, 1);

      expect(catalog.searchTracks('   '), isEmpty);
    });
  });
}
