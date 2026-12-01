import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Cyberpunk RGB chromatic aberration split and randomized horizontal slice
/// glitch effect, inspired by React Bits Glitch Text.
class GlitchText extends StatefulWidget {
  const GlitchText(
    this.text, {
    super.key,
    this.style,
    this.speed = 1.0,
    this.enableShadows = true,
    this.enableOnHover = false,
    this.cyanColor = const Color(0xFF00F5FF),
    this.magentaColor = const Color(0xFFFF005C),
    this.intensity = 1.0,
    this.textAlign = TextAlign.center,
  });

  final String text;
  final TextStyle? style;

  /// Multiplier controlling glitch cadence (`1.0` is default).
  final double speed;

  /// Enables cyan & magenta RGB chromatic split layers.
  final bool enableShadows;

  /// When `true`, glitches only while hovered or pressed.
  final bool enableOnHover;
  final Color cyanColor;
  final Color magentaColor;

  /// Scales horizontal offset and slice jitter amplitude.
  final double intensity;
  final TextAlign textAlign;

  @override
  State<GlitchText> createState() => _GlitchTextState();
}

class _GlitchTextState extends State<GlitchText>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final math.Random _rng = math.Random();
  Duration _lastUpdate = Duration.zero;
  bool _hovered = false;
  bool _reduceMotion = false;

  // Current glitch frame parameters
  double _cyanTop = 0.0;
  double _cyanBottom = 0.35;
  Offset _cyanOffset = Offset.zero;

  double _magentaTop = 0.55;
  double _magentaBottom = 0.92;
  Offset _magentaOffset = Offset.zero;

  double _sliceTop = 0.3;
  double _sliceBottom = 0.45;
  double _sliceDx = 0.0;
  bool _showSlice = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _syncTicker();
  }

  @override
  void didUpdateWidget(GlitchText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enableOnHover != widget.enableOnHover) {
      _syncTicker();
    }
  }

  bool get _shouldAnimate => !_reduceMotion && (!widget.enableOnHover || _hovered);

  void _syncTicker() {
    if (_shouldAnimate) {
      if (!_ticker.isActive) {
        _lastUpdate = Duration.zero;
        _ticker.start();
      }
    } else {
      if (_ticker.isActive) {
        _ticker.stop();
      }
      _resetGlitch();
    }
  }

  void _resetGlitch() {
    if (_cyanOffset == Offset.zero &&
        _magentaOffset == Offset.zero &&
        _sliceDx == 0.0 &&
        !_showSlice) {
      return;
    }
    setState(() {
      _cyanOffset = Offset.zero;
      _magentaOffset = Offset.zero;
      _sliceDx = 0.0;
      _showSlice = false;
    });
  }

  void _onTick(Duration elapsed) {
    final stepMs = (68.0 / widget.speed.clamp(0.2, 5.0)).round();
    if (_lastUpdate != Duration.zero &&
        (elapsed - _lastUpdate).inMilliseconds < stepMs) {
      return;
    }
    _lastUpdate = elapsed;

    final amp = widget.intensity.clamp(0.1, 3.0);
    // Occasional calm beat makes the glitch feel authentic rather than static noise.
    final isBurst = _rng.nextDouble() < 0.78;

    if (!isBurst) {
      setState(() {
        _cyanOffset = Offset(-1.5 * amp, 0);
        _magentaOffset = Offset(1.5 * amp, 0);
        _cyanTop = 0.0;
        _cyanBottom = 1.0;
        _magentaTop = 0.0;
        _magentaBottom = 1.0;
        _showSlice = false;
      });
      return;
    }

    final cTop = _rng.nextDouble() * 0.72;
    final cHeight = 0.14 + _rng.nextDouble() * 0.34;
    final mTop = _rng.nextDouble() * 0.72;
    final mHeight = 0.14 + _rng.nextDouble() * 0.34;

    final sTop = _rng.nextDouble() * 0.8;
    final sHeight = 0.08 + _rng.nextDouble() * 0.18;

    setState(() {
      _cyanTop = cTop;
      _cyanBottom = (cTop + cHeight).clamp(0.0, 1.0);
      _cyanOffset = Offset(
        (-3.5 - _rng.nextDouble() * 6.5) * amp,
        (_rng.nextDouble() - 0.5) * 2.5 * amp,
      );

      _magentaTop = mTop;
      _magentaBottom = (mTop + mHeight).clamp(0.0, 1.0);
      _magentaOffset = Offset(
        (3.5 + _rng.nextDouble() * 6.5) * amp,
        (_rng.nextDouble() - 0.5) * 2.5 * amp,
      );

      _sliceTop = sTop;
      _sliceBottom = (sTop + sHeight).clamp(0.0, 1.0);
      _sliceDx = (_rng.nextBool() ? 1.0 : -1.0) * (3.0 + _rng.nextDouble() * 7.0) * amp;
      _showSlice = _rng.nextDouble() < 0.65;
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final theme = BitsTheme.of(context);
    final effectiveStyle = widget.style ??
        TextStyle(
          color: theme.foreground,
          fontSize: 48,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.5,
        );

    final baseText = Text(
      widget.text,
      style: effectiveStyle,
      textAlign: widget.textAlign,
    );

    if (reduceMotion) {
      return baseText;
    }

    final isActive = _shouldAnimate;

    return MouseRegion(
      cursor: widget.enableOnHover
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) {
        _hovered = true;
        _syncTicker();
      },
      onExit: (_) {
        _hovered = false;
        _syncTicker();
      },
      child: GestureDetector(
        onTapDown: (_) {
          if (widget.enableOnHover) {
            _hovered = true;
            _syncTicker();
          }
        },
        onTapUp: (_) {
          if (widget.enableOnHover) {
            _hovered = false;
            _syncTicker();
          }
        },
        onTapCancel: () {
          if (widget.enableOnHover) {
            _hovered = false;
            _syncTicker();
          }
        },
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            if (isActive && widget.enableShadows)
              Positioned.fill(
                child: IgnorePointer(
                  child: ClipRect(
                    clipper: _HorizontalBandClipper(_cyanTop, _cyanBottom),
                    child: Transform.translate(
                      offset: _cyanOffset,
                      child: Text(
                        widget.text,
                        style: effectiveStyle.copyWith(
                          color: widget.cyanColor.withValues(alpha: 0.85),
                        ),
                        textAlign: widget.textAlign,
                      ),
                    ),
                  ),
                ),
              ),
            if (isActive && widget.enableShadows)
              Positioned.fill(
                child: IgnorePointer(
                  child: ClipRect(
                    clipper: _HorizontalBandClipper(_magentaTop, _magentaBottom),
                    child: Transform.translate(
                      offset: _magentaOffset,
                      child: Text(
                        widget.text,
                        style: effectiveStyle.copyWith(
                          color: widget.magentaColor.withValues(alpha: 0.85),
                        ),
                        textAlign: widget.textAlign,
                      ),
                    ),
                  ),
                ),
              ),
            baseText,
            if (isActive && _showSlice)
              Positioned.fill(
                child: IgnorePointer(
                  child: ClipRect(
                    clipper: _HorizontalBandClipper(_sliceTop, _sliceBottom),
                    child: Transform.translate(
                      offset: Offset(_sliceDx, 0),
                      child: baseText,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HorizontalBandClipper extends CustomClipper<Rect> {
  _HorizontalBandClipper(this.topFraction, this.bottomFraction);

  final double topFraction;
  final double bottomFraction;

  @override
  Rect getClip(Size size) {
    final top = (size.height * topFraction).clamp(0.0, size.height);
    final bottom = (size.height * bottomFraction).clamp(top, size.height);
    return Rect.fromLTRB(-40.0, top, size.width + 40.0, bottom);
  }

  @override
  bool shouldReclip(_HorizontalBandClipper oldClipper) {
    return oldClipper.topFraction != topFraction ||
        oldClipper.bottomFraction != bottomFraction;
  }
}
