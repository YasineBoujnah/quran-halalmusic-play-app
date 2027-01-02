import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../models/audio_models.dart';
import '../services/audio_player_service.dart';
import '../services/catalog_provider.dart';
import '../services/settings_service.dart';
import '../widgets/glass_surface.dart';
import '../widgets/mini_player.dart';
import 'playlist_detail_screen.dart';
import 'quran_reader_screen.dart';

/// Dedicated Quran Reciters gallery with a vertical scrolling 3-per-row grid.
class QuranRecitersScreen extends StatefulWidget {
  const QuranRecitersScreen({super.key});

  @override
  State<QuranRecitersScreen> createState() => _QuranRecitersScreenState();
}

enum _ReciterFilter { all, featured }

class _QuranRecitersScreenState extends State<QuranRecitersScreen> {
  final TextEditingController _searchController = TextEditingController();
  _ReciterFilter _filter = _ReciterFilter.all;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  AudioPlaylist? _playlistForReciter(
    CatalogProvider catalog,
    Reciter reciter,
  ) {
    final byId = catalog.quranPlaylists.where(
      (pl) => pl.id == 'pl-reciter-${reciter.id}' || pl.id.contains(reciter.id),
    );
    if (byId.isNotEmpty) return byId.first;
    final byName = catalog.quranPlaylists.where(
      (pl) => pl.title.toLowerCase().contains(reciter.name.toLowerCase()),
    );
    return byName.isNotEmpty ? byName.first : null;
  }

