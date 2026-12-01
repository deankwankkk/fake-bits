import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// A vertical rounded glass liquid gauge with a damped harmonic wave solver,
/// dynamic surface tilt, specular meniscus highlight, glass rim refraction,
/// etched measurement ticks, and optional vertical drag/tap scrubbing.
///
/// Faithfully inspired by React Bits Slosh Gauge (`reactbits.dev/micro/slosh-gauge`).
class SloshGauge extends StatefulWidget {
  const SloshGauge({
    super.key,
    this.value = 62.0,
    this.width = 92.0,
    this.height = 192.0,
    this.radius = 22.0,
    this.ticks = 4,
    this.glassColor,
    this.liquidColor,
    this.showValue = true,
    this.disabled = false,
    this.viscosity = 0.15,
    this.tilt = 0.45,
    this.splash = 0.42,
    this.interactive = true,
    this.onChanged,
  });

  /// Target fill level from `0.0` to `100.0`.
  final double value;

  /// Width of the vertical glass tank in logical pixels.
  final double width;

  /// Height of the vertical glass tank in logical pixels.
  final double height;

  /// Corner radius of the rounded glass vessel.
  final double radius;

  /// Number of evenly spaced measurement tick divisions etched on the glass wall.
  final int ticks;

  /// Translucent glass vessel tint. Adaptive to [BitsTheme] when null.
  final Color? glassColor;

  /// Primary liquid color. Defaults to [BitsThemeData.primary] when null.
  final Color? liquidColor;

  /// Whether to render the live percentage readout overlay.
  final bool showValue;

  /// Disables interaction and softens the gauge appearance.
  final bool disabled;

  /// Liquid damping / viscosity (`0.02` lively water .. `1.0` thick honey).
  final double viscosity;

  /// Surface tilt responsiveness to level surges and horizontal gestures (`0.0` .. `1.5`).
  final double tilt;

  /// Ripple wave crest amplitude excited by level changes (`0.0` .. `1.5`).
  final double splash;

  /// Enables interactive vertical drag/tap scrubbing (and horizontal slosh agitation).
  final bool interactive;

  /// Called continuously while the user scrubs or taps to change the gauge value (`0..100`).
  final ValueChanged<double>? onChanged;

  @override
  State<SloshGauge> createState() => _SloshGaugeState();
}

