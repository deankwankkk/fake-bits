import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Semantic and visual variants for [BitsBadge].
enum BitsBadgeVariant {
  solid,
  soft,
  outline,
  destructive,
  success,
  warning,
}

/// Compact pill or rounded tag with optional status dot, icon, and dismiss button.
class BitsBadge extends StatelessWidget {
  const BitsBadge({
    super.key,
    required this.label,
    this.variant = BitsBadgeVariant.soft,
    this.icon,
    this.showDot = false,
    this.dotColor,
    this.color,
    this.pill = true,
    this.onDismiss,
  });

  final String label;
  final BitsBadgeVariant variant;
  final IconData? icon;
  final bool showDot;
  final Color? dotColor;
  final Color? color;
  final bool pill;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final colors = _resolveColors(theme);
    final radius = pill
        ? BorderRadius.circular(999)
        : BorderRadius.circular(theme.radiusSm - 2);

    return Container(
      padding: EdgeInsets.only(
        left: showDot || icon != null ? 8 : 10,
        right: onDismiss != null ? 6 : 10,
        top: 4,
        bottom: 4,
      ),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: radius,
        border: colors.border != null
            ? Border.all(color: colors.border!, width: 1)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dotColor ?? colors.dot,
              ),
            ),
            const SizedBox(width: 6),
          ],
          if (icon != null) ...[
            Icon(icon, size: 13, color: colors.foreground),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
              color: colors.foreground,
              height: 1.2,
            ),
          ),
          if (onDismiss != null) ...[
            const SizedBox(width: 4),
            _BadgeDismissButton(
              color: colors.foreground,
              onTap: onDismiss!,
            ),
          ],
        ],
      ),
    );
  }

  _BadgeColors _resolveColors(BitsThemeData theme) {
    final accent = color ?? theme.primary;
    switch (variant) {
      case BitsBadgeVariant.solid:
        return _BadgeColors(
          background: accent,
          foreground: theme.primaryForeground,
          dot: theme.primaryForeground,
        );
      case BitsBadgeVariant.soft:
        return _BadgeColors(
          background: accent.withValues(alpha: theme.isDark ? 0.18 : 0.12),
          foreground: theme.isDark
              ? Color.lerp(accent, Colors.white, 0.35)!
              : accent,
          border: accent.withValues(alpha: theme.isDark ? 0.30 : 0.22),
          dot: accent,
        );
      case BitsBadgeVariant.outline:
        return _BadgeColors(
          background: Colors.transparent,
          foreground: color ?? theme.foreground,
          border: (color ?? theme.borderStrong),
          dot: accent,
        );
      case BitsBadgeVariant.destructive:
        return _BadgeColors(
          background:
              theme.destructive.withValues(alpha: theme.isDark ? 0.18 : 0.11),
          foreground: theme.isDark
              ? Color.lerp(theme.destructive, Colors.white, 0.28)!
              : theme.destructive,
          border: theme.destructive.withValues(alpha: 0.32),
          dot: theme.destructive,
        );
      case BitsBadgeVariant.success:
        return _BadgeColors(
          background:
              theme.success.withValues(alpha: theme.isDark ? 0.18 : 0.11),
          foreground: theme.isDark
              ? Color.lerp(theme.success, Colors.white, 0.25)!
              : theme.success,
          border: theme.success.withValues(alpha: 0.32),
          dot: theme.success,
        );
      case BitsBadgeVariant.warning:
        return _BadgeColors(
          background:
              theme.warning.withValues(alpha: theme.isDark ? 0.18 : 0.12),
          foreground: theme.isDark
              ? Color.lerp(theme.warning, Colors.white, 0.25)!
              : theme.warning,
          border: theme.warning.withValues(alpha: 0.34),
          dot: theme.warning,
        );
    }
  }
}

class _BadgeColors {
  const _BadgeColors({
    required this.background,
    required this.foreground,
    required this.dot,
    this.border,
  });

  final Color background;
  final Color foreground;
  final Color dot;
  final Color? border;
}

class _BadgeDismissButton extends StatefulWidget {
  const _BadgeDismissButton({
    required this.color,
    required this.onTap,
  });

  final Color color;
  final VoidCallback onTap;

  @override
  State<_BadgeDismissButton> createState() => _BadgeDismissButtonState();
}

class _BadgeDismissButtonState extends State<_BadgeDismissButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _hovered
                ? widget.color.withValues(alpha: 0.18)
                : Colors.transparent,
          ),
          child: Icon(
            Icons.close_rounded,
            size: 12,
            color: widget.color,
          ),
        ),
      ),
    );
  }
}
