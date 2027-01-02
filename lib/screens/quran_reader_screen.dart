import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../models/audio_models.dart';
import '../models/quran_reader_models.dart';
import '../services/audio_player_service.dart';
import '../services/catalog_provider.dart';
import '../services/quran_reader_service.dart';
import '../widgets/glass_surface.dart';

/// Immersive Mushaf-style Quran Reader with smooth (50ms / 20Hz) interpolated
/// word-by-word golden highlighting, exact Surah/page/audio resume persistence,
/// hold-to-inspect word meanings, and an instant bottom reciter switcher.
class QuranReaderScreen extends StatefulWidget {
  const QuranReaderScreen({
    super.key,
    this.initialSurahNumber,
    this.initialReciterId,
    this.readerService,
    this.audioBackend,
  });

  final int? initialSurahNumber;
  final String? initialReciterId;
  final QuranReaderService? readerService;
  final AudioBackend? audioBackend;

  @override
  State<QuranReaderScreen> createState() => _QuranReaderScreenState();
}

class _QuranReaderScreenState extends State<QuranReaderScreen>
    with WidgetsBindingObserver {
  late final QuranReaderService _readerService;
  late final AudioBackend _backend;
  late final bool _ownsBackend;

  final List<StreamSubscription<dynamic>> _subs = [];
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _verseKeys = {};
  final Stopwatch _playbackClock = Stopwatch();

  final ValueNotifier<Duration> _positionNotifier = ValueNotifier(Duration.zero);
  final ValueNotifier<Duration> _durationNotifier = ValueNotifier(Duration.zero);
  final ValueNotifier<SyncedPosition?> _activePositionNotifier =
      ValueNotifier(null);

  Timer? _syncTicker;
  int _anchorAudioMs = 0;
  int _anchorClockMs = 0;
  int _lastPersistedSecond = -10;

  late ReaderReciter _reciter;
  int _surahNumber = 1;
  int _currentVerse = 1;
  double _savedScrollOffset = 0.0;
  int _resumePositionMs = 0;
  double _fontSize = 27.0;
  int _syncOffsetMs = 75;
  bool _autoScroll = true;
  bool _wordHighlightMode = true;

  SyncedSurahData? _data;
  bool _loading = true;
  String? _loadError;
  bool _isPlaying = false;
  bool _isBuffering = false;
  bool _hasLoadedAudio = false;
  bool _isForeground = true;
  int? _lastAutoScrolledVerse;
  QuranWord? _heldWord;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _readerService = widget.readerService ?? QuranReaderService();
    _ownsBackend = widget.audioBackend == null;
    _backend = widget.audioBackend ?? AudioplayersBackend();
    _reciter = QuranReaderService.reciterById(widget.initialReciterId);
    _surahNumber = (widget.initialSurahNumber ?? 1).clamp(1, 114);

    _subs.addAll([
      _backend.onPositionChanged.listen(_onAudioPosition),
      _backend.onDurationChanged.listen((dur) {
        if (!mounted) return;
        _durationNotifier.value = dur;
      }),
      _backend.onPlayerStateChanged.listen((state) {
        if (!mounted) return;
        final playing = state == PlayerState.playing;
        setState(() {
          _isPlaying = playing;
          if (playing) _isBuffering = false;
        });
        if (playing) {
          _startSyncTicker();
        } else {
          _stopSyncTicker();
          _persistCurrentBookmark();
        }
      }),
      _backend.onPlayerComplete.listen((_) {
        if (!mounted) return;
        _stopSyncTicker();
        setState(() {
          _isPlaying = false;
          _isBuffering = false;
        });
        _activePositionNotifier.value = null;
        _resumePositionMs = 0;
        _persistCurrentBookmark();
      }),
    ]);

    _bootstrap();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _isForeground = true;
      if (_isPlaying && mounted) {
        _startSyncTicker();
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _isForeground = false;
      _stopSyncTicker();
      _persistCurrentBookmark();
    }
  }

  void _startSyncTicker() {
    if (!_isForeground) return;
    if (!_playbackClock.isRunning) {
      _playbackClock.start();
    }
    _anchorClockMs = _playbackClock.elapsedMilliseconds;
    _syncTicker?.cancel();
    // 50ms (20Hz) interpolation smoothly bridges Android audioplayers' ~200ms position ticks.
    _syncTicker = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!mounted || !_isForeground || !_isPlaying || _isBuffering) return;
      final elapsed = _playbackClock.elapsedMilliseconds - _anchorClockMs;
      // Cap forward interpolation to 600ms so a network stall never runs ahead.
      final clampedDelta = elapsed.clamp(0, 600);
      final liveMs = _anchorAudioMs + clampedDelta;
      _updateSyncedWordHighlight(liveMs);
    });
  }

  void _stopSyncTicker() {
    _syncTicker?.cancel();
    _syncTicker = null;
  }

  Future<void> _bootstrap() async {
    final bookmark = await _readerService.loadBookmark();
    if (!mounted) return;

    final useSavedSurah = widget.initialSurahNumber == null;
    final targetSurah = useSavedSurah
        ? bookmark.surahNumber
        : widget.initialSurahNumber!.clamp(1, 114);
    final sameSurahAsSaved = targetSurah == bookmark.surahNumber;

    setState(() {
      _reciter = widget.initialReciterId != null
          ? QuranReaderService.reciterById(widget.initialReciterId)
          : QuranReaderService.reciterById(bookmark.reciterId);
      _surahNumber = targetSurah;
      _fontSize = bookmark.fontSize;
      _syncOffsetMs = bookmark.syncOffsetMs;
      _currentVerse = sameSurahAsSaved ? bookmark.verseNumber : 1;
      _savedScrollOffset = sameSurahAsSaved ? bookmark.scrollOffset : 0.0;
      _resumePositionMs = sameSurahAsSaved ? bookmark.positionMs : 0;
    });

    await _loadSurahData(restoreSavedPosition: sameSurahAsSaved);
  }

  void _persistCurrentBookmark() {
    final scroll = _scrollController.hasClients
        ? _scrollController.offset
        : _savedScrollOffset;
    final activeVerse =
        _activePositionNotifier.value?.verseNumber ?? _currentVerse;
    final posMs = _positionNotifier.value.inMilliseconds > 0
        ? _positionNotifier.value.inMilliseconds
        : _resumePositionMs;
    _savedScrollOffset = scroll;
    _currentVerse = activeVerse;
    _resumePositionMs = posMs;

    unawaited(
      _readerService.saveBookmark(
        ReaderBookmark(
          surahNumber: _surahNumber,
          reciterId: _reciter.id,
          verseNumber: activeVerse,
          scrollOffset: scroll,
          positionMs: posMs,
          fontSize: _fontSize,
          syncOffsetMs: _syncOffsetMs,
        ),
      ),
    );
  }

  Future<void> _loadSurahData({
    bool autoPlay = false,
    int? seekToVerse,
    bool restoreSavedPosition = false,
  }) async {
    final gen = ++_loadGeneration;
    _stopSyncTicker();
    setState(() {
      _loading = true;
      _loadError = null;
      _heldWord = null;
      _hasLoadedAudio = false;
      _lastAutoScrolledVerse = null;
    });
    _anchorAudioMs = restoreSavedPosition ? _resumePositionMs : 0;
    _positionNotifier.value = Duration(milliseconds: _anchorAudioMs);
    _durationNotifier.value = Duration.zero;
    _activePositionNotifier.value = null;

    try {
      await _backend.stop();
    } catch (_) {}

    try {
      final loaded = await _readerService.loadSurah(
        surahNumber: _surahNumber,
        reciter: _reciter,
      );
      if (!mounted || gen != _loadGeneration) return;
      _verseKeys.clear();
      for (final v in loaded.verses) {
        _verseKeys[v.verseNumber] = GlobalKey();
      }
      setState(() {
        _data = loaded;
        _loading = false;
      });

      if (restoreSavedPosition) {
        if (_resumePositionMs > 0) {
          _activePositionNotifier.value = loaded.findActivePosition(
            _resumePositionMs + _syncOffsetMs,
          );
        } else if (_currentVerse > 1) {
          _activePositionNotifier.value = SyncedPosition(
            verseNumber: _currentVerse.clamp(1, loaded.verses.length),
          );
        }
        _restoreScrollAfterLayout();
      }

      _persistCurrentBookmark();

      if (autoPlay && loaded.audioUrl.isNotEmpty) {
        final startMs = seekToVerse != null
            ? (loaded.startMsFor(seekToVerse) ?? 0)
            : _resumePositionMs;
        await _startPlayback(seekMs: startMs);
      }
    } catch (e) {
      if (!mounted || gen != _loadGeneration) return;
      setState(() {
        _loading = false;
        _loadError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _restoreScrollAfterLayout() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      if (_savedScrollOffset > 0) {
        final maxExtent = _scrollController.position.maxScrollExtent;
        final clamped = _savedScrollOffset.clamp(0.0, maxExtent);
        _scrollController.jumpTo(clamped);
      } else if (_currentVerse > 1) {
        _scrollToVerse(_currentVerse, animated: false);
      }
    });
  }

  void _onAudioPosition(Duration pos) {
    if (!mounted) return;
    _anchorAudioMs = pos.inMilliseconds;
    _anchorClockMs = _playbackClock.elapsedMilliseconds;
    _resumePositionMs = _anchorAudioMs;
    _positionNotifier.value = pos;

    _updateSyncedWordHighlight(_anchorAudioMs);

    final sec = pos.inSeconds;
    if ((sec - _lastPersistedSecond).abs() >= 3) {
      _lastPersistedSecond = sec;
      _persistCurrentBookmark();
    }
  }

  void _updateSyncedWordHighlight(int rawPositionMs) {
    final data = _data;
    if (data == null) return;
    final adjustedMs = (rawPositionMs + _syncOffsetMs).clamp(0, 86400000);
    final synced = data.findActivePosition(adjustedMs);
    final prev = _activePositionNotifier.value;
    if (synced != prev) {
      _activePositionNotifier.value = synced;
      if (synced != null) {
        _currentVerse = synced.verseNumber;
        if (_autoScroll && synced.verseNumber != _lastAutoScrolledVerse) {
          _lastAutoScrolledVerse = synced.verseNumber;
          _scrollToVerse(synced.verseNumber);
        }
      }
    }
  }

  void _scrollToVerse(int verseNumber, {bool animated = true}) {
    final key = _verseKeys[verseNumber];
    final ctx = key?.currentContext;
    if (ctx == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final currentCtx = key?.currentContext;
      if (currentCtx == null) return;
      Scrollable.ensureVisible(
        currentCtx,
        duration: animated
            ? const Duration(milliseconds: 340)
            : Duration.zero,
        curve: Curves.easeOutCubic,
        alignment: 0.30,
      );
    });
  }

  void _pauseMainAudioIfNeeded() {
    try {
      final mainPlayer = Provider.of<AudioPlayerService>(context, listen: false);
      if (mainPlayer.isPlaying) {
        unawaited(mainPlayer.togglePlayPause());
      }
    } catch (_) {
      // Standalone test context without AudioPlayerService.
    }
  }

  Future<void> _startPlayback({int? seekMs}) async {
    final data = _data;
    if (data == null || data.audioUrl.isEmpty) return;
    _pauseMainAudioIfNeeded();
    setState(() => _isBuffering = true);
    final targetMs = seekMs ?? (_hasLoadedAudio ? null : _resumePositionMs);
    try {
      if (!_hasLoadedAudio) {
        await _backend.playUrl(data.audioUrl);
        _hasLoadedAudio = true;
      } else if (!_isPlaying) {
        await _backend.resume();
      }
      if (targetMs != null && targetMs > 0) {
        await _backend.seek(Duration(milliseconds: targetMs));
        _anchorAudioMs = targetMs;
        _anchorClockMs = _playbackClock.elapsedMilliseconds;
        _resumePositionMs = targetMs;
        _positionNotifier.value = Duration(milliseconds: targetMs);
        _updateSyncedWordHighlight(targetMs);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isBuffering = false);
      }
    }
  }

  Future<void> _togglePlayPause() async {
    HapticFeedback.lightImpact();
    if (_isPlaying) {
      await _backend.pause();
      _persistCurrentBookmark();
      return;
    }
    await _startPlayback();
  }

  Future<void> _seekToWord(QuranWord word) async {
    HapticFeedback.selectionClick();
    final data = _data;
    if (data == null) return;
    final ms = data.startMsFor(word.verseNumber, wordPosition: word.position);
    if (ms == null) return;
    _currentVerse = word.verseNumber;
    if (_hasLoadedAudio && _isPlaying) {
      await _backend.seek(Duration(milliseconds: ms));
      _anchorAudioMs = ms;
      _anchorClockMs = _playbackClock.elapsedMilliseconds;
      _resumePositionMs = ms;
      _positionNotifier.value = Duration(milliseconds: ms);
      _activePositionNotifier.value = SyncedPosition(
        verseNumber: word.verseNumber,
        wordPosition: word.position,
      );
      _persistCurrentBookmark();
    } else {
      await _startPlayback(seekMs: ms);
      _persistCurrentBookmark();
    }
  }

  Future<void> _jumpRelativeVerse(int delta) async {
    final data = _data;
    if (data == null || data.verses.isEmpty) return;
    HapticFeedback.selectionClick();
    final currentVerse =
        _activePositionNotifier.value?.verseNumber ?? _currentVerse;
    final target = (currentVerse + delta).clamp(1, data.verses.length);
    final ms = data.startMsFor(target);
    if (ms == null) return;
    _currentVerse = target;
    if (_hasLoadedAudio) {
      await _backend.seek(Duration(milliseconds: ms));
      _anchorAudioMs = ms;
      _anchorClockMs = _playbackClock.elapsedMilliseconds;
      _resumePositionMs = ms;
      _positionNotifier.value = Duration(milliseconds: ms);
      _activePositionNotifier.value = SyncedPosition(verseNumber: target);
      _scrollToVerse(target);
    } else {
      await _startPlayback(seekMs: ms);
      _scrollToVerse(target);
    }
    _persistCurrentBookmark();
  }

  Future<void> _switchReciter(ReaderReciter next) async {
    if (next.id == _reciter.id) return;
    HapticFeedback.selectionClick();
    final wasPlaying = _isPlaying;
    final currentVerse =
        _activePositionNotifier.value?.verseNumber ?? _currentVerse;
    setState(() => _reciter = next);
    await _loadSurahData(
      autoPlay: wasPlaying,
      seekToVerse: currentVerse,
      restoreSavedPosition: !wasPlaying,
    );
  }

  Future<void> _switchSurah(int surahNumber) async {
    if (surahNumber == _surahNumber) return;
    HapticFeedback.selectionClick();
    setState(() {
      _surahNumber = surahNumber.clamp(1, 114);
      _currentVerse = 1;
      _savedScrollOffset = 0.0;
      _resumePositionMs = 0;
    });
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
    await _loadSurahData(restoreSavedPosition: false);
  }

  SurahInfo _currentSurahInfo(BuildContext context) {
    try {
      final catalog = Provider.of<CatalogProvider>(context, listen: false);
      for (final s in catalog.surahs) {
        if (s.number == _surahNumber) return s;
      }
    } catch (_) {}
    return SurahInfo(
      number: _surahNumber,
      arabicName: _surahNumber == 1 ? 'سُورَةُ ٱلْفَاتِحَةِ' : 'سورة $_surahNumber',
      englishName: _surahNumber == 1 ? 'Al-Faatiha' : 'Surah $_surahNumber',
      meaning: _surahNumber == 1 ? 'The Opening' : '',
      ayahCount: _data?.verses.length ?? 7,
      revelationType: 'Meccan',
    );
  }

  List<SurahInfo> _allSurahs(BuildContext context) {
    try {
      final catalog = Provider.of<CatalogProvider>(context, listen: false);
      if (catalog.surahs.isNotEmpty) return catalog.surahs;
    } catch (_) {}
    return const [
      SurahInfo(
        number: 1,
        arabicName: 'سُورَةُ ٱلْفَاتِحَةِ',
        englishName: 'Al-Faatiha',
        meaning: 'The Opening',
        ayahCount: 7,
        revelationType: 'Meccan',
      ),
      SurahInfo(
        number: 2,
        arabicName: 'سُورَةُ البَقَرَةِ',
        englishName: 'Al-Baqara',
        meaning: 'The Cow',
        ayahCount: 286,
        revelationType: 'Medinan',
      ),
    ];
  }

  void _openReciterPicker() {
    HapticFeedback.selectionClick();
    final s = AppStrings.read(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetCtx) {
        final p = AppTheme.palette(sheetCtx);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: GlassCard(
              borderRadius: 28,
              blur: 22,
              fillColor: p.isDark
                  ? const Color(0xF00D1613)
                  : const Color(0xF8FFFFFF),
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.72,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: p.textMuted.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Icon(Icons.record_voice_over_rounded, color: p.gold, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            s.pick('Choose Reciter', 'اختر القارئ'),
                            style: TextStyle(
                              color: p.textPrimary,
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const BouncingScrollPhysics(),
                        itemCount: QuranReaderService.reciters.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          final r = QuranReaderService.reciters[idx];
                          final selected = r.id == _reciter.id;
                          return AnimatedPressButton(
                            scaleDown: 0.98,
                            onTap: () {
                              Navigator.of(sheetCtx).pop();
                              _switchReciter(r);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? p.emerald.withValues(
                                        alpha: p.isDark ? 0.18 : 0.12,
                                      )
                                    : p.surfaceElevated.withValues(alpha: 0.65),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: selected
                                      ? p.emerald.withValues(alpha: 0.7)
                                      : p.glassBorder,
                                  width: selected ? 1.4 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  _ReciterPortrait(
                                    imageAsset: r.imageAsset,
                                    size: 46,
                                    highlight: selected,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          s.isArabic ? r.arabicName : r.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: p.textPrimary,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14.5,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                s.isArabic ? r.name : r.arabicName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: p.textSecondary,
                                                  fontSize: 11.5,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: (r.supportsWordSync
                                                        ? p.gold
                                                        : p.emerald)
                                                    .withValues(alpha: 0.16),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                r.supportsWordSync
                                                    ? s.pick(
                                                        'Word by word',
                                                        'كلمة بكلمة',
                                                      )
                                                    : s.pick(
                                                        'Verse sync',
                                                        'آية بآية',
                                                      ),
                                                style: TextStyle(
                                                  color: r.supportsWordSync
                                                      ? (p.isDark
                                                          ? p.goldSoft
                                                          : p.gold)
                                                      : p.emerald,
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 10,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (selected)
                                    Icon(
                                      Icons.check_circle_rounded,
                                      color: p.emerald,
                                      size: 22,
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _openSurahPicker() {
    HapticFeedback.selectionClick();
    final surahs = _allSurahs(context);
    final s = AppStrings.read(context);
    var query = '';
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetCtx) {
        final p = AppTheme.palette(sheetCtx);
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final q = query.trim().toLowerCase();
            final filtered = q.isEmpty
                ? surahs
                : surahs.where((item) {
                    return item.englishName.toLowerCase().contains(q) ||
                        item.arabicName.contains(q) ||
                        item.meaning.toLowerCase().contains(q) ||
                        item.number.toString() == q;
                  }).toList();
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  12,
                  0,
                  12,
                  12 + MediaQuery.viewInsetsOf(ctx).bottom,
                ),
                child: GlassCard(
                  borderRadius: 28,
                  blur: 22,
                  fillColor: p.isDark
                      ? const Color(0xF20D1613)
                      : const Color(0xF8FFFFFF),
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(ctx).height * 0.76,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: p.textMuted.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          autofocus: false,
                          onChanged: (v) => setSheetState(() => query = v),
                          style: TextStyle(color: p.textPrimary),
                          decoration: InputDecoration(
                            hintText: s.pick(
                              'Search Surah by name or number...',
                              'ابحث عن سورة بالاسم أو الرقم...',
                            ),
                            hintStyle: TextStyle(color: p.textMuted),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              color: p.emerald,
                            ),
                            filled: true,
                            fillColor: p.surfaceElevated,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Flexible(
                          child: ListView.separated(
                            shrinkWrap: true,
                            physics: const BouncingScrollPhysics(),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) =>
                                Divider(color: p.divider, height: 1),
                            itemBuilder: (_, idx) {
                              final item = filtered[idx];
                              final active = item.number == _surahNumber;
                              return InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () {
                                  Navigator.of(sheetCtx).pop();
                                  _switchSurah(item.number);
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 11,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 34,
                                        height: 34,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: active
                                              ? p.emerald
                                              : p.surfaceElevated,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          '${item.number}',
                                          style: TextStyle(
                                            color: active
                                                ? p.onAccent
                                                : p.textPrimary,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.englishName,
                                              style: TextStyle(
                                                color: active
                                                    ? p.emerald
                                                    : p.textPrimary,
                                                fontWeight: FontWeight.w700,
                                                fontSize: 14.5,
                                              ),
                                            ),
                                            Text(
                                              '${item.ayahCount} ${s.pick("verses", "آية")} • ${item.meaning}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: p.textSecondary,
                                                fontSize: 11.5,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        item.arabicName,
                                        style: TextStyle(
                                          color: p.isDark ? p.goldSoft : p.gold,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openReaderOptions() {
    HapticFeedback.selectionClick();
    final s = AppStrings.read(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final p = AppTheme.palette(sheetCtx);
        return StatefulBuilder(
          builder: (ctx, setSheetState) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: GlassCard(
                borderRadius: 26,
                blur: 20,
                fillColor: p.isDark
                    ? const Color(0xF20D1613)
                    : const Color(0xF8FFFFFF),
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: p.textMuted.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      s.pick('Reader Settings', 'إعدادات القراءة'),
                      style: TextStyle(
                        color: p.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Text(
                          s.pick('Arabic Text Size', 'حجم الخط العربي'),
                          style: TextStyle(
                            color: p.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${_fontSize.round()}',
                          style: TextStyle(
                            color: p.gold,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _fontSize,
                      min: 20,
                      max: 38,
                      divisions: 9,
                      activeColor: p.emerald,
                      onChanged: (v) {
                        setSheetState(() {});
                        setState(() => _fontSize = v);
                        _persistCurrentBookmark();
                      },
                    ),
                    Row(
                      children: [
                        Text(
                          s.pick(
                            'Word Sync Timing',
                            'ضبط توقيت تظليل الكلمات',
                          ),
                          style: TextStyle(
                            color: p.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${_syncOffsetMs >= 0 ? "+" : ""}$_syncOffsetMs ms',
                          style: TextStyle(
                            color: p.emerald,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _syncOffsetMs.toDouble(),
                      min: -400,
                      max: 400,
                      divisions: 32,
                      activeColor: p.gold,
                      onChanged: (v) {
                        setSheetState(() {});
                        setState(() => _syncOffsetMs = v.round());
                        _updateSyncedWordHighlight(_anchorAudioMs);
                        _persistCurrentBookmark();
                      },
                    ),
                    Material(
                      type: MaterialType.transparency,
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          s.pick(
                            'Auto-follow recitation',
                            'تمرير تلقائي مع التلاوة',
                          ),
                          style: TextStyle(
                            color: p.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        activeThumbColor: p.emerald,
                        value: _autoScroll,
                        onChanged: (v) {
                          setSheetState(() {});
                          setState(() => _autoScroll = v);
                        },
                      ),
                    ),
                    Material(
                      type: MaterialType.transparency,
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          s.pick(
                            'Word-by-word highlight',
                            'تظليل كلمة بكلمة',
                          ),
                          style: TextStyle(
                            color: p.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        activeThumbColor: p.emerald,
                        value: _wordHighlightMode,
                        onChanged: (v) {
                          setSheetState(() {});
                          setState(() => _wordHighlightMode = v);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopSyncTicker();
    _playbackClock.stop();
    _persistCurrentBookmark();
    for (final sub in _subs) {
      unawaited(sub.cancel());
    }
    if (_ownsBackend) {
      unawaited(_backend.dispose());
    }
    _scrollController.dispose();
    _positionNotifier.dispose();
    _durationNotifier.dispose();
    _activePositionNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final s = AppStrings.of(context);
    final surah = _currentSurahInfo(context);
    final readerBg = p.isDark ? const Color(0xFF030504) : const Color(0xFFFAF6EE);
    final highlightGold =
        p.isDark ? const Color(0xFFE3B857) : const Color(0xFFB77910);
    final mushafInk =
        p.isDark ? const Color(0xFFF6F6F2) : const Color(0xFF1A1610);

    return PopScope(
      onPopInvokedWithResult: (_, _) => _persistCurrentBookmark(),
      child: Scaffold(
        backgroundColor: readerBg,
        body: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  // Top navigation & centered Surah header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            IconButton(
                              onPressed: () {
                                _persistCurrentBookmark();
                                Navigator.of(context).pop();
                              },
                              icon: Icon(
                                Icons.arrow_back_rounded,
                                color: mushafInk,
                              ),
                              tooltip: s.pick('Back', 'رجوع'),
                            ),
                            IconButton(
                              onPressed: _openSurahPicker,
                              icon: Icon(
                                Icons.search_rounded,
                                color: mushafInk,
                              ),
                              tooltip: s.pick('Search Surah', 'البحث عن سورة'),
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: _openSurahPicker,
                              icon: Icon(
                                Icons.menu_book_rounded,
                                color: mushafInk,
                              ),
                              tooltip: s.pick('Surah Index', 'فهرس السور'),
                            ),
                            IconButton(
                              onPressed: _openReaderOptions,
                              icon: Icon(
                                Icons.pending_outlined,
                                color: mushafInk,
                              ),
                              tooltip:
                                  s.pick('Reader Settings', 'إعدادات القراءة'),
                            ),
                          ],
                        ),
                        GestureDetector(
                          onTap: _openSurahPicker,
                          child: Column(
                            children: [
                              Text(
                                s.isArabic
                                    ? surah.arabicName
                                    : surah.englishName,
                                style: TextStyle(
                                  color: mushafInk,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                s.pick(
                                  'Touch any word to hold it',
                                  'اضغط مطولاً على أي كلمة لعرض معناها',
                                ),
                                style: TextStyle(
                                  color: p.textSecondary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Main Mushaf body with scroll persistence
                  Expanded(
                    child: NotificationListener<ScrollEndNotification>(
                      onNotification: (_) {
                        _persistCurrentBookmark();
                        return false;
                      },
                      child: _buildMushafBody(
                        p: p,
                        s: s,
                        mushafInk: mushafInk,
                        highlightGold: highlightGold,
                      ),
                    ),
                  ),
                ],
              ),

              // Floating word-inspection tooltip when user holds a word
              if (_heldWord != null)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 112,
                  child: _HeldWordCard(
                    word: _heldWord!,
                    onPlayFromHere: () {
                      final w = _heldWord!;
                      setState(() => _heldWord = null);
                      _seekToWord(w);
                    },
                    onClose: () => setState(() => _heldWord = null),
                  ),
                ),

              // Floating bottom Reciter & Playback pill bar
              Positioned(
                left: 14,
                right: 14,
                bottom: 12,
                child: _ReaderPlayerBar(
                  reciter: _reciter,
                  isPlaying: _isPlaying,
                  isBuffering: _isBuffering,
                  hasWordSegments:
                      _data?.hasWordSegments ?? _reciter.supportsWordSync,
                  positionNotifier: _positionNotifier,
                  durationNotifier: _durationNotifier,
                  onTapReciter: _openReciterPicker,
                  onTogglePlay: _togglePlayPause,
                  onPrevious: () => _jumpRelativeVerse(-1),
                  onNext: () => _jumpRelativeVerse(1),
                  onSeekFraction: (frac) {
                    final total = _durationNotifier.value.inMilliseconds;
                    if (total <= 0) return;
                    final ms = (total * frac).round();
                    final target = Duration(milliseconds: ms);
                    _backend.seek(target);
                    _anchorAudioMs = ms;
                    _anchorClockMs = _playbackClock.elapsedMilliseconds;
                    _resumePositionMs = ms;
                    _positionNotifier.value = target;
                    _updateSyncedWordHighlight(ms);
                    _persistCurrentBookmark();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMushafBody({
    required SakinahColors p,
    required AppStrings s,
    required Color mushafInk,
    required Color highlightGold,
  }) {
    if (_loading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: p.emerald),
            const SizedBox(height: 14),
            Text(
              s.pick(
                'Loading Surah & sync timings...',
                'جاري تحميل السورة والمزامنة...',
              ),
              style: TextStyle(color: p.textSecondary, fontSize: 13.5),
            ),
          ],
        ),
      );
    }

    if (_loadError != null && _data == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_rounded, color: p.textMuted, size: 42),
              const SizedBox(height: 12),
              Text(
                s.pick(
                  'Could not load this Surah right now.',
                  'تعذر تحميل هذه السورة الآن.',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: p.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _loadError!,
                textAlign: TextAlign.center,
                style: TextStyle(color: p.textSecondary, fontSize: 12.5),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _loadSurahData,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(s.pick('Retry', 'إعادة المحاولة')),
              ),
            ],
          ),
        ),
      );
    }

    final data = _data;
    if (data == null || data.verses.isEmpty) {
      return const SizedBox.shrink();
    }

    final showBasmalah = _surahNumber != 1 && _surahNumber != 9;

    return ValueListenableBuilder<SyncedPosition?>(
      valueListenable: _activePositionNotifier,
      builder: (context, activePos, _) {
        return ListView.builder(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 132),
          itemCount: data.verses.length + (showBasmalah ? 1 : 0),
          itemBuilder: (context, index) {
            if (showBasmalah && index == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 18, top: 4),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Text(
                    'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: highlightGold,
                      fontSize: (_fontSize * 0.88).clamp(20, 32),
                      fontWeight: FontWeight.w600,
                      height: 1.8,
                    ),
                  ),
                ),
              );
            }

            final verse = data.verses[showBasmalah ? index - 1 : index];
            final isVerseActive = activePos?.verseNumber == verse.verseNumber;
            final activeWordPos = isVerseActive ? activePos?.wordPosition : null;

            return RepaintBoundary(
              child: _MushafVerseBlock(
                key: _verseKeys[verse.verseNumber],
                verse: verse,
                fontSize: _fontSize,
                inkColor: mushafInk,
                highlightColor: highlightGold,
                isVerseActive: isVerseActive,
                activeWordPosition:
                    (_wordHighlightMode && data.hasWordSegments)
                        ? activeWordPos
                        : null,
                highlightWholeVerse:
                    isVerseActive &&
                    (!_wordHighlightMode ||
                        !data.hasWordSegments ||
                        activeWordPos == null),
                heldWord: _heldWord,
                onTapWord: _seekToWord,
                onHoldWord: (w) {
                  HapticFeedback.mediumImpact();
                  setState(() => _heldWord = w);
                },
              ),
            );
          },
        );
      },
    );
  }
}

class _MushafVerseBlock extends StatelessWidget {
  const _MushafVerseBlock({
    super.key,
    required this.verse,
    required this.fontSize,
    required this.inkColor,
    required this.highlightColor,
    required this.isVerseActive,
    required this.activeWordPosition,
    required this.highlightWholeVerse,
    required this.heldWord,
    required this.onTapWord,
    required this.onHoldWord,
  });

  final QuranVerse verse;
  final double fontSize;
  final Color inkColor;
  final Color highlightColor;
  final bool isVerseActive;
  final int? activeWordPosition;
  final bool highlightWholeVerse;
  final QuranWord? heldWord;
  final ValueChanged<QuranWord> onTapWord;
  final ValueChanged<QuranWord> onHoldWord;

  @override
  Widget build(BuildContext context) {
    final visibleWords = verse.words.where((w) => !w.isEndMarker).toList();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 7,
          runSpacing: 12,
          children: [
            for (final word in visibleWords)
              _InteractiveArabicWord(
                word: word,
                fontSize: fontSize,
                inkColor: inkColor,
                highlightColor: highlightColor,
                isHighlighted: highlightWholeVerse ||
                    (isVerseActive && activeWordPosition == word.position),
                isHeld: heldWord?.verseKey == word.verseKey &&
                    heldWord?.position == word.position,
                onTap: () => onTapWord(word),
                onLongPress: () => onHoldWord(word),
              ),
            _VerseNumberOrnament(
              verseNumber: verse.verseNumber,
              color: isVerseActive
                  ? highlightColor
                  : inkColor.withValues(alpha: 0.45),
              size: (fontSize * 0.82).clamp(18, 28),
            ),
          ],
        ),
      ),
    );
  }
}

class _InteractiveArabicWord extends StatelessWidget {
  const _InteractiveArabicWord({
    required this.word,
    required this.fontSize,
    required this.inkColor,
    required this.highlightColor,
    required this.isHighlighted,
    required this.isHeld,
    required this.onTap,
    required this.onLongPress,
  });

  final QuranWord word;
  final double fontSize;
  final Color inkColor;
  final Color highlightColor;
  final bool isHighlighted;
  final bool isHeld;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final active = isHighlighted || isHeld;
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 45),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        decoration: BoxDecoration(
          color: isHeld
              ? highlightColor.withValues(alpha: 0.24)
              : (isHighlighted
                    ? highlightColor.withValues(alpha: 0.14)
                    : Colors.transparent),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          word.textUthmani,
          style: TextStyle(
            color: active ? highlightColor : inkColor,
            fontSize: fontSize,
            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
            height: 1.65,
          ),
        ),
      ),
    );
  }
}

class _VerseNumberOrnament extends StatelessWidget {
  const _VerseNumberOrnament({
    required this.verseNumber,
    required this.color,
    required this.size,
  });

  final int verseNumber;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        shape: BoxShape.rectangle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.65), width: 1),
      ),
      child: Text(
        '﴿${toArabicIndicNumber(verseNumber)}﴾',
        style: TextStyle(
          color: color,
          fontSize: size * 0.66,
          fontWeight: FontWeight.w600,
          height: 1.2,
        ),
      ),
    );
  }
}

class _HeldWordCard extends StatelessWidget {
  const _HeldWordCard({
    required this.word,
    required this.onPlayFromHere,
    required this.onClose,
  });

  final QuranWord word;
  final VoidCallback onPlayFromHere;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final s = AppStrings.of(context);
    return GlassCard(
      borderRadius: 20,
      blur: 18,
      fillColor: p.isDark ? const Color(0xEB14201C) : const Color(0xF5FFFFFF),
      borderColor: p.gold.withValues(alpha: 0.5),
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      word.textUthmani,
                      style: TextStyle(
                        color: p.isDark ? p.goldSoft : p.gold,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: p.emerald.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        word.verseKey,
                        style: TextStyle(
                          color: p.emerald,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                if (word.transliteration.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    word.transliteration,
                    style: TextStyle(
                      color: p.textSecondary,
                      fontSize: 12.5,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                if (word.translation.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    word.translation,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          AnimatedPressButton(
            scaleDown: 0.92,
            onTap: onPlayFromHere,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                color: p.emerald,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.play_arrow_rounded, color: p.onAccent, size: 17),
                  const SizedBox(width: 3),
                  Text(
                    s.pick('Play', 'تشغيل'),
                    style: TextStyle(
                      color: p.onAccent,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            onPressed: onClose,
            icon: Icon(Icons.close_rounded, color: p.textMuted, size: 18),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _ReaderPlayerBar extends StatelessWidget {
  const _ReaderPlayerBar({
    required this.reciter,
    required this.isPlaying,
    required this.isBuffering,
    required this.hasWordSegments,
    required this.positionNotifier,
    required this.durationNotifier,
    required this.onTapReciter,
    required this.onTogglePlay,
    required this.onPrevious,
    required this.onNext,
    required this.onSeekFraction,
  });

  final ReaderReciter reciter;
  final bool isPlaying;
  final bool isBuffering;
  final bool hasWordSegments;
  final ValueNotifier<Duration> positionNotifier;
  final ValueNotifier<Duration> durationNotifier;
  final VoidCallback onTapReciter;
  final VoidCallback onTogglePlay;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<double> onSeekFraction;

  String _formatDuration(Duration d) {
    final totalSecs = d.inSeconds;
    final mins = totalSecs ~/ 60;
    final secs = (totalSecs % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final s = AppStrings.of(context);
    final pillBg =
        p.isDark ? const Color(0xEB1B1E1D) : const Color(0xF5EFE8D8);
    final primaryInk =
        p.isDark ? const Color(0xFFF5F6F4) : const Color(0xFF1A1713);
    final secondaryInk =
        p.isDark ? const Color(0xFFA2ACA8) : const Color(0xFF6B6256);
    final playCircleBg =
        p.isDark ? const Color(0xFFF2F5F3) : const Color(0xFF1E1B16);
    final playCircleIcon =
        p.isDark ? const Color(0xFF0A110E) : const Color(0xFFFAF6EE);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: pillBg,
        borderRadius: BorderRadius.circular(36),
        border: Border.all(
          color: p.isDark
              ? Colors.white.withValues(alpha: 0.12)
              : const Color(0xFFCABEA7).withValues(alpha: 0.55),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: p.isDark ? 0.55 : 0.14),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ValueListenableBuilder<Duration>(
              valueListenable: durationNotifier,
              builder: (_, dur, _) => ValueListenableBuilder<Duration>(
                valueListenable: positionNotifier,
                builder: (_, pos, _) {
                  final frac = dur.inMilliseconds > 0
                      ? (pos.inMilliseconds / dur.inMilliseconds)
                            .clamp(0.0, 1.0)
                            .toDouble()
                      : 0.0;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (details) {
                      final box = context.findRenderObject() as RenderBox?;
                      if (box == null || box.size.width <= 0) return;
                      onSeekFraction(
                        (details.localPosition.dx / box.size.width)
                            .clamp(0.0, 1.0),
                      );
                    },
                    child: SizedBox(
                      height: 3,
                      child: LinearProgressIndicator(
                        value: frac,
                        backgroundColor: Colors.transparent,
                        valueColor: AlwaysStoppedAnimation<Color>(p.gold),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
              child: Row(
                children: [
                  Expanded(
                    child: AnimatedPressButton(
                      scaleDown: 0.97,
                      haptic: true,
                      onTap: onTapReciter,
                      child: Semantics(
                        button: true,
                        label: s.pick('Change Reciter', 'تغيير القارئ'),
                        child: Row(
                          children: [
                            _ReciterPortrait(
                              imageAsset: reciter.imageAsset,
                              size: 46,
                              highlight: true,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          s.isArabic
                                              ? reciter.arabicName
                                              : reciter.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: primaryInk,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 14.5,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        color: secondaryInk,
                                        size: 18,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 1),
                                  ValueListenableBuilder<Duration>(
                                    valueListenable: durationNotifier,
                                    builder: (_, dur, _) =>
                                        ValueListenableBuilder<Duration>(
                                      valueListenable: positionNotifier,
                                      builder: (_, pos, _) {
                                        final syncLabel = hasWordSegments
                                            ? s.pick('Word by word', 'كلمة بكلمة')
                                            : s.pick('Verse sync', 'آية بآية');
                                        final subtitle = dur > Duration.zero
                                            ? '${_formatDuration(pos)} ${s.pick("of", "من")} ${_formatDuration(dur)}'
                                            : (pos > Duration.zero
                                                  ? '${s.pick("Resume", "متابعة")} ${_formatDuration(pos)}'
                                                  : syncLabel);
                                        return Text(
                                          subtitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: secondaryInk,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        );
                                      },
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
                  const SizedBox(width: 4),
                  IconButton(
                    onPressed: onPrevious,
                    icon: Icon(
                      Icons.skip_previous_rounded,
                      color: primaryInk,
                      size: 24,
                    ),
                    tooltip: s.pick('Previous verse', 'الآية السابقة'),
                    visualDensity: VisualDensity.compact,
                  ),
                  AnimatedPressButton(
                    scaleDown: 0.90,
                    haptic: true,
                    onTap: onTogglePlay,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: playCircleBg,
                        shape: BoxShape.circle,
                      ),
                      child: isBuffering
                          ? Padding(
                              padding: const EdgeInsets.all(13),
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: playCircleIcon,
                              ),
                            )
                          : Icon(
                              isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              color: playCircleIcon,
                              size: 28,
                            ),
                    ),
                  ),
                  IconButton(
                    onPressed: onNext,
                    icon: Icon(
                      Icons.skip_next_rounded,
                      color: primaryInk,
                      size: 24,
                    ),
                    tooltip: s.pick('Next verse', 'الآية التالية'),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReciterPortrait extends StatelessWidget {
  const _ReciterPortrait({
    required this.imageAsset,
    required this.size,
    this.highlight = false,
  });

  final String imageAsset;
  final double size;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(1.8),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: highlight
              ? p.gold.withValues(alpha: 0.7)
              : p.glassBorder,
          width: 1.4,
        ),
      ),
      child: ClipOval(
        child: Image.asset(
          imageAsset,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          errorBuilder: (_, _, _) => ColoredBox(
            color: p.surfaceElevated,
            child: Icon(Icons.person_rounded, color: p.textSecondary, size: 22),
          ),
        ),
      ),
    );
  }
}
