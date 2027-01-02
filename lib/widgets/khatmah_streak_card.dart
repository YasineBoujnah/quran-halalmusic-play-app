import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../data/quran_juz_catalog.dart';
import '../screens/quran_reader_screen.dart';
import '../services/auth_sync_service.dart';
import '../services/catalog_provider.dart';
import '../services/khatmah_streak_service.dart';
import 'glass_surface.dart';

/// Compact frosted-glass Quran Khatmah & Listening Streak card shown on Home.
class KhatmahStreakCard extends StatelessWidget {
  const KhatmahStreakCard({super.key});

  static const _dayLettersEn = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _dayLettersAr = ['ن', 'ث', 'ر', 'خ', 'ج', 'س', 'ح'];

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final s = AppStrings.of(context);
    final khatmah = context.watch<KhatmahStreakService>();
    final auth = context.watch<AuthSyncService>();

    final streak = khatmah.currentStreakDays;
    final goalPct = (khatmah.dailyGoalProgress * 100).round();
    final surahsDone = khatmah.completedSurahCount;
    final juzDone = khatmah.completedJuzCount;
    final days = khatmah.last7DaysActivity;

    final goalLabel = khatmah.goalType == KhatmahGoalType.hizb
        ? s.pick(
            '${khatmah.todayHizbProgress.toStringAsFixed(1)} / ${khatmah.dailyHizbGoal} Hizb',
            '${khatmah.todayHizbProgress.toStringAsFixed(1)} / ${khatmah.dailyHizbGoal} حزب',
          )
        : s.pick(
            '${khatmah.todayMinutes} / ${khatmah.dailyMinutesGoal} min',
            '${khatmah.todayMinutes} / ${khatmah.dailyMinutesGoal} د',
          );

