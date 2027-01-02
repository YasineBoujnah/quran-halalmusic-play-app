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

/// Persisted reading & listening checkpoint so reopening Quran Read restores
/// the exact Surah, verse, scroll offset, reciter, playback speed, and audio position.
@immutable
class ReaderBookmark {
  const ReaderBookmark({
    required this.surahNumber,
    required this.reciterId,
    this.verseNumber = 1,
    this.scrollOffset = 0.0,
    this.positionMs = 0,
    this.fontSize = 27.0,
    this.syncOffsetMs = 75,
    this.playbackSpeed = 1.0,
  });

  final int surahNumber;
  final String reciterId;
  final int verseNumber;
  final double scrollOffset;
  final int positionMs;
  final double fontSize;

  /// Millisecond lead compensation for Android MediaPlayer / speaker latency.
  final int syncOffsetMs;

  /// Recitation playback rate (`0.75`, `1.0`, or `1.25`).
  final double playbackSpeed;

  ReaderBookmark copyWith({
    int? surahNumber,
    String? reciterId,
    int? verseNumber,
    double? scrollOffset,
    int? positionMs,
    double? fontSize,
    int? syncOffsetMs,
    double? playbackSpeed,
  }) {
    return ReaderBookmark(
      surahNumber: surahNumber ?? this.surahNumber,
      reciterId: reciterId ?? this.reciterId,
      verseNumber: verseNumber ?? this.verseNumber,
      scrollOffset: scrollOffset ?? this.scrollOffset,
      positionMs: positionMs ?? this.positionMs,
      fontSize: fontSize ?? this.fontSize,
      syncOffsetMs: syncOffsetMs ?? this.syncOffsetMs,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
    );
  }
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

    // Handle natural pauses between verses cleanly: preview imminent verse
    // within 140ms, or keep just-finished verse highlighted during short pause.
    if (matched == null) {
      if (low < timings.length && timings[low].startMs - positionMs <= 140) {
        matched = timings[low];
      } else if (high >= 0 && positionMs - timings[high].endMs <= 380) {
        matched = timings[high];
      } else {
        return null;
      }
    }

    final segments = matched.segments;
    if (segments.isEmpty) {
      return SyncedPosition(verseNumber: matched.verseNumber);
    }

    // Binary search word segments (sorted by startMs) for instant accuracy.
    WordSegment? activeSeg;
    WordSegment? lastPassed;
    for (final seg in segments) {
      if (positionMs >= seg.startMs && positionMs < seg.endMs) {
        activeSeg = seg;
        break;
      }
      if (seg.startMs <= positionMs) {
        lastPassed = seg;
      } else {
        break;
      }
    }
    final chosen = activeSeg ?? lastPassed ?? segments.first;
    return SyncedPosition(
      verseNumber: matched.verseNumber,
      wordPosition: chosen.wordPosition,
    );
  }

  /// Returns the timing window for a specific verse if available.
  VerseTiming? timingForVerse(int verseNumber) {
    for (final t in timings) {
      if (t.verseNumber == verseNumber) return t;
    }
    return null;
  }

  /// Returns the audio start offset (ms) for a specific verse and optional word.
  int? startMsFor(int verseNumber, {int? wordPosition}) {
    final timing = timingForVerse(verseNumber);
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

/// Supported Hifz Ayah repetition modes in Quran Read.
enum HifzLoopMode {
  off(repeatCount: 0, labelEn: 'Loop Off', shortLabel: 'Off', labelAr: 'بدون تكرار'),
  x3(repeatCount: 3, labelEn: 'Repeat 3×', shortLabel: '3×', labelAr: 'تكرار ٣×'),
  x5(repeatCount: 5, labelEn: 'Repeat 5×', shortLabel: '5×', labelAr: 'تكرار ٥×'),
  infinite(repeatCount: -1, labelEn: 'Loop ∞', shortLabel: '∞', labelAr: 'تكرار ∞');

  const HifzLoopMode({
    required this.repeatCount,
    required this.labelEn,
    required this.shortLabel,
    required this.labelAr,
  });

  final int repeatCount;
  final String labelEn;
  final String shortLabel;
  final String labelAr;

  bool get isActive => this != HifzLoopMode.off;

  HifzLoopMode next() => switch (this) {
    HifzLoopMode.off => HifzLoopMode.x3,
    HifzLoopMode.x3 => HifzLoopMode.x5,
    HifzLoopMode.x5 => HifzLoopMode.infinite,
    HifzLoopMode.infinite => HifzLoopMode.off,
  };
}

/// Result emitted by [HifzAyahLoopController.onPosition].
@immutable
class HifzLoopAction {
  const HifzLoopAction._({
    required this.shouldSeekBack,
    this.seekTargetMs,
    this.advancedToVerse,
  });

  static const none = HifzLoopAction._(shouldSeekBack: false);

  factory HifzLoopAction.repeatVerse(int startMs) => HifzLoopAction._(
    shouldSeekBack: true,
    seekTargetMs: startMs,
  );

  factory HifzLoopAction.advanceVerse(int nextVerse) => HifzLoopAction._(
    shouldSeekBack: false,
    advancedToVerse: nextVerse,
  );

  final bool shouldSeekBack;
  final int? seekTargetMs;
  final int? advancedToVerse;
}

/// Deterministic Hifz Ayah repetition state machine (`3× / 5× / ∞`).
class HifzAyahLoopController {
  HifzLoopMode _mode = HifzLoopMode.off;
  int? _lockedVerse;
  int _completedRepeats = 0;

  HifzLoopMode get mode => _mode;
  int? get lockedVerse => _lockedVerse;
  int get completedRepeats => _completedRepeats;

  void setMode(HifzLoopMode nextMode, {required int activeVerse}) {
    _mode = nextMode;
    _completedRepeats = 0;
    _lockedVerse = nextMode.isActive ? activeVerse : null;
  }

  void lockVerse(int verseNumber) {
    _lockedVerse = verseNumber;
    _completedRepeats = 0;
  }

  void reset() {
    _completedRepeats = 0;
    if (!_mode.isActive) {
      _lockedVerse = null;
    }
  }

  /// Evaluates the current audio timestamp against the locked Ayah's end boundary.
  HifzLoopAction onPosition(int positionMs, SyncedSurahData data) {
    if (!_mode.isActive) return HifzLoopAction.none;
    final verseNum = _lockedVerse;
    if (verseNum == null) return HifzLoopAction.none;
    final timing = data.timingForVerse(verseNum);
    if (timing == null || timing.endMs <= timing.startMs) {
      return HifzLoopAction.none;
    }

    // Trigger slightly before boundary so the next verse's opening syllable doesn't bleed in.
    final triggerBoundary = timing.endMs - 65;
    if (positionMs < triggerBoundary) return HifzLoopAction.none;

    if (_mode == HifzLoopMode.infinite) {
      _completedRepeats += 1;
      return HifzLoopAction.repeatVerse(timing.startMs);
    }

    final finishedPass = _completedRepeats + 1;
    if (finishedPass < _mode.repeatCount) {
      _completedRepeats = finishedPass;
      return HifzLoopAction.repeatVerse(timing.startMs);
    }

    // Completed all target repeats for this Ayah -> advance Hifz lock to next Ayah!
    _completedRepeats = 0;
    final nextVerse = verseNum + 1;
    if (nextVerse <= data.verses.length) {
      _lockedVerse = nextVerse;
      return HifzLoopAction.advanceVerse(nextVerse);
    }
    _mode = HifzLoopMode.off;
    _lockedVerse = null;
    return HifzLoopAction.none;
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
