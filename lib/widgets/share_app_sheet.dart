import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import 'glass_surface.dart';

/// Official Sakinah Android download website URL.
const String kSakinahDownloadUrl = 'https://sakinah-download.vercel.app';

/// Offline bundled QR PNG encoding [kSakinahDownloadUrl].
const String kSakinahQrAssetPath = 'assets/images/sakinah_download_qr.png';

/// Opens the frosted-glass Share Sakinah & QR Code sheet so friends can scan
/// the QR code or receive a shareable branded card + download link.
Future<void> showShareAppSheet(BuildContext context) {
  HapticFeedback.selectionClick();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const ShareAppSheet(),
  );
}

class ShareAppSheet extends StatefulWidget {
  const ShareAppSheet({super.key});

  @override
  State<ShareAppSheet> createState() => _ShareAppSheetState();
}

class _ShareAppSheetState extends State<ShareAppSheet> {
  static const _shareChannel = MethodChannel('com.noorify.app.quran_app/share');
  final GlobalKey _posterKey = GlobalKey();
  bool _sharing = false;

  Future<void> _copyLink(AppStrings s) async {
    HapticFeedback.selectionClick();
    await Clipboard.setData(const ClipboardData(text: kSakinahDownloadUrl));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          s.pick(
            'Download link copied: $kSakinahDownloadUrl',
            'تم نسخ رابط التحميل: $kSakinahDownloadUrl',
          ),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _shareQrCard(AppStrings s) async {
    if (_sharing) return;
    setState(() => _sharing = true);
    HapticFeedback.lightImpact();

    final shareText = s.pick(
      'Download Sakinah (سَكِينَة) — Quran Word-by-Word, Halal Audio & Salat Adhan:\n$kSakinahDownloadUrl',
      'حمّل تطبيق سكينة (Sakinah) — القرآن الكريم، أناشيد حلال، وأذان الصلاة:\n$kSakinahDownloadUrl',
    );

    try {
      bool sharedNatively = false;
      if (!kIsWeb) {
        final boundary =
            _posterKey.currentContext?.findRenderObject()
                as RenderRepaintBoundary?;
        if (boundary != null) {
          final image = await boundary.toImage(pixelRatio: 3.0);
          final byteData = await image.toByteData(
            format: ui.ImageByteFormat.png,
          );
          image.dispose();

          if (byteData != null) {
            final bytes = byteData.buffer.asUint8List();
            final tempDir = await getTemporaryDirectory();
            // Reuse FileProvider's shared_verses cache folder configured in file_paths.xml.
            final outDir = Directory('${tempDir.path}/shared_verses');
            if (!outDir.existsSync()) {
              outDir.createSync(recursive: true);
            }
            final file = File('${outDir.path}/sakinah_download_qr_card.png');
            await file.writeAsBytes(bytes, flush: true);

            try {
              final ok = await _shareChannel.invokeMethod<bool>(
                'shareImageFile',
                {
                  'filePath': file.path,
                  'text': shareText,
                  'subject': 'Sakinah • سَكِينَة',
                },
              );
              sharedNatively = ok == true;
            } catch (_) {
              sharedNatively = false;
            }
          }
        }
      }

      if (!sharedNatively) {
        await Clipboard.setData(ClipboardData(text: shareText));
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                s.pick(
                  'Share message & link copied to clipboard',
                  'تم نسخ رسالة المشاركة ورابط التحميل',
                ),
              ),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (_) {
      await Clipboard.setData(const ClipboardData(text: kSakinahDownloadUrl));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              s.pick(
                'Download link copied to clipboard',
                'تم نسخ رابط التحميل',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final s = AppStrings.of(context);
    final isDark = p.isDark;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0B1612) : const Color(0xFFFFFFFF),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.14)
                  : p.emerald.withValues(alpha: 0.18),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.14),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle pill
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Icon(Icons.qr_code_2_rounded, color: p.emerald, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.pick('Share Sakinah', 'شارك تطبيق سكينة'),
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(
                        Icons.close_rounded,
                        color: p.textSecondary,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Branded QR Invite Poster captured by RepaintBoundary
                RepaintBoundary(
                  key: _posterKey,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF0E4434),
                          Color(0xFF07231B),
                          Color(0xFF0A1D19),
                        ],
                      ),
                      border: Border.all(
                        color: const Color(0xFFE2C275).withValues(alpha: 0.45),
                        width: 1.3,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(11),
                              child: Image.asset(
                                'assets/images/app_icon.png',
                                width: 38,
                                height: 38,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Container(
                                  width: 38,
                                  height: 38,
                                  color: const Color(0xFF14523E),
                                  child: const Icon(
                                    Icons.mosque_rounded,
                                    color: Color(0xFFF3DDA2),
                                    size: 22,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Sakinah • سَكِينَة',
                                  style: TextStyle(
                                    color: Color(0xFFF7FAF8),
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                Text(
                                  'Quran • Halal Audio • Salat Adhan',
                                  style: TextStyle(
                                    color: Color(0xFFF3DDA2),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // Pure white high-contrast QR container for instant scanning
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.28),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Image.asset(
                            kSakinahQrAssetPath,
                            key: const Key('share-app-qr-image'),
                            width: 188,
                            height: 188,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.none,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          s.pick(
                            'Scan with phone camera to download',
                            'امسح الرمز بكاميرا الهاتف للتحميل',
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFFE7F2EC),
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFF3DDA2).withValues(
                                alpha: 0.32,
                              ),
                            ),
                          ),
                          child: const Text(
                            'sakinah-download.vercel.app',
                            style: TextStyle(
                              color: Color(0xFFF3DDA2),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Action buttons: Share QR Card + Copy Link
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: AnimatedPressButton(
                        scaleDown: 0.96,
                        haptic: true,
                        onTap: _sharing ? null : () => _shareQrCard(s),
                        child: Container(
                          key: const Key('share-app-send-btn'),
                          height: 46,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF17A575), Color(0xFF0A704E)],
                            ),
                            borderRadius: BorderRadius.circular(15),
                            boxShadow: [
                              BoxShadow(
                                color: p.emerald.withValues(alpha: 0.30),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_sharing)
                                const SizedBox(
                                  width: 17,
                                  height: 17,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              else
                                const Icon(
                                  Icons.share_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              const SizedBox(width: 7),
                              Text(
                                s.pick('Share QR Card', 'مشاركة البطاقة'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: AnimatedPressButton(
                        scaleDown: 0.96,
                        haptic: true,
                        onTap: () => _copyLink(s),
                        child: Container(
                          key: const Key('share-app-copy-btn'),
                          height: 46,
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.08)
                                : p.surfaceElevated,
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.16)
                                  : p.divider,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.link_rounded,
                                color: p.textPrimary,
                                size: 18,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                s.pick('Copy Link', 'نسخ الرابط'),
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
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
