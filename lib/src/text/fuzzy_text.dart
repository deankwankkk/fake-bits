import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Axis along which [FuzzyText] slices and displaces scanline bands.
enum FuzzyDirection { horizontal, vertical, both }

/// Scanline-jittered fuzzy / CRT distortion text painted with sliced layers,
/// supporting horizontal/vertical/dual-axis fuzz, RGB chromatic color split,
/// periodic glitch bursts, click shockwaves, and configurable FPS.
///
/// Inspired by React Bits Fuzzy Text.
class FuzzyText extends StatefulWidget {
  const FuzzyText(
    this.text, {
    super.key,
    this.style,
    this.baseIntensity = 0.22,
    this.hoverIntensity = 0.68,
    this.enableHover = true,
    this.sliceHeight = 1.6,
    this.maxDisplacement = 30.0,
    this.fuzzRange = 30.0,
    this.direction = FuzzyDirection.horizontal,
    this.fps = 60,
    this.colorSplit = 0.0,
    this.glitchMode = false,
    this.glitchInterval = const Duration(milliseconds: 2000),
    this.glitchDuration = const Duration(milliseconds: 220),
    this.clickEffect = false,
    this.letterSpacing = 0.0,
    this.textAlign = TextAlign.center,
  });

  final String text;
  final TextStyle? style;

  /// Resting scanline jitter strength (`0.0` to `1.0`).
  final double baseIntensity;

  /// Hovered scanline jitter strength (`0.0` to `1.0`).
  final double hoverIntensity;
  final bool enableHover;

  /// Thickness (in logical pixels) of each displaced scanline band.
  final double sliceHeight;

  /// Legacy alias for maximum pixel offset at `intensity = 1.0`.
  final double maxDisplacement;

  /// Maximum pixel displacement range at `intensity = 1.0`.
  final double fuzzRange;

  /// Distortion axis: horizontal scanlines, vertical strips, or both.
  final FuzzyDirection direction;

  /// Target frame rate for the CRT fuzz jitter (e.g., 12, 24, 60).
  final int fps;

  /// RGB chromatic aberration separation in pixels when `> 0`.
  final double colorSplit;

  /// When true, periodically surges into an intense glitch burst.
  final bool glitchMode;

  /// Time between automatic glitch bursts when [glitchMode] is enabled.
  final Duration glitchInterval;

  /// Duration of each automatic glitch burst.
  final Duration glitchDuration;

  /// When true, tapping the text triggers a high-intensity decaying burst.
  final bool clickEffect;

  /// Additional letter spacing applied to the rendered text.
  final double letterSpacing;

  final TextAlign textAlign;

  double get effectiveFuzzRange =>
      fuzzRange != 30.0 ? fuzzRange : maxDisplacement;

  @override
  State<FuzzyText> createState() => _FuzzyTextState();
}

