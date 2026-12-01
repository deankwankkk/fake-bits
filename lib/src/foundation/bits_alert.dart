import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Semantic variants for [BitsAlert].
enum BitsAlertVariant {
  info,
  success,
  warning,
  destructive,
}

/// Contextual alert banner with semantic icon, title, description,
/// optional trailing action widget, and optional close button.
class BitsAlert extends StatelessWidget {
  const BitsAlert({
    super.key,
    this.variant = BitsAlertVariant.info,
    this.title,
    this.description,
    this.child,
    this.icon,
    this.action,
    this.onClose,
    this.borderRadius,
  });

  final BitsAlertVariant variant;
  final String? title;
  final String? description;
  final Widget? child;
  final IconData? icon;
  final Widget? action;
  final VoidCallback? onClose;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final accent = switch (variant) {
      BitsAlertVariant.info => theme.info,
      BitsAlertVariant.success => theme.success,
      BitsAlertVariant.warning => theme.warning,
      BitsAlertVariant.destructive => theme.destructive,
    };
    final defaultIcon = switch (variant) {
      BitsAlertVariant.info => Icons.info_outline_rounded,
      BitsAlertVariant.success => Icons.check_circle_outline_rounded,
      BitsAlertVariant.warning => Icons.warning_amber_rounded,
      BitsAlertVariant.destructive => Icons.error_outline_rounded,
    };

    final titleColor = theme.isDark
        ? Color.lerp(accent, Colors.white, 0.45)!
        : Color.lerp(accent, Colors.black, 0.25)!;
    final radius = borderRadius ?? theme.borderRadiusMd;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: theme.isDark ? 0.11 : 0.08),
        borderRadius: radius,
        border: Border.all(
          color: accent.withValues(alpha: theme.isDark ? 0.34 : 0.28),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              icon ?? defaultIcon,
              size: 19,
              color: accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (title != null)
                  Text(
                    title!,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: titleColor,
                      height: 1.3,
                    ),
                  ),
                if (description != null) ...[
                  if (title != null) const SizedBox(height: 3),
                  Text(
                    description!,
                    style: TextStyle(
                      fontSize: 13,
                      color: theme.foreground.withValues(alpha: 0.84),
                      height: 1.4,
                    ),
                  ),
                ],
                if (child != null) ...[
                  if (title != null || description != null)
                    const SizedBox(height: 8),
                  child!,
                ],
              ],
            ),
          ),
          if (action != null) ...[
            const SizedBox(width: 12),
            action!,
          ],
          if (onClose != null) ...[
            const SizedBox(width: 8),
            _AlertCloseButton(
              color: theme.mutedForeground,
              hoverColor: theme.foreground,
              onTap: onClose!,
            ),
          ],
        ],
      ),
    );
  }
}

class _AlertCloseButton extends StatefulWidget {
  const _AlertCloseButton({
    required this.color,
    required this.hoverColor,
    required this.onTap,
  });

  final Color color;
  final Color hoverColor;
  final VoidCallback onTap;

  @override
  State<_AlertCloseButton> createState() => _AlertCloseButtonState();
}

class _AlertCloseButtonState extends State<_AlertCloseButton> {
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
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: Icon(
            Icons.close_rounded,
            size: 16,
            color: _hovered ? widget.hoverColor : widget.color,
          ),
        ),
      ),
    );
  }
}
