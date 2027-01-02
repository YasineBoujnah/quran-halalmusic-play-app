import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../models/audio_models.dart';
import '../services/audio_player_service.dart';
import '../services/catalog_provider.dart';
import '../services/download_access_service.dart';
import '../services/download_service.dart';
import '../services/settings_service.dart';
import '../services/storage_service.dart';
import '../widgets/glass_surface.dart';
import 'subscription_screen.dart';

/// Frosted-glass Custom Mix & Offline Pack Builder (`ميكس أوفلاين`).
/// Lets users combine Halal gym/sleep/motivation vocals with Quran Surahs,
/// save custom mixes to [StorageService], play them, and download them offline.
class CustomMixBuilderScreen extends StatefulWidget {
  const CustomMixBuilderScreen({super.key});

  @override
  State<CustomMixBuilderScreen> createState() => _CustomMixBuilderScreenState();
}

enum _PickerTab { halal, quran }

class _CustomMixBuilderScreenState extends State<CustomMixBuilderScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  _PickerTab _pickerTab = _PickerTab.halal;
  String _halalMoodFilter = 'all';
  String _searchQuery = '';
  String? _selectedReciterId;
  bool _saving = false;

  final List<AudioTrack> _selectedTracks = [];
  final Set<String> _selectedIds = {};

  static const _presetNamesEn = [
    'Gym Offline Pack',
    'Sleep & Sakina Pack',
    'Flight Quran Pack',
    'Daily Focus Mix',
  ];

  static const _presetNamesAr = [
    'حزمة النادي أوفلاين',
    'حزمة النوم والسكينة',
    'حزمة قرآن السفر',
    'ميكس التركيز اليومي',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _toggleTrack(AudioTrack track) {
    setState(() {
      if (_selectedIds.contains(track.id)) {
        _selectedIds.remove(track.id);
        _selectedTracks.removeWhere((t) => t.id == track.id);
      } else {
        _selectedIds.add(track.id);
        _selectedTracks.add(track);
      }
    });
  }

  Future<UserCustomPlaylist?> _savePack({required bool downloadAfter}) async {
    final s = AppStrings.read(context);
    if (_selectedTracks.isEmpty || _saving) return null;

    setState(() => _saving = true);
    try {
      final storage = context.read<StorageService>();
      final downloads = context.read<DownloadService>();
      final access = context.read<DownloadAccessService>();

      final rawName = _nameController.text.trim();
      final packName = rawName.isEmpty
          ? s.pick('My Custom Mix', 'ميكس مخصص')
          : rawName;
      final tracksToSave = List<AudioTrack>.from(_selectedTracks);

      final created = await storage.createPlaylist(packName);
      for (final track in tracksToSave) {
        await storage.addTrackToPlaylist(created.id, track.id);
      }

      if (!mounted) return created;

      if (downloadAfter) {
        if (!access.hasSubscription) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                s.pick(
                  'Saved "$packName". Subscribe to download offline.',
                  'تم حفظ "$packName". اشترك للتحميل دون إنترنت.',
                ),
              ),
            ),
          );
          await openDownloadSubscriptionPrompt(
            context,
            trackTitle: packName,
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                s.pick(
                  'Saved "$packName" • Downloading ${tracksToSave.length} tracks...',
                  'تم حفظ "$packName" • جارٍ تحميل ${tracksToSave.length} مقاطع...',
                ),
              ),
            ),
          );
          await downloads.downloadTracks(tracksToSave);
          if (mounted && downloads.lastError != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(downloads.lastError!)),
            );
          }
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              s.pick(
                'Saved "$packName" (${tracksToSave.length} tracks)',
                'تم حفظ "$packName" (${tracksToSave.length} مقاطع)',
              ),
            ),
          ),
        );
      }

      if (mounted) {
        setState(() {
          _nameController.clear();
          _selectedTracks.clear();
          _selectedIds.clear();
        });
      }
      return created;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _downloadExistingPack(
    UserCustomPlaylist userPl,
    List<AudioTrack> tracks,
  ) async {
    final s = AppStrings.read(context);
    final access = context.read<DownloadAccessService>();
    final downloads = context.read<DownloadService>();
    if (tracks.isEmpty) return;

    if (!access.hasSubscription) {
      await openDownloadSubscriptionPrompt(context, trackTitle: userPl.name);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          s.pick(
            'Downloading "${userPl.name}" (${tracks.length} tracks)...',
            'جارٍ تحميل "${userPl.name}" (${tracks.length} مقاطع)...',
          ),
        ),
      ),
    );
    await downloads.downloadTracks(tracks);
    if (mounted && downloads.lastError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(downloads.lastError!)),
      );
    }
  }

  void _playExistingPack(UserCustomPlaylist userPl, List<AudioTrack> tracks) {
    if (tracks.isEmpty) return;
    final player = context.read<AudioPlayerService>();
    final playlist = AudioPlaylist(
      id: userPl.id,
      title: userPl.name,
      subtitle: 'Custom Mix',
      description: 'Personal offline mix built with Sakinah.',
      kind: tracks.first.kind,
      accentHex: 0xFF0D9488,
      secondaryHex: 0xFF064E3B,
      badge: 'MIX',
      tracks: tracks,
      isCustom: true,
    );
    player.playPlaylist(playlist);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final p = AppTheme.palette(context);
    final catalog = context.watch<CatalogProvider>();
    final storage = context.watch<StorageService>();
    final downloads = context.watch<DownloadService>();
    final hasSub = context.select<DownloadAccessService, bool>(
      (a) => a.hasSubscription,
    );

    String? preferredReciter;
    try {
      preferredReciter = Provider.of<SettingsService>(
        context,
        listen: false,
      ).preferredReciterId;
    } on ProviderNotFoundException {
      preferredReciter = null;
    }

    final reciters = catalog.reciters.take(10).toList();
    final activeReciter = reciters.isEmpty
        ? null
        : reciters.firstWhere(
            (r) => r.id == (_selectedReciterId ?? preferredReciter),
            orElse: () => reciters.first,
          );

    final query = _searchQuery.trim().toLowerCase();

    final halalTracks = catalog.allHalalTracks.where((t) {
      if (_halalMoodFilter != 'all') {
        final hayTags = '${t.moodTags.join(' ')} ${t.title} ${t.subtitle}'
            .toLowerCase();
        final matchesMood = switch (_halalMoodFilter) {
          'gym' =>
            hayTags.contains('gym') ||
                hayTags.contains('workout') ||
                hayTags.contains('epic') ||
                hayTags.contains('power') ||
                hayTags.contains('energy') ||
                hayTags.contains('battle') ||
                hayTags.contains('arabic'),
          'sleep' =>
            hayTags.contains('sleep') ||
                hayTags.contains('calm') ||
                hayTags.contains('night') ||
                hayTags.contains('dhikr') ||
                hayTags.contains('peace') ||
                hayTags.contains('focus'),
          'motivation' =>
            hayTags.contains('motivation') ||
                hayTags.contains('uplift') ||
                hayTags.contains('inspire') ||
                hayTags.contains('joy') ||
                hayTags.contains('hope'),
          _ => true,
        };
        if (!matchesMood) return false;
      }
      if (query.isEmpty) return true;
      final hay = '${t.title} ${t.artist} ${t.subtitle} ${t.arabicTitle ?? ''}'
          .toLowerCase();
      return hay.contains(query);
    }).toList();

    final reciterTracks = activeReciter == null
        ? const <AudioTrack>[]
        : catalog.playlistForReciter(activeReciter).tracks;
    final filteredQuranTracks = reciterTracks.where((t) {
      if (query.isEmpty) return true;
      final hay =
          '${t.surahNumber ?? ''} ${t.title} ${t.subtitle} ${t.arabicTitle ?? ''}'
              .toLowerCase();
      return hay.contains(query);
    }).toList();

    final presetNames = s.isArabic ? _presetNamesAr : _presetNamesEn;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: p.background,
      body: GlassBackdrop(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 18, 6),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        Icons.arrow_back_rounded,
                        color: p.textPrimary,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.pick('Offline Mix Builder', 'ميكس أوفلاين'),
                            style: TextStyle(
                              color: p.textPrimary,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          Text(
                            s.pick(
                              'Combine Halal vocals & Quran Surahs',
                              'ادمج الأناشيد الهادفة مع سور القرآن الكريم',
                            ),
                            style: TextStyle(
                              color: p.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_selectedTracks.isNotEmpty)
                      TextButton(
                        onPressed: () => setState(() {
                          _selectedTracks.clear();
                          _selectedIds.clear();
                        }),
                        child: Text(
                          s.pick('Clear', 'مسح'),
                          style: TextStyle(
                            color: p.textMuted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              Expanded(
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  slivers: [
                    // Saved Packs section
                    if (storage.customPlaylists.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
                          child: Text(
                            s.pick('Saved Packs', 'الحزم المحفوظة'),
                            style: TextStyle(
                              color: p.textPrimary,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: 112,
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            itemCount: storage.customPlaylists.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 10),
                            itemBuilder: (_, idx) {
                              final userPl = storage.customPlaylists[idx];
                              final tracks = userPl.trackIds
                                  .map(catalog.resolveTrackById)
                                  .whereType<AudioTrack>()
                                  .toList();
                              final offlineCount = tracks
                                  .where((t) => downloads.isDownloaded(t.id))
                                  .length;
                              return SizedBox(
                                width: 250,
                                child: GlassCard(
                                  borderRadius: 18,
                                  blur: 0,
                                  fillColor: p.glassFill,
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              userPl.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: p.textPrimary,
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13.5,
                                              ),
                                            ),
                                          ),
                                          GestureDetector(
                                            onTap: () => storage
                                                .deletePlaylist(userPl.id),
                                            child: Icon(
                                              Icons.delete_outline_rounded,
                                              size: 18,
                                              color: p.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        s.pick(
                                          '${tracks.length} tracks • $offlineCount offline',
                                          '${tracks.length} مقاطع • $offlineCount محفوظ',
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: p.textSecondary,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                      const Spacer(),
                                      Row(
                                        children: [
                                          Flexible(
                                            child: AnimatedPressButton(
                                              haptic: true,
                                              onTap: tracks.isEmpty
                                                  ? null
                                                  : () => _playExistingPack(
                                                      userPl,
                                                      tracks,
                                                    ),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 6,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: p.emerald,
                                                  borderRadius:
                                                      BorderRadius.circular(14),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      Icons.play_arrow_rounded,
                                                      size: 15,
                                                      color: p.onAccent,
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Flexible(
                                                      child: Text(
                                                        s.pick('Play', 'تشغيل'),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          color: p.onAccent,
                                                          fontSize: 11.5,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: AnimatedPressButton(
                                              haptic: true,
                                              onTap: tracks.isEmpty
                                                  ? null
                                                  : () => _downloadExistingPack(
                                                      userPl,
                                                      tracks,
                                                    ),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 6,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: p.surfaceElevated,
                                                  borderRadius:
                                                      BorderRadius.circular(14),
                                                  border: Border.all(
                                                    color: hasSub
                                                        ? p.emerald.withValues(
                                                            alpha: 0.4,
                                                          )
                                                        : p.gold.withValues(
                                                            alpha: 0.4,
                                                          ),
                                                  ),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      Icons
                                                          .download_for_offline_outlined,
                                                      size: 14,
                                                      color: hasSub
                                                          ? p.emerald
                                                          : p.gold,
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Flexible(
                                                      child: Text(
                                                        s.pick(
                                                          'Download',
                                                          'تحميل',
                                                        ),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          color: p.textPrimary,
                                                          fontSize: 11.2,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],

                    // Pack Name & Preset Chips
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            GlassCard(
                              borderRadius: 16,
                              blur: 0,
                              fillColor: p.glassFill,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 2,
                              ),
                              child: TextField(
                                key: const Key('mix-name-field'),
                                controller: _nameController,
                                style: TextStyle(
                                  color: p.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                                decoration: InputDecoration(
                                  hintText: s.pick(
                                    'Pack name (e.g. Gym Offline Pack)',
                                    'اسم الحزمة (مثال: حزمة النادي أوفلاين)',
                                  ),
                                  hintStyle: TextStyle(
                                    color: p.textMuted,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w400,
                                  ),
                                  prefixIcon: Icon(
                                    Icons.queue_music_rounded,
                                    color: p.emerald,
                                    size: 20,
                                  ),
                                  border: InputBorder.none,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 32,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                physics: const BouncingScrollPhysics(),
                                itemCount: presetNames.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (_, idx) {
                                  final preset = presetNames[idx];
                                  return AnimatedPressButton(
                                    haptic: true,
                                    onTap: () => setState(() {
                                      _nameController.text = preset;
                                    }),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 11,
                                      ),
                                      decoration: BoxDecoration(
                                        color: p.glassFill,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: p.glassBorder,
                                        ),
                                      ),
                                      child: Center(
                                        child: Text(
                                          preset,
                                          style: TextStyle(
                                            color: p.textSecondary,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Dual Picker Tabs
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: p.glassFill,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: p.glassBorder),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: _SegmentPill(
                                      key: const Key('mix-tab-halal'),
                                      label: s.pick(
                                        'Halal Vocals',
                                        'أناشيد حلال',
                                      ),
                                      icon: Icons.graphic_eq_rounded,
                                      selected: _pickerTab == _PickerTab.halal,
                                      onTap: () => setState(
                                        () => _pickerTab = _PickerTab.halal,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: _SegmentPill(
                                      key: const Key('mix-tab-quran'),
                                      label: s.pick(
                                        'Quran Surahs',
                                        'سور القرآن',
                                      ),
                                      icon: Icons.menu_book_rounded,
                                      selected: _pickerTab == _PickerTab.quran,
                                      onTap: () => setState(
                                        () => _pickerTab = _PickerTab.quran,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Search bar inside active tab
                            GlassCard(
                              borderRadius: 15,
                              blur: 0,
                              fillColor: p.glassFill,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              child: TextField(
                                controller: _searchController,
                                onChanged: (val) =>
                                    setState(() => _searchQuery = val),
                                style: TextStyle(
                                  color: p.textPrimary,
                                  fontSize: 13.5,
                                ),
                                decoration: InputDecoration(
                                  hintText: _pickerTab == _PickerTab.halal
                                      ? s.pick(
                                          'Search Halal gym, sleep, vocals...',
                                          'ابحث في الأناشيد...',
                                        )
                                      : s.pick(
                                          'Search Surah name or number...',
                                          'ابحث عن اسم أو رقم السورة...',
                                        ),
                                  hintStyle: TextStyle(
                                    color: p.textMuted,
                                    fontSize: 13,
                                  ),
                                  prefixIcon: Icon(
                                    Icons.search_rounded,
                                    size: 19,
                                    color: p.textMuted,
                                  ),
                                  suffixIcon: _searchQuery.isEmpty
                                      ? null
                                      : IconButton(
                                          icon: Icon(
                                            Icons.close_rounded,
                                            size: 18,
                                            color: p.textMuted,
                                          ),
                                          onPressed: () {
                                            _searchController.clear();
                                            setState(() => _searchQuery = '');
                                          },
                                        ),
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 11,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 9),

                            if (_pickerTab == _PickerTab.halal)
                              SizedBox(
                                height: 32,
                                child: ListView(
                                  scrollDirection: Axis.horizontal,
                                  physics: const BouncingScrollPhysics(),
                                  children: [
                                    for (final item in [
                                      ('all', s.pick('All', 'الكل')),
                                      ('gym', s.pick('Gym', 'نادي')),
                                      ('sleep', s.pick('Sleep', 'نوم')),
                                      (
                                        'motivation',
                                        s.pick('Motivation', 'تحفيز'),
                                      ),
                                    ]) ...[
                                      _FilterChipPill(
                                        label: item.$2,
                                        selected: _halalMoodFilter == item.$1,
                                        onTap: () => setState(
                                          () => _halalMoodFilter = item.$1,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                    ],
                                  ],
                                ),
                              )
                            else
                              SizedBox(
                                height: 32,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  physics: const BouncingScrollPhysics(),
                                  itemCount: reciters.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(width: 8),
                                  itemBuilder: (_, idx) {
                                    final r = reciters[idx];
                                    return _FilterChipPill(
                                      label: r.name,
                                      selected: activeReciter?.id == r.id,
                                      onTap: () => setState(
                                        () => _selectedReciterId = r.id,
                                      ),
                                    );
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),

                    // Track Multi-Select List
                    if (_pickerTab == _PickerTab.halal)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(18, 4, 18, 120),
                        sliver: halalTracks.isEmpty
                            ? SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 32,
                                  ),
                                  child: Center(
                                    child: Text(
                                      s.pick(
                                        'No matching Halal tracks',
                                        'لا توجد أناشيد مطابقة',
                                      ),
                                      style: TextStyle(color: p.textMuted),
                                    ),
                                  ),
                                ),
                              )
                            : SliverList.separated(
                                itemCount: halalTracks.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (_, idx) {
                                  final track = halalTracks[idx];
                                  return _SelectableTrackCard(
                                    track: track,
                                    selected: _selectedIds.contains(track.id),
                                    isOffline: downloads.isDownloaded(track.id),
                                    onTap: () => _toggleTrack(track),
                                  );
                                },
                              ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(18, 4, 18, 120),
                        sliver: filteredQuranTracks.isEmpty
                            ? SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 32,
                                  ),
                                  child: Center(
                                    child: Text(
                                      s.pick(
                                        'No matching Surahs',
                                        'لا توجد سور مطابقة',
                                      ),
                                      style: TextStyle(color: p.textMuted),
                                    ),
                                  ),
                                ),
                              )
                            : SliverList.separated(
                                itemCount: filteredQuranTracks.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (_, idx) {
                                  final track = filteredQuranTracks[idx];
                                  return _SelectableTrackCard(
                                    track: track,
                                    selected: _selectedIds.contains(track.id),
                                    isOffline: downloads.isDownloaded(track.id),
                                    onTap: () => _toggleTrack(track),
                                  );
                                },
                              ),
                      ),
                  ],
                ),
              ),

              // Sticky Bottom Glass Action Bar
              RepaintBoundary(
                child: GlassCard(
                  borderRadius: 0,
                  blur: 10,
                  padding: EdgeInsets.fromLTRB(
                    18,
                    12,
                    18,
                    bottomInset > 0 ? bottomInset : 12,
                  ),
                  borderColor: p.glassBorder,
                  child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.library_add_check_rounded,
                          size: 18,
                          color: _selectedTracks.isEmpty
                              ? p.textMuted
                              : p.emerald,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            s.pick(
                              '${_selectedTracks.length} tracks selected',
                              'تم اختيار ${_selectedTracks.length} مقاطع',
                            ),
                            style: TextStyle(
                              color: p.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('mix-save-btn'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: p.textPrimary,
                              side: BorderSide(color: p.glassBorder),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                            onPressed: _selectedTracks.isEmpty || _saving
                                ? null
                                : () => _savePack(downloadAfter: false),
                            icon: const Icon(Icons.save_outlined, size: 18),
                            label: Text(
                              s.pick('Save Mix', 'حفظ الميكس'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: FilledButton.icon(
                            key: const Key('mix-save-download-btn'),
                            style: FilledButton.styleFrom(
                              backgroundColor: p.emerald,
                              foregroundColor: p.onAccent,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                            onPressed: _selectedTracks.isEmpty || _saving
                                ? null
                                : () => _savePack(downloadAfter: true),
                            icon: _saving
                                ? SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: p.onAccent,
                                    ),
                                  )
                                : const Icon(
                                    Icons.download_for_offline_rounded,
                                    size: 18,
                                  ),
                            label: Text(
                              s.pick(
                                'Save & Download Offline',
                                'حفظ وتحميل أوفلاين',
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SegmentPill extends StatelessWidget {
  const _SegmentPill({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    return AnimatedPressButton(
      haptic: true,
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppTheme.fastMotion,
        curve: AppTheme.smoothCurve,
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: selected ? p.emerald : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? p.onAccent : p.textSecondary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? p.onAccent : p.textPrimary,
                  fontSize: 12.8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    return AnimatedPressButton(
      haptic: true,
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppTheme.fastMotion,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? p.emerald.withValues(alpha: 0.18) : p.glassFill,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? p.emerald.withValues(alpha: 0.65)
                : p.glassBorder,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: selected ? p.emerald : p.textSecondary,
              fontSize: 11.8,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectableTrackCard extends StatelessWidget {
  const _SelectableTrackCard({
    required this.track,
    required this.selected,
    required this.isOffline,
    required this.onTap,
  });

  final AudioTrack track;
  final bool selected;
  final bool isOffline;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    return GlassCard(
      borderRadius: 16,
      blur: 0,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      borderColor: selected ? p.emerald.withValues(alpha: 0.72) : p.glassBorder,
      fillColor: selected
          ? p.emerald.withValues(alpha: p.isDark ? 0.14 : 0.10)
          : p.glassFill,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: track.accentColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              track.kind == AudioKind.quran
                  ? Icons.menu_book_rounded
                  : Icons.graphic_eq_rounded,
              size: 18,
              color: track.accentColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  track.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        track.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: p.textSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                    if (isOffline) ...[
                      const SizedBox(width: 6),
                      Icon(
                        Icons.offline_pin_rounded,
                        size: 13,
                        color: p.emerald,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          AnimatedContainer(
            duration: AppTheme.fastMotion,
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? p.emerald : Colors.transparent,
              border: Border.all(
                color: selected ? p.emerald : p.textMuted,
                width: 1.6,
              ),
            ),
            child: selected
                ? Icon(Icons.check_rounded, size: 15, color: p.onAccent)
                : null,
          ),
        ],
      ),
    );
  }
}
