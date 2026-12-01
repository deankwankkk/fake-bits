import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Presence status indicator for [BitsAvatar].
enum BitsAvatarStatus {
  none,
  online,
  busy,
  away,
  offline,
}

/// User avatar supporting network/provider images, derived initials, icons,
/// and presence status dots.
class BitsAvatar extends StatelessWidget {
  const BitsAvatar({
    super.key,
    this.name,
    this.initials,
    this.image,
    this.imageUrl,
    this.icon,
    this.size = 40,
    this.status = BitsAvatarStatus.none,
    this.backgroundColor,
    this.foregroundColor,
    this.borderColor,
    this.borderWidth = 0,
    this.borderRadius,
  });

  final String? name;
  final String? initials;
  final ImageProvider? image;
  final String? imageUrl;
  final IconData? icon;
  final double size;
  final BitsAvatarStatus status;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final Color? borderColor;
  final double borderWidth;
  final BorderRadius? borderRadius;

  String? get _resolvedInitials {
    if (initials != null && initials!.trim().isNotEmpty) {
      return initials!.trim().toUpperCase();
    }
    if (name == null || name!.trim().isEmpty) return null;
    final parts = name!.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first.substring(0, math.min(2, parts.first.length)).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final effectiveImage = image ?? (imageUrl != null ? NetworkImage(imageUrl!) : null);
    final bg = backgroundColor ??
        theme.primary.withValues(alpha: theme.isDark ? 0.24 : 0.14);
    final fg = foregroundColor ??
        (theme.isDark
            ? Color.lerp(theme.primary, Colors.white, 0.55)!
            : theme.primary);
    final radius = borderRadius ?? BorderRadius.circular(size / 2);

    Widget fallbackContent() {
      final text = _resolvedInitials;
      if (text != null) {
        return Text(
          text,
          style: TextStyle(
            fontSize: size * 0.36,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
            color: fg,
            height: 1,
          ),
        );
      }
      return Icon(
        icon ?? Icons.person_rounded,
        size: size * 0.48,
        color: fg,
      );
    }

    final avatarBody = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius,
        border: borderWidth > 0
            ? Border.all(
                color: borderColor ?? theme.surface,
                width: borderWidth,
              )
            : Border.all(
                color: theme.border.withValues(alpha: 0.7),
                width: 1,
              ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: effectiveImage != null
            ? Image(
                image: effectiveImage,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Center(child: fallbackContent()),
              )
            : Center(child: fallbackContent()),
      ),
    );

    if (status == BitsAvatarStatus.none) return avatarBody;

    final dotSize = (size * 0.28).clamp(8.0, 14.0);
    final dotColor = switch (status) {
      BitsAvatarStatus.online => theme.success,
      BitsAvatarStatus.busy => theme.destructive,
      BitsAvatarStatus.away => theme.warning,
      BitsAvatarStatus.offline => theme.mutedForeground,
      BitsAvatarStatus.none => Colors.transparent,
    };

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          avatarBody,
          Positioned(
            right: -1,
            bottom: -1,
            child: Container(
              width: dotSize,
              height: dotSize,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
                border: Border.all(
                  color: theme.surface,
                  width: 2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Overlapping horizontal stack of [BitsAvatar]s with an automatic `+N`
/// overflow counter badge.
class BitsAvatarGroup extends StatelessWidget {
  const BitsAvatarGroup({
    super.key,
    required this.avatars,
    this.maxVisible = 4,
    this.size = 38,
    this.overlap = 0.28,
    this.ringColor,
    this.ringWidth = 2.0,
  });

  final List<BitsAvatar> avatars;
  final int maxVisible;
  final double size;
  final double overlap;
  final Color? ringColor;
  final double ringWidth;

  @override
  Widget build(BuildContext context) {
    if (avatars.isEmpty) return const SizedBox.shrink();

    final theme = BitsTheme.of(context);
    final ring = ringColor ?? theme.background;
    final visibleCount = math.min(avatars.length, maxVisible);
    final overflowCount = avatars.length - visibleCount;
    final step = size * (1.0 - overlap.clamp(0.0, 0.6));
    final totalItems = visibleCount + (overflowCount > 0 ? 1 : 0);
    final totalWidth = size + (totalItems - 1) * step;

    return SizedBox(
      width: totalWidth,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < visibleCount; i++)
            Positioned(
              left: i * step,
              child: BitsAvatar(
                name: avatars[i].name,
                initials: avatars[i].initials,
                image: avatars[i].image,
                imageUrl: avatars[i].imageUrl,
                icon: avatars[i].icon,
                size: size,
                status: avatars[i].status,
                backgroundColor: avatars[i].backgroundColor,
                foregroundColor: avatars[i].foregroundColor,
                borderColor: ring,
                borderWidth: ringWidth,
                borderRadius: avatars[i].borderRadius,
              ),
            ),
          if (overflowCount > 0)
            Positioned(
              left: visibleCount * step,
              child: Container(
                width: size,
                height: size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: theme.surfaceElevated,
                  shape: BoxShape.circle,
                  border: Border.all(color: ring, width: ringWidth),
                ),
                child: Text(
                  '+$overflowCount',
                  style: TextStyle(
                    fontSize: size * 0.32,
                    fontWeight: FontWeight.w700,
                    color: theme.foreground,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
