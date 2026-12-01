import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Sizing density presets for [BitsShortcutHint] physical keycaps.
enum BitsShortcutSize { sm, md, lg }

/// Tactile physical keycap keyboard shortcut display (e.g. `['⌘', 'K']`,
/// `['⇧', '⌘', 'P']`) with crisp beveled keycap geometry and subtle press
/// depression feedback.
class BitsShortcutHint extends StatefulWidget {
  const BitsShortcutHint({
    super.key,
    required this.keys,
    this.label,
    this.size = BitsShortcutSize.md,
    this.separator,
    this.interactive = true,
    this.onTap,
  });

  /// Ordered keycap labels (e.g. `['⌘', 'K']`).
  final List<String> keys;

  /// Optional descriptive action label rendered next to the keycaps.
  final String? label;

  /// Visual keycap size scale.
  final BitsShortcutSize size;

  /// Optional separator text between keycaps (e.g. `'+'`).
  final String? separator;

  /// Enables tactile press depression on pointer down.
  final bool interactive;

  /// Optional tap callback.
  final VoidCallback? onTap;

  @override
  State<BitsShortcutHint> createState() => _BitsShortcutHintState();
}

class _BitsShortcutHintState extends State<BitsShortcutHint> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 90);

    final (minW, height, fontSize, padH, gap) = switch (widget.size) {
      BitsShortcutSize.sm => (20.0, 21.0, 10.5, 5.0, 3.0),
      BitsShortcutSize.md => (25.0, 26.0, 12.0, 7.0, 4.0),
      BitsShortcutSize.lg => (32.0, 32.0, 14.0, 9.0, 5.0),
    };

    final keycaps = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < widget.keys.length; i++) ...[
          if (i > 0) ...[
            if (widget.separator != null)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: gap * 0.75),
                child: Text(
                  widget.separator!,
                  style: TextStyle(
                    fontSize: fontSize - 1,
                    fontWeight: FontWeight.w500,
                    color: theme.mutedForeground,
                  ),
                ),
              )
            else
              SizedBox(width: gap),
          ],
          _PhysicalKeycap(
            glyph: widget.keys[i],
            minWidth: minW,
            height: height,
            fontSize: fontSize,
            horizontalPadding: padH,
            pressed: _pressed && widget.interactive,
            hovered: _hovered && widget.interactive,
            duration: duration,
            theme: theme,
          ),
        ],
      ],
    );

    Widget content = keycaps;
    if (widget.label != null) {
      content = Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: _hovered && widget.interactive
              ? theme.surfaceHover
              : theme.surface,
          borderRadius: theme.borderRadiusMd,
          border: Border.all(
            color: _hovered && widget.interactive
                ? theme.borderStrong
                : theme.border,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.label!,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w500,
                color: theme.foreground,
              ),
            ),
            const SizedBox(width: 12),
            keycaps,
          ],
        ),
      );
    }

    if (!widget.interactive && widget.onTap == null) {
      return content;
    }

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: content,
      ),
    );
  }
}

class _PhysicalKeycap extends StatelessWidget {
  const _PhysicalKeycap({
    required this.glyph,
    required this.minWidth,
    required this.height,
    required this.fontSize,
    required this.horizontalPadding,
    required this.pressed,
    required this.hovered,
    required this.duration,
    required this.theme,
  });

  final String glyph;
  final double minWidth;
  final double height;
  final double fontSize;
  final double horizontalPadding;
  final bool pressed;
  final bool hovered;
  final Duration duration;
  final BitsThemeData theme;

  @override
  Widget build(BuildContext context) {
    final capRadius = math.min(6.0, math.max(3.5, theme.radiusSm * 0.72));
    final bevelDepth = pressed ? 0.5 : 2.0;
    final yShift = pressed ? 1.5 : 0.0;

    final topSurface = hovered ? theme.surfaceHover : theme.surfaceElevated;
    final topBorder = hovered ? theme.borderStrong : theme.border;
    final bottomLip = theme.borderStrong;
    final topHighlight = theme.isDark
        ? Colors.white.withValues(alpha: 0.07)
        : Colors.white.withValues(alpha: 0.9);

    return SizedBox(
      height: height + 2.0,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, yShift, 0),
        alignment: Alignment.topCenter,
        child: Container(
          constraints: BoxConstraints(minWidth: minWidth, minHeight: height),
          padding: EdgeInsets.only(bottom: bevelDepth),
          decoration: BoxDecoration(
            color: bottomLip,
            borderRadius: BorderRadius.circular(capRadius),
          ),
          child: Container(
            constraints: BoxConstraints(
              minWidth: minWidth,
              minHeight: height - 2.0,
            ),
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: topSurface,
              borderRadius: BorderRadius.circular(math.max(2.5, capRadius - 0.5)),
              border: Border.all(color: topBorder, width: 1),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.28, 1.0],
                colors: [
                  Color.alphaBlend(topHighlight, topSurface),
                  topSurface,
                  topSurface,
                ],
              ),
            ),
            child: Text(
              glyph,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w500,
                height: 1.0,
                color: theme.foreground,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
