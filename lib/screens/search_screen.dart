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
import '../widgets/track_tile.dart';
import 'playlist_detail_screen.dart';

class _MoodShortcut {
  const _MoodShortcut({
    required this.title,
    required this.subtitle,
    required this.query,
    required this.icon,
    required this.startColor,
    required this.endColor,
  });

  final String title;
  final String subtitle;
  final String query;
  final IconData icon;
  final Color startColor;
  final Color endColor;
}

/// Intelligent multi-entity Search & Discovery screen for Surahs, reciters, playlists, and Halal music.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  String _query = '';
  SearchScope _scope = SearchScope.all;
  String? _overrideReciterId;
  bool _isFocused = false;

  static const List<_MoodShortcut> _moodShortcuts = [
    _MoodShortcut(
      title: 'Sleep & Peace',
      subtitle: 'Al-Mulk, Ar-Rahman',
      query: 'sleep',
      icon: Icons.bedtime_rounded,
      startColor: Color(0xFF0F766E),
      endColor: Color(0xFF0B2E36),
    ),
    _MoodShortcut(
      title: 'Friday Sunnah',
      subtitle: 'Surah Al-Kahf',
      query: 'friday',
      icon: Icons.mosque_rounded,
      startColor: Color(0xFFB48625),
      endColor: Color(0xFF4A2E07),
    ),
    _MoodShortcut(
      title: 'Morning Barakah',
      subtitle: 'Yaseen & Protection',
      query: 'morning',
      icon: Icons.wb_sunny_rounded,
      startColor: Color(0xFF0D9468),
      endColor: Color(0xFF063D2D),
    ),
    _MoodShortcut(
      title: 'Epic Halal Hits',
      subtitle: 'Darbuna & Trending',
      query: 'epic',
      icon: Icons.bolt_rounded,
      startColor: Color(0xFFD97706),
      endColor: Color(0xFF451A03),
    ),
    _MoodShortcut(
      title: 'Calm Dhikr',
      subtitle: 'Focus & Serenity',
      query: 'calm',
      icon: Icons.spa_rounded,
      startColor: Color(0xFF0284C7),
      endColor: Color(0xFF082F49),
    ),
    _MoodShortcut(
      title: 'Tajweed Masters',
      subtitle: 'Haramain & Classics',
      query: 'tajweed',
      icon: Icons.auto_awesome_rounded,
      startColor: Color(0xFF059669),
      endColor: Color(0xFF052E23),
    ),
  ];

  static const List<(SearchScope, String, IconData)> _scopeItems = [
    (SearchScope.all, 'All', Icons.auto_awesome_rounded),
    (SearchScope.surahs, 'Surahs', Icons.menu_book_rounded),
    (SearchScope.reciters, 'Reciters', Icons.record_voice_over_rounded),
    (SearchScope.halal, 'Halal', Icons.graphic_eq_rounded),
    (SearchScope.playlists, 'Playlists', Icons.queue_music_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChanged);
  }

  void _onFocusChanged() {
    if (!mounted) return;
    if (_isFocused != _focusNode.hasFocus) {
      setState(() => _isFocused = _focusNode.hasFocus);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChanged);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  SettingsService? _maybeSettings(BuildContext context, {bool listen = false}) {
    try {
      return Provider.of<SettingsService>(context, listen: listen);
    } on ProviderNotFoundException {
      return null;
    }
  }

  void _applyQuery(String value, {bool saveRecent = false, bool unfocus = false}) {
    final trimmed = value.trim();
    _controller.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    setState(() => _query = value);
    if (saveRecent && trimmed.isNotEmpty) {
      _maybeSettings(context)?.addRecentSearch(trimmed);
    }
    if (unfocus) {
      _focusNode.unfocus();
    }
  }

  void _openPlaylist(BuildContext context, AudioPlaylist pl, {String? arabic}) {
    Navigator.of(context).push(
      AppTheme.smoothRoute<void>(
        PlaylistDetailScreen(playlist: pl, arabicHeader: arabic),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final palette = AppTheme.palette(context);
    final catalog = context.watch<CatalogProvider>();
    final player = context.read<AudioPlayerService>();
    final settings = _maybeSettings(context, listen: true);

    final activeReciterId =
        _overrideReciterId ?? settings?.preferredReciterId ?? 'yasser-dosari';
    final recentSearches = settings?.recentSearches ?? const <String>[];

    final hasQuery = _query.trim().isNotEmpty;
    final result = hasQuery
        ? catalog.searchIntelligent(
            _query,
            preferredReciterId: activeReciterId,
            scope: _scope,
          )
        : null;

    final hasSurahResults =
        result != null &&
        result.tracks.any((t) => t.kind == AudioKind.quran);

    final browseCategories = [
      ...catalog.quranPlaylists,
      ...catalog.halalPlaylists,
    ];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeaderAndBar(
              context,
              s: s,
              palette: palette,
              catalog: catalog,
              settings: settings,
              hasQuery: hasQuery,
              hasSurahResults: hasSurahResults,
              activeReciterId: activeReciterId,
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: AppTheme.mediumMotion,
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, anim) {
                  return FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.02),
                        end: Offset.zero,
                      ).animate(anim),
                      child: child,
                    ),
                  );
                },
                child: !hasQuery
                    ? _buildDiscoveryBody(
                        context,
                        key: const ValueKey('search-discovery'),
                        s: s,
                        palette: palette,
                        catalog: catalog,
                        recentSearches: recentSearches,
                        settings: settings,
                        browseCategories: browseCategories,
                      )
                    : _buildResultsBody(
                        context,
                        key: ValueKey('search-results-${_scope.name}'),
                        s: s,
                        palette: palette,
                        catalog: catalog,
                        player: player,
                        result: result!,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderAndBar(
    BuildContext context, {
    required AppStrings s,
    required SakinahColors palette,
    required CatalogProvider catalog,
    required SettingsService? settings,
    required bool hasQuery,
    required bool hasSurahResults,
    required String activeReciterId,
  }) {
    final hapticEnabled = settings?.hapticsEnabled ?? true;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                s.pick('Search', 'بحث'),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: palette.textPrimary,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: palette.emerald.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: palette.emerald.withValues(alpha: 0.28),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 13,
                      color: palette.emerald,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      s.pick('Smart Search', 'بحث ذكي'),
                      style: TextStyle(
                        color: palette.emerald,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Frosted glass search bar with animated emerald focus glow
          AnimatedContainer(
            duration: AppTheme.fastMotion,
            curve: AppTheme.smoothCurve,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _isFocused
                    ? palette.emerald.withValues(alpha: 0.72)
                    : palette.glassBorder,
                width: _isFocused ? 1.4 : 1.0,
              ),
              boxShadow: _isFocused
                  ? [
                      BoxShadow(
                        color: palette.emerald.withValues(
                          alpha: palette.isDark ? 0.22 : 0.16,
                        ),
                        blurRadius: 18,
                        spreadRadius: 0,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : const [],
            ),
            child: GlassCard(
              borderRadius: 17,
              blur: 14,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                textInputAction: TextInputAction.search,
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                ),
                onChanged: (val) => setState(() => _query = val),
                onSubmitted: (val) {
                  final trimmed = val.trim();
                  if (trimmed.isNotEmpty) {
                    settings?.addRecentSearch(trimmed);
                  }
                },
                decoration: InputDecoration(
                  hintText: s.pick(
                    'Surah, number, reciter, mood or Arabic...',
                    'سورة، رقمها، قارئ، مزاج أو كلمة عربية...',
                  ),
                  hintStyle: TextStyle(
                    color: palette.textMuted,
                    fontSize: 13.8,
                    fontWeight: FontWeight.w400,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: _isFocused ? palette.emerald : palette.textSecondary,
                  ),
                  suffixIcon: hasQuery
                      ? IconButton(
                          tooltip: s.pick('Clear search', 'مسح البحث'),
                          icon: Icon(
                            Icons.close_rounded,
                            color: palette.textSecondary,
                            size: 20,
                          ),
                          onPressed: () {
                            if (hapticEnabled) HapticFeedback.selectionClick();
                            _applyQuery('');
                          },
                        )
                      : null,
                  filled: false,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 13,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 11),
          // Scope filter pills
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: _scopeItems.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final item = _scopeItems[idx];
                final selected = _scope == item.$1;
                return AnimatedPressButton(
                  haptic: hapticEnabled,
                  onTap: () => setState(() => _scope = item.$1),
                  child: AnimatedContainer(
                    duration: AppTheme.fastMotion,
                    curve: AppTheme.smoothCurve,
                    padding: const EdgeInsets.symmetric(horizontal: 13),
                    decoration: BoxDecoration(
                      color: selected ? palette.emerald : palette.glassFill,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: selected
                            ? palette.emerald
                            : palette.glassBorder,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          item.$3,
                          size: 14.5,
                          color: selected
                              ? palette.onAccent
                              : palette.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _scopeLabel(s, item.$1, item.$2),
                          style: TextStyle(
                            color: selected
                                ? palette.onAccent
                                : palette.textPrimary,
                            fontSize: 12.5,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          if (hasQuery && hasSurahResults) ...[
            const SizedBox(height: 9),
            SizedBox(
              height: 32,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: catalog.reciters.take(6).length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final reciter = catalog.reciters[idx];
                  final selected = reciter.id == activeReciterId;
                  return AnimatedPressButton(
                    haptic: hapticEnabled,
                    onTap: () =>
                        setState(() => _overrideReciterId = reciter.id),
                    child: AnimatedContainer(
                      duration: AppTheme.fastMotion,
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      decoration: BoxDecoration(
                        color: selected
                            ? palette.emerald.withValues(alpha: 0.18)
                            : palette.surface.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: selected
                              ? palette.emerald.withValues(alpha: 0.6)
                              : palette.glassBorder,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          reciter.name,
                          style: TextStyle(
                            color: selected
                                ? palette.emerald
                                : palette.textSecondary,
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
          ],
        ],
      ),
    );
  }

  String _scopeLabel(AppStrings s, SearchScope scope, String fallback) {
    switch (scope) {
      case SearchScope.all:
        return s.pick('All', 'الكل');
      case SearchScope.surahs:
        return s.pick('Surahs', 'السور');
      case SearchScope.reciters:
        return s.pick('Reciters', 'القرّاء');
      case SearchScope.halal:
        return s.pick('Halal', 'أناشيد');
      case SearchScope.playlists:
        return s.pick('Playlists', 'قوائم');
    }
  }

  String _moodTitle(AppStrings s, _MoodShortcut mood) {
    switch (mood.query) {
      case 'sleep':
        return s.pick('Sleep & Peace', 'نوم وسكينة');
      case 'friday':
        return s.pick('Friday Sunnah', 'سنن الجمعة');
      case 'morning':
        return s.pick('Morning Barakah', 'بركة الصباح');
      case 'epic':
        return s.pick('Epic Halal Hits', 'أناشيد مميزة');
      case 'calm':
        return s.pick('Calm Dhikr', 'ذكر وهدوء');
      case 'tajweed':
        return s.pick('Tajweed Masters', 'أعلام التجويد');
      default:
        return mood.title;
    }
  }

  String _moodSubtitle(AppStrings s, _MoodShortcut mood) {
    switch (mood.query) {
      case 'sleep':
        return s.pick('Al-Mulk, Ar-Rahman', 'الملك والرحمن');
      case 'friday':
        return s.pick('Surah Al-Kahf', 'سورة الكهف');
      case 'morning':
        return s.pick('Yaseen & Protection', 'يس والأذكار');
      case 'epic':
        return s.pick('Darbuna & Trending', 'دربنا والأكثر استماعاً');
      case 'calm':
        return s.pick('Focus & Serenity', 'تركيز وطمأنينة');
      case 'tajweed':
        return s.pick('Haramain & Classics', 'الحرمين والروائع');
      default:
        return mood.subtitle;
    }
  }

  Widget _buildDiscoveryBody(
    BuildContext context, {
    required Key key,
    required AppStrings s,
    required SakinahColors palette,
    required CatalogProvider catalog,
    required List<String> recentSearches,
    required SettingsService? settings,
    required List<AudioPlaylist> browseCategories,
  }) {
    final featuredReciters = catalog.reciters.take(8).toList();

    return CustomScrollView(
      key: key,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        if (recentSearches.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 12, 8),
              child: Row(
                children: [
                  Text(
                    s.pick('Recent Searches', 'عمليات البحث الأخيرة'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => settings?.clearRecentSearches(),
                    child: Text(
                      s.pick('Clear', 'مسح'),
                      style: TextStyle(
                        color: palette.textMuted,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 36,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: recentSearches.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final term = recentSearches[idx];
                  return GlassCard(
                    borderRadius: 18,
                    blur: 10,
                    padding: const EdgeInsets.only(left: 11, right: 6),
                    onTap: () => _applyQuery(term, saveRecent: true, unfocus: true),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.history_rounded,
                          size: 14,
                          color: palette.textMuted,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          term,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 2),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => settings?.removeRecentSearch(term),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.close_rounded,
                              size: 14,
                              color: palette.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
        // Smart Mood & Intent Cards
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
            child: Text(
              s.pick('Explore by Mood', 'استكشف حسب الحالة'),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: palette.textPrimary,
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          sliver: SliverGrid.builder(
            itemCount: _moodShortcuts.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 11,
              crossAxisSpacing: 11,
              childAspectRatio: 2.05,
            ),
            itemBuilder: (_, idx) {
              final mood = _moodShortcuts[idx];
              return AnimatedPressButton(
                haptic: settings?.hapticsEnabled ?? true,
                onTap: () =>
                    _applyQuery(mood.query, saveRecent: true, unfocus: true),
                child: Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [mood.startColor, mood.endColor],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: mood.startColor.withValues(
                          alpha: palette.isDark ? 0.24 : 0.18,
                        ),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(mood.icon, color: Colors.white, size: 19),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _moodTitle(s, mood),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _moodSubtitle(s, mood),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.78),
                                fontSize: 10.8,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        // Featured Reciters quick row
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 10),
            child: Text(
              s.pick('Featured Reciters', 'قرّاء مميزون'),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: palette.textPrimary,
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
              itemCount: featuredReciters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, idx) {
                final reciter = featuredReciters[idx];
                return AnimatedPressButton(
                  haptic: settings?.hapticsEnabled ?? true,
                  onTap: () => _openPlaylist(
                    context,
                    catalog.playlistForReciter(reciter),
                    arabic: reciter.arabicName,
                  ),
                  child: SizedBox(
                    width: 78,
                    child: Column(
                      children: [
                        _CenteredReciterAvatar(
                          reciter: reciter,
                          size: 66,
                          borderColor: palette.glassBorder,
                        ),
                        const SizedBox(height: 7),
                        Text(
                          reciter.name,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 11.2,
                            fontWeight: FontWeight.w600,
                            height: 1.15,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        // Browse Playlists Grid (keeps "Browse" text for widget test compatibility)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
            child: Text(
              s.pick('Browse', 'تصفّح'),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: palette.textPrimary,
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 150),
          sliver: SliverGrid.builder(
            itemCount: browseCategories.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.65,
            ),
            itemBuilder: (context, index) {
              final pl = browseCategories[index];
              return _PlaylistVisualCard(
                playlist: pl,
                onTap: () => _openPlaylist(context, pl),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildResultsBody(
    BuildContext context, {
    required Key key,
    required AppStrings s,
    required SakinahColors palette,
    required CatalogProvider catalog,
    required AudioPlayerService player,
    required IntelligentSearchResult result,
  }) {
    if (result.isEmpty) {
      return CustomScrollView(
        key: key,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 140),
              child: Center(
                child: GlassCard(
                  borderRadius: 22,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.search_off_rounded,
                        size: 42,
                        color: palette.textMuted,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        s.pick('No matches found', 'لا توجد نتائج مطابقة'),
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 16.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.pick(
                          'Try a Surah number like "36", an Arabic word, or a mood like "sleep".',
                          'جرّب رقم سورة مثل "36" أو كلمة عربية أو مزاجاً مثل "نوم".',
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: ['Al-Mulk', 'Yaseen', 'Darbuna', 'Sleep'].map((
                          hint,
                        ) {
                          return AnimatedPressButton(
                            onTap: () => _applyQuery(
                              hint,
                              saveRecent: true,
                              unfocus: true,
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: palette.emerald.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: palette.emerald.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Text(
                                hint,
                                style: TextStyle(
                                  color: palette.emerald,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    return CustomScrollView(
      key: key,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        if (result.intentLabel != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 4),
              child: GlassCard(
                borderRadius: 16,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: palette.emerald.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        color: palette.emerald,
                        size: 17,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            result.intentLabel!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          Text(
                            s.pick(
                              '${result.totalCount} smart matches for "${result.query}"',
                              '${result.totalCount} نتيجة ذكية لـ "${result.query}"',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (result.reciters.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
              child: Text(
                s.pick('Reciters', 'القرّاء'),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 16.5,
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 102,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: result.reciters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, idx) {
                  final reciter = result.reciters[idx];
                  final playlist = catalog.playlistForReciter(reciter);
                  return SizedBox(
                    width: 248,
                    child: GlassCard(
                      borderRadius: 18,
                      padding: const EdgeInsets.all(10),
                      onTap: () => _openPlaylist(
                        context,
                        playlist,
                        arabic: reciter.arabicName,
                      ),
                      child: Row(
                        children: [
                          _CenteredReciterAvatar(
                            reciter: reciter,
                            size: 62,
                            borderColor: reciter.accentColor.withValues(
                              alpha: 0.7,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  reciter.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: palette.textPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                                if (reciter.arabicName.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    reciter.arabicName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: palette.gold,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 2),
                                Text(
                                  s.pick(
                                    '${reciter.surahTotal} Surahs',
                                    '${reciter.surahTotal} سورة',
                                  ),
                                  style: TextStyle(
                                    color: palette.textMuted,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          AnimatedPressButton(
                            haptic: true,
                            onTap: () {
                              player.playPlaylist(playlist);
                            },
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: palette.emerald,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.play_arrow_rounded,
                                color: palette.onAccent,
                                size: 20,
                              ),
                            ),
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
        if (result.playlists.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
              child: Text(
                s.pick('Playlists', 'قوائم التشغيل'),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 16.5,
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 110,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: result.playlists.length,
                separatorBuilder: (_, _) => const SizedBox(width: 11),
                itemBuilder: (context, idx) {
                  final pl = result.playlists[idx];
                  return SizedBox(
                    width: 188,
                    child: _PlaylistVisualCard(
                      playlist: pl,
                      onTap: () => _openPlaylist(context, pl),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
        if (result.tracks.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
              child: Text(
                s.pick('Tracks', 'المقاطع'),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 16.5,
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 150),
            sliver: SliverList.builder(
              itemCount: result.tracks.length,
              itemBuilder: (context, index) {
                final track = result.tracks[index];
                return TrackTile(
                  track: track,
                  onTap: () {
                    final trimmed = _query.trim();
                    if (trimmed.isNotEmpty) {
                      _maybeSettings(context)?.addRecentSearch(trimmed);
                    }
                    player.playTrack(track, contextQueue: result.tracks);
                  },
                );
              },
            ),
          ),
        ] else
          const SliverToBoxAdapter(child: SizedBox(height: 140)),
      ],
    );
  }
}

class _CenteredReciterAvatar extends StatelessWidget {
  const _CenteredReciterAvatar({
    required this.reciter,
    required this.size,
    required this.borderColor,
  });

  final Reciter reciter;
  final double size;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final decodedPx = (size * dpr).round().clamp(64, 512);
    final asset = reciter.imageAsset;

    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2.2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: reciter.accentColor.withValues(alpha: 0.22),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipOval(
        child: ColoredBox(
          color: reciter.accentColor.withValues(alpha: 0.24),
          child: asset != null
              ? Image.asset(
                  asset,
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  cacheWidth: decodedPx,
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (_, _, _) => Center(
                    child: Icon(
                      Icons.person_rounded,
                      color: Colors.white.withValues(alpha: 0.9),
                      size: size * 0.45,
                    ),
                  ),
                )
              : Center(
                  child: Icon(
                    Icons.person_rounded,
                    color: Colors.white.withValues(alpha: 0.9),
                    size: size * 0.45,
                  ),
                ),
        ),
      ),
    );
  }
}

class _PlaylistVisualCard extends StatelessWidget {
  const _PlaylistVisualCard({required this.playlist, required this.onTap});

  final AudioPlaylist playlist;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final asset = playlist.imageAsset;

    return AnimatedPressButton(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                playlist.accentColor.withValues(alpha: 0.92),
                playlist.secondaryColor,
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.14),
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (asset != null)
                Opacity(
                  opacity: 0.28,
                  child: Image.asset(
                    asset,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.08),
                      Colors.black.withValues(alpha: 0.62),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.34),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.16),
                        ),
                      ),
                      child: Text(
                        playlist.kind == AudioKind.quran
                            ? AppStrings.of(context).pick('QURAN', 'قرآن')
                            : AppStrings.of(context).pick('HALAL', 'أناشيد'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    Text(
                      playlist.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.8,
                        height: 1.18,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
