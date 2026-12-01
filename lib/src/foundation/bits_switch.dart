import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

/// A modern toggle switch with spring-driven thumb motion and tactile thumb
/// width stretch on press.
class BitsSwitch extends StatefulWidget {
  const BitsSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.description,
    this.activeColor,
    this.width = 46,
    this.height = 26,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? label;
  final String? description;
  final Color? activeColor;
  final double width;
  final double height;

  @override
  State<BitsSwitch> createState() => _BitsSwitchState();
}

class _BitsSwitchState extends State<BitsSwitch> with TickerProviderStateMixin {
  late final AnimationController _slideController;
  late final AnimationController _pressController;
  bool _hovered = false;
  bool _focused = false;

  static const _spring = SpringDescription(
    mass: 1.0,
    stiffness: 420.0,
    damping: 26.0,
  );

  bool get _enabled => widget.onChanged != null;

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController.unbounded(
      vsync: this,
      value: widget.value ? 1.0 : 0.0,
    );
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 110),
    );
  }

  @override
  void didUpdateWidget(covariant BitsSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      final target = widget.value ? 1.0 : 0.0;
      final disableAnimations =
          MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (disableAnimations) {
        _slideController.value = target;
      } else {
        final simulation = SpringSimulation(
          _spring,
          _slideController.value,
          target,
          _slideController.velocity,
        );
        _slideController.animateWith(simulation);
      }
    }
  }

  @override
  void dispose() {
    _slideController.dispose();
    _pressController.dispose();
    super.dispose();
  }

  void _toggle() {
    if (_enabled) {
      widget.onChanged?.call(!widget.value);
    }
  }

  void _setPressed(bool pressed) {
    if (!_enabled) return;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      _pressController.value = 0.0;
      return;
    }
    if (pressed) {
      _pressController.forward();
    } else {
      _pressController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final accent = widget.activeColor ?? theme.primary;
    final offTrack = theme.isDark ? theme.surfaceElevated : theme.borderStrong;

    final track = AnimatedBuilder(
      animation: Listenable.merge([_slideController, _pressController]),
      builder: (context, _) {
        final t = _slideController.value.clamp(0.0, 1.0);
        final stretch = Curves.easeOutCubic.transform(_pressController.value);
        final trackColor = Color.lerp(offTrack, accent, t)!;
        final borderColor = Color.lerp(
          _hovered && _enabled ? theme.borderStrong : theme.border,
          accent,
          t,
        )!;

        final pad = 3.0;
        final thumbDiameter = widget.height - pad * 2;
        final extraStretch = thumbDiameter * 0.28 * stretch;
        final thumbWidth = thumbDiameter + extraStretch;
        final maxTravel = widget.width - pad * 2 - thumbWidth;
        final rawLeft = pad + maxTravel * _slideController.value;
        final thumbLeft = rawLeft.clamp(pad - 1.0, widget.width - pad - thumbWidth + 1.0);

        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: trackColor,
            borderRadius: BorderRadius.circular(widget.height / 2),
            border: Border.all(color: borderColor, width: 1),
            boxShadow: [
              if (_focused)
                BoxShadow(
                  color: accent.withValues(alpha: 0.34),
                  blurRadius: 0,
                  spreadRadius: 3,
                ),
              if (t > 0.5)
                BoxShadow(
                  color: accent.withValues(alpha: 0.24 * t),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
            ],
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: thumbLeft,
                top: pad - 1,
                child: Container(
                  width: thumbWidth,
                  height: thumbDiameter,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(thumbDiameter / 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.26),
                        blurRadius: lerpDouble(4, 7, t)!,
                        offset: const Offset(0, 1.5),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    final hasText = widget.label != null || widget.description != null;

    return FocusableActionDetector(
      enabled: _enabled,
      mouseCursor: _enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onShowHoverHighlight: (v) => setState(() => _hovered = v),
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
      },
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            _toggle();
            return null;
          },
        ),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: _enabled ? _toggle : null,
        child: Semantics(
          toggled: widget.value,
          enabled: _enabled,
          label: widget.label,
          child: AnimatedOpacity(
            opacity: _enabled ? 1.0 : 0.45,
            duration: disableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 150),
            child: hasText
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: widget.description != null
                        ? CrossAxisAlignment.start
                        : CrossAxisAlignment.center,
                    children: [
                      track,
                      const SizedBox(width: 12),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (widget.label != null)
                              Text(
                                widget.label!,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: theme.foreground,
                                  height: 1.3,
                                ),
                              ),
                            if (widget.description != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                widget.description!,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: theme.mutedForeground,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  )
                : track,
          ),
        ),
      ),
    );
  }
}
