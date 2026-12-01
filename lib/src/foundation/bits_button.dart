import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

/// Visual style variants for [BitsButton] and [BitsIconButton].
enum BitsButtonVariant {
  primary,
  secondary,
  outline,
  ghost,
  destructive,
  glow,
}

/// Size presets for [BitsButton] and [BitsIconButton].
enum BitsButtonSize {
  sm,
  md,
  lg,
}

/// A modern, accessible button with smooth hover, press scale, glow, and
/// loading states styled via [BitsTheme].
class BitsButton extends StatefulWidget {
  const BitsButton({
    super.key,
    this.label,
    this.child,
    this.onPressed,
    this.variant = BitsButtonVariant.primary,
    this.size = BitsButtonSize.md,
    this.leadingIcon,
    this.trailingIcon,
    this.leading,
    this.trailing,
    this.loading = false,
    this.expanded = false,
    this.borderRadius,
    this.tooltip,
  }) : assert(
          label != null || child != null,
          'BitsButton requires either a label or a child widget.',
        );

  final String? label;
  final Widget? child;
  final VoidCallback? onPressed;
  final BitsButtonVariant variant;
  final BitsButtonSize size;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final Widget? leading;
  final Widget? trailing;
  final bool loading;
  final bool expanded;
  final BorderRadius? borderRadius;
  final String? tooltip;

  @override
  State<BitsButton> createState() => _BitsButtonState();
}

class _BitsButtonState extends State<BitsButton> {
  bool _hovered = false;
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.loading;

  void _trigger() {
    if (_enabled) {
      widget.onPressed?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 150);

    final style = _resolveButtonStyle(
      theme: theme,
      variant: widget.variant,
      hovered: _hovered && _enabled,
      pressed: _pressed && _enabled,
    );

    final metrics = _ButtonMetrics.fromSize(widget.size);
    final radius = widget.borderRadius ??
        BorderRadius.circular(
          widget.size == BitsButtonSize.sm
              ? theme.radiusSm
              : widget.size == BitsButtonSize.lg
                  ? theme.radiusMd
                  : theme.radiusSm + 2,
        );

    final leadingWidget = widget.loading
        ? SizedBox(
            width: metrics.iconSize - 1,
            height: metrics.iconSize - 1,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(style.foreground),
            ),
          )
        : widget.leading ??
            (widget.leadingIcon != null
                ? Icon(
                    widget.leadingIcon,
                    size: metrics.iconSize,
                    color: style.foreground,
                  )
                : null);

    final trailingWidget = widget.trailing ??
        (widget.trailingIcon != null
            ? Icon(
                widget.trailingIcon,
                size: metrics.iconSize,
                color: style.foreground,
              )
            : null);

