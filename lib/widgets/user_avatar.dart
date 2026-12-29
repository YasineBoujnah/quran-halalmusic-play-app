import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/audio_models.dart';

/// Displays the signed-in user's real Google profile photo when available,
/// falling back cleanly to initials or an icon.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.account,
    this.radius = 20,
  });

  final UserAccount? account;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final photoUrl = account?.photoUrl?.trim();
    final hasPhoto = photoUrl != null && photoUrl.isNotEmpty;
    final initial = (account?.displayName.trim().isNotEmpty == true)
        ? account!.displayName.trim().substring(0, 1).toUpperCase()
        : '';

    return CircleAvatar(
      radius: radius,
      backgroundColor: account != null
          ? AppTheme.emerald.withValues(alpha: 0.2)
          : AppTheme.surfaceHighlight,
      backgroundImage: hasPhoto ? NetworkImage(photoUrl) : null,
      onBackgroundImageError: hasPhoto ? (_, _) {} : null,
      child: hasPhoto
          ? null
          : initial.isNotEmpty
              ? Text(
                  initial,
                  style: TextStyle(
                    color: AppTheme.emerald,
                    fontWeight: FontWeight.w800,
                    fontSize: radius * 0.85,
                  ),
                )
              : Icon(
                  Icons.person_outline_rounded,
                  size: radius * 1.15,
                  color: AppTheme.textPrimary,
                ),
    );
  }
}