    return GlassCard(
      key: const Key('home-khatmah-card'),
      blur: 0,
      borderRadius: 22,
      padding: const EdgeInsets.all(15),
      onTap: () {
        HapticFeedback.selectionClick();
        showKhatmahDetailSheet(context);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: (streak > 0 ? p.gold : p.emerald).withValues(
                    alpha: p.isDark ? 0.18 : 0.14,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: (streak > 0 ? p.gold : p.emerald).withValues(
                      alpha: 0.42,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.local_fire_department_rounded,
                      size: 15,
                      color: streak > 0
                          ? (p.isDark ? p.goldSoft : p.gold)
                          : p.emerald,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      s.pick(
                        '$streak day streak',
                        'سلسلة $streak ${streak == 1 ? 'يوم' : 'أيام'}',
                      ),
                      style: TextStyle(
                        color: streak > 0
                            ? (p.isDark ? p.goldSoft : p.gold)
                            : p.emerald,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.pick('Khatmah & Daily Goal', 'الختمة والورد اليومي'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (auth.isSignedIn)
                Tooltip(
                  message: s.pick('Synced to Firebase', 'متزامن مع Firebase'),
                  child: Icon(
                    khatmah.isSyncing
                        ? Icons.cloud_sync_rounded
                        : Icons.cloud_done_rounded,
                    size: 17,
                    color: p.emerald,
                  ),
                ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 19,
                color: p.textMuted,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          s.pick("Today's Goal", 'هدف اليوم'),
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '$goalLabel ($goalPct%)',
                          style: TextStyle(
                            color: khatmah.dailyGoalMet
                                ? p.emerald
                                : p.textPrimary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: khatmah.dailyGoalProgress,
                        minHeight: 7,
                        backgroundColor: p.divider,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          khatmah.dailyGoalMet ? p.gold : p.emerald,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              // 7-day mini activity pills
              Row(
                children: [
                  for (final d in days)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 5),
                      child: Container(
                        width: 22,
                        height: 22,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: d.active
                              ? p.emerald
                              : p.surfaceElevated.withValues(alpha: 0.7),
                          border: Border.all(
                            color: d.active ? p.emerald : p.glassBorder,
                          ),
                        ),
                        child: Text(
                          s.isArabic
                              ? _dayLettersAr[(d.weekday - 1).clamp(0, 6)]
                              : _dayLettersEn[(d.weekday - 1).clamp(0, 6)],
                          style: TextStyle(
                            color: d.active ? p.onAccent : p.textMuted,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: p.surfaceElevated.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.glassBorder),
                ),
                child: Text(
                  s.pick(
                    '$juzDone/30 Juz • $surahsDone/114',
                    '$juzDone/٣٠ جزء • $surahsDone/١١٤',
                  ),
                  style: TextStyle(
                    color: p.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Compact Read vs Listen + Medals summary strip on Home
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: p.emerald.withValues(alpha: p.isDark ? 0.12 : 0.08),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: p.emerald.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.headphones_rounded,
                        size: 13,
                        color: p.emerald,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          s.pick(
                            '${khatmah.totalListenMinutes}m Listen • ${khatmah.totalReadMinutes}m Read',
                            '${khatmah.totalListenMinutes}د استماع • ${khatmah.totalReadMinutes}د قراءة',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Container(
                key: const Key('home-khatmah-medals-pill'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: p.gold.withValues(alpha: p.isDark ? 0.16 : 0.12),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: p.gold.withValues(alpha: 0.36)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.emoji_events_rounded,
                      size: 13,
                      color: p.isDark ? p.goldSoft : p.gold,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      s.pick(
                        '${khatmah.unlockedMedalCount}/${KhatmahMedal.catalog.length} Medals',
                        '${khatmah.unlockedMedalCount}/${KhatmahMedal.catalog.length} أوسمة',
                      ),
                      style: TextStyle(
                        color: p.isDark ? p.goldSoft : p.gold,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Interactive bottom sheet to configure daily goal, view 30-Juz progress,
/// mark/open Surahs, and manually trigger Firebase sync.
Future<void> showKhatmahDetailSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => const _KhatmahDetailSheet(),
  );
}

class _KhatmahDetailSheet extends StatelessWidget {
  const _KhatmahDetailSheet();

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final s = AppStrings.of(context);
    final khatmah = context.watch<KhatmahStreakService>();
    final auth = context.watch<AuthSyncService>();
    final catalog = context.watch<CatalogProvider>();

    final completed = khatmah.completedSurahs;
    final pct = (khatmah.khatmahProgress * 100).round();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: GlassCard(
          borderRadius: 28,
          blur: 14,
          fillColor: p.isDark
              ? const Color(0xF20D1613)
              : const Color(0xFAFFFFFF),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.84,
            ),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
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
                  Row(
                    children: [
                      Icon(Icons.auto_stories_rounded, color: p.gold, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          s.pick(
                            'Quran Khatmah & Streak',
                            'الختمة وسلسلة التلاوة',
                          ),
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (auth.isSignedIn)
                        IconButton(
                          tooltip: s.pick('Sync to Firebase', 'مزامنة سحابية'),
                          onPressed: khatmah.isSyncing
                              ? null
                              : () async {
                                  HapticFeedback.lightImpact();
                                  await khatmah.syncWithFirebaseBackend(
                                    email: auth.account!.email,
                                    idToken: auth.googleIdToken,
                                  );
                                },
                          icon: khatmah.isSyncing
                              ? SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: p.emerald,
                                  ),
                                )
                              : Icon(
                                  Icons.cloud_sync_rounded,
                                  color: p.emerald,
                                ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // KPI Summary Row
                  Row(
                    children: [
                      Expanded(
                        child: _StatTile(
                          label: s.pick('Streak', 'السلسلة'),
                          value: s.pick(
                            '${khatmah.currentStreakDays}d',
                            '${khatmah.currentStreakDays} يوم',
                          ),
                          sub: s.pick(
                            'Best ${khatmah.longestStreakDays}d',
                            'الأفضل ${khatmah.longestStreakDays}',
                          ),
                          accent: p.gold,
                          palette: p,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _StatTile(
                          label: s.pick('Juz Done', 'الأجزاء'),
                          value: '${khatmah.completedJuzCount}/30',
                          sub: '$pct%',
                          accent: p.emerald,
                          palette: p,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _StatTile(
                          label: s.pick('Surahs', 'السور'),
                          value: '${khatmah.completedSurahCount}/114',
                          sub: khatmah.khatmahCount > 0
                              ? s.pick(
                                  '${khatmah.khatmahCount} Khatmah',
                                  '${khatmah.khatmahCount} ختمة',
                                )
                              : s.pick('In progress', 'قيد الإنجاز'),
                          accent: const Color(0xFF14B8A6),
                          palette: p,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Daily Goal Selector
                  Text(
                    s.pick('Daily Reading / Listening Goal', 'الورد اليومي'),
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final mins in const [10, 15, 30])
                        _GoalChip(
                          key: Key('khatmah-goal-${mins}m'),
                          label: s.pick('$mins min / day', '$mins دقيقة / يوم'),
                          selected:
                              khatmah.goalType == KhatmahGoalType.minutes &&
                              khatmah.dailyMinutesGoal == mins,
                          palette: p,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            khatmah.setDailyGoal(
                              type: KhatmahGoalType.minutes,
                              minutes: mins,
                            );
                          },
                        ),
                      for (final hizb in const [1, 2])
                        _GoalChip(
                          key: Key('khatmah-goal-${hizb}hizb'),
                          label: s.pick('$hizb Hizb / day', '$hizb حزب / يوم'),
                          selected:
                              khatmah.goalType == KhatmahGoalType.hizb &&
                              khatmah.dailyHizbGoal == hizb,
                          palette: p,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            khatmah.setDailyGoal(
                              type: KhatmahGoalType.hizb,
                              hizb: hizb,
                            );
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Read vs Listen Statistics + 7-day stacked bar chart
                  _ReadListenStatsSection(khatmah: khatmah, palette: p, s: s),
                  const SizedBox(height: 16),

                  // Medals & Streak Badges (7-day, 30-day, etc.)
                  _MedalsShowcaseSection(khatmah: khatmah, palette: p, s: s),
                  const SizedBox(height: 16),

                  // 30-Juz Visual Progress Grid
                  Row(
                    children: [
                      Text(
                        s.pick('30 Juz Progress', 'تقدم الأجزاء الثلاثين'),
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        s.pick(
                          'Tap any Juz to read',
                          'اضغط على جزء للقراءة',
                        ),
                        style: TextStyle(color: p.textMuted, fontSize: 11),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 6,
                      mainAxisSpacing: 6,
                      crossAxisSpacing: 6,
                      childAspectRatio: 1.15,
                    ),
                    itemCount: QuranJuzCatalog.allJuz.length,
                    itemBuilder: (_, idx) {
                      final juz = QuranJuzCatalog.allJuz[idx];
                      final done = QuranJuzCatalog.isJuzCompleted(
                        juz,
                        completed,
                      );
                      final partial =
                          !done &&
                          QuranJuzCatalog.juzProgress(juz, completed) > 0;
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          Navigator.of(context).pop();
                          Navigator.of(context).push(
                            AppTheme.smoothRoute<void>(
                              QuranReaderScreen(
                                initialSurahNumber: juz.startSurah,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: done
                                ? p.emerald.withValues(alpha: 0.22)
                                : partial
                                ? p.gold.withValues(alpha: 0.16)
                                : p.surfaceElevated.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: done
                                  ? p.emerald
                                  : partial
                                  ? p.gold.withValues(alpha: 0.6)
                                  : p.glassBorder,
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${juz.juzNumber}',
                                style: TextStyle(
                                  color: done
                                      ? p.emerald
                                      : partial
                                      ? p.gold
                                      : p.textPrimary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                              if (done)
                                Icon(
                                  Icons.check_rounded,
                                  size: 11,
                                  color: p.emerald,
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),

                  // Quick Surah Completion Strip (first 12 or next uncompleted)
                  Text(
                    s.pick('Next Surahs to Complete', 'السور التالية للختمة'),
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final surah in catalog.surahs
                      .where((item) => !completed.contains(item.number))
                      .take(5))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: p.surfaceElevated.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: p.glassBorder),
                        ),
                        child: Row(
                          children: [
                            Text(
                              '${surah.number}.',
                              style: TextStyle(
                                color: p.gold,
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                s.isArabic
                                    ? surah.arabicName
                                    : '${surah.englishName} • ${surah.arabicName}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: p.textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                khatmah.markSurahCompleted(surah.number);
                              },
                              child: Text(
                                s.pick('Mark Done', 'إتمام'),
                                style: TextStyle(
                                  color: p.emerald,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (khatmah.completedSurahCount > 0) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton.icon(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          khatmah.startNewKhatmah();
                        },
                        icon: Icon(
                          Icons.restart_alt_rounded,
                          size: 16,
                          color: p.textSecondary,
                        ),
                        label: Text(
                          s.pick('Start New Khatmah', 'بدء ختمة جديدة'),
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.sub,
    required this.accent,
    required this.palette,
  });

  final String label;
  final String value;
  final String sub;
  final Color accent;
  final SakinahColors palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: palette.isDark ? 0.14 : 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            sub,
            style: TextStyle(
              color: accent,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalChip extends StatelessWidget {
  const _GoalChip({
    super.key,
    required this.label,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final SakinahColors palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? palette.emerald
              : palette.surfaceElevated.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? palette.emerald : palette.glassBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? palette.onAccent : palette.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _ReadListenStatsSection extends StatelessWidget {
  const _ReadListenStatsSection({
    required this.khatmah,
    required this.palette,
    required this.s,
  });

  final KhatmahStreakService khatmah;
  final SakinahColors palette;
  final AppStrings s;

  static const _lettersEn = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _lettersAr = ['ن', 'ث', 'ر', 'خ', 'ج', 'س', 'ح'];

  String _formatDuration(int seconds) {
    if (seconds < 60) return '${seconds}s';
    final mins = seconds ~/ 60;
    if (mins < 60) return '${mins}m';
    final hrs = mins ~/ 60;
    final remMins = mins % 60;
    return remMins == 0 ? '${hrs}h' : '${hrs}h ${remMins}m';
  }

  @override
  Widget build(BuildContext context) {
    final days = khatmah.last7DaysBreakdown;
    final maxSecs = days
        .map((d) => d.listenSeconds + d.readSeconds)
        .fold<int>(60, (prev, el) => el > prev ? el : prev);
    final totalListen = khatmah.totalListenSeconds;
    final totalRead = khatmah.totalReadSeconds;
    final totalAll = (totalListen + totalRead).clamp(1, 1 << 30);
    final listenRatio = totalListen / totalAll;

    return Container(
      key: const Key('khatmah-stats-section'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surfaceElevated.withValues(alpha: 0.58),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.insights_rounded, size: 17, color: palette.emerald),
              const SizedBox(width: 7),
              Text(
                s.pick('Read & Listen Statistics', 'إحصائيات القراءة والاستماع'),
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Text(
                _formatDuration(khatmah.totalSeconds),
                style: TextStyle(
                  color: palette.gold,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _SplitMetricTile(
                  color: palette.emerald,
                  label: s.pick('Listening', 'استماع'),
                  todayText: s.pick(
                    'Today: ${_formatDuration(khatmah.todayListenSeconds)}',
                    'اليوم: ${_formatDuration(khatmah.todayListenSeconds)}',
                  ),
                  totalText: _formatDuration(totalListen),
                  palette: palette,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SplitMetricTile(
                  color: palette.gold,
                  label: s.pick('Reading', 'قراءة'),
                  todayText: s.pick(
                    'Today: ${_formatDuration(khatmah.todayReadSeconds)}',
                    'اليوم: ${_formatDuration(khatmah.todayReadSeconds)}',
                  ),
                  totalText: _formatDuration(totalRead),
                  palette: palette,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 7,
              child: Row(
                children: [
                  Expanded(
                    flex: ((listenRatio * 100).round()).clamp(1, 100),
                    child: Container(color: palette.emerald),
                  ),
                  Expanded(
                    flex: (100 - (listenRatio * 100).round()).clamp(1, 100),
                    child: Container(
                      color: (totalListen + totalRead) == 0
                          ? palette.glassBorder
                          : palette.gold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // 7-day stacked mini bar chart
          SizedBox(
            height: 62,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final d in days)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            height: 40,
                            alignment: Alignment.bottomCenter,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(5),
                              child: SizedBox(
                                width: 14,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    if (d.readSeconds > 0)
                                      Container(
                                        height: ((d.readSeconds / maxSecs) * 40)
                                            .clamp(3.0, 40.0),
                                        color: palette.gold,
                                      ),
                                    if (d.listenSeconds > 0)
                                      Container(
                                        height:
                                            ((d.listenSeconds / maxSecs) * 40)
                                                .clamp(3.0, 40.0),
                                        color: palette.emerald,
                                      ),
                                    if (d.listenSeconds == 0 &&
                                        d.readSeconds == 0)
                                      Container(
                                        height: d.active ? 8 : 3,
                                        color: d.active
                                            ? palette.emerald.withValues(
                                                alpha: 0.55,
                                              )
                                            : palette.glassBorder,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            s.isArabic
                                ? _lettersAr[(d.weekday - 1) % 7]
                                : _lettersEn[(d.weekday - 1) % 7],
                            style: TextStyle(
                              color: d.active
                                  ? palette.textPrimary
                                  : palette.textMuted,
                              fontSize: 10.5,
                              fontWeight: d.active
                                  ? FontWeight.w800
                                  : FontWeight.w500,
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

class _SplitMetricTile extends StatelessWidget {
  const _SplitMetricTile({
    required this.color,
    required this.label,
    required this.todayText,
    required this.totalText,
    required this.palette,
  });

  final Color color;
  final String label;
  final String todayText;
  final String totalText;
  final SakinahColors palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: palette.isDark ? 0.14 : 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                totalText,
                style: TextStyle(
                  color: color,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            todayText,
            style: TextStyle(
              color: palette.textMuted,
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _MedalsShowcaseSection extends StatelessWidget {
  const _MedalsShowcaseSection({
    required this.khatmah,
    required this.palette,
    required this.s,
  });

  final KhatmahStreakService khatmah;
  final SakinahColors palette;
  final AppStrings s;

  IconData _iconForMedal(KhatmahMedal medal) {
    if (medal.isKhatmahBased) return Icons.workspace_premium_rounded;
    if (medal.isJuzBased) return Icons.menu_book_rounded;
    if (medal.requirementValue >= 30) return Icons.military_tech_rounded;
    if (medal.requirementValue >= 7) return Icons.emoji_events_rounded;
    return Icons.local_fire_department_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final unlockedCount = khatmah.unlockedMedalCount;
    final total = KhatmahMedal.catalog.length;
    return Container(
      key: const Key('khatmah-medals-section'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surfaceElevated.withValues(alpha: 0.58),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.emoji_events_rounded, size: 17, color: palette.gold),
              const SizedBox(width: 7),
              Text(
                s.pick('Medals & Achievements', 'الأوسمة والإنجازات'),
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: palette.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: palette.gold.withValues(alpha: 0.4)),
                ),
                child: Text(
                  '$unlockedCount / $total',
                  style: TextStyle(
                    color: palette.isDark ? palette.goldSoft : palette.gold,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.78,
            ),
            itemCount: total,
            itemBuilder: (_, idx) {
              final medal = KhatmahMedal.catalog[idx];
              final unlocked = khatmah.isMedalUnlocked(medal);
              final progress = khatmah.medalProgress(medal);
              final color = Color(medal.badgeHex);
              return Container(
                key: Key('medal-tile-${medal.id}'),
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 7),
                decoration: BoxDecoration(
                  color: unlocked
                      ? color.withValues(alpha: palette.isDark ? 0.20 : 0.14)
                      : palette.surface.withValues(alpha: 0.50),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: unlocked
                        ? color.withValues(alpha: 0.65)
                        : palette.glassBorder,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _iconForMedal(medal),
                      size: 22,
                      color: unlocked ? color : palette.textMuted,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.pick(medal.titleEn, medal.titleAr),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: unlocked
                            ? palette.textPrimary
                            : palette.textMuted,
                        fontSize: 9.2,
                        height: 1.15,
                        fontWeight: unlocked ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 3,
                        backgroundColor: palette.glassBorder,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          unlocked ? color : palette.emerald.withValues(alpha: 0.55),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