class _SloshGaugeState extends State<SloshGauge>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration? _lastTick;

  // Target value in 0..100 (tracks widget.value and interactive scrubbing).
  double _targetValue = 62.0;

  // Smoothly animated fill fraction 0..1 and its velocity.
  double _level = 0.0;
  double _levelVel = 0.0;

  // Damped harmonic surface tilt oscillator (radians / normalized slope).
  double _surfaceTilt = 0.0;
  double _tiltVel = 0.0;

  // Dual-mode standing & traveling wave oscillators for organic fluid crests.
  double _waveAmp1 = 0.0;
  double _waveVel1 = 0.0;
  double _waveAmp2 = 0.0;
  double _waveVel2 = 0.0;
  double _wavePhase = 0.0;

  // Subtle internal slosh agitation energy (drives micro-bubbles & secondary crest).
  double _agitation = 0.0;
  double _bubbleTime = 0.0;

  bool _isDragging = false;
  bool _isHovered = false;
  double _lastDragX = 0.0;
  int _sloshSign = 1;

  @override
  void initState() {
    super.initState();
    _targetValue = widget.value.clamp(0.0, 100.0);
    // Start slightly below target for a graceful initial fill slosh.
    _level = (_targetValue / 100.0 * 0.72).clamp(0.0, 1.0);
    _waveVel1 = 2.6 * widget.splash.clamp(0.0, 1.5);
    _tiltVel = 1.8 * widget.tilt.clamp(0.0, 1.5);
    _agitation = 0.35;
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didUpdateWidget(SloshGauge oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextVal = widget.value.clamp(0.0, 100.0);
    if ((oldWidget.value - widget.value).abs() > 1e-4) {
      final delta = (nextVal - _targetValue) / 100.0;
      _targetValue = nextVal;
      _injectImpulse(delta: delta, lateralImpulse: 0.0);
    }
    if (oldWidget.viscosity != widget.viscosity ||
        oldWidget.tilt != widget.tilt ||
        oldWidget.splash != widget.splash) {
      _ensureTicking();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _ensureTicking() {
    if (!_ticker.isActive) {
      _lastTick = null;
      _ticker.start();
    }
  }

  void _injectImpulse({required double delta, required double lateralImpulse}) {
    if (widget.disabled) return;
    final tiltGain = widget.tilt.clamp(0.0, 2.0);
    final splashGain = widget.splash.clamp(0.0, 2.0);

    if (delta.abs() > 0.002) {
      _sloshSign = -_sloshSign;
      final strength = delta.abs().clamp(0.02, 0.85);
      _tiltVel += (_sloshSign * strength * 7.8 + delta * 3.5) * tiltGain;
      _waveVel1 += (strength * 14.0 * (delta >= 0 ? 1.0 : -1.0)) * splashGain;
      _waveVel2 += (-strength * 11.5) * splashGain;
      _agitation = (_agitation + strength * 1.15).clamp(0.0, 1.0);
    }

    if (lateralImpulse.abs() > 0.001) {
      _tiltVel += (lateralImpulse * 0.24).clamp(-9.5, 9.5) * tiltGain;
      _waveVel1 += (lateralImpulse * 0.14).clamp(-8.0, 8.0) * splashGain;
      _agitation = (_agitation + lateralImpulse.abs() * 0.015).clamp(0.0, 1.0);
    }

    _ensureTicking();
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == null
        ? 1 / 60.0
        : ((elapsed - _lastTick!).inMicroseconds / 1e6).clamp(0.001, 0.04);
    _lastTick = elapsed;

    final visc = widget.viscosity.clamp(0.02, 1.0);
    final tiltGain = widget.tilt.clamp(0.0, 2.0);
    final splashGain = widget.splash.clamp(0.0, 2.0);
    final targetNorm = _targetValue / 100.0;

    // 1. Level critically/under-damped chase spring.
    final prevLevelVel = _levelVel;
    final levelK = 38.0 + (1.0 - visc) * 34.0;
    final levelDamp = 2.0 * math.sqrt(levelK) * (0.72 + visc * 0.35);
    final levelDiff = targetNorm - _level;
    final levelAcc = levelDiff * levelK - _levelVel * levelDamp;
    _levelVel += levelAcc * dt;
    _level = (_level + _levelVel * dt).clamp(0.0, 1.0);

    // Couple sudden level acceleration into surface ripples and tilt.
    final dv = (_levelVel - prevLevelVel);
    if (dv.abs() > 1e-4) {
      _waveVel1 += dv * 5.2 * splashGain;
      _waveVel2 -= dv * 4.0 * splashGain;
      _tiltVel += dv * 2.1 * _sloshSign * tiltGain;
    }

    // 2. Damped harmonic surface tilt oscillator.
    final tiltK = 36.0;
    final tiltDamp = 1.6 + visc * 9.5;
    final tiltAcc = -tiltK * _surfaceTilt - tiltDamp * _tiltVel;
    _tiltVel += tiltAcc * dt;
    _surfaceTilt = (_surfaceTilt + _tiltVel * dt).clamp(-0.68, 0.68);

    // 3. Primary & secondary harmonic wave oscillators.
    final waveK1 = 58.0;
    final waveDamp1 = 1.45 + visc * 9.2;
    _waveVel1 += (-waveK1 * _waveAmp1 - waveDamp1 * _waveVel1) * dt;
    _waveAmp1 = (_waveAmp1 + _waveVel1 * dt).clamp(-1.35, 1.35);

    final waveK2 = 124.0;
    final waveDamp2 = 1.9 + visc * 10.5;
    _waveVel2 += (-waveK2 * _waveAmp2 - waveDamp2 * _waveVel2) * dt;
    _waveAmp2 = (_waveAmp2 + _waveVel2 * dt).clamp(-1.0, 1.0);

    // Phase progression proportional to liquid motion & agitation.
    final waveEnergy =
        _waveAmp1.abs() + _waveAmp2.abs() + _surfaceTilt.abs() * 0.6 + _levelVel.abs();
    _wavePhase += dt * (4.2 + waveEnergy * 3.8);
    _agitation = (_agitation * math.exp(-dt * (1.2 + visc * 2.8))).clamp(0.0, 1.0);
    _bubbleTime += dt;

    // Sleep cleanly once fluid reaches stillness.
    final settled = !_isDragging &&
        levelDiff.abs() < 0.0006 &&
        _levelVel.abs() < 0.001 &&
        _surfaceTilt.abs() < 0.0015 &&
        _tiltVel.abs() < 0.002 &&
        _waveAmp1.abs() < 0.0015 &&
        _waveVel1.abs() < 0.002 &&
        _waveAmp2.abs() < 0.0015 &&
        _waveVel2.abs() < 0.002 &&
        _agitation < 0.01;

    if (settled) {
      _level = targetNorm;
      _levelVel = 0.0;
      _surfaceTilt = 0.0;
      _tiltVel = 0.0;
      _waveAmp1 = 0.0;
      _waveVel1 = 0.0;
      _waveAmp2 = 0.0;
      _waveVel2 = 0.0;
      _agitation = 0.0;
      _ticker.stop();
    }

    if (mounted) setState(() {});
  }

  void _scrubFromLocalY(double localY, {double lateralDelta = 0.0}) {
    if (!widget.interactive || widget.disabled) return;
    const inset = 6.0;
    final usableH = (widget.height - inset * 2).clamp(1.0, double.infinity);
    final fraction = (1.0 - (localY - inset) / usableH).clamp(0.0, 1.0);
    final nextVal = (fraction * 100.0).clamp(0.0, 100.0);
    final delta = (nextVal - _targetValue) / 100.0;
    _targetValue = nextVal;
    _injectImpulse(delta: delta, lateralImpulse: lateralDelta);
    widget.onChanged?.call(nextVal);
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final baseLiquid = widget.liquidColor ?? theme.primary;
    final effectiveLiquid = widget.disabled
        ? Color.lerp(baseLiquid, theme.mutedForeground, 0.65)!
        : baseLiquid;
    final effectiveGlass = widget.glassColor ??
        (theme.isDark
            ? Colors.white.withValues(alpha: 0.055)
            : Colors.black.withValues(alpha: 0.035));

    final displayLevel = reduceMotion ? (_targetValue / 100.0) : _level;
    final displayPercent = (displayLevel * 100.0).round().clamp(0, 100);
    final effectiveTilt = reduceMotion ? 0.0 : _surfaceTilt;
    final effectiveWave1 = reduceMotion ? 0.0 : _waveAmp1;
    final effectiveWave2 = reduceMotion ? 0.0 : _waveAmp2;

    final canInteract = widget.interactive && !widget.disabled;
    final cursor = !canInteract
        ? SystemMouseCursors.basic
        : (_isDragging
            ? SystemMouseCursors.grabbing
            : SystemMouseCursors.click);

    // Choose crisp readable text color depending on whether liquid covers the center.
    final centerCovered = displayLevel > 0.52;
    final liquidIsDark = effectiveLiquid.computeLuminance() < 0.42;
    final valueColor = centerCovered
        ? (liquidIsDark ? Colors.white : const Color(0xFF0E1014))
        : theme.foreground;

    return Opacity(
      opacity: widget.disabled ? 0.56 : 1.0,
      child: MouseRegion(
        cursor: cursor,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: canInteract
              ? (d) => _scrubFromLocalY(d.localPosition.dy)
              : null,
          onPanStart: canInteract
              ? (d) {
                  _isDragging = true;
                  _lastDragX = d.localPosition.dx;
                  _scrubFromLocalY(d.localPosition.dy);
                  setState(() {});
                }
              : null,
          onPanUpdate: canInteract
              ? (d) {
                  final dx = d.localPosition.dx - _lastDragX;
                  _lastDragX = d.localPosition.dx;
                  _scrubFromLocalY(d.localPosition.dy, lateralDelta: dx);
                }
              : null,
          onPanEnd: canInteract
              ? (_) {
                  _isDragging = false;
                  _ensureTicking();
                  setState(() {});
                }
              : null,
          onPanCancel: canInteract
              ? () {
                  _isDragging = false;
                  _ensureTicking();
                  setState(() {});
                }
              : null,
          child: SizedBox(
            width: widget.width,
            height: widget.height,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _SloshGaugePainter(
                      level: displayLevel,
                      surfaceTilt: effectiveTilt,
                      waveAmp1: effectiveWave1,
                      waveAmp2: effectiveWave2,
                      wavePhase: _wavePhase,
                      agitation: reduceMotion ? 0.0 : _agitation,
                      bubbleTime: _bubbleTime,
                      radius: widget.radius,
                      ticks: widget.ticks,
                      glassColor: effectiveGlass,
                      liquidColor: effectiveLiquid,
                      isDark: theme.isDark,
                      isActive: _isHovered || _isDragging,
                    ),
                  ),
                ),
                if (widget.showValue)
                  IgnorePointer(
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 160),
                      style: TextStyle(
                        fontSize: (widget.width * 0.24).clamp(13.0, 26.0),
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.6,
                        color: valueColor.withValues(alpha: 0.94),
                        fontFeatures: const [FontFeature.tabularFigures()],
                        shadows: [
                          Shadow(
                            color: (centerCovered && liquidIsDark
                                    ? Colors.black
                                    : Colors.transparent)
                                .withValues(alpha: 0.32),
                            blurRadius: 8.0,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Text('$displayPercent%'),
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

class _SloshGaugePainter extends CustomPainter {
  const _SloshGaugePainter({
    required this.level,
    required this.surfaceTilt,
    required this.waveAmp1,
    required this.waveAmp2,
    required this.wavePhase,
    required this.agitation,
    required this.bubbleTime,
    required this.radius,
    required this.ticks,
    required this.glassColor,
    required this.liquidColor,
    required this.isDark,
    required this.isActive,
  });

  final double level;
  final double surfaceTilt;
  final double waveAmp1;
  final double waveAmp2;
  final double wavePhase;
  final double agitation;
  final double bubbleTime;
  final double radius;
  final int ticks;
  final Color glassColor;
  final Color liquidColor;
  final bool isDark;
  final bool isActive;

  double _surfaceY({
    required double xNorm,
    required double baseY,
    required double tankH,
    required double tankW,
    required bool isBackWave,
  }) {
    final tiltScale = tankW * 0.34;
    final tiltSign = isBackWave ? -0.62 : 1.0;
    final tiltTerm = surfaceTilt * tiltScale * (xNorm - 0.5) * tiltSign;

    // Standing + traveling wave harmonics scaled smoothly by tank height.
    final maxRipple = (tankH * 0.055).clamp(4.0, 14.0);
    final phaseShift = isBackWave ? 1.85 : 0.0;
    final w1 = math.sin(xNorm * math.pi * 2.0 + wavePhase + phaseShift) *
        waveAmp1 *
        maxRipple *
        (isBackWave ? 0.8 : 1.0);
    final w2 = math.sin(xNorm * math.pi * 4.2 - wavePhase * 1.45 + phaseShift) *
        waveAmp2 *
        (maxRipple * 0.45);
    // Gentle resting capillary meniscus curve climbing very slightly at the glass walls.
    final wallEdge = (xNorm - 0.5).abs() * 2.0; // 0 center -> 1 edge
    final meniscusPull = -math.pow(wallEdge, 4).toDouble() * 2.2;

    return baseY + tiltTerm + w1 + w2 + meniscusPull;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final clampedRadius =
        radius.clamp(4.0, math.min(size.width, size.height) * 0.5);
    final outerRect = Offset.zero & size;
    final outerRRect = RRect.fromRectAndRadius(
      outerRect,
      Radius.circular(clampedRadius),
    );

    // 1. Subtle ambient drop shadow + faint colored liquid glow underneath.
    canvas.drawRRect(
      outerRRect.shift(const Offset(0, 6)),
      Paint()
        ..color = Colors.black.withValues(alpha: isDark ? 0.44 : 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14.0),
    );
    if (level > 0.04) {
      canvas.drawRRect(
        outerRRect.deflate(4).shift(const Offset(0, 5)),
        Paint()
          ..color = liquidColor.withValues(
            alpha: (isDark ? 0.22 : 0.16) * level.clamp(0.15, 1.0),
          )
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18.0),
      );
    }

    // 2. Frosted glass tank interior body.
    final glassTop = Color.lerp(
      glassColor,
      isDark ? Colors.white : Colors.white,
      isDark ? 0.06 : 0.45,
    )!;
    final glassBottom = Color.lerp(
      glassColor,
      Colors.black,
      isDark ? 0.22 : 0.04,
    )!;
    canvas.drawRRect(
      outerRRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [glassTop, glassColor, glassBottom],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(outerRect),
    );

    // 3. Clipped inner chamber for liquid, meniscus, bubbles, and ticks.
    const wallThickness = 3.0;
    final innerRect = outerRect.deflate(wallThickness);
    final innerRadius = math.max(2.0, clampedRadius - wallThickness * 0.85);
    final innerRRect = RRect.fromRectAndRadius(
      innerRect,
      Radius.circular(innerRadius),
    );

    canvas.save();
    canvas.clipRRect(innerRRect);

    // Recessed chamber ambient inner gradient.
    canvas.drawRect(
      innerRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Colors.black.withValues(alpha: isDark ? 0.26 : 0.05),
            Colors.transparent,
            Colors.black.withValues(alpha: isDark ? 0.18 : 0.03),
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(innerRect),
    );

    if (level > 0.002) {
      // Base Y coordinate of the liquid surface inside innerRect.
      final baseY = innerRect.bottom - level * innerRect.height;
      const samples = 36;

      // Back depth wave layer (slightly darker & translucent for 3D fluid depth).
      final backPath = Path();
      for (int i = 0; i <= samples; i++) {
        final t = i / samples;
        final x = innerRect.left + t * innerRect.width;
        final y = _surfaceY(
          xNorm: t,
          baseY: baseY - 1.5,
          tankH: innerRect.height,
          tankW: innerRect.width,
          isBackWave: true,
        );
        if (i == 0) {
          backPath.moveTo(x, y);
        } else {
          backPath.lineTo(x, y);
        }
      }
      backPath
        ..lineTo(innerRect.right, innerRect.bottom + 4)
        ..lineTo(innerRect.left, innerRect.bottom + 4)
        ..close();

      final backColor = Color.lerp(liquidColor, Colors.black, 0.28)!;
      canvas.drawPath(
        backPath,
        Paint()..color = backColor.withValues(alpha: 0.52),
      );

      // Front primary liquid body + meniscus surface polyline.
      final frontPath = Path();
      final meniscusPath = Path();
      for (int i = 0; i <= samples; i++) {
        final t = i / samples;
        final x = innerRect.left + t * innerRect.width;
        final y = _surfaceY(
          xNorm: t,
          baseY: baseY,
          tankH: innerRect.height,
          tankW: innerRect.width,
          isBackWave: false,
        );
        if (i == 0) {
          frontPath.moveTo(x, y);
          meniscusPath.moveTo(x, y);
        } else {
          frontPath.lineTo(x, y);
          meniscusPath.lineTo(x, y);
        }
      }
      frontPath
        ..lineTo(innerRect.right, innerRect.bottom + 4)
        ..lineTo(innerRect.left, innerRect.bottom + 4)
        ..close();

      final brightSurface = Color.lerp(liquidColor, Colors.white, 0.24)!;
      final deepBottom = Color.lerp(liquidColor, Colors.black, 0.30)!;
      final liquidRect = Rect.fromLTRB(
        innerRect.left,
        (baseY - 14.0).clamp(innerRect.top, innerRect.bottom),
        innerRect.right,
        innerRect.bottom,
      );

      canvas.drawPath(
        frontPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [brightSurface, liquidColor, deepBottom],
            stops: const [0.0, 0.32, 1.0],
          ).createShader(liquidRect),
      );

      // Subtle cylindrical depth shading across liquid width.
      canvas.save();
      canvas.clipPath(frontPath);
      canvas.drawRect(
        innerRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              Colors.white.withValues(alpha: 0.16),
              Colors.transparent,
              Colors.black.withValues(alpha: 0.18),
            ],
            stops: const [0.0, 0.42, 1.0],
          ).createShader(innerRect),
      );

      // Subtle effervescent slosh micro-bubbles when actively agitated.
      if (agitation > 0.04) {
        final bubblePaint = Paint()
          ..color = Colors.white.withValues(alpha: 0.32 * agitation);
        for (int b = 0; b < 6; b++) {
          final bx = innerRect.left +
              innerRect.width * (0.18 + ((b * 0.173 + 0.07) % 0.66));
          final rise = ((bubbleTime * (0.45 + b * 0.11) + b * 0.31) % 1.0);
          final by = innerRect.bottom - rise * (innerRect.height * level * 0.88);
          if (by > baseY + 6.0) {
            final wobble = math.sin(bubbleTime * 4.5 + b * 2.1) * 2.2;
            canvas.drawCircle(
              Offset(bx + wobble, by),
              1.4 + (b % 3) * 0.7,
              bubblePaint,
            );
          }
        }
      }
      canvas.restore();

      // Soft luminous glow hugging directly beneath the meniscus crest.
      canvas.drawPath(
        meniscusPath,
        Paint()
          ..color = Color.lerp(liquidColor, Colors.white, 0.65)!
              .withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.2
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0),
      );

      // Crisp specular top meniscus highlight curve.
      canvas.drawPath(
        meniscusPath,
        Paint()
          ..shader = LinearGradient(
            colors: [
              Colors.white.withValues(alpha: 0.35),
              Colors.white.withValues(alpha: 0.92),
              Colors.white.withValues(alpha: 0.65),
              Colors.white.withValues(alpha: 0.25),
            ],
            stops: const [0.0, 0.28, 0.72, 1.0],
          ).createShader(innerRect)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round,
      );
    }

    // 4. Etched measurement tick marks on right glass wall.
    final tickCount = ticks.clamp(0, 20);
    if (tickCount > 0) {
      for (int i = 1; i <= tickCount; i++) {
        final frac = i / (tickCount + 1);
        final y = innerRect.bottom - frac * innerRect.height;
        final isMajor = (frac - 0.5).abs() < 0.08;
        final tickLen = isMajor ? innerRect.width * 0.22 : innerRect.width * 0.14;
        final isSubmerged = frac <= level;
        final tickColor = isSubmerged
            ? Colors.white.withValues(alpha: isMajor ? 0.58 : 0.36)
            : (isDark ? Colors.white : Colors.black)
                .withValues(alpha: isMajor ? 0.30 : 0.17);
        canvas.drawLine(
          Offset(innerRect.right - tickLen - 5.0, y),
          Offset(innerRect.right - 5.0, y),
          Paint()
            ..color = tickColor
            ..strokeWidth = isMajor ? 1.5 : 1.15
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    // 5. Translucent glass refraction reflection along the left rim.
    final leftGlintRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        innerRect.left + 4.5,
        innerRect.top + innerRadius * 0.45,
        (innerRect.width * 0.11).clamp(5.0, 11.0),
        innerRect.height - innerRadius * 0.9,
      ),
      const Radius.circular(99.0),
    );
    canvas.drawRRect(
      leftGlintRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: isDark ? 0.34 : 0.68),
            Colors.white.withValues(alpha: isDark ? 0.16 : 0.38),
            Colors.white.withValues(alpha: isDark ? 0.04 : 0.12),
            Colors.white.withValues(alpha: isDark ? 0.14 : 0.30),
          ],
          stops: const [0.0, 0.35, 0.78, 1.0],
        ).createShader(leftGlintRect.outerRect),
    );

    // Secondary narrow specular highlight on right rim.
    final rightGlintRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        innerRect.right - 5.5,
        innerRect.top + innerRadius * 0.65,
        2.4,
        innerRect.height - innerRadius * 1.3,
      ),
      const Radius.circular(99.0),
    );
    canvas.drawRRect(
      rightGlintRect,
      Paint()
        ..color = Colors.white.withValues(alpha: isDark ? 0.11 : 0.32),
    );

    // Top inner glass dome specular highlight.
    final topArcRect = Rect.fromLTWH(
      innerRect.left + innerRect.width * 0.14,
      innerRect.top + 2.0,
      innerRect.width * 0.72,
      10.0,
    );
    canvas.drawOval(
      topArcRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: isDark ? 0.22 : 0.55),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(topArcRect),
    );

    canvas.restore();

    // 6. Crisp double-bevel glass rim border (outer structural + inner specular ring).
    final borderBase = isDark ? Colors.white : Colors.black;
    canvas.drawRRect(
      outerRRect.deflate(0.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: isDark ? 0.34 : 0.85),
            borderBase.withValues(alpha: isActive ? 0.28 : (isDark ? 0.16 : 0.14)),
            Colors.white.withValues(alpha: isDark ? 0.18 : 0.55),
          ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(outerRect),
    );

    canvas.drawRRect(
      innerRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = Colors.white.withValues(alpha: isDark ? 0.12 : 0.45),
    );
  }

  @override
  bool shouldRepaint(covariant _SloshGaugePainter old) {
    return old.level != level ||
        old.surfaceTilt != surfaceTilt ||
        old.waveAmp1 != waveAmp1 ||
        old.waveAmp2 != waveAmp2 ||
        old.wavePhase != wavePhase ||
        old.agitation != agitation ||
        old.bubbleTime != bubbleTime ||
        old.radius != radius ||
        old.ticks != ticks ||
        old.glassColor != glassColor ||
        old.liquidColor != liquidColor ||
        old.isDark != isDark ||
        old.isActive != isActive;
  }
}
