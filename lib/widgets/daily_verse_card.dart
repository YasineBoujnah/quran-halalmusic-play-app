import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../data/daily_verses_catalog.dart';
import 'glass_surface.dart';

/// Luxury frosted-glass Daily Verse (`آية اليوم`) card with Surah navigation,
/// cyclic verse browsing, and a high-resolution shareable Story Poster sheet.
class DailyVerseCard extends StatefulWidget {
  const DailyVerseCard({
    super.key,
    required this.onReadSurah,
    this.referenceDate,
  });

  final ValueChanged<int> onReadSurah;
  final DateTime? referenceDate;

  @override
  State<DailyVerseCard> createState() => _DailyVerseCardState();
}

class _DailyVerseCardState extends State<DailyVerseCard> {
  int _offset = 0;

  DateTime get _baseDate => widget.referenceDate ?? DateTime.now();

  void _nextVerse() {
    HapticFeedback.selectionClick();
    setState(() => _offset += 1);
  }

  Future<void> _openSharePoster(DailyVerse verse) async {
    HapticFeedback.lightImpact();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ShareVersePosterSheet(verse: verse),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final s = AppStrings.of(context);
    final isDark = p.isDark;
    final verse = DailyVersesCatalog.verseAtOffset(_baseDate, _offset);
    final accentGold = isDark ? p.goldSoft : p.gold;

    return GlassCard(
      borderRadius: 24,
      blur: 0,
      fillColor: isDark
          ? Color.lerp(p.glassFill, const Color(0xFF0E3A2D), 0.30)
          : const Color(0xF7FFFFFF),
      borderColor: isDark
          ? p.gold.withValues(alpha: 0.36)
          : const Color(0xFF0A875D).withValues(alpha: 0.18),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header row: gold badge + theme pill + shuffle/next verse button
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4.5,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      p.gold.withValues(alpha: isDark ? 0.24 : 0.18),
                      p.emerald.withValues(alpha: isDark ? 0.16 : 0.10),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: p.gold.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 13.5,
                      color: accentGold,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      s.pick('Daily Verse • آية اليوم', 'آية اليوم'),
                      style: TextStyle(
                        color: accentGold,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.pick(verse.themeEn, verse.themeAr),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.textMuted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              AnimatedPressButton(
                scaleDown: 0.88,
                haptic: true,
                onTap: _nextVerse,
                child: Tooltip(
                  message: s.pick('Next verse', 'آية أخرى'),
                  child: Container(
                    key: const Key('daily-verse-next'),
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: p.isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : const Color(0xFF0E2A21).withValues(alpha: 0.06),
                      shape: BoxShape.circle,
                      border: Border.all(color: p.glassBorder),
                    ),
                    child: Icon(
                      Icons.shuffle_rounded,
                      size: 16,
                      color: p.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Smooth animated verse content
          AnimatedSwitcher(
            duration: AppTheme.mediumMotion,
            switchInCurve: AppTheme.smoothCurve,
            switchOutCurve: Curves.easeInCubic,
            child: Column(
              key: ValueKey<String>(
                '${verse.surahNumber}:${verse.ayahNumber}:$_offset',
              ),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Directionality(
                  textDirection: TextDirection.rtl,
                  child: Text(
                    verse.arabicText,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      height: 1.75,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '"${verse.englishTranslation}"',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: p.textSecondary,
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  s.pick(verse.referenceEn, verse.referenceAr),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: accentGold,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Action pills: Read Surah & Share Poster
          Row(
            children: [
              Expanded(
                child: AnimatedPressButton(
                  scaleDown: 0.96,
                  haptic: true,
                  onTap: () => widget.onReadSurah(verse.surahNumber),
                  child: Container(
                    key: const Key('daily-verse-read'),
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: p.isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : const Color(0xFF0E2A21).withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: p.emerald.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.auto_stories_rounded,
                          size: 16,
                          color: p.emerald,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            s.pick('Read Surah', 'اقرأ السورة'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AnimatedPressButton(
                  scaleDown: 0.96,
                  haptic: true,
                  onTap: () => _openSharePoster(verse),
                  child: Container(
                    key: const Key('daily-verse-share'),
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF22C58B), Color(0xFFD5A94E)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: p.emerald.withValues(
                            alpha: isDark ? 0.28 : 0.20,
                          ),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.share_rounded,
                          size: 16,
                          color: Color(0xFF061610),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            s.pick('Share Poster', 'مشاركة كصورة'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF061610),
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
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
    );
  }
}

enum _PosterTheme { emeraldNight, goldRoyal, warmParchment }

class _ShareVersePosterSheet extends StatefulWidget {
  const _ShareVersePosterSheet({required this.verse});

  final DailyVerse verse;

  @override
  State<_ShareVersePosterSheet> createState() => _ShareVersePosterSheetState();
}

class _ShareVersePosterSheetState extends State<_ShareVersePosterSheet> {
  static const _shareChannel = MethodChannel('com.noorify.app.quran_app/share');
  final GlobalKey _posterKey = GlobalKey();
  _PosterTheme _theme = _PosterTheme.emeraldNight;
  bool _sharing = false;

  String _themeLabel(_PosterTheme theme, AppStrings s) => switch (theme) {
    _PosterTheme.emeraldNight => s.pick('Emerald Night', 'زمردي ليلي'),
    _PosterTheme.goldRoyal => s.pick('Gold Royal', 'ذهبي ملكي'),
    _PosterTheme.warmParchment => s.pick('Warm Parchment', 'رقّ دافئ'),
  };

  Future<void> _sharePoster(AppStrings s) async {
    if (_sharing) return;
    setState(() => _sharing = true);
    final verse = widget.verse;
    final caption =
        '${verse.arabicText}\n\n"${verse.englishTranslation}"\n— ${verse.referenceEn}\n\nSakinah • sakinah-download.vercel.app';

    try {
      final boundary =
          _posterKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Poster boundary unavailable.');
      }

      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      image.dispose();
      if (byteData == null) {
        throw StateError('Failed to encode poster PNG.');
      }

      final tmpDir = await getTemporaryDirectory();
      final outDir = Directory('${tmpDir.path}/shared_verses');
      if (!await outDir.exists()) {
        await outDir.create(recursive: true);
      }
      final file = File('${outDir.path}/sakinah_daily_verse.png');
      await file.writeAsBytes(byteData.buffer.asUint8List(), flush: true);

      final shared = await _shareChannel.invokeMethod<bool>('shareImageFile', {
        'filePath': file.path,
        'text': caption,
        'subject': 'Sakinah • Daily Verse',
      });

      if (shared != true) {
        throw MissingPluginException('Share handler returned false');
      }
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: caption));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              s.pick(
                'Verse copied to clipboard! (Image share works on Android.)',
                'تم نسخ الآية! (مشاركة الصورة متاحة على أندرويد.)',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _copyText(AppStrings s) async {
    final v = widget.verse;
    final caption =
        '${v.arabicText}\n\n"${v.englishTranslation}"\n— ${v.referenceEn}';
    await Clipboard.setData(ClipboardData(text: caption));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.pick('Verse copied to clipboard.', 'تم نسخ الآية.')),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final s = AppStrings.of(context);
    final maxH = MediaQuery.sizeOf(context).height * 0.90;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: Container(
          decoration: BoxDecoration(
            color: p.isDark ? p.surfaceElevated : p.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: p.glassBorder),
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.divider,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.pick('Share Verse Poster', 'مشاركة ملصق الآية'),
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: s.pick('Copy text', 'نسخ النص'),
                      onPressed: () => _copyText(s),
                      icon: Icon(Icons.copy_rounded, color: p.textSecondary),
                    ),
                    IconButton(
                      tooltip: s.pick('Close', 'إغلاق'),
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: Icon(Icons.close_rounded, color: p.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Theme picker pills
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: _PosterTheme.values.map((t) {
                    final selected = _theme == t;
                    return AnimatedPressButton(
                      scaleDown: 0.94,
                      haptic: true,
                      onTap: () => setState(() => _theme = t),
                      child: AnimatedContainer(
                        duration: AppTheme.fastMotion,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? p.emerald
                              : p.glassFill,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: selected ? p.emerald : p.glassBorder,
                          ),
                        ),
                        child: Text(
                          _themeLabel(t, s),
                          style: TextStyle(
                            color: selected ? p.onAccent : p.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                // Capturable high-resolution Story Poster
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 340),
                    child: RepaintBoundary(
                      key: _posterKey,
                      child: _StoryPosterArtwork(
                        verse: widget.verse,
                        theme: _theme,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Primary Share CTA
                AnimatedPressButton(
                  scaleDown: 0.97,
                  haptic: true,
                  onTap: _sharing ? null : () => _sharePoster(s),
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF22C58B), Color(0xFF0D9468)],
                      ),
                      borderRadius: BorderRadius.circular(25),
                      boxShadow: [
                        BoxShadow(
                          color: p.emerald.withValues(alpha: 0.30),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Center(
                      child: _sharing
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Color(0xFF04130D),
                              ),
                            )
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.share_rounded,
                                  color: Color(0xFF04130D),
                                  size: 19,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    s.pick(
                                      'Share to WhatsApp / Stories',
                                      'مشاركة في واتساب أو الستوري',
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFF04130D),
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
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
          ),
        ),
      ),
    );
  }
}

class _StoryPosterArtwork extends StatelessWidget {
  const _StoryPosterArtwork({
    required this.verse,
    required this.theme,
  });

  final DailyVerse verse;
  final _PosterTheme theme;

  @override
  Widget build(BuildContext context) {
    final (
      List<Color> bgColors,
      Color glowColor,
      Color borderColor,
      Color titleColor,
      Color bodyColor,
      Color accentColor,
      Color mutedColor,
    ) = switch (theme) {
      _PosterTheme.emeraldNight => (
        const [Color(0xFF071913), Color(0xFF0D2B22), Color(0xFF050E0B)],
        const Color(0xFF22C58B),
        const Color(0xFFE2C275),
        const Color(0xFFF6FAF8),
        const Color(0xFFD5E2DC),
        const Color(0xFFF3DDA2),
        const Color(0xFF8AA49A),
      ),
      _PosterTheme.goldRoyal => (
        const [Color(0xFF1F1607), Color(0xFF3A290D), Color(0xFF120C04)],
        const Color(0xFFE2C275),
        const Color(0xFFF3DDA2),
        const Color(0xFFFFFAF0),
        const Color(0xFFEADFC7),
        const Color(0xFFF3DDA2),
        const Color(0xFFBBA981),
      ),
      _PosterTheme.warmParchment => (
        const [Color(0xFFFCF8EE), Color(0xFFF3ECDA), Color(0xFFEAE1C8)],
        const Color(0xFF0D9468),
        const Color(0xFFB48625),
        const Color(0xFF10241D),
        const Color(0xFF374F46),
        const Color(0xFF9A6F18),
        const Color(0xFF6B7B72),
      ),
    };

    return AspectRatio(
      aspectRatio: 4 / 5,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: bgColors,
          ),
          border: Border.all(
            color: borderColor.withValues(alpha: 0.65),
            width: 1.6,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.30),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24.5),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Soft radial glow behind the ayah
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.1),
                    radius: 0.85,
                    colors: [
                      glowColor.withValues(alpha: 0.24),
                      glowColor.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
              // Inner delicate frame
              Padding(
                padding: const EdgeInsets.all(14),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: borderColor.withValues(alpha: 0.28),
                      width: 0.9,
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Brand calligraphy header
                      Column(
                        children: [
                          Text(
                            'سَكِينَة',
                            style: TextStyle(
                              color: accentColor,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'DAILY VERSE • آية اليوم',
                            style: TextStyle(
                              color: mutedColor,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.6,
                            ),
                          ),
                        ],
                      ),

                      // Centered verse & translation
                      Column(
                        children: [
                          Directionality(
                            textDirection: TextDirection.rtl,
                            child: Text(
                              verse.arabicText,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: titleColor,
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                                height: 1.8,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            width: 48,
                            height: 1.4,
                            decoration: BoxDecoration(
                              color: borderColor.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            '"${verse.englishTranslation}"',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: bodyColor,
                              fontSize: 12.5,
                              fontStyle: FontStyle.italic,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            verse.referenceEn,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: accentColor,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),

                      // Watermark footer
                      Text(
                        'sakinah-download.vercel.app',
                        style: TextStyle(
                          color: mutedColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.6,
                        ),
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
