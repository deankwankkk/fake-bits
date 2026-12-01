import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// An elastic jelly toggle switch where pressing stretches the thumb pill
/// horizontally (squash & stretch) and toggling overshoots with damped spring
/// physics.
class SquishSwitch extends StatefulWidget {
  const SquishSwitch({
    super.key,
    required this.value,
    this.onChanged,
    this.activeColor,
    this.inactiveColor,
    this.width = 58,
    this.height = 32,
    this.squishIntensity = 1.0,
    this.thumbColor,
  });

  /// Current toggle state.
  final bool value;

  /// Called when the user toggles the switch.
  final ValueChanged<bool>? onChanged;

  /// Track color when enabled. Defaults to `BitsTheme.of(context).primary`.
  final Color? activeColor;

  /// Track color when disabled. Defaults to theme elevated surface / border.
  final Color? inactiveColor;

  /// Overall width of the switch track.
  final double width;

  /// Overall height of the switch track.
  final double height;

  /// Multiplier for press-stretch and velocity squash-and-stretch (`0.0..2.0`).
  final double squishIntensity;

  /// Optional override for the sliding thumb pill color.
  final Color? thumbColor;

  @override
  State<SquishSwitch> createState() => _SquishSwitchState();
}

class _SquishSwitchState extends State<SquishSwitch>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  // Spring state for position (0 = off, 1 = on)
  late double _pos;
  double _posVel = 0.0;
  late double _targetPos;

  // Spring state for press-down squish (0 = released, 1 = pressed)
  double _press = 0.0;
  double _pressVel = 0.0;
  double _targetPress = 0.0;

  bool _isDragging = false;
  bool _isHovered = false;
  double _dragStartPos = 0.0;
  double _dragAccumDx = 0.0;

  @override
  void initState() {
    super.initState();
    _pos = widget.value ? 1.0 : 0.0;
    _targetPos = _pos;
    _ticker = createTicker(_onTick);
  }

  @override
  void didUpdateWidget(SquishSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _targetPos = widget.value ? 1.0 : 0.0;
      if (_reduceMotion) {
        _pos = _targetPos;
        _posVel = 0.0;
      } else {
        _ensureTicking();
      }
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  bool get _enabled => widget.onChanged != null;

  void _ensureTicking() {
    if (!_ticker.isActive) {
      _lastTick = Duration.zero;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == Duration.zero
        ? (1.0 / 60.0)
        : ((elapsed - _lastTick).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastTick = elapsed;

    // Position spring (snappy with playful elastic overshoot)
    if (!_isDragging) {
      final stiffness = 360.0;
      final damping = (22.0 - widget.squishIntensity.clamp(0.0, 2.0) * 4.0)
          .clamp(12.0, 26.0);
      final force = (_targetPos - _pos) * stiffness;
      _posVel = (_posVel + force * dt) * (1.0 - (damping * dt).clamp(0.0, 0.9));
      _pos += _posVel * dt;
    }

    // Press squish spring
    const pressStiffness = 520.0;
    const pressDamping = 28.0;
    final pressForce = (_targetPress - _press) * pressStiffness;
    _pressVel =
        (_pressVel + pressForce * dt) * (1.0 - (pressDamping * dt).clamp(0.0, 0.9));
    _press = (_press + _pressVel * dt).clamp(0.0, 1.35);

    final posSettled =
        _isDragging || ((_pos - _targetPos).abs() < 0.0005 && _posVel.abs() < 0.002);
    final pressSettled =
        (_press - _targetPress).abs() < 0.0005 && _pressVel.abs() < 0.002;

    if (posSettled && pressSettled) {
      if (!_isDragging) {
        _pos = _targetPos;
        _posVel = 0.0;
      }
      _press = _targetPress;
      _pressVel = 0.0;
      _ticker.stop();
    }

    setState(() {});
  }

  void _toggle() {
    if (!_enabled) return;
    final next = !widget.value;
    _targetPos = next ? 1.0 : 0.0;
    if (_reduceMotion) {
      setState(() => _pos = _targetPos);
    } else {
      _ensureTicking();
    }
    widget.onChanged?.call(next);
  }

  void _setPressed(bool pressed) {
    if (!_enabled) return;
    _targetPress = pressed ? 1.0 : 0.0;
    if (_reduceMotion) {
      setState(() => _press = 0.0);
    } else {
      _ensureTicking();
    }
  }

  void _onHorizontalDragStart(DragStartDetails details) {
    if (!_enabled) return;
    _isDragging = true;
    _dragStartPos = _pos;
    _dragAccumDx = 0.0;
    _setPressed(true);
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    if (!_enabled || !_isDragging) return;
    final travel = (widget.width - widget.height).clamp(12.0, double.infinity);
    _dragAccumDx += details.delta.dx;
    final next = (_dragStartPos + _dragAccumDx / travel).clamp(-0.08, 1.08);
    _posVel = (details.delta.dx / travel) * 35.0;
    setState(() => _pos = next);
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    if (!_enabled || !_isDragging) return;
    _isDragging = false;
    _setPressed(false);
    final vx = details.velocity.pixelsPerSecond.dx;
    final shouldBeOn = vx.abs() > 140 ? vx > 0 : _pos >= 0.5;
    _targetPos = shouldBeOn ? 1.0 : 0.0;
    _ensureTicking();
    if (shouldBeOn != widget.value) {
      widget.onChanged?.call(shouldBeOn);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final activeColor = widget.activeColor ?? theme.primary;
    final inactiveColor =
        widget.inactiveColor ??
        (theme.isDark ? theme.surfaceElevated : theme.border);
    final thumbBaseColor = widget.thumbColor ??
        (theme.isDark ? const Color(0xFFF7F8FA) : const Color(0xFFFFFFFF));

    final tColor = _pos.clamp(0.0, 1.0);
    final trackColor = Color.lerp(inactiveColor, activeColor, tColor)!;

    final padding = (widget.height * 0.11).clamp(2.5, 4.5);
    final baseThumbSize = widget.height - padding * 2;
    final intensity = widget.squishIntensity.clamp(0.0, 2.0);

    // Combine press-down stretch and velocity-driven motion stretch
    final pressStretch = _press * 0.34 * intensity;
    final velStretch = (_posVel.abs() * 0.055 * intensity).clamp(0.0, 0.38);
    final totalStretch = (pressStretch + velStretch).clamp(0.0, 0.52);

    final maxThumbW = (widget.width - padding * 2) * 0.72;
    final thumbW =
        (baseThumbSize * (1.0 + totalStretch)).clamp(baseThumbSize, maxThumbW);
    final thumbH = baseThumbSize * (1.0 - totalStretch * 0.16);

    // Anchor thumb cleanly inside track bounds while allowing subtle spring overshoot
    final travel = (widget.width - padding * 2 - thumbW).clamp(0.0, double.infinity);
    final left = (padding + _pos * travel).clamp(
      padding * 0.45,
      widget.width - padding * 0.45 - thumbW,
    );
    final top = (widget.height - thumbH) / 2.0;

    return MouseRegion(
      cursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) {
          _setPressed(false);
          _toggle();
        },
        onTapCancel: () => _setPressed(false),
        onHorizontalDragStart: _onHorizontalDragStart,
        onHorizontalDragUpdate: _onHorizontalDragUpdate,
        onHorizontalDragEnd: _onHorizontalDragEnd,
        child: Opacity(
          opacity: _enabled ? 1.0 : 0.45,
          child: SizedBox(
            width: widget.width,
            height: widget.height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Track
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: trackColor,
                      borderRadius: BorderRadius.circular(widget.height / 2),
                      border: Border.all(
                        color: Color.lerp(
                          _isHovered ? theme.borderStrong : theme.border,
                          activeColor,
                          tColor,
                        )!,
                        width: 1.0,
                      ),
                    ),
                  ),
                ),
                // Elastic thumb pill
                Positioned(
                  left: left,
                  top: top,
                  width: thumbW,
                  height: thumbH,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: thumbBaseColor,
                      borderRadius: BorderRadius.circular(thumbH / 2),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF000000).withValues(
                            alpha: theme.isDark ? 0.38 : 0.16,
                          ),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                        BoxShadow(
                          color: const Color(0xFF000000).withValues(
                            alpha: theme.isDark ? 0.22 : 0.06,
                          ),
                          blurRadius: 1.5,
                          offset: const Offset(0, 0.5),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
