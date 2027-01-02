import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../data/adhkar_catalog.dart';
import '../widgets/glass_surface.dart';

/// Daily Adhkar checklists and tactile frosted-glass Tasbih counter.
class AdhkarTasbihScreen extends StatefulWidget {
  const AdhkarTasbihScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<AdhkarTasbihScreen> createState() => _AdhkarTasbihScreenState();
}

class _AdhkarTasbihScreenState extends State<AdhkarTasbihScreen> {
  static const _adhkarDateKey = 'sakinah_adhkar_date_v1';
  static const _adhkarCountsKey = 'sakinah_adhkar_counts_v1';
  static const _tasbihCountKey = 'sakinah_tasbih_count_v1';
  static const _tasbihTotalKey = 'sakinah_tasbih_lifetime_v1';
  static const _tasbihTargetKey = 'sakinah_tasbih_target_v1';
  static const _tasbihPhraseKey = 'sakinah_tasbih_phrase_v1';

  late int _activeTab;
  AdhkarCategory _category = AdhkarCategory.morning;
  SharedPreferences? _prefs;

  final Map<String, int> _adhkarCounts = {};
  int _tasbihPhraseIndex = 0;
  int _tasbihCount = 0;
  int _tasbihLifetimeTotal = 0;
  int? _tasbihTarget = 33; // 33, 99, or null for infinity
  bool _justCompletedTarget = false;