    final content = DefaultTextStyle(
      style: TextStyle(
        fontSize: metrics.fontSize,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
        color: style.foreground,
        height: 1.1,
      ),
      child: IconTheme(
        data: IconThemeData(
          size: metrics.iconSize,
          color: style.foreground,
        ),
        child: Row(
          mainAxisSize: widget.expanded ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (leadingWidget != null) ...[
              leadingWidget,
              SizedBox(width: metrics.gap),
            ],
            if (widget.child != null)
              widget.child!
            else if (widget.label != null)
              Flexible(
                child: Text(
                  widget.label!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            if (trailingWidget != null && !widget.loading) ...[
              SizedBox(width: metrics.gap),
              trailingWidget,
            ],
          ],
        ),
      ),
    );

    Widget button = FocusableActionDetector(
      enabled: _enabled,
      mouseCursor: _enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onShowHoverHighlight: (v) => setState(() => _hovered = v),
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            _trigger();
            return null;
          },
        ),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: _enabled ? () => setState(() => _pressed = false) : null,
        onTap: _enabled ? _trigger : null,
        child: Semantics(
          button: true,
          enabled: _enabled,
          label: widget.label,
          child: AnimatedScale(
            scale: (_pressed && _enabled && !disableAnimations) ? 0.97 : 1.0,
            duration: duration,
            curve: Curves.easeOutCubic,
            child: AnimatedOpacity(
              opacity: _enabled ? 1.0 : 0.48,
              duration: duration,
              child: AnimatedContainer(
                duration: duration,
                curve: Curves.easeOutCubic,
                height: metrics.height,
                width: widget.expanded ? double.infinity : null,
                padding: EdgeInsets.symmetric(horizontal: metrics.horizontalPadding),
                decoration: BoxDecoration(
                  color: style.background,
                  gradient: style.gradient,
                  borderRadius: radius,
                  border: style.borderColor != null
                      ? Border.all(color: style.borderColor!, width: 1)
                      : null,
                ),
                child: content,
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      button = Tooltip(message: widget.tooltip!, child: button);
    }

    return button;
  }
}

/// Square/rounded icon-only button with hover, press scale, and variant styling.
class BitsIconButton extends StatefulWidget {
  const BitsIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.variant = BitsButtonVariant.ghost,
    this.size = BitsButtonSize.md,
    this.loading = false,
    this.tooltip,
    this.borderRadius,
    this.iconColor,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final BitsButtonVariant variant;
  final BitsButtonSize size;
  final bool loading;
  final String? tooltip;
  final BorderRadius? borderRadius;
  final Color? iconColor;

  @override
  State<BitsIconButton> createState() => _BitsIconButtonState();
}

class _BitsIconButtonState extends State<BitsIconButton> {
  bool _hovered = false;
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.loading;

  void _trigger() {
    if (_enabled) {
      widget.onPressed?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 140);

    final style = _resolveButtonStyle(
      theme: theme,
      variant: widget.variant,
      hovered: _hovered && _enabled,
      pressed: _pressed && _enabled,
    );

    final metrics = _ButtonMetrics.fromSize(widget.size);
    final dimension = metrics.height;
    final radius = widget.borderRadius ??
        BorderRadius.circular(
          widget.size == BitsButtonSize.sm ? theme.radiusSm : theme.radiusSm + 2,
        );
    final fg = widget.iconColor ?? style.foreground;

    Widget button = FocusableActionDetector(
      enabled: _enabled,
      mouseCursor: _enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onShowHoverHighlight: (v) => setState(() => _hovered = v),
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            _trigger();
            return null;
          },
        ),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: _enabled ? () => setState(() => _pressed = false) : null,
        onTap: _enabled ? _trigger : null,
        child: Semantics(
          button: true,
          enabled: _enabled,
          label: widget.tooltip,
          child: AnimatedScale(
            scale: (_pressed && _enabled && !disableAnimations) ? 0.94 : 1.0,
            duration: duration,
            curve: Curves.easeOutCubic,
            child: AnimatedOpacity(
              opacity: _enabled ? 1.0 : 0.45,
              duration: duration,
              child: AnimatedContainer(
                duration: duration,
                curve: Curves.easeOutCubic,
                width: dimension,
                height: dimension,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: style.background,
                  gradient: style.gradient,
                  borderRadius: radius,
                  border: style.borderColor != null
                      ? Border.all(color: style.borderColor!, width: 1)
                      : null,
                ),
                child: widget.loading
                    ? SizedBox(
                        width: metrics.iconSize - 2,
                        height: metrics.iconSize - 2,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(fg),
                        ),
                      )
                    : Icon(
                        widget.icon,
                        size: metrics.iconSize + 1,
                        color: fg,
                      ),
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      button = Tooltip(message: widget.tooltip!, child: button);
    }

    return button;
  }
}

class _ButtonMetrics {
  const _ButtonMetrics({
    required this.height,
    required this.horizontalPadding,
    required this.fontSize,
    required this.iconSize,
    required this.gap,
  });

  final double height;
  final double horizontalPadding;
  final double fontSize;
  final double iconSize;
  final double gap;

  factory _ButtonMetrics.fromSize(BitsButtonSize size) {
    return switch (size) {
      BitsButtonSize.sm => const _ButtonMetrics(
          height: 34,
          horizontalPadding: 12,
          fontSize: 13,
          iconSize: 15,
          gap: 6,
        ),
      BitsButtonSize.md => const _ButtonMetrics(
          height: 40,
          horizontalPadding: 16,
          fontSize: 14,
          iconSize: 17,
          gap: 8,
        ),
      BitsButtonSize.lg => const _ButtonMetrics(
          height: 48,
          horizontalPadding: 22,
          fontSize: 15,
          iconSize: 19,
          gap: 10,
        ),
    };
  }
}

class _ResolvedButtonStyle {
  const _ResolvedButtonStyle({
    required this.foreground,
    this.background,
    this.gradient,
    this.borderColor,
  });

  final Color foreground;
  final Color? background;
  final Gradient? gradient;
  final Color? borderColor;
}

_ResolvedButtonStyle _resolveButtonStyle({
  required BitsThemeData theme,
  required BitsButtonVariant variant,
  required bool hovered,
  required bool pressed,
}) {
  switch (variant) {
    case BitsButtonVariant.primary:
      final base = theme.primary;
      final bg = pressed
          ? Color.lerp(base, Colors.black, 0.14)!
          : hovered
              ? Color.lerp(base, Colors.white, theme.isDark ? 0.10 : 0.06)!
              : base;
      return _ResolvedButtonStyle(
        foreground: theme.primaryForeground,
        background: bg,
        borderColor: Colors.white.withValues(alpha: theme.isDark ? 0.12 : 0.08),
      );

    case BitsButtonVariant.secondary:
      return _ResolvedButtonStyle(
        foreground: hovered ? theme.foreground : theme.secondaryForeground,
        background: theme.secondary,
        borderColor: hovered ? theme.borderStrong : theme.border,
      );

    case BitsButtonVariant.outline:
      return _ResolvedButtonStyle(
        foreground: hovered ? theme.primary : theme.foreground,
        background: Colors.transparent,
        borderColor: hovered ? theme.primary.withValues(alpha: 0.7) : theme.border,
      );

    case BitsButtonVariant.ghost:
      final fg = pressed
          ? theme.primary
          : hovered
              ? theme.primary
              : theme.foreground.withValues(alpha: 0.8);
      return _ResolvedButtonStyle(
        foreground: fg,
        background: Colors.transparent,
      );

    case BitsButtonVariant.destructive:
      final base = theme.destructive;
      final bg = pressed
          ? Color.lerp(base, Colors.black, 0.16)!
          : hovered
              ? Color.lerp(base, Colors.white, 0.08)!
              : base;
      return _ResolvedButtonStyle(
        foreground: theme.destructiveForeground,
        background: bg,
      );

    case BitsButtonVariant.glow:
      final base = theme.primary;
      final end = theme.isDark
          ? Color.lerp(base, Colors.black, 0.16)!
          : Color.lerp(base, Colors.white, 0.14)!;
      final start = hovered
          ? Color.lerp(base, theme.isDark ? Colors.white : Colors.black, 0.08)!
          : base;
      return _ResolvedButtonStyle(
        foreground: theme.primaryForeground,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [start, end],
        ),
        borderColor: theme.isDark
            ? Colors.white.withValues(alpha: 0.20)
            : Colors.black.withValues(alpha: 0.12),
      );
  }
}