class _FuzzyTextState extends State<FuzzyText>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;
  double _frameAccumulator = 0.0;
  double _glitchClock = 0.0;
  double _clickBurst = 0.0;
  int _seed = 0;
  double _currentIntensity = 0.0;
  bool _hovered = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _currentIntensity = widget.baseIntensity;
    _ticker = createTicker(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      if (_ticker.isActive) _ticker.stop();
    } else if (!_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    }
  }

  @override
  void didUpdateWidget(FuzzyText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.glitchMode != widget.glitchMode) {
      _glitchClock = 0.0;
    }
    if (oldWidget.fps != widget.fps) {
      _frameAccumulator = 0.0;
    }
  }

  void _triggerClickBurst() {
    if (!widget.clickEffect) return;
    _clickBurst = 1.0;
    _seed = (_seed + 7) & 0x7FFFFFFF;
    setState(() {});
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 0.016
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastElapsed = elapsed;

    // Periodic glitch cycle
    double glitchBoost = 0.0;
    if (widget.glitchMode) {
      final intervalSec = math.max(
        0.2,
        widget.glitchInterval.inMicroseconds / 1e6,
      );
      final durationSec = math.max(
        0.04,
        widget.glitchDuration.inMicroseconds / 1e6,
      );
      final cycleSec = intervalSec + durationSec;
      _glitchClock = (_glitchClock + dt) % cycleSec;
      if (_glitchClock >= intervalSec) {
        final phase = (_glitchClock - intervalSec) / durationSec;
        glitchBoost = math.sin(phase * math.pi).clamp(0.0, 1.0);
      }
    } else {
      _glitchClock = 0.0;
    }

    // Decaying click shockwave burst
    if (_clickBurst > 0.001) {
      _clickBurst = (_clickBurst - dt * 3.1).clamp(0.0, 1.0);
    } else {
      _clickBurst = 0.0;
    }

    final baseTarget = (widget.enableHover && _hovered)
        ? widget.hoverIntensity
        : widget.baseIntensity;
    final glitchTarget = glitchBoost > 0.0
        ? math.max(baseTarget, math.max(widget.hoverIntensity, 0.88)) *
                glitchBoost +
            baseTarget * (1.0 - glitchBoost)
        : baseTarget;
    final target = (glitchTarget + _clickBurst * 0.95).clamp(0.0, 1.6);

    _currentIntensity +=
        (target - _currentIntensity) * (dt * 14.0).clamp(0.0, 1.0);

    final stepInterval = 1.0 / widget.fps.clamp(1, 120);
    _frameAccumulator += dt;
    if (_frameAccumulator >= stepInterval) {
      _frameAccumulator %= stepInterval;
      _seed = (_seed + 1) & 0x7FFFFFFF;
      setState(() {});
    }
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
    final baseDefault = TextStyle(
      color: theme.foreground,
      fontSize: 56,
      fontWeight: FontWeight.w900,
      letterSpacing: -1.0,
    );
    final merged =
        widget.style == null ? baseDefault : baseDefault.merge(widget.style);
    final effectiveStyle = merged.copyWith(
      color: widget.style?.color ?? theme.foreground,
      letterSpacing: widget.letterSpacing != 0.0
          ? widget.letterSpacing
          : merged.letterSpacing,
    );

    if (reduceMotion) {
      return Text(
        widget.text,
        style: effectiveStyle,
        textAlign: widget.textAlign,
      );
    }

    final textDirection = Directionality.of(context);
    final tp = TextPainter(
      text: TextSpan(text: widget.text, style: effectiveStyle),
      textAlign: widget.textAlign,
      textDirection: textDirection,
    )..layout();

    final effectiveSplit =
        widget.colorSplit + (_clickBurst * 6.0) + (widget.glitchMode && _currentIntensity > widget.hoverIntensity ? 3.5 : 0.0);

    TextPainter? redPainter;
    TextPainter? cyanPainter;
    if (effectiveSplit > 0.05) {
      final channelAlpha = theme.isDark ? 0.78 : 0.62;
      redPainter = TextPainter(
        text: TextSpan(
          text: widget.text,
          style: effectiveStyle.copyWith(
            color: const Color(0xFFFF2A5F).withValues(alpha: channelAlpha),
          ),
        ),
        textAlign: widget.textAlign,
        textDirection: textDirection,
      )..layout();
      cyanPainter = TextPainter(
        text: TextSpan(
          text: widget.text,
          style: effectiveStyle.copyWith(
            color: const Color(0xFF00D9FF).withValues(alpha: channelAlpha),
          ),
        ),
        textAlign: widget.textAlign,
        textDirection: textDirection,
      )..layout();
    }

    final range = widget.effectiveFuzzRange.clamp(0.0, 120.0);
    final padX = (widget.direction == FuzzyDirection.vertical ? 4.0 : range) +
        effectiveSplit +
        4.0;
    final padY = (widget.direction == FuzzyDirection.horizontal ? 4.0 : range) +
        (widget.direction == FuzzyDirection.vertical ? effectiveSplit : 0.0) +
        4.0;
    final size = Size(tp.width + padX * 2, tp.height + padY * 2);

    return MouseRegion(
      cursor: (widget.enableHover || widget.clickEffect)
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTapDown: (_) {
          if (widget.enableHover) setState(() => _hovered = true);
          _triggerClickBurst();
        },
        onTapUp: (_) {
          if (widget.enableHover) setState(() => _hovered = false);
        },
        onTapCancel: () {
          if (widget.enableHover) setState(() => _hovered = false);
        },
        child: SizedBox(
          width: size.width,
          height: size.height,
          child: CustomPaint(
            painter: _FuzzyTextPainter(
              textPainter: tp,
              redPainter: redPainter,
              cyanPainter: cyanPainter,
              intensity: _currentIntensity.clamp(0.0, 1.6),
              sliceHeight: widget.sliceHeight.clamp(1.2, 14.0),
              fuzzRange: range,
              direction: widget.direction,
              colorSplit: effectiveSplit,
              padX: padX,
              padY: padY,
              seed: _seed,
            ),
          ),
        ),
      ),
    );
  }
}

