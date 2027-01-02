import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../data/salat_cities.dart';
import '../models/salat_models.dart';
import '../services/salat_service.dart';
import '../widgets/glass_surface.dart';
import '../widgets/qibla_compass_card.dart';

/// Glassmorphism Salat & Adhan screen: pick city, toggle each prayer, choose
/// pre-alert offset (0/5/10/15/30 min), fine-tune ±10 min, exact-alarm check,
/// calculation method, preview full-screen Adhan, and full EN/AR localization.
class SalatScreen extends StatefulWidget {
  const SalatScreen({super.key});

  @override
  State<SalatScreen> createState() => _SalatScreenState();
}

class _SalatScreenState extends State<SalatScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<SalatService>().refreshPermissions();
    }
  }

  static String _formatCountdown(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  static String _formatAdjustment(int minutes, AppStrings s) {
    final sign = minutes > 0 ? '+' : '';
    return s.pick('$sign$minutes min', '$sign$minutes د');
  }

  static String _offsetLabel(SalatScheduleEntry entry, AppStrings s) {
    if (entry.minutesBefore <= 0) {
      return s.pick('At Adhan', 'عند الأذان');
    }
    return s.pick(
      '${entry.minutesBefore}m before',
      'قبل ${entry.minutesBefore} د',
    );
  }

  static IconData _iconForPrayer(SalatPrayer prayer) => switch (prayer) {
    SalatPrayer.fajr => Icons.wb_twilight_rounded,
    SalatPrayer.dhuhr => Icons.wb_sunny_rounded,
    SalatPrayer.asr => Icons.wb_cloudy_rounded,
    SalatPrayer.maghrib => Icons.nights_stay_outlined,
    SalatPrayer.isha => Icons.bedtime_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final s = AppStrings.of(context);
    final salat = context.watch<SalatService>();
    final next = salat.nextPrayer;
    final countdown = _formatCountdown(salat.timeUntilNextPrayer);
    final entries = salat.todayEntries;
    final tuneMinutes = salat.timeAdjustmentMinutes;
    final cityLabel = s.isArabic && salat.city.arabicName.isNotEmpty
        ? salat.city.arabicName
        : salat.city.displayLabel;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassBackdrop(
        child: SafeArea(
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverAppBar(
                pinned: true,
                backgroundColor: Colors.transparent,
                leading: Padding(
                  padding: const EdgeInsets.all(8),
                  child: AnimatedPressButton(
                    haptic: true,
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Container(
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
                ),
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.pick('Salat & Adhan', 'الصلاة والأذان'),
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      s.pick('أذان ومواقيت الصلاة', 'مواقيت الصلاة والتنبيهات'),
                      style: TextStyle(
                        color: p.isDark ? p.goldSoft : p.gold,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                actions: [
                  IconButton(
                    tooltip: s.pick(
                      'Refresh prayer times',
                      'تحديث مواقيت الصلاة',
                    ),
                    onPressed: salat.loadingTimes
                        ? null
                        : salat.refreshPrayerTimes,
                    icon: salat.loadingTimes
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: p.emerald,
                            ),
                          )
                        : Icon(Icons.refresh_rounded, color: p.emerald),
                  ),
                ],
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 40),
                sliver: SliverList.list(
                  children: [
                    // Notification Permission Banner (Android 13+)
                    if (!salat.notificationsEnabled) ...[
                      GlassCard(
                        borderRadius: 16,
                        borderColor: p.gold.withValues(alpha: 0.55),
                        fillColor: p.gold.withValues(alpha: 0.14),
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Icon(
                              Icons.notifications_active_outlined,
                              color: p.gold,
                              size: 22,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                s.pick(
                                  'Allow notifications so Adhan alarms can ring on time.',
                                  'اسمح بالإشعارات حتى يعمل منبه الأذان في وقته.',
                                ),
                                style: TextStyle(
                                  color: p.textPrimary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: p.emerald,
                                foregroundColor: p.onAccent,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                              ),
                              onPressed: salat.requestNotificationPermission,
                              child: Text(s.pick('Allow', 'سماح')),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Exact Alarm Permission Banner (prevents MIUI/Android ~5 min batching delay)
                    if (!salat.exactAlarmsAllowed) ...[
                      GlassCard(
                        borderRadius: 16,
                        borderColor: p.gold.withValues(alpha: 0.6),
                        fillColor: p.gold.withValues(alpha: 0.16),
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Icon(
                              Icons.alarm_on_rounded,
                              color: p.gold,
                              size: 22,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.pick(
                                      'Exact Alarms Recommended',
                                      'يُنصح بتفعيل المنبهات الدقيقة',
                                    ),
                                    style: TextStyle(
                                      color: p.textPrimary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    s.pick(
                                      'Prevents Xiaomi/Android from delaying Adhan by ~5 minutes.',
                                      'يمنع نظام أندرويد/شاومي من تأخير الأذان بنحو 5 دقائق.',
                                    ),
                                    style: TextStyle(
                                      color: p.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: p.gold,
                                foregroundColor: const Color(0xFF1A1304),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                              ),
                              onPressed: salat.openExactAlarmSettings,
                              child: Text(
                                s.pick('Enable', 'تفعيل'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Full-Screen Lock-Screen Adhan Banner (Android 14+ USE_FULL_SCREEN_INTENT)
                    if (!salat.fullScreenIntentAllowed) ...[
                      GlassCard(
                        key: const Key('salat-fsi-banner'),
                        borderRadius: 16,
                        borderColor: p.emerald.withValues(alpha: 0.55),
                        fillColor: p.emerald.withValues(alpha: 0.12),
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Icon(
                              Icons.screen_lock_portrait_rounded,
                              color: p.emerald,
                              size: 22,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.pick(
                                      'Allow Full-Screen Lock Adhan',
                                      'السماح بظهور الأذان على شاشة القفل',
                                    ),
                                    style: TextStyle(
                                      color: p.textPrimary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    s.pick(
                                      'Lets Adhan wake your locked phone and show the Stop button.',
                                      'يتيح إيقاظ شاشة الهاتف المغلق وعرض زر إيقاف الأذان.',
                                    ),
                                    style: TextStyle(
                                      color: p.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: p.emerald,
                                foregroundColor: p.onAccent,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                              ),
                              onPressed: salat.openFullScreenIntentSettings,
                              child: Text(
                                s.pick('Enable', 'تفعيل'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Next Prayer Hero Countdown Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: p.isDark
                              ? [
                                  const Color(0xFF144232),
                                  const Color(0xFF0A2018),
                                ]
                              : [
                                  const Color(0xFF0F6B4B),
                                  const Color(0xFF0B4431),
                                ],
                        ),
                        border: Border.all(
                          color: p.gold.withValues(alpha: 0.45),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: p.emerald.withValues(
                              alpha: p.isDark ? 0.2 : 0.16,
                            ),
                            blurRadius: 22,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              GestureDetector(
                                onTap: () => _openCityPicker(context, salat, p),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.24,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.location_on_rounded,
                                        color: Color(0xFFF2DCA0),
                                        size: 14,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        cityLabel,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(width: 3),
                                      const Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        color: Colors.white70,
                                        size: 16,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: salat.usingLiveApi
                                      ? const Color(0x3322C58B)
                                      : const Color(0x33E2C275),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  salat.usingLiveApi
                                      ? s.pick('LIVE', 'مباشر')
                                      : s.pick('OFFLINE', 'محلي'),
                                  style: TextStyle(
                                    color: salat.usingLiveApi
                                        ? const Color(0xFF6EE7B7)
                                        : const Color(0xFFF2DCA0),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Text(
                            s.pick('NEXT PRAYER', 'الصلاة القادمة'),
                            style: const TextStyle(
                              color: Color(0xFFF2DCA0),
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.isArabic
                                          ? next.prayer.nameAr
                                          : '${next.prayer.nameEn} • ${next.prayer.nameAr}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 25,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      s.pick(
                                        'At ${next.formattedPrayerTime} • ${next.enabled ? _offsetLabel(next, s) : 'Muted'}',
                                        'الساعة ${next.formattedPrayerTime} • ${next.enabled ? _offsetLabel(next, s) : 'صامت'}',
                                      ),
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                countdown,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Prayer Schedule List
                    Row(
                      children: [
                        Text(
                          s.pick("Today's Prayers", 'صلوات اليوم'),
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          s.pick(
                            'Tap time chip to alert before',
                            'اضغط على الشارة للتنبيه المسبق',
                          ),
                          style: TextStyle(
                            color: p.textMuted,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    GlassCard(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        children: [
                          for (var i = 0; i < entries.length; i++) ...[
                            if (i > 0)
                              Divider(
                                height: 1,
                                indent: 16,
                                endIndent: 16,
                                color: p.divider,
                              ),
                            _PrayerRow(
                              entry: entries[i],
                              offsetLabel: _offsetLabel(entries[i], s),
                              isNext: entries[i].prayer == next.prayer,
                              icon: _iconForPrayer(entries[i].prayer),
                              palette: p,
                              strings: s,
                              onToggle: (v) {
                                HapticFeedback.selectionClick();
                                salat.setPrayerEnabled(entries[i].prayer, v);
                              },
                              onTapOffset: () => _openOffsetPicker(
                                context,
                                salat,
                                entries[i],
                                p,
                                s,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Live Qibla Compass Card
                    QiblaCompassCard(
                      key: const Key('salat-qibla-compass'),
                      latitude: salat.city.latitude,
                      longitude: salat.city.longitude,
                      cityName: s.isArabic && salat.city.arabicName.isNotEmpty
                          ? salat.city.arabicName
                          : salat.city.name,
                    ),
                    const SizedBox(height: 18),

                    // Muezzin Voice Picker & Softer Fajr Adhan (Offline Cached)
                    Text(
                      s.pick('Muezzin Voice', 'صوت المؤذن'),
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    GlassCard(
                      key: const Key('salat-muezzin-card'),
                      blur: 0,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Material(
                        type: MaterialType.transparency,
                        child: Column(
                          children: [
                            for (var i = 0; i < AdhanMuezzin.values.length; i++) ...[
                              if (i > 0)
                                Divider(
                                  height: 1,
                                  indent: 16,
                                  endIndent: 16,
                                  color: p.divider,
                                ),
                              _MuezzinVoiceTile(
                                key: Key('muezzin-tile-${AdhanMuezzin.values[i].id}'),
                                voice: AdhanMuezzin.values[i],
                                selected: salat.muezzin == AdhanMuezzin.values[i],
                                cached: salat.isMuezzinCached(
                                  AdhanMuezzin.values[i],
                                ),
                                downloading: salat.isDownloadingAudioFile(
                                  AdhanMuezzin.values[i].fileName,
                                ),
                                palette: p,
                                strings: s,
                                onSelect: () {
                                  HapticFeedback.selectionClick();
                                  salat.setMuezzin(AdhanMuezzin.values[i]);
                                },
                                onPreview: () {
                                  HapticFeedback.lightImpact();
                                  salat.previewMuezzin(AdhanMuezzin.values[i]);
                                },
                                onCacheOffline: () {
                                  HapticFeedback.lightImpact();
                                  salat.cacheMuezzinAudio(
                                    AdhanMuezzin.values[i],
                                  );
                                },
                              ),
                            ],
                            Divider(height: 1, color: p.divider),
                            SwitchListTile(
                              key: const Key('salat-soft-fajr-switch'),
                              secondary: Icon(
                                Icons.wb_twilight_rounded,
                                color: p.gold,
                              ),
                              title: Text(
                                s.pick(
                                  'Softer Fajr Adhan',
                                  'أذان فجر هادئ ولطيف',
                                ),
                                style: TextStyle(
                                  color: p.textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              subtitle: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      salat.isSoftFajrCached
                                          ? s.pick(
                                              'Gentle morning volume • Offline Ready',
                                              'صوت هادئ للفجر • جاهز دون إنترنت',
                                            )
                                          : s.pick(
                                              'Gentle morning volume at Fajr',
                                              'نبرة هادئة ومريحة لصلاة الفجر',
                                            ),
                                      style: TextStyle(
                                        color: p.textSecondary,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              activeThumbColor: p.emerald,
                              value: salat.softFajrAdhan,
                              onChanged: (v) {
                                HapticFeedback.selectionClick();
                                salat.setSoftFajrAdhan(v);
                              },
                            ),
                            if (salat.softFajrAdhan)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        key: const Key('salat-preview-soft-fajr'),
                                        onPressed: () {
                                          HapticFeedback.lightImpact();
                                          salat.previewMuezzin(
                                            salat.muezzin,
                                            isFajrSoft: true,
                                          );
                                        },
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: p.gold,
                                          side: BorderSide(
                                            color: p.gold.withValues(alpha: 0.4),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 8,
                                          ),
                                        ),
                                        icon: const Icon(
                                          Icons.play_arrow_rounded,
                                          size: 18,
                                        ),
                                        label: Text(
                                          s.pick(
                                            'Preview Fajr Adhan',
                                            'معاينة أذان الفجر',
                                          ),
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    if (!salat.isSoftFajrCached)
                                      OutlinedButton.icon(
                                        onPressed: salat.isDownloadingAudioFile(
                                                AdhanMuezzin.fajrSoftFileName,
                                              )
                                            ? null
                                            : () {
                                                HapticFeedback.lightImpact();
                                                salat.cacheSoftFajrAudio();
                                              },
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: p.emerald,
                                          side: BorderSide(
                                            color: p.emerald.withValues(
                                              alpha: 0.4,
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                        ),
                                        icon: salat.isDownloadingAudioFile(
                                                AdhanMuezzin.fajrSoftFileName,
                                              )
                                            ? SizedBox(
                                                width: 14,
                                                height: 14,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: p.emerald,
                                                ),
                                              )
                                            : const Icon(
                                                Icons.download_rounded,
                                                size: 16,
                                              ),
                                        label: Text(
                                          s.pick('Save', 'حفظ'),
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Adhan Sound, Fine-Tune & Calculation Settings
                    Text(
                      s.pick('Adhan & Calculation', 'الأذان وطريقة الحساب'),
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    GlassCard(
                      blur: 0,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Material(
                        type: MaterialType.transparency,
                        child: Column(
                          children: [
                            SwitchListTile(
                              secondary: Icon(
                                Icons.volume_up_rounded,
                                color: p.emerald,
                              ),
                              title: Text(
                                s.pick('Play Adhan Sound', 'تشغيل صوت الأذان'),
                                style: TextStyle(
                                  color: p.textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                ),
                              ),
                              subtitle: Text(
                                s.pick(
                                  '${salat.muezzin.nameEn} at prayer time (chime for pre-alerts)',
                                  '${salat.muezzin.nameAr} وقت الصلاة (نغمة خفيفة للتنبيه المسبق)',
                                ),
                                style: TextStyle(
                                  color: p.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              activeThumbColor: p.emerald,
                              value: salat.playAdhanSound,
                              onChanged: (v) {
                                HapticFeedback.selectionClick();
                                salat.setPlayAdhanSound(v);
                              },
                            ),
                            Divider(height: 1, color: p.divider),
                          // Time Fine-Tune (±10 min)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.tune_rounded,
                                  color: p.emerald,
                                  size: 22,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.pick(
                                          'Time Fine-Tune',
                                          'ضبط التوقيت الدقيق',
                                        ),
                                        style: TextStyle(
                                          color: p.textPrimary,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                      Text(
                                        s.pick(
                                          'Match your local mosque (±10 min)',
                                          'مطابقة مسجدك المحلي (±10 دقائق)',
                                        ),
                                        style: TextStyle(
                                          color: p.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: p.surfaceElevated,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: p.glassBorder),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _TuneStepButton(
                                        icon: Icons.remove_rounded,
                                        enabled: tuneMinutes > -10,
                                        palette: p,
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          salat.setTimeAdjustmentMinutes(
                                            tuneMinutes - 1,
                                          );
                                        },
                                      ),
                                      SizedBox(
                                        width: 52,
                                        child: Text(
                                          _formatAdjustment(tuneMinutes, s),
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: tuneMinutes == 0
                                                ? p.textPrimary
                                                : p.emerald,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 12,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                      ),
                                      _TuneStepButton(
                                        icon: Icons.add_rounded,
                                        enabled: tuneMinutes < 10,
                                        palette: p,
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          salat.setTimeAdjustmentMinutes(
                                            tuneMinutes + 1,
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Divider(height: 1, color: p.divider),
                          ListTile(
                            leading: Icon(
                              Icons.calculate_outlined,
                              color: p.gold,
                            ),
                            title: Text(
                              s.pick('Calculation Method', 'طريقة الحساب'),
                              style: TextStyle(
                                color: p.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                              ),
                            ),
                            subtitle: Text(
                              salat.method.label,
                              style: TextStyle(
                                color: p.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              color: p.textMuted,
                            ),
                            onTap: () =>
                                _openMethodPicker(context, salat, p, s),
                          ),
                          Divider(height: 1, color: p.divider),
                          ListTile(
                            key: const Key('salat-lockscreen-perms-tile'),
                            leading: Icon(
                              Icons.phonelink_lock_rounded,
                              color: p.emerald,
                            ),
                            title: Text(
                              s.pick(
                                'Lock-Screen Display Permissions',
                                'أذونات الظهور على شاشة القفل',
                              ),
                              style: TextStyle(
                                color: p.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                              ),
                            ),
                            subtitle: Text(
                              s.pick(
                                'Enable "Show on Lock screen" & background pop-up (Xiaomi/Android)',
                                'فعّل "العرض على شاشة القفل" والنوافذ المنبثقة بالخلفية',
                              ),
                              style: TextStyle(
                                color: p.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              color: p.textMuted,
                            ),
                            onTap: salat.openLockScreenPermissionSettings,
                          ),
                          Divider(height: 1, color: p.divider),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: FilledButton.icon(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: p.emerald,
                                          foregroundColor: p.onAccent,
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 12,
                                          ),
                                        ),
                                        onPressed: () {
                                          HapticFeedback.selectionClick();
                                          salat.previewAdhan();
                                        },
                                        icon: const Icon(
                                          Icons.play_arrow_rounded,
                                          size: 20,
                                        ),
                                        label: Text(
                                          s.pick('Test Adhan', 'تجربة الأذان'),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: p.textPrimary,
                                        side: BorderSide(color: p.divider),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 12,
                                          horizontal: 16,
                                        ),
                                      ),
                                      onPressed: salat.stopAdhan,
                                      icon: const Icon(
                                        Icons.stop_rounded,
                                        size: 18,
                                      ),
                                      label: Text(s.pick('Stop', 'إيقاف')),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    key: const Key('salat-lockscreen-test-btn'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: p.emerald,
                                      side: BorderSide(
                                        color: p.emerald.withValues(alpha: 0.45),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                    ),
                                    onPressed: () async {
                                      HapticFeedback.selectionClick();
                                      await salat.scheduleLockScreenAdhanTest(
                                        delaySeconds: 5,
                                      );
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            s.pick(
                                              'Lock your phone now! Adhan will wake the screen in 5s. Press Volume or Power to silence.',
                                              'اقفل هاتفك الآن! سيظهر الأذان خلال 5 ثوانٍ. اضغط زر الصوت أو الإغلاق للإيقاف.',
                                            ),
                                          ),
                                          duration: const Duration(seconds: 4),
                                        ),
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.lock_clock_rounded,
                                      size: 18,
                                    ),
                                    label: Text(
                                      s.pick(
                                        'Test on Lock Screen (5s)',
                                        'تجربة على شاشة القفل (5 ثوانٍ)',
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    ),
                    if (salat.statusNote != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        salat.statusNote!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: p.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openOffsetPicker(
    BuildContext context,
    SalatService salat,
    SalatScheduleEntry entry,
    SakinahColors p,
    AppStrings s,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.isDark ? p.surfaceElevated : p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                s.pick(
                  '${entry.prayer.nameEn} Reminder (${entry.prayer.nameAr})',
                  'تذكير صلاة ${entry.prayer.nameAr}',
                ),
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                s.pick(
                  'Choose when Sakinah alerts you for ${entry.prayer.nameEn} (${entry.formattedPrayerTime}).',
                  'اختر متى ينبّهك سكينة لصلاة ${entry.prayer.nameAr} (${entry.formattedPrayerTime}).',
                ),
                style: TextStyle(color: p.textSecondary, fontSize: 12.5),
              ),
              const SizedBox(height: 14),
              for (final mins in SalatService.offsetOptions)
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  selected: entry.minutesBefore == mins,
                  selectedTileColor: p.emerald.withValues(alpha: 0.14),
                  leading: Icon(
                    mins == 0
                        ? Icons.mosque_rounded
                        : Icons.notifications_active_outlined,
                    color: entry.minutesBefore == mins
                        ? p.emerald
                        : p.textSecondary,
                  ),
                  title: Text(
                    mins == 0
                        ? s.pick(
                            'At Adhan time (Exact)',
                            'عند وقت الأذان (بالضبط)',
                          )
                        : s.pick(
                            '$mins minutes before Adhan',
                            'قبل الأذان بـ $mins دقيقة',
                          ),
                    style: TextStyle(
                      color: p.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  trailing: entry.minutesBefore == mins
                      ? Icon(Icons.check_circle_rounded, color: p.emerald)
                      : null,
                  onTap: () {
                    salat.setMinutesBefore(entry.prayer, mins);
                    Navigator.pop(ctx);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openMethodPicker(
    BuildContext context,
    SalatService salat,
    SakinahColors p,
    AppStrings s,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.isDark ? p.surfaceElevated : p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(
                s.pick('Calculation Method', 'طريقة الحساب'),
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 6),
            for (final method in SalatCalculationMethod.values)
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                selected: salat.method == method,
                selectedTileColor: p.emerald.withValues(alpha: 0.14),
                title: Text(
                  method.label,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                trailing: salat.method == method
                    ? Icon(Icons.check_circle_rounded, color: p.emerald)
                    : null,
                onTap: () {
                  salat.setMethod(method);
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _openCityPicker(
    BuildContext context,
    SalatService salat,
    SakinahColors p,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.isDark ? p.surfaceElevated : p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _CityPickerSheet(salat: salat, palette: p),
    );
  }
}

class _TuneStepButton extends StatelessWidget {
  const _TuneStepButton({
    required this.icon,
    required this.enabled,
    required this.palette,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final SakinahColors palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: enabled
                ? p.emerald.withValues(alpha: 0.16)
                : Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 16,
            color: enabled ? p.emerald : p.textMuted.withValues(alpha: 0.5),
          ),
        ),
      ),
    );
  }
}

class _PrayerRow extends StatelessWidget {
  const _PrayerRow({
    required this.entry,
    required this.offsetLabel,
    required this.isNext,
    required this.icon,
    required this.palette,
    required this.strings,
    required this.onToggle,
    required this.onTapOffset,
  });

  final SalatScheduleEntry entry;
  final String offsetLabel;
  final bool isNext;
  final IconData icon;
  final SakinahColors palette;
  final AppStrings strings;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTapOffset;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final s = strings;
    final accentGold = p.isDark ? p.goldSoft : p.gold;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      color: isNext ? p.emerald.withValues(alpha: 0.08) : Colors.transparent,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: (isNext ? p.emerald : p.gold).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: isNext ? p.emerald : accentGold,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      s.isArabic ? entry.prayer.nameAr : entry.prayer.nameEn,
                      style: TextStyle(
                        color: p.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      s.isArabic ? entry.prayer.nameEn : entry.prayer.nameAr,
                      style: TextStyle(
                        color: isNext ? p.emerald : p.textSecondary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                GestureDetector(
                  onTap: onTapOffset,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: entry.minutesBefore > 0
                          ? p.gold.withValues(alpha: 0.16)
                          : p.surfaceElevated,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: entry.minutesBefore > 0
                            ? p.gold.withValues(alpha: 0.45)
                            : p.divider,
                      ),
                    ),
                    child: Text(
                      offsetLabel,
                      style: TextStyle(
                        color: entry.minutesBefore > 0
                            ? accentGold
                            : p.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Text(
            entry.formattedPrayerTime,
            style: TextStyle(
              color: isNext ? p.emerald : p.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 16,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 6),
          Switch(
            value: entry.enabled,
            activeThumbColor: p.emerald,
            onChanged: onToggle,
          ),
        ],
      ),
    );
  }
}

class _CityPickerSheet extends StatefulWidget {
  const _CityPickerSheet({required this.salat, required this.palette});

  final SalatService salat;
  final SakinahColors palette;

  @override
  State<_CityPickerSheet> createState() => _CityPickerSheetState();
}

class _CityPickerSheetState extends State<_CityPickerSheet> {
  final _ctrl = TextEditingController();
  List<SalatCity> _cities = SalatCities.popular;
  bool _searching = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _onSearch(String q) async {
    setState(() => _searching = true);
    final results = await widget.salat.searchCities(q);
    if (!mounted) return;
    setState(() {
      _cities = results;
      _searching = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final s = AppStrings.of(context);
    final maxH = MediaQuery.sizeOf(context).height * 0.78;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.pick('Choose Your City', 'اختر مدينتك'),
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _ctrl,
                      style: TextStyle(color: p.textPrimary),
                      onChanged: _onSearch,
                      decoration: InputDecoration(
                        hintText: s.pick(
                          'Search Tunis, Makkah, Paris, London...',
                          'ابحث عن تونس، مكة، باريس، لندن...',
                        ),
                        hintStyle: TextStyle(color: p.textMuted),
                        prefixIcon: Icon(Icons.search_rounded, color: p.emerald),
                        suffixIcon: _searching
                            ? Padding(
                                padding: const EdgeInsets.all(12),
                                child: SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: p.emerald,
                                  ),
                                ),
                              )
                            : null,
                        filled: true,
                        fillColor: p.surfaceElevated,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: p.divider),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                  itemCount: _cities.length,
                  separatorBuilder: (_, _) =>
                      Divider(height: 1, color: p.divider),
                  itemBuilder: (_, idx) {
                    final city = _cities[idx];
                    final selected = city.id == widget.salat.city.id;
                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      leading: Icon(
                        Icons.location_city_rounded,
                        color: selected ? p.emerald : p.textSecondary,
                      ),
                      title: Text(
                        city.arabicName.isNotEmpty
                            ? '${city.name} • ${city.arabicName}'
                            : city.name,
                        style: TextStyle(
                          color: p.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        city.country,
                        style: TextStyle(color: p.textSecondary, fontSize: 12),
                      ),
                      trailing: selected
                          ? Icon(Icons.check_circle_rounded, color: p.emerald)
                          : null,
                      onTap: () {
                        widget.salat.setCity(city);
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MuezzinVoiceTile extends StatelessWidget {
  const _MuezzinVoiceTile({
    super.key,
    required this.voice,
    required this.selected,
    required this.cached,
    required this.downloading,
    required this.palette,
    required this.strings,
    required this.onSelect,
    required this.onPreview,
    required this.onCacheOffline,
  });

  final AdhanMuezzin voice;
  final bool selected;
  final bool cached;
  final bool downloading;
  final SakinahColors palette;
  final AppStrings strings;
  final VoidCallback onSelect;
  final VoidCallback onPreview;
  final VoidCallback onCacheOffline;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final s = strings;
    return InkWell(
      onTap: onSelect,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: selected
                    ? p.emerald.withValues(alpha: p.isDark ? 0.22 : 0.16)
                    : p.surfaceElevated.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: selected ? p.emerald : p.glassBorder,
                ),
              ),
              child: Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.record_voice_over_rounded,
                color: selected ? p.emerald : p.textSecondary,
                size: 19,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.isArabic ? voice.nameAr : voice.nameEn,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          s.isArabic ? voice.subtitleAr : voice.subtitleEn,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                      if (cached) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: p.emerald.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            s.pick('Offline', 'محلي'),
                            style: TextStyle(
                              color: p.emerald,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: s.pick('Preview voice', 'معاينة الصوت'),
              onPressed: onPreview,
              icon: Icon(
                Icons.play_circle_outline_rounded,
                color: p.emerald,
                size: 23,
              ),
            ),
            if (!cached)
              IconButton(
                tooltip: s.pick('Save offline', 'حفظ دون إنترنت'),
                onPressed: downloading ? null : onCacheOffline,
                icon: downloading
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: p.gold,
                        ),
                      )
                    : Icon(
                        Icons.download_for_offline_outlined,
                        color: p.textSecondary,
                        size: 22,
                      ),
              ),
          ],
        ),
      ),
    );
  }
}

