import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

/// Animated checkbox with custom check-path drawing, indeterminate dash mode,
/// optional label and description, and keyboard accessibility.
class BitsCheckbox extends StatefulWidget {
  const BitsCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.tristate = false,
    this.label,
    this.description,
    this.size = 20,
    this.activeColor,
  });

  /// `true` = checked, `false` = unchecked, `null` = indeterminate (when [tristate] is true).
  final bool? value;
  final ValueChanged<bool?>? onChanged;
  final bool tristate;
  final String? label;
  final String? description;
  final double size;
  final Color? activeColor;

  @override
  State<BitsCheckbox> createState() => _BitsCheckboxState();
}

class _BitsCheckboxState extends State<BitsCheckbox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _progress;
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  bool get _enabled => widget.onChanged != null;
  bool get _isCheckedOrIndeterminate => widget.value != false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: _isCheckedOrIndeterminate ? 1.0 : 0.0,
    );
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
  }

  @override
  void didUpdateWidget(covariant BitsCheckbox oldWidget) {
    super.didUpdateWidget(oldWidget);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (oldWidget.value != widget.value) {
      if (_isCheckedOrIndeterminate) {
        if (disableAnimations) {
          _controller.value = 1.0;
        } else {
          if (oldWidget.value != false && widget.value != oldWidget.value) {
            _controller.forward(from: 0.25);
          } else {
            _controller.forward();
          }
        }
      } else {
        if (disableAnimations) {
          _controller.value = 0.0;
        } else {
          _controller.reverse();
        }
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    if (!_enabled) return;
    if (widget.tristate) {
      final next = switch (widget.value) {
        false => true,
        true => null,
        null => false,
      };
      widget.onChanged?.call(next);
    } else {
      widget.onChanged?.call(!(widget.value ?? false));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 150);

    final accent = widget.activeColor ?? theme.primary;
    final active = _isCheckedOrIndeterminate;
    final boxBorder = active
        ? accent
        : (_hovered && _enabled)
            ? theme.borderStrong
            : theme.border;

    final box = AnimatedScale(
      scale: (_pressed && _enabled && !disableAnimations) ? 0.9 : 1.0,
      duration: duration,
      curve: Curves.easeOutCubic,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: active ? accent : theme.surface,
          borderRadius: BorderRadius.circular(widget.size * 0.28),
          border: Border.all(color: boxBorder, width: 1.5),
          boxShadow: [
            if (_focused)
              BoxShadow(
                color: accent.withValues(alpha: 0.32),
                blurRadius: 0,
                spreadRadius: 3,
              ),
          ],
        ),
        child: AnimatedBuilder(
          animation: _progress,
          builder: (context, _) {
            return CustomPaint(
              painter: _CheckPainter(
                progress: _progress.value,
                indeterminate: widget.value == null,
                color: theme.primaryForeground,
                strokeWidth: widget.size * 0.115,
              ),
            );
          },
        ),
      ),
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
        onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: _enabled ? () => setState(() => _pressed = false) : null,
        onTap: _enabled ? _toggle : null,
        child: Semantics(
          checked: widget.value == true,
          mixed: widget.value == null,
          enabled: _enabled,
          label: widget.label,
          child: AnimatedOpacity(
            opacity: _enabled ? 1.0 : 0.45,
            duration: duration,
            child: hasText
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: widget.description != null
                        ? CrossAxisAlignment.start
                        : CrossAxisAlignment.center,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(
                          top: widget.description != null ? 1.5 : 0,
                        ),
                        child: box,
                      ),
                      const SizedBox(width: 10),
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
                : box,
          ),
        ),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  const _CheckPainter({
    required this.progress,
    required this.indeterminate,
    required this.color,
    required this.strokeWidth,
  });

  final double progress;
  final bool indeterminate;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.01) return;

    final paint = Paint()
      ..color = color.withValues(alpha: progress.clamp(0.0, 1.0))
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (indeterminate) {
      final y = size.height * 0.5;
      final startX = size.width * 0.26;
      final endX = size.width * 0.74;
      final mid = (startX + endX) * 0.5;
      final halfSpan = (endX - startX) * 0.5 * progress;
      canvas.drawLine(Offset(mid - halfSpan, y), Offset(mid + halfSpan, y), paint);
      return;
    }

    final path = Path()
      ..moveTo(size.width * 0.24, size.height * 0.52)
      ..lineTo(size.width * 0.43, size.height * 0.70)
      ..lineTo(size.width * 0.77, size.height * 0.32);

    final metrics = path.computeMetrics();
    for (final metric in metrics) {
      final extract = metric.extractPath(0, metric.length * progress);
      canvas.drawPath(extract, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CheckPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.indeterminate != indeterminate ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