class _FuzzyTextPainter extends CustomPainter {
  _FuzzyTextPainter({
    required this.textPainter,
    required this.redPainter,
    required this.cyanPainter,
    required this.intensity,
    required this.sliceHeight,
    required this.fuzzRange,
    required this.direction,
    required this.colorSplit,
    required this.padX,
    required this.padY,
    required this.seed,
  });

  final TextPainter textPainter;
  final TextPainter? redPainter;
  final TextPainter? cyanPainter;
  final double intensity;
  final double sliceHeight;
  final double fuzzRange;
  final FuzzyDirection direction;
  final double colorSplit;
  final double padX;
  final double padY;
  final int seed;

  void _paintWithChannels(
    Canvas canvas,
    Offset baseOffset,
    double splitJitter,
  ) {
    if (colorSplit > 0.05 && redPainter != null && cyanPainter != null) {
      final splitAmt = colorSplit * (0.65 + intensity * 0.6) + splitJitter;
      final splitVec = direction == FuzzyDirection.vertical
          ? Offset(0.0, splitAmt)
          : Offset(splitAmt, 0.0);
      redPainter!.paint(canvas, baseOffset - splitVec);
      cyanPainter!.paint(canvas, baseOffset + splitVec);
    }
    textPainter.paint(canvas, baseOffset);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(seed * 7919 + 17);
    final totalWidth = textPainter.width;
    final totalHeight = textPainter.height;
    final range = fuzzRange * intensity;

    if (direction == FuzzyDirection.vertical) {
      final stripW = math.max(1.6, sliceHeight);
      double x = 0.0;
      while (x < totalWidth) {
        final w = math.min(stripW, totalWidth - x);
        final dy = (rng.nextDouble() * 2.0 - 1.0) * range;
        final splitJitter = (rng.nextDouble() - 0.5) * colorSplit * 0.4;

        canvas.save();
        canvas.clipRect(Rect.fromLTWH(padX + x, 0.0, w + 0.6, size.height));
        _paintWithChannels(canvas, Offset(padX, padY + dy), splitJitter);
        canvas.restore();

        x += stripW;
      }
      return;
    }

    double y = 0.0;
    while (y < totalHeight) {
      final h = math.min(sliceHeight, totalHeight - y);
      final dx = (rng.nextDouble() * 2.0 - 1.0) * range;
      final dy = direction == FuzzyDirection.both
          ? (rng.nextDouble() * 2.0 - 1.0) * range * 0.45
          : 0.0;
      final splitJitter = (rng.nextDouble() - 0.5) * colorSplit * 0.4;

      canvas.save();
      canvas.clipRect(Rect.fromLTWH(0.0, padY + y, size.width, h + 0.6));
      _paintWithChannels(canvas, Offset(padX + dx, padY + dy), splitJitter);
      canvas.restore();

      y += sliceHeight;
    }
  }

  @override
  bool shouldRepaint(_FuzzyTextPainter oldDelegate) {
    return oldDelegate.seed != seed ||
        oldDelegate.intensity != intensity ||
        oldDelegate.sliceHeight != sliceHeight ||
        oldDelegate.fuzzRange != fuzzRange ||
        oldDelegate.direction != direction ||
        oldDelegate.colorSplit != colorSplit;
  }
}