  void _openReciter(
    BuildContext context,
    CatalogProvider catalog,
    Reciter reciter,
  ) {
    HapticFeedback.selectionClick();
    final playlist = _playlistForReciter(catalog, reciter);
    if (playlist != null) {
      Navigator.of(context).push(
        AppTheme.smoothRoute<void>(PlaylistDetailScreen(playlist: playlist)),
      );
      return;
    }
    Navigator.of(
      context,
    ).push(AppTheme.smoothRoute<void>(const QuranReaderScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final s = AppStrings.of(context);
    final catalog = context.watch<CatalogProvider>();
    final player = context.watch<AudioPlayerService>();
    final glassEnabled = context.select<SettingsService, bool>(
      (st) => st.glassEnabled,
    );

    final trimmed = _query.trim().toLowerCase();
    final reciters = catalog.reciters.where((r) {
      if (_filter == _ReciterFilter.featured && !r.featured) return false;
      if (trimmed.isEmpty) return true;
      return r.name.toLowerCase().contains(trimmed) ||
          r.arabicName.toLowerCase().contains(trimmed) ||
          r.country.toLowerCase().contains(trimmed) ||
          r.style.toLowerCase().contains(trimmed);
    }).toList();

    final activeReciterId = player.currentTrack?.reciterId;

    return Scaffold(
      backgroundColor: p.background,
      body: GlassBackdrop(
        enabled: glassEnabled,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Top bar
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                child: Row(
                  children: [
                    GlassIconButton(
                      key: const Key('reciters-back-btn'),
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.pick('Quran Reciters', 'قراء القرآن الكريم'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.textPrimary,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          Text(
                            s.pick(
                              '${catalog.reciters.length} iconic voices • 114 Surahs each',
                              '${catalog.reciters.length} قارئ مشهور • ١١٤ سورة',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.textSecondary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AnimatedPressButton(
                      scaleDown: 0.94,
                      onTap: () => Navigator.of(context).push(
                        AppTheme.smoothRoute<void>(const QuranReaderScreen()),
                      ),
                      child: Container(
                        key: const Key('reciters-open-mushaf-btn'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: p.emerald.withValues(
                            alpha: p.isDark ? 0.18 : 0.12,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: p.emerald.withValues(alpha: 0.36),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.menu_book_rounded,
                              size: 15,
                              color: p.emerald,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              s.pick('Read', 'المصحف'),
                              style: TextStyle(
                                color: p.emerald,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Search & Filter strip
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                child: Column(
                  children: [
                    GlassCard(
                      blur: 0,
                      borderRadius: 16,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 2,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.search_rounded,
                            size: 18,
                            color: p.textMuted,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              key: const Key('reciters-search-input'),
                              controller: _searchController,
                              onChanged: (v) => setState(() => _query = v),
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: 13.5,
                              ),
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                hintText: s.pick(
                                  'Search reciter, country, or style...',
                                  'ابحث عن قارئ أو دولة أو أسلوب...',
                                ),
                                hintStyle: TextStyle(
                                  color: p.textMuted,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                          if (_query.isNotEmpty)
                            GestureDetector(
                              onTap: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                              child: Icon(
                                Icons.close_rounded,
                                size: 17,
                                color: p.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _FilterPill(
                          label: s.pick(
                            'All (${catalog.reciters.length})',
                            'الكل (${catalog.reciters.length})',
                          ),
                          selected: _filter == _ReciterFilter.all,
                          onTap: () =>
                              setState(() => _filter = _ReciterFilter.all),
                        ),
                        const SizedBox(width: 8),
                        _FilterPill(
                          label: s.pick('Featured', 'مميزون'),
                          selected: _filter == _ReciterFilter.featured,
                          onTap: () =>
                              setState(() => _filter = _ReciterFilter.featured),
                        ),
                        const Spacer(),
                        Text(
                          s.pick(
                            '${reciters.length} shown',
                            '${reciters.length} قارئ',
                          ),
                          style: TextStyle(
                            color: p.textMuted,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // 3-per-row vertical scrolling grid
              Expanded(
                child: reciters.isEmpty
                    ? Center(
                        child: Text(
                          s.pick(
                            'No reciters match your search.',
                            'لا يوجد قراء مطابقون للبحث.',
                          ),
                          style: TextStyle(
                            color: p.textMuted,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                    : GridView.builder(
                        key: const Key('reciters-grid-3col'),
                        padding: EdgeInsets.fromLTRB(
                          14,
                          4,
                          14,
                          player.currentTrack != null ? 104 : 28,
                        ),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 10,
                              childAspectRatio: 0.72,
                            ),
                        itemCount: reciters.length,
                        itemBuilder: (context, index) {
                          final reciter = reciters[index];
                          final isActive = activeReciterId == reciter.id;
                          return _ReciterGridCard(
                            key: Key('reciter-card-${reciter.id}'),
                            reciter: reciter,
                            isActive: isActive,
                            isPlaying: isActive && player.isPlaying,
                            onTap: () => _openReciter(context, catalog, reciter),
                          );
                        },
                      ),
              ),
              const MiniPlayer(),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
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
      scaleDown: 0.94,
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppTheme.fastMotion,
        curve: AppTheme.smoothCurve,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? p.emerald.withValues(alpha: p.isDark ? 0.24 : 0.16)
              : p.glassFill,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? p.emerald.withValues(alpha: 0.55)
                : p.glassBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? p.emerald : p.textSecondary,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _ReciterGridCard extends StatelessWidget {
  const _ReciterGridCard({
    super.key,
    required this.reciter,
    required this.isActive,
    required this.isPlaying,
    required this.onTap,
  });

  final Reciter reciter;
  final bool isActive;
  final bool isPlaying;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final accent = reciter.accentColor;
    final hasImage =
        reciter.imageAsset != null && reciter.imageAsset!.isNotEmpty;
    final initials = reciter.name
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();

    return AnimatedPressButton(
      scaleDown: 0.94,
      haptic: true,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(7, 10, 7, 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: p.isDark
                ? [
                    accent.withValues(alpha: isActive ? 0.28 : 0.14),
                    p.surface.withValues(alpha: 0.88),
                  ]
                : [
                    accent.withValues(alpha: isActive ? 0.16 : 0.08),
                    Colors.white.withValues(alpha: 0.94),
                  ],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isActive
                ? p.emerald.withValues(alpha: 0.72)
                : p.glassBorder,
            width: isActive ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: (isActive ? p.emerald : accent).withValues(
                alpha: p.isDark ? 0.16 : 0.10,
              ),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            // Portrait with glow ring
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isActive
                                ? p.emerald
                                : p.gold.withValues(alpha: 0.45),
                            width: isActive ? 2.2 : 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.26),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: hasImage
                              ? Image.asset(
                                  reciter.imageAsset!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => _MonogramAvatar(
                                    initials: initials,
                                    accent: accent,
                                  ),
                                )
                              : _MonogramAvatar(
                                  initials: initials,
                                  accent: accent,
                                ),
                        ),
                      ),
                      if (reciter.featured || isActive)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: isActive ? p.emerald : p.gold,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: p.background,
                                width: 1.5,
                              ),
                            ),
                            child: Icon(
                              isPlaying
                                  ? Icons.graphic_eq_rounded
                                  : isActive
                                      ? Icons.play_arrow_rounded
                                      : Icons.star_rounded,
                              size: 12,
                              color: p.isDark
                                  ? const Color(0xFF061510)
                                  : Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              reciter.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 11,
                height: 1.15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              reciter.arabicName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: p.isDark ? p.goldSoft : p.gold,
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: p.emerald.withValues(alpha: p.isDark ? 0.16 : 0.10),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${reciter.surahTotal}',
                style: TextStyle(
                  color: p.emerald,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonogramAvatar extends StatelessWidget {
  const _MonogramAvatar({
    required this.initials,
    required this.accent,
  });

  final String initials;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.85),
            accent.withValues(alpha: 0.45),
          ],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
