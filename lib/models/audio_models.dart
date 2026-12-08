import 'package:flutter/material.dart';

/// Distinguishes Holy Quran recitations from Halal Nasheeds / vocal audio.
enum AudioKind {
  quran,
  halalMusic;

  String get label => switch (this) {
        AudioKind.quran => 'Holy Quran',
        AudioKind.halalMusic => 'Halal Music',
      };
}

/// Metadata for a single Surah of the Holy Quran.
class SurahInfo {
  const SurahInfo({
    required this.number,
    required this.arabicName,
    required this.englishName,
    required this.meaning,
    required this.ayahCount,
    required this.revelationType,
  });

  final int number;
  final String arabicName;
  final String englishName;
  final String meaning;
  final int ayahCount;
  final String revelationType;

  String get paddedNumber => number.toString().padLeft(3, '0');

  factory SurahInfo.fromJson(Map<String, dynamic> json) {
    return SurahInfo(
      number: json['number'] as int,
      arabicName: (json['name'] as String?) ?? '',
      englishName: (json['englishName'] as String?) ?? '',
      meaning: (json['englishNameTranslation'] as String?) ?? '',
      ayahCount: (json['numberOfAyahs'] as int?) ?? 0,
      revelationType: (json['revelationType'] as String?) ?? 'Meccan',
    );
  }
}

/// Represents a Quran reciter with an MP3 server path and cover artwork.
class Reciter {
  const Reciter({
    required this.id,
    required this.name,
    required this.arabicName,
    required this.style,
    required this.country,
    required this.serverUrl,
    required this.surahTotal,
    required this.accentHex,
    required this.tagline,
    this.featured = false,
    this.availableSurahs,
    this.imageAsset,
  });

  final String id;
  final String name;
  final String arabicName;
  final String style;
  final String country;
  final String serverUrl;
  final int surahTotal;
  final int accentHex;
  final String tagline;
  final bool featured;
  final List<int>? availableSurahs;
  final String? imageAsset;

  Color get accentColor => Color(accentHex);

  /// Builds the direct MP3 URL for a given Surah number (1..114).
  String surahStreamUrl(int surahNumber) {
    final normalized = serverUrl.endsWith('/') ? serverUrl : '$serverUrl/';
    final padded = surahNumber.toString().padLeft(3, '0');
    return '$normalized$padded.mp3';
  }
}

/// Playable audio track (either a Quran Surah by a reciter or a Halal Nasheed).
class AudioTrack {
  const AudioTrack({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.artist,
    required this.kind,
    required this.streamUrl,
    required this.accentHex,
    this.arabicTitle,
    this.surahNumber,
    this.reciterId,
    this.durationSeconds = 0,
    this.moodTags = const [],
    this.isVocalOnly = true,
    this.imageAsset,
  });

  final String id;
  final String title;
  final String subtitle;
  final String artist;
  final AudioKind kind;
  final String streamUrl;
  final int accentHex;
  final String? arabicTitle;
  final int? surahNumber;
  final String? reciterId;
  final int durationSeconds;
  final List<String> moodTags;
  final bool isVocalOnly;
  final String? imageAsset;

  Color get accentColor => Color(accentHex);

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'artist': artist,
        'kind': kind.name,
        'streamUrl': streamUrl,
        'accentHex': accentHex,
        'arabicTitle': arabicTitle,
        'surahNumber': surahNumber,
        'reciterId': reciterId,
        'durationSeconds': durationSeconds,
        'moodTags': moodTags,
        'isVocalOnly': isVocalOnly,
        'imageAsset': imageAsset,
      };

  factory AudioTrack.fromJson(Map<String, dynamic> json) {
    return AudioTrack(
      id: json['id'] as String,
      title: json['title'] as String,
      subtitle: (json['subtitle'] as String?) ?? '',
      artist: json['artist'] as String,
      kind: AudioKind.values.firstWhere(
        (e) => e.name == json['kind'],
        orElse: () => AudioKind.quran,
      ),
      streamUrl: json['streamUrl'] as String,
      accentHex: (json['accentHex'] as int?) ?? 0xFF10B981,
      arabicTitle: json['arabicTitle'] as String?,
      surahNumber: json['surahNumber'] as int?,
      reciterId: json['reciterId'] as String?,
      durationSeconds: (json['durationSeconds'] as int?) ?? 0,
      moodTags: (json['moodTags'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      isVocalOnly: (json['isVocalOnly'] as bool?) ?? true,
      imageAsset: json['imageAsset'] as String?,
    );
  }
}

/// Curated or AI-generated playlist of Quran or Halal Music tracks.
class AudioPlaylist {
  const AudioPlaylist({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.kind,
    required this.accentHex,
    required this.secondaryHex,
    required this.badge,
    required this.tracks,
    this.isAiGenerated = false,
    this.isCustom = false,
    this.imageAsset,
  });

  final String id;
  final String title;
  final String subtitle;
  final String description;
  final AudioKind kind;
  final int accentHex;
  final int secondaryHex;
  final String badge;
  final List<AudioTrack> tracks;
  final bool isAiGenerated;
  final bool isCustom;
  final String? imageAsset;

  Color get accentColor => Color(accentHex);
  Color get secondaryColor => Color(secondaryHex);

  AudioPlaylist copyWith({
    String? title,
    String? subtitle,
    String? description,
    List<AudioTrack>? tracks,
    String? imageAsset,
  }) {
    return AudioPlaylist(
      id: id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      description: description ?? this.description,
      kind: kind,
      accentHex: accentHex,
      secondaryHex: secondaryHex,
      badge: badge,
      tracks: tracks ?? this.tracks,
      isAiGenerated: isAiGenerated,
      isCustom: isCustom,
      imageAsset: imageAsset ?? this.imageAsset,
    );
  }
}

/// Stored user custom playlist metadata referencing track IDs.
class UserCustomPlaylist {
  const UserCustomPlaylist({
    required this.id,
    required this.name,
    required this.trackIds,
  });

  final String id;
  final String name;
  final List<String> trackIds;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'trackIds': trackIds,
      };

  factory UserCustomPlaylist.fromJson(Map<String, dynamic> json) {
    return UserCustomPlaylist(
      id: json['id'] as String,
      name: json['name'] as String,
      trackIds: (json['trackIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }
}

/// Output from the Noor AI mood and intent recommender.
class AiRecommendationResult {
  const AiRecommendationResult({
    required this.query,
    required this.headline,
    required this.spiritualNote,
    required this.moodLabel,
    required this.playlist,
    required this.followUpChips,
  });

  final String query;
  final String headline;
  final String spiritualNote;
  final String moodLabel;
  final AudioPlaylist playlist;
  final List<String> followUpChips;
}

/// Optional authenticated user profile for cross-device library sync.
class UserAccount {
  const UserAccount({
    required this.id,
    required this.displayName,
    required this.email,
    required this.createdAtIso,
  });

  final String id;
  final String displayName;
  final String email;
  final String createdAtIso;

  Map<String, dynamic> toJson() => {
        'id': id,
        'displayName': displayName,
        'email': email,
        'createdAtIso': createdAtIso,
      };

  factory UserAccount.fromJson(Map<String, dynamic> json) {
    return UserAccount(
      id: json['id'] as String,
      displayName: (json['displayName'] as String?) ?? 'Muslim Listener',
      email: (json['email'] as String?) ?? '',
      createdAtIso: (json['createdAtIso'] as String?) ?? '',
    );
  }
}