  static String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab.clamp(0, 1);
    _loadState();
  }

  Future<void> _loadState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final today = _todayKey();
      final savedDate = prefs.getString(_adhkarDateKey);
      final Map<String, int> loadedCounts = {};

      if (savedDate == today) {
        final raw = prefs.getString(_adhkarCountsKey);
        if (raw != null && raw.isNotEmpty) {
          final decoded = jsonDecode(raw) as Map<String, dynamic>;
          for (final entry in decoded.entries) {
            final value = entry.value;
            if (value is int) loadedCounts[entry.key] = value;
          }
        }
      } else {
        await prefs.setString(_adhkarDateKey, today);
        await prefs.remove(_adhkarCountsKey);
      }

      final phraseIdx = prefs.getInt(_tasbihPhraseKey) ?? 0;
      final savedTarget = prefs.getInt(_tasbihTargetKey);

      if (!mounted) return;
      setState(() {
        _prefs = prefs;
        _adhkarCounts
          ..clear()
          ..addAll(loadedCounts);
        _tasbihCount = prefs.getInt(_tasbihCountKey) ?? 0;
        _tasbihLifetimeTotal = prefs.getInt(_tasbihTotalKey) ?? 0;
        _tasbihPhraseIndex = phraseIdx.clamp(
          0,
          AdhkarCatalog.tasbihPhrases.length - 1,
        );
        if (savedTarget == null) {
          _tasbihTarget = 33;
        } else {
          _tasbihTarget = savedTarget <= 0 ? null : savedTarget;
        }
      });
    } catch (_) {
      // Safe fallback in environments without platform preferences.
    }
  }

  Future<void> _persistAdhkar() async {
    final prefs = _prefs;
    if (prefs == null) return;
    await prefs.setString(_adhkarDateKey, _todayKey());
    await prefs.setString(_adhkarCountsKey, jsonEncode(_adhkarCounts));
  }

  Future<void> _persistTasbih() async {
    final prefs = _prefs;
    if (prefs == null) return;
    await prefs.setInt(_tasbihCountKey, _tasbihCount);
    await prefs.setInt(_tasbihTotalKey, _tasbihLifetimeTotal);
    await prefs.setInt(_tasbihTargetKey, _tasbihTarget ?? 0);
    await prefs.setInt(_tasbihPhraseKey, _tasbihPhraseIndex);
  }

  void _incrementDhikr(DhikrItem item) {
    final current = _adhkarCounts[item.id] ?? 0;
    if (current >= item.targetCount) return;

    final next = current + 1;
    setState(() {
      _adhkarCounts[item.id] = next;
    });
    if (next >= item.targetCount) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    _persistAdhkar();
  }

  void _resetCategory() {
    final items = AdhkarCatalog.forCategory(_category);
    setState(() {
      for (final item in items) {
        _adhkarCounts.remove(item.id);
      }
    });
    HapticFeedback.selectionClick();
    _persistAdhkar();
  }

  void _incrementTasbih() {
    final target = _tasbihTarget;
    final next = _tasbihCount + 1;
    final reachedTarget = target != null && next == target;

    setState(() {
      _tasbihCount = next;
      _tasbihLifetimeTotal += 1;
      _justCompletedTarget = reachedTarget;
    });

    if (reachedTarget) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.lightImpact();
    }
    _persistTasbih();
  }

  void _resetTasbih() {
    setState(() {
      _tasbihCount = 0;
      _justCompletedTarget = false;
    });
    HapticFeedback.selectionClick();
    _persistTasbih();
  }

  void _setTasbihTarget(int? target) {
    setState(() {
      _tasbihTarget = target;
      _tasbihCount = 0;
      _justCompletedTarget = false;
    });
    HapticFeedback.selectionClick();
    _persistTasbih();
  }

  void _selectPhrase(int index) {
    setState(() {
      _tasbihPhraseIndex = index;
      _tasbihCount = 0;
      _justCompletedTarget = false;
    });
    HapticFeedback.selectionClick();
    _persistTasbih();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final s = AppStrings.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
                child: Row(
                  children: [
                    AnimatedPressButton(
                      haptic: true,
                      onTap: () => Navigator.of(context).maybePop(),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: p.glassFill,
                          shape: BoxShape.circle,
                          border: Border.all(color: p.glassBorder),
                        ),
                        child: Icon(
                          Icons.arrow_back_rounded,
                          color: p.textPrimary,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        s.pick('Adhkar & Tasbih', 'أذكار وتسبيح'),
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Main segmented tab bar (Adhkar | Tasbih)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _SegmentedBar(
                  labels: [
                    s.pick('Adhkar', 'الأذكار'),
                    s.pick('Tasbih', 'التسبيح'),
                  ],
                  selectedIndex: _activeTab,
                  palette: p,
                  onSelected: (index) {
                    HapticFeedback.selectionClick();
                    setState(() => _activeTab = index);
                  },
                ),
              ),
              const SizedBox(height: 12),

              // Body
              Expanded(
                child: AnimatedSwitcher(
                  duration: AppTheme.mediumMotion,
                  switchInCurve: AppTheme.smoothCurve,
                  child: _activeTab == 0
                      ? _buildAdhkarTab(p, s)
                      : _buildTasbihTab(p, s),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAdhkarTab(SakinahColors p, AppStrings s) {
    final items = AdhkarCatalog.forCategory(_category);
    final completedCount = items
        .where((i) => (_adhkarCounts[i.id] ?? 0) >= i.targetCount)
        .length;
    final progress = items.isEmpty ? 0.0 : completedCount / items.length;

    return ListView(
      key: ValueKey('adhkar-${_category.id}'),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 36),
      children: [
        // Category pills
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final cat in AdhkarCategory.values)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: AnimatedPressButton(
                    haptic: true,
                    onTap: () => setState(() => _category = cat),
                    child: AnimatedContainer(
                      duration: AppTheme.fastMotion,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: _category == cat ? p.emerald : p.glassFill,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _category == cat ? p.emerald : p.glassBorder,
                        ),
                      ),
                      child: Text(
                        s.pick(cat.titleEn, cat.titleAr),
                        style: TextStyle(
                          color: _category == cat
                              ? p.onAccent
                              : p.textSecondary,
                          fontSize: 13,
                          fontWeight: _category == cat
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Daily completion summary bar
        GlassCard(
          blur: 0,
          fillColor: p.glassFill,
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(
                    completedCount == items.length && items.isNotEmpty
                        ? Icons.verified_rounded
                        : Icons.auto_awesome_rounded,
                    color: completedCount == items.length && items.isNotEmpty
                        ? p.emerald
                        : p.gold,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.pick(
                        '$completedCount / ${items.length} completed today',
                        'تم إتمام $completedCount من ${items.length} اليوم',
                      ),
                      style: TextStyle(
                        color: p.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _resetCategory,
                    style: TextButton.styleFrom(
                      foregroundColor: p.textSecondary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: Text(
                      s.pick('Reset', 'إعادة'),
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: p.surfaceHighlight,
                  valueColor: AlwaysStoppedAnimation<Color>(p.emerald),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Adhkar cards
        for (final item in items) ...[
          _DhikrCard(
            item: item,
            count: _adhkarCounts[item.id] ?? 0,
            palette: p,
            strings: s,
            onTap: () => _incrementDhikr(item),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildTasbihTab(SakinahColors p, AppStrings s) {
    final phrase = AdhkarCatalog.tasbihPhrases[_tasbihPhraseIndex];
    final target = _tasbihTarget;
    final progress = target == null
        ? (_tasbihCount % 33) / 33.0
        : (_tasbihCount / target).clamp(0.0, 1.0);
    final completed = target != null && _tasbihCount >= target;

    return SingleChildScrollView(
      key: const ValueKey('tasbih-tab'),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 36),
      child: Column(
        children: [
          // Phrase selector chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < AdhkarCatalog.tasbihPhrases.length; i++)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: AnimatedPressButton(
                      haptic: true,
                      onTap: () => _selectPhrase(i),
                      child: AnimatedContainer(
                        duration: AppTheme.fastMotion,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: _tasbihPhraseIndex == i
                              ? p.emerald
                              : p.glassFill,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: _tasbihPhraseIndex == i
                                ? p.emerald
                                : p.glassBorder,
                          ),
                        ),
                        child: Text(
                          s.isArabic
                              ? AdhkarCatalog.tasbihPhrases[i].arabic
                              : AdhkarCatalog.tasbihPhrases[i].transliteration,
                          style: TextStyle(
                            color: _tasbihPhraseIndex == i
                                ? p.onAccent
                                : p.textSecondary,
                            fontSize: 12.5,
                            fontWeight: _tasbihPhraseIndex == i
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Selected phrase glass card
          GlassCard(
            blur: 0,
            fillColor: p.glassFill,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Column(
              children: [
                Text(
                  phrase.arabic,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  phrase.transliteration,
                  style: TextStyle(
                    color: p.emerald,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  s.pick(phrase.meaningEn, phrase.meaningAr),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: p.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Target mode segmented pills (33 | 99 | ∞)
          SizedBox(
            width: 240,
            child: _SegmentedBar(
              labels: const ['33', '99', '∞'],
              selectedIndex: target == 33
                  ? 0
                  : target == 99
                  ? 1
                  : 2,
              palette: p,
              onSelected: (idx) {
                _setTasbihTarget(
                  idx == 0
                      ? 33
                      : idx == 1
                      ? 99
                      : null,
                );
              },
            ),
          ),
          const SizedBox(height: 28),

          // Large tactile frosted-glass orb counter in thumb zone
          AnimatedPressButton(
            key: const Key('tasbih-orb-button'),
            scaleDown: 0.94,
            onTap: _incrementTasbih,
            child: RepaintBoundary(
              child: SizedBox(
                width: 236,
                height: 236,
                child: CustomPaint(
                  painter: _TasbihRingPainter(
                    progress: progress,
                    completed: completed,
                    palette: p,
                  ),
                  child: Center(
                    child: Container(
                      width: 194,
                      height: 194,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          center: const Alignment(-0.25, -0.35),
                          radius: 1.0,
                          colors: completed
                              ? [
                                  p.emerald.withValues(
                                    alpha: p.isDark ? 0.34 : 0.22,
                                  ),
                                  p.isDark
                                      ? p.surfaceElevated.withValues(alpha: 0.92)
                                      : p.surface.withValues(alpha: 0.98),
                                ]
                              : [
                                  p.emerald.withValues(
                                    alpha: p.isDark ? 0.18 : 0.12,
                                  ),
                                  p.isDark
                                      ? p.glassFill
                                      : p.surface.withValues(alpha: 0.98),
                                ],
                        ),
                      border: Border.all(
                        color: completed
                            ? p.emerald
                            : p.gold.withValues(alpha: 0.45),
                        width: completed ? 2.2 : 1.4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: (completed ? p.emerald : p.gold).withValues(
                            alpha: p.isDark ? 0.24 : 0.18,
                          ),
                          blurRadius: 30,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$_tasbihCount',
                          key: const Key('tasbih-count-text'),
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 56,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -2,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          target == null
                              ? s.pick('Tap to count', 'اضغط للتسبيح')
                              : _justCompletedTarget
                              ? s.pick('MashaAllah! Completed', 'ما شاء الله! اكتمل')
                              : s.pick('of $target', 'من $target'),
                          style: TextStyle(
                            color: completed ? p.emerald : p.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Reset & Lifetime Total bar
          GlassCard(
            blur: 0,
            fillColor: p.glassFill,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(Icons.insights_rounded, color: p.gold, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.pick('Lifetime Total', 'الإجمالي الكلي'),
                        style: TextStyle(
                          color: p.textSecondary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '$_tasbihLifetimeTotal',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedPressButton(
                  key: const Key('tasbih-reset-button'),
                  onTap: _resetTasbih,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: p.surfaceHighlight.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.glassBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.refresh_rounded,
                          color: p.textPrimary,
                          size: 16,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          s.pick('Reset', 'إعادة'),
                          style: TextStyle(
                            color: p.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DhikrCard extends StatelessWidget {
  const _DhikrCard({
    required this.item,
    required this.count,
    required this.palette,
    required this.strings,
    required this.onTap,
  });

  final DhikrItem item;
  final int count;
  final SakinahColors palette;
  final AppStrings strings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final s = strings;
    final done = count >= item.targetCount;
    final progress = (count / item.targetCount).clamp(0.0, 1.0);

    return GlassCard(
      blur: 0,
      fillColor: done
          ? p.emerald.withValues(alpha: p.isDark ? 0.10 : 0.07)
          : p.glassFill,
      onTap: onTap,
      borderColor: done ? p.emerald.withValues(alpha: 0.55) : p.glassBorder,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: (done ? p.emerald : p.gold).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  item.source,
                  style: TextStyle(
                    color: done ? p.emerald : (p.isDark ? p.goldSoft : p.gold),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              AnimatedContainer(
                duration: AppTheme.fastMotion,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: done ? p.emerald : p.surfaceHighlight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (done) ...[
                      Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: p.onAccent,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      '$count / ${item.targetCount}',
                      style: TextStyle(
                        color: done ? p.onAccent : p.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            item.arabic,
            textAlign: TextAlign.right,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              height: 1.75,
            ),
          ),
          if (!s.isArabic) ...[
            const SizedBox(height: 10),
            Text(
              item.transliteration,
              style: TextStyle(
                color: p.emerald,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              item.translation,
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: p.surfaceHighlight,
              valueColor: AlwaysStoppedAnimation<Color>(
                done ? p.emerald : p.gold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentedBar extends StatelessWidget {
  const _SegmentedBar({
    required this.labels,
    required this.selectedIndex,
    required this.palette,
    required this.onSelected,
  });

  final List<String> labels;
  final int selectedIndex;
  final SakinahColors palette;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final alignX = labels.length <= 1
        ? 0.0
        : -1.0 + (2.0 * selectedIndex / (labels.length - 1));

    return Container(
      height: 42,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.surfaceHighlight.withValues(alpha: p.isDark ? 0.65 : 0.72),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.glassBorder),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth / labels.length;
          return Stack(
            children: [
              AnimatedAlign(
                duration: AppTheme.mediumMotion,
                curve: AppTheme.smoothCurve,
                alignment: AlignmentDirectional(alignX, 0),
                child: Container(
                  width: width,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    color: p.emerald,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < labels.length; i++)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onSelected(i),
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: AppTheme.fastMotion,
                            style: TextStyle(
                              color: selectedIndex == i
                                  ? p.onAccent
                                  : p.textSecondary,
                              fontSize: 13.5,
                              fontWeight: selectedIndex == i
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                            child: Text(labels[i]),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TasbihRingPainter extends CustomPainter {
  const _TasbihRingPainter({
    required this.progress,
    required this.completed,
    required this.palette,
  });

  final double progress;
  final bool completed;
  final SakinahColors palette;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 8;

    final trackPaint = Paint()
      ..color = palette.surfaceHighlight.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    final sweepPaint = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: 3 * math.pi / 2,
        colors: completed
            ? [palette.emerald, palette.emeraldSoft, palette.emerald]
            : [palette.emerald, palette.gold, palette.emeraldSoft],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7.5
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      progress * 2 * math.pi,
      false,
      sweepPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _TasbihRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.completed != completed ||
        oldDelegate.palette != palette;
  }
}
