import 'package:flutter/foundation.dart';

import '../data/halal_music_catalog.dart';
import '../data/quran_catalog.dart';
import '../models/audio_models.dart';

/// Manages Surah metadata, Quran reciters/playlists, and Halal Nasheed catalogs.
class CatalogProvider extends ChangeNotifier {
  CatalogProvider();

  List<SurahInfo> _surahs = QuranCatalog.fallbackSurahs;
  List<Reciter> _reciters = List<Reciter>.from(QuranCatalog.famousReciters);
  List<AudioPlaylist> _quranPlaylists = [];
  List<AudioPlaylist> _halalPlaylists = [];
  bool _loaded = false;
  bool _loadingMoreReciters = false;
  bool _fetchedMoreReciters = false;

  List<SurahInfo> get surahs => _surahs;
  List<Reciter> get reciters => _reciters;
  List<AudioPlaylist> get quranPlaylists => _quranPlaylists;
  List<AudioPlaylist> get halalPlaylists => _halalPlaylists;
  List<AudioTrack> get allHalalTracks => HalalMusicCatalog.tracks;
  bool get loaded => _loaded;
  bool get loadingMoreReciters => _loadingMoreReciters;
  bool get fetchedMoreReciters => _fetchedMoreReciters;

  Future<void> init() async {
    if (_loaded) return;
    _surahs = await QuranCatalog.loadSurahs();
    _quranPlaylists = QuranCatalog.buildCuratedQuranPlaylists(_surahs);
    _halalPlaylists = HalalMusicCatalog.buildPlaylists();
    _loaded = true;
    notifyListeners();
  }

  /// Synchronizes additional reciters from MP3Quran v3 API on demand.
  Future<void> loadMoreOnlineReciters() async {
    if (_loadingMoreReciters || _fetchedMoreReciters) return;
    _loadingMoreReciters = true;
    notifyListeners();

    final extras = await QuranCatalog.fetchAdditionalReciters();
    if (extras.isNotEmpty) {
      _reciters = [...QuranCatalog.famousReciters, ...extras];
      _fetchedMoreReciters = true;
    }
    _loadingMoreReciters = false;
    notifyListeners();
  }

  List<AudioTrack> tracksForReciter(Reciter reciter) {
    return QuranCatalog.buildReciterTracks(reciter, _surahs);
  }

  /// Builds an [AudioPlaylist] representation for a reciter's full Surah library.
  AudioPlaylist playlistForReciter(Reciter reciter) {
    return AudioPlaylist(
      id: 'reciter-${reciter.id}',
      title: reciter.name,
      subtitle: reciter.arabicName.isNotEmpty
          ? '${reciter.arabicName} • ${reciter.style}'
          : reciter.style,
      description: '${reciter.tagline} (${reciter.country}).',
      kind: AudioKind.quran,
      accentHex: reciter.accentHex,
      secondaryHex: 0xFF0A1F17,
      badge: 'QURAN RECITER',
      imageAsset: reciter.imageAsset ?? 'assets/images/quran_cover.jpg',
      tracks: tracksForReciter(reciter),
    );
  }

  /// Resolves any track ID (`halal:...` or `quran:<reciterId>:<surahNum>`) back into an [AudioTrack].
  AudioTrack? resolveTrackById(String id) {
    if (id.startsWith('halal:')) {
      for (final t in HalalMusicCatalog.tracks) {
        if (t.id == id) return t;
      }
      return null;
    }
    if (id.startsWith('quran:')) {
      final parts = id.split(':');
      if (parts.length == 3) {
        final reciterId = parts[1];
        final surahNum = int.tryParse(parts[2]);
        if (surahNum == null) return null;
        final reciter = _reciters.firstWhere(
          (r) => r.id == reciterId,
          orElse: () => QuranCatalog.famousReciters.first,
        );
        final surah = _surahs.firstWhere(
          (s) => s.number == surahNum,
          orElse: () => _surahs.first,
        );
        return AudioTrack(
          id: id,
          title: '${surah.number}. Surah ${surah.englishName}',
          subtitle: '${surah.meaning} • ${surah.ayahCount} Ayahs',
          arabicTitle: surah.arabicName,
          artist: reciter.name,
          kind: AudioKind.quran,
          streamUrl: reciter.surahStreamUrl(surah.number),
          accentHex: reciter.accentHex,
          surahNumber: surah.number,
          reciterId: reciter.id,
          moodTags: QuranCatalog.tagsForSurah(surah.number),
          imageAsset: reciter.imageAsset ?? 'assets/images/quran_cover.jpg',
        );
      }
    }
    return null;
  }

  /// Searches across Surahs (via featured reciter), curated tracks, reciters, and Halal Nasheeds.
  List<AudioTrack> searchTracks(
    String query, {
    String preferredReciterId = 'yasser-dosari',
  }) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];

    final results = <AudioTrack>[];

    // Matching Halal Music tracks
    for (final track in HalalMusicCatalog.tracks) {
      final hay =
          '${track.title} ${track.artist} ${track.subtitle} ${track.arabicTitle ?? ''} ${track.moodTags.join(' ')}'
              .toLowerCase();
      if (hay.contains(q)) {
        results.add(track);
      }
    }

    // Matching Surahs (rendered with matched reciter or Yasser Al-Dosari by default)
    final matchedReciter = _reciters.firstWhere(
      (r) =>
          r.name.toLowerCase().contains(q) ||
          r.arabicName.toLowerCase().contains(q),
      orElse: () => _reciters.firstWhere(
        (r) => r.id == preferredReciterId,
        orElse: () => QuranCatalog.famousReciters.first,
      ),
    );

    for (final surah in _surahs) {
      final hay =
          '${surah.number} ${surah.englishName} ${surah.meaning} ${surah.arabicName} ${QuranCatalog.tagsForSurah(surah.number).join(' ')}'
              .toLowerCase();
      if (hay.contains(q)) {
        results.add(
          AudioTrack(
            id: 'quran:${matchedReciter.id}:${surah.number}',
            title: '${surah.number}. Surah ${surah.englishName}',
            subtitle: '${surah.meaning} • ${surah.ayahCount} Ayahs',
            arabicTitle: surah.arabicName,
            artist: matchedReciter.name,
            kind: AudioKind.quran,
            streamUrl: matchedReciter.surahStreamUrl(surah.number),
            accentHex: matchedReciter.accentHex,
            surahNumber: surah.number,
            reciterId: matchedReciter.id,
            moodTags: QuranCatalog.tagsForSurah(surah.number),
            imageAsset:
                matchedReciter.imageAsset ?? 'assets/images/quran_cover.jpg',
          ),
        );
      }
    }

    return results.take(40).toList();
  }
}
