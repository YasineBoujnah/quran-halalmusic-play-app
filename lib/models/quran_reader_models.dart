import 'package:flutter/foundation.dart';

/// A Quran reciter configured for synchronized Read & Listen playback.
@immutable
class ReaderReciter {
  const ReaderReciter({
    required this.id,
    required this.quranComId,
    required this.name,
    required this.arabicName,
    required this.style,
    required this.imageAsset,
    this.supportsWordSync = true,
  });

  /// Matches [Reciter.id] in `QuranCatalog.famousReciters` when applicable.
  final String id;

  /// Recitation ID on `api.quran.com/api/v4/chapter_recitations/{id}/{surah}`.
  final int quranComId;
  final String name;
  final String arabicName;
  final String style;
  final String imageAsset;
  final bool supportsWordSync;
}

/// A single Uthmani word (or verse-end marker) inside a Quran verse.
@immutable
class QuranWord {
  const QuranWord({
    required this.position,
    required this.textUthmani,
    required this.verseNumber,
    required this.verseKey,
    this.isEndMarker = false,
    this.translation = '',
    this.transliteration = '',
  });

  /// 1-indexed word position matching Quran.com `segments` indices.
  final int position;
  final String textUthmani;
  final int verseNumber;
  final String verseKey;
  final bool isEndMarker;
  final String translation;
  final String transliteration;
}

/// A single Quran verse broken into Uthmani words for word-by-word highlight.
@immutable
class QuranVerse {
  const QuranVerse({
    required this.verseNumber,
    required this.verseKey,
    required this.words,
  });

  final int verseNumber;
  final String verseKey;
  final List<QuranWord> words;

  String get fullText => words
      .where((w) => !w.isEndMarker)
      .map((w) => w.textUthmani)
      .join(' ');
}

/// Millisecond timing window for a single word within a verse.
@immutable
class WordSegment {
  const WordSegment({
    required this.wordPosition,
    required this.startMs,
    required this.endMs,
  });

  final int wordPosition;
  final int startMs;
  final int endMs;
}

/// Audio timing range for a verse plus optional word-level timing segments.
@immutable
class VerseTiming {
  const VerseTiming({
    required this.verseNumber,
    required this.verseKey,
    required this.startMs,
    required this.endMs,
    this.segments = const [],
  });

  final int verseNumber;
  final String verseKey;
  final int startMs;
  final int endMs;
  final List<WordSegment> segments;
}

/// Active highlighted verse and (when available) active word position.
@immutable
class SyncedPosition {
  const SyncedPosition({
    required this.verseNumber,
    this.wordPosition,
  });

  final int verseNumber;
  final int? wordPosition;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SyncedPosition &&
          other.verseNumber == verseNumber &&
          other.wordPosition == wordPosition;

  @override
  int get hashCode => Object.hash(verseNumber, wordPosition);
}

/// Complete synchronized Surah payload combining Uthmani words and reciter timings.
@immutable
class SyncedSurahData {
  const SyncedSurahData({
    required this.surahNumber,
    required this.reciter,
    required this.audioUrl,
    required this.verses,
    required this.timings,
    this.isOfflineFallback = false,
  });

  final int surahNumber;
  final ReaderReciter reciter;
  final String audioUrl;
  final List<QuranVerse> verses;
  final List<VerseTiming> timings;
  final bool isOfflineFallback;

  bool get hasWordSegments => timings.any((t) => t.segments.isNotEmpty);

  /// Finds the active verse and word for a playback timestamp in milliseconds.
  /// Uses binary search over sorted verse timings for O(log n) lookup per tick.
  SyncedPosition? findActivePosition(int positionMs) {
    if (timings.isEmpty || positionMs < 0) return null;

    var low = 0;
    var high = timings.length - 1;
    VerseTiming? matched;

    while (low <= high) {
      final mid = (low + high) >> 1;
      final t = timings[mid];
      if (positionMs < t.startMs) {
        high = mid - 1;
      } else if (positionMs > t.endMs) {
        low = mid + 1;
      } else {
        matched = t;
        break;
      }
    }

    // Handle tiny silence gaps between verses by holding the verse just recited
    // if within 450ms, or previewing the imminent verse if within 150ms.
    if (matched == null) {
      if (high >= 0 && positionMs - timings[high].endMs <= 450) {
        matched = timings[high];
      } else if (low < timings.length &&
          timings[low].startMs - positionMs <= 150) {
        matched = timings[low];
      } else {
        return null;
      }
    }

    final segments = matched.segments;
    if (segments.isEmpty) {
      return SyncedPosition(verseNumber: matched.verseNumber);
    }

    WordSegment? activeSeg;
    WordSegment? lastPassed;
    for (final seg in segments) {
      if (positionMs >= seg.startMs && positionMs <= seg.endMs) {
        activeSeg = seg;
        break;
      }
      if (seg.startMs <= positionMs) {
        lastPassed = seg;
      }
    }
    final chosen = activeSeg ?? lastPassed ?? segments.first;
    return SyncedPosition(
      verseNumber: matched.verseNumber,
      wordPosition: chosen.wordPosition,
    );
  }

  /// Returns the audio start offset (ms) for a specific verse and optional word.
  int? startMsFor(int verseNumber, {int? wordPosition}) {
    VerseTiming? timing;
    for (final t in timings) {
      if (t.verseNumber == verseNumber) {
        timing = t;
        break;
      }
    }
    if (timing == null) return null;
    if (wordPosition != null && timing.segments.isNotEmpty) {
      for (final seg in timing.segments) {
        if (seg.wordPosition == wordPosition) {
          return seg.startMs;
        }
      }
    }
    return timing.startMs;
  }
}

/// Converts Western digits into traditional Arabic-Indic Mushaf numerals (`١٢٣`).
String toArabicIndicNumber(int value) {
  const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  final raw = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    final code = raw.codeUnitAt(i) - 48;
    if (code >= 0 && code <= 9) {
      buffer.write(digits[code]);
    } else {
      buffer.write(raw[i]);
    }
  }
  return buffer.toString();
}
