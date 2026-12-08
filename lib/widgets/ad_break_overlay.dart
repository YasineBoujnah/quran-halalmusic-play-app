import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../screens/subscription_screen.dart';
import '../services/ad_service.dart';
import '../services/audio_player_service.dart';

/// Listens globally for `AudioPlayerService.pendingAdBreak` and presents
/// either a native AdMob interstitial or a respectful in-app ad break modal.
class AdBreakListener extends StatefulWidget {
  const AdBreakListener({
    super.key,
    required this.navigatorKey,
    required this.child,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  @override
  State<AdBreakListener> createState() => _AdBreakListenerState();
}

class _AdBreakListenerState extends State<AdBreakListener> {
  bool _handlingAd = false;
  AudioPlayerService? _player;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextPlayer = context.read<AudioPlayerService>();
    if (_player != nextPlayer) {
      _player?.removeListener(_onPlayerUpdate);
      _player = nextPlayer;
      _player?.addListener(_onPlayerUpdate);
    }
  }

  @override
  void dispose() {
    _player?.removeListener(_onPlayerUpdate);
    super.dispose();
  }

  void _onPlayerUpdate() {
    final player = _player;
    if (player == null || !player.pendingAdBreak || _handlingAd) return;
    _presentAd(player);
  }

  Future<void> _presentAd(AudioPlayerService player) async {
    _handlingAd = true;
    try {
      final ads = context.read<AdService>();
      final shownNative = await ads.showNativeInterstitialIfReady();
      if (!shownNative && mounted) {
        final navState = widget.navigatorKey.currentState;
        if (navState != null) {
          await showDialog<void>(
            context: navState.context,
            barrierDismissible: false,
            builder: (_) => _InAppAdDialog(
              onSubscribeTap: () {
                navState.pop();
                navState.push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SubscriptionScreen(),
                  ),
                );
              },
            ),
          );
        }
      }
      await player.completeAdBreak();
    } finally {
      _handlingAd = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _InAppAdDialog extends StatefulWidget {
  const _InAppAdDialog({required this.onSubscribeTap});

  final VoidCallback onSubscribeTap;

  @override
  State<_InAppAdDialog> createState() => _InAppAdDialogState();
}

class _InAppAdDialogState extends State<_InAppAdDialog> {
  static const int _totalSeconds = 5;
  int _remaining = _totalSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_remaining <= 1) {
        t.cancel();
        setState(() => _remaining = 0);
      } else {
        setState(() => _remaining--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_totalSeconds - _remaining) / _totalSeconds;

    return Dialog(
      backgroundColor: AppTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: AppTheme.gold.withValues(alpha: 0.45)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.gold.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'SPONSORED BREAK',
                    style: TextStyle(
                      color: AppTheme.goldSoft,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                Text(
                  _remaining > 0 ? 'Continue in ${_remaining}s' : 'Ready',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF153B2E), AppTheme.surfaceElevated],
                ),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.workspace_premium_rounded,
                    color: AppTheme.goldSoft,
                    size: 40,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Enjoy Uninterrupted Quran & Halal Audio',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Subscribe to Noorify Plus to remove all ads between tracks and unlock offline downloads.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12.5,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 4,
                backgroundColor: AppTheme.surfaceHighlight,
                valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.emerald),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.gold,
                foregroundColor: Colors.black,
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
              onPressed: widget.onSubscribeTap,
              icon: const Icon(Icons.workspace_premium_rounded, size: 18),
              label: const Text(
                'Go Ad-Free (Subscribe)',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _remaining == 0 ? () => Navigator.pop(context) : null,
              child: Text(
                _remaining > 0
                    ? 'Please wait ${_remaining}s...'
                    : 'Continue Listening',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
