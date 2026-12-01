import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Interactive headline where each character dynamically scales font weight,
/// horizontal stretch, italic slant, vertical scale, and opacity based on
/// distance to the live pointer cursor. Inspired by React Bits Text Pressure.
class TextPressure extends StatefulWidget {
  const TextPressure(
    this.text, {
    super.key,
    this.style,
    this.textColor,
    this.strokeColor,
    this.stroke = false,
    this.width = true,
    this.weight = true,
    this.italic = true,
    this.alpha = false,
    this.scale = false,
    this.minFontSize = 36.0,
    this.maxFontSize = 78.0,
    this.radius = 220.0,
  });

  final String text;
  final TextStyle? style;
  final Color? textColor;
  final Color? strokeColor;

  /// Adds an outline stroke accent behind each character.
  final bool stroke;

  /// Dynamically stretches horizontal glyph width near the cursor.
  final bool width;

  /// Dynamically increases font weight near the cursor.
  final bool weight;

  /// Dynamically applies subtle italic slant near the cursor.
  final bool italic;

  /// Modulates glyph opacity by cursor proximity.
  final bool alpha;

  /// Dynamically scales glyph vertical height near the cursor.
  final bool scale;

  final double minFontSize;
  final double maxFontSize;

  /// Influence radius around the pointer in logical pixels.
  final double radius;

  @override
  State<TextPressure> createState() => _TextPressureState();
}

class _TextPressureState extends State<TextPressure>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;
  Offset _targetCursor = Offset.zero;
  Offset _smoothCursor = Offset.zero;
  double _influence = 0.0;
  bool _pointerActive = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  void _ensureTickerRunning() {
    if (!_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    }
  }

  void _onPointerMove(Offset localPosition) {
    if (!_pointerActive) {
      _smoothCursor = localPosition;
    }
    _targetCursor = localPosition;
    _pointerActive = true;
    _ensureTickerRunning();
  }

  void _onPointerExit() {
    _pointerActive = false;
    _ensureTickerRunning();
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 0.016
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastElapsed = elapsed;

    final lerpT = (dt * 12.0).clamp(0.0, 1.0);
    _smoothCursor = Offset.lerp(_smoothCursor, _targetCursor, lerpT)!;
    final targetInfluence = _pointerActive ? 1.0 : 0.0;
    _influence += (targetInfluence - _influence) * (dt * 8.0).clamp(0.0, 1.0);

    if (!_pointerActive && _influence < 0.004) {
      _influence = 0.0;
      _ticker.stop();
    }

    setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  FontWeight _weightForValue(double value) {
    final idx = ((value - 100.0) / 100.0).round().clamp(0, 8);
    return FontWeight.values[idx];
  }

  @override
  Widget build(BuildContext context) {
    final chars = widget.text.characters.toList();
    if (chars.isEmpty) return const SizedBox.shrink();

    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final theme = BitsTheme.of(context);
    final fillColor = widget.textColor ?? widget.style?.color ?? theme.foreground;
    final outlineColor = widget.strokeColor ?? theme.primary;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availW = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : chars.length * widget.maxFontSize * 0.72;
        final computedFontSize = (availW / (chars.length * 0.76))
            .clamp(widget.minFontSize, widget.maxFontSize);
        final height = computedFontSize * 1.45;

        if (reduceMotion) {
          return Text(
            widget.text,
            style: (widget.style ?? const TextStyle()).copyWith(
              color: fillColor,
              fontSize: computedFontSize,
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center,
          );
        }

        final slotW = availW / chars.length;

        return MouseRegion(
          onHover: (e) => _onPointerMove(e.localPosition),
          onExit: (_) => _onPointerExit(),
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) => _onPointerMove(e.localPosition),
            onPointerMove: (e) => _onPointerMove(e.localPosition),
            onPointerUp: (_) => _onPointerExit(),
            onPointerCancel: (_) => _onPointerExit(),
            child: SizedBox(
              width: availW,
              height: height,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  for (int i = 0; i < chars.length; i++)
                    Expanded(
                      child: _buildChar(
                        char: chars[i],
                        center: Offset((i + 0.5) * slotW, height * 0.5),
                        fontSize: computedFontSize,
                        fillColor: fillColor,
                        outlineColor: outlineColor,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildChar({
    required String char,
    required Offset center,
    required double fontSize,
    required Color fillColor,
    required Color outlineColor,
  }) {
    final dist = (_smoothCursor - center).distance;
    final rawProx =
        (1.0 - (dist / widget.radius.clamp(24.0, 1000.0))).clamp(0.0, 1.0);
    // Smoothstep falloff multiplied by active pointer influence.
    final p = (rawProx * rawProx * (3.0 - 2.0 * rawProx)) * _influence;

    final wghtVal = widget.weight ? (200.0 + 700.0 * p) : 700.0;
    final scaleX = widget.width ? (0.86 + 0.46 * p) : 1.0;
    final scaleY = widget.scale ? (0.92 + 0.34 * p) : 1.0;
    final skewX = widget.italic ? (-0.22 * p) : 0.0;
    final opacity = widget.alpha ? (0.28 + 0.72 * p) : 1.0;

    final baseStyle = (widget.style ?? const TextStyle()).copyWith(
      color: fillColor,
      fontSize: fontSize,
      height: 1.0,
      fontWeight: _weightForValue(wghtVal),
      fontVariations: [FontVariation('wght', wghtVal)],
    );

    final matrix = Matrix4.identity()
      ..setEntry(0, 0, scaleX)
      ..setEntry(1, 1, scaleY)
      ..setEntry(0, 1, skewX);

    Widget glyph = Text(
      char,
      style: baseStyle,
      textAlign: TextAlign.center,
      softWrap: false,
      overflow: TextOverflow.visible,
    );

    if (widget.stroke) {
      final strokePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (1.5 + 1.5 * p)
        ..color = outlineColor;
      glyph = Stack(
        alignment: Alignment.center,
        children: [
          Text(
            char,
            style: baseStyle.copyWith(color: null, foreground: strokePaint),
            textAlign: TextAlign.center,
            softWrap: false,
            overflow: TextOverflow.visible,
          ),
          glyph,
        ],
      );
    }

    return Center(
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Transform(
          alignment: Alignment.center,
          transform: matrix,
          child: glyph,
        ),
      ),
    );
  }
}
