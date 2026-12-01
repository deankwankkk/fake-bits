import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/widgets.dart';

/// Visual family & rendering style for [BitsIcon], modeled after Lordicon's
/// Wired and System icon families.
enum BitsIconStyle {
  /// Dual-tone pure strokes (primary dark outline + secondary accent strokes).
  wiredOutline('Wired Outline', '双色线框'),

  /// Primary outline strokes paired with soft tinted / secondary interior fills.
  wiredLineal('Wired Lineal', '双色线面'),

  /// Clean layered flat fills with no dark outer stroke.
  wiredFlat('Wired Flat', '双色扁平'),

  /// Smooth multi-stop gradient strokes sweeping from primary to secondary.
  wiredGradient('Wired Gradient', '渐变描边'),

  /// Minimal monochrome uniform-stroke outline for toolbars & navigation.
  systemOutline('System Outline', '极简线框'),

  /// High-contrast monochrome filled silhouette with negative-space cutouts.
  systemSolid('System Solid', '极简实心');

  const BitsIconStyle(this.labelEn, this.labelZh);

  final String labelEn;
  final String labelZh;

  /// Whether this style uses the secondary color channel.
  bool get supportsSecondaryColor => switch (this) {
        BitsIconStyle.wiredOutline ||
        BitsIconStyle.wiredLineal ||
        BitsIconStyle.wiredFlat ||
        BitsIconStyle.wiredGradient =>
          true,
        BitsIconStyle.systemOutline || BitsIconStyle.systemSolid => false,
      };

  /// Whether stroke weight presets visibly change this style.
  bool get supportsStrokeWeight => this != BitsIconStyle.wiredFlat;
}

/// Stroke thickness presets matching Lordicon's Light / Regular / Bold toggle
/// on a canonical 24×24 vector coordinate grid.
enum BitsIconStroke {
  light('Light', '纤细', 1.35),
  regular('Regular', '标准', 1.85),
  bold('Bold', '粗体', 2.45);

  const BitsIconStroke(this.labelEn, this.labelZh, this.width);

  final String labelEn;
  final String labelZh;

  /// Canonical stroke width on a 24×24 coordinate grid.
  final double width;
}

/// Interactive runtime playback triggers matching Lordicon's `<lord-icon>` triggers.
enum BitsIconTrigger {
  /// Plays once smoothly when the pointer enters.
  hover('Hover', '悬停触发'),

  /// Plays once smoothly on tap / click.
  click('Click', '点击触发'),

  /// Loops continuously (optionally pausing for `delay` between cycles).
  loop('Loop', '循环播放'),

  /// Loops continuously while hovered, settling smoothly on exit.
  loopOnHover('Loop on Hover', '悬停循环'),

  /// Plays forward on hover enter and reverses smoothly on exit.
  boomerang('Boomerang', '往返弹回'),

  /// Plays once automatically when first mounted / revealed.
  inReveal('In Reveal', '入场播放'),

  /// Driven imperatively via [BitsIconController] or explicit `progress`.
  manual('Manual', '手动控制');

  const BitsIconTrigger(this.labelEn, this.labelZh);

  final String labelEn;
  final String labelZh;
}

/// Semantic icon library categories for browsing and filtering.
enum BitsIconCategory {
  interfaceUi('Interface & UI', '界面与交互'),
  aiAndTech('AI & Developer', 'AI 与开发'),
  communication('Communication', '消息与通知'),
  media('Media & Audio', '媒体与影音'),
  filesAndCanvas('Files & Canvas', '文件与画布'),
  status('Status & Energy', '状态与动效'),
  commerceAndTime('Commerce & Time', '商业与时间');

  const BitsIconCategory(this.labelEn, this.labelZh);

  final String labelEn;
  final String labelZh;
}

/// Signature for an icon's bespoke vector animation painter on a 24×24 canvas.
typedef BitsIconPainterFn = void Function(BitsIconCanvas g, double t);

/// Immutable descriptor for an animated vector icon in Fake Bits.
class BitsIconData {
  const BitsIconData({
    required this.id,
    required this.name,
    required this.nameZh,
    required this.category,
    required this.tags,
    required this.paint,
    this.defaultDuration = const Duration(milliseconds: 900),
  });

  /// Stable slug identifier (e.g. `bell`, `rocket`, `trash`).
  final String id;

  /// English display name.
  final String name;

  /// Simplified Chinese display name.
  final String nameZh;

  /// Functional category for library browsing.
  final BitsIconCategory category;

  /// Searchable English & Chinese keywords.
  final List<String> tags;

  /// Default single-cycle animation duration.
  final Duration defaultDuration;

  /// Vector painter receiving a [BitsIconCanvas] scaled to 24×24 and
  /// normalized animation progress `t` in `[0.0, 1.0]`.
  final BitsIconPainterFn paint;

  /// Returns `true` when [query] matches the icon's id, names, or tags.
  bool matchesQuery(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    if (id.toLowerCase().contains(q)) return true;
    if (name.toLowerCase().contains(q)) return true;
    if (nameZh.toLowerCase().contains(q)) return true;
    for (final tag in tags) {
      if (tag.toLowerCase().contains(q)) return true;
    }
    return false;
  }
}

/// Canonical 24×24 vector drawing context passed to every [BitsIconData.paint].
///
/// Automatically adapts primary/secondary stroke & fill channels across all six
/// [BitsIconStyle] render modes so every icon looks intentional in Outline,
/// Lineal, Flat, Gradient, System Outline, and System Solid styles.
class BitsIconCanvas {
  BitsIconCanvas({
    required this.canvas,
    required this.style,
    required this.strokeWidth,
    required this.primaryColor,
    required this.secondaryColor,
    required this.surfaceColor,
  });

  /// Underlying Flutter [Canvas], already transformed to canonical 0..24 coords.
  final Canvas canvas;

  /// Active rendering style.
  final BitsIconStyle style;

  /// Canonical stroke width on the 24×24 grid.
  final double strokeWidth;

  /// Primary structural ink color.
  final Color primaryColor;

  /// Secondary highlight / accent color (Lordicon's signature dual-tone slot).
  final Color secondaryColor;

  /// Contrasting surface color used for negative-space cutouts in solid mode.
  final Color surfaceColor;

  static const Rect _bounds24 = Rect.fromLTWH(0, 0, 24, 24);

  Shader _gradientShader({bool secondaryBias = false}) {
    final colors = secondaryBias
        ? [secondaryColor, primaryColor, secondaryColor]
        : [primaryColor, secondaryColor];
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: colors,
    ).createShader(_bounds24);
  }

  Paint _strokePaint({
    required bool secondary,
    double strokeScale = 1.0,
    double opacity = 1.0,
    bool cutoutInSolid = false,
  }) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * strokeScale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    if (style == BitsIconStyle.wiredGradient) {
      p.shader = _gradientShader(secondaryBias: secondary);
      if (opacity < 1.0) {
        p.color = Color.fromRGBO(255, 255, 255, opacity.clamp(0.0, 1.0));
      }
      return p;
    }

    Color color;
    if (style == BitsIconStyle.systemSolid && cutoutInSolid) {
      color = surfaceColor;
    } else if (style == BitsIconStyle.systemOutline ||
        style == BitsIconStyle.systemSolid) {
      color = primaryColor;
    } else if (secondary) {
      color = secondaryColor;
    } else {
      color = primaryColor;
    }

    p.color = opacity < 1.0
        ? color.withValues(alpha: (color.a * opacity).clamp(0.0, 1.0))
        : color;
    return p;
  }

  Paint _fillPaint({
    required bool secondary,
    double opacity = 1.0,
    bool cutoutInSolid = false,
  }) {
    final p = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    if (style == BitsIconStyle.wiredGradient) {
      p.shader = _gradientShader(secondaryBias: secondary);
      p.color = Color.fromRGBO(255, 255, 255, opacity.clamp(0.0, 1.0));
      return p;
    }

    Color color;
    if (style == BitsIconStyle.systemSolid && cutoutInSolid) {
      color = surfaceColor;
    } else if (style == BitsIconStyle.systemOutline ||
        style == BitsIconStyle.systemSolid) {
      color = primaryColor;
    } else if (secondary) {
      color = secondaryColor;
    } else {
      color = primaryColor;
    }

    p.color = opacity < 1.0
        ? color.withValues(alpha: (color.a * opacity).clamp(0.0, 1.0))
        : color;
    return p;
  }

  /// Draws a primary structural path (body, shell, frame, main silhouette).
  void primaryPath(
    Path path, {
    bool fillable = true,
    double linealFillAlpha = 0.12,
    double flatFillAlpha = 0.22,
    double strokeScale = 1.0,
    double opacity = 1.0,
  }) {
    if (opacity <= 0.001) return;
    switch (style) {
      case BitsIconStyle.wiredOutline:
      case BitsIconStyle.systemOutline:
      case BitsIconStyle.wiredGradient:
        canvas.drawPath(
          path,
          _strokePaint(
            secondary: false,
            strokeScale: strokeScale,
            opacity: opacity,
          ),
        );
      case BitsIconStyle.wiredLineal:
        if (fillable) {
          canvas.drawPath(
            path,
            _fillPaint(
              secondary: false,
              opacity: linealFillAlpha * opacity,
            ),
          );
        }
        canvas.drawPath(
          path,
          _strokePaint(
            secondary: false,
            strokeScale: strokeScale,
            opacity: opacity,
          ),
        );
      case BitsIconStyle.wiredFlat:
        if (fillable) {
          canvas.drawPath(
            path,
            _fillPaint(
              secondary: false,
              opacity: flatFillAlpha * opacity,
            ),
          );
        } else {
          canvas.drawPath(
            path,
            _strokePaint(
              secondary: false,
              strokeScale: strokeScale * 1.15,
              opacity: 0.85 * opacity,
            ),
          );
        }
      case BitsIconStyle.systemSolid:
        if (fillable) {
          canvas.drawPath(
            path,
            _fillPaint(secondary: false, opacity: opacity),
          );
        } else {
          canvas.drawPath(
            path,
            _strokePaint(
              secondary: false,
              strokeScale: strokeScale * 1.15,
              opacity: opacity,
            ),
          );
        }
    }
  }

  /// Draws a secondary accent path (clapper, lid, inner detail, sparkle, flame).
  void secondaryPath(
    Path path, {
    bool fillable = true,
    double linealFillAlpha = 0.24,
    double flatFillAlpha = 0.92,
    double strokeScale = 1.0,
    double opacity = 1.0,
    bool cutoutInSolid = false,
  }) {
    if (opacity <= 0.001) return;
    switch (style) {
      case BitsIconStyle.wiredOutline:
      case BitsIconStyle.systemOutline:
      case BitsIconStyle.wiredGradient:
        canvas.drawPath(
          path,
          _strokePaint(
            secondary: true,
            strokeScale: strokeScale,
            opacity: opacity,
          ),
        );
      case BitsIconStyle.wiredLineal:
        if (fillable) {
          canvas.drawPath(
            path,
            _fillPaint(
              secondary: true,
              opacity: linealFillAlpha * opacity,
            ),
          );
        }
        canvas.drawPath(
          path,
          _strokePaint(
            secondary: true,
            strokeScale: strokeScale,
            opacity: opacity,
          ),
        );
      case BitsIconStyle.wiredFlat:
        if (fillable) {
          canvas.drawPath(
            path,
            _fillPaint(
              secondary: true,
              opacity: flatFillAlpha * opacity,
            ),
          );
        } else {
          canvas.drawPath(
            path,
            _strokePaint(
              secondary: true,
              strokeScale: strokeScale * 1.15,
              opacity: opacity,
            ),
          );
        }
      case BitsIconStyle.systemSolid:
        if (fillable && !cutoutInSolid) {
          canvas.drawPath(
            path,
            _fillPaint(secondary: false, opacity: 0.92 * opacity),
          );
        } else if (fillable && cutoutInSolid) {
          canvas.drawPath(
            path,
            _fillPaint(
              secondary: true,
              opacity: opacity,
              cutoutInSolid: true,
            ),
          );
        } else {
          canvas.drawPath(
            path,
            _strokePaint(
              secondary: true,
              strokeScale: strokeScale * 1.1,
              opacity: opacity,
              cutoutInSolid: cutoutInSolid,
            ),
          );
        }
    }
  }

  /// Draws a partial stroke along [path] between normalized fractions
  /// [start] and [end] using `PathMetric` (ideal for stroke-draw & reveal motion).
  void drawTrimmedPath(
    Path path,
    double start,
    double end, {
    bool secondary = false,
    double strokeScale = 1.0,
    double opacity = 1.0,
    bool cutoutInSolid = false,
  }) {
    final s = start.clamp(0.0, 1.0);
    final e = end.clamp(0.0, 1.0);
    if (e - s <= 0.001 || opacity <= 0.001) return;

    final out = Path();
    for (final PathMetric metric in path.computeMetrics()) {
      final len = metric.length;
      if (len <= 0) continue;
      out.addPath(metric.extractPath(len * s, len * e), Offset.zero);
    }

    final paint = _strokePaint(
      secondary: secondary,
      strokeScale: style == BitsIconStyle.wiredFlat ||
              style == BitsIconStyle.systemSolid
          ? strokeScale * 1.12
          : strokeScale,
      opacity: opacity,
      cutoutInSolid: cutoutInSolid,
    );
    canvas.drawPath(out, paint);
  }

  /// Draws a primary line segment, optionally trimmed to [progress] (0..1).
  void primaryLine(
    Offset a,
    Offset b, {
    double progress = 1.0,
    double strokeScale = 1.0,
    double opacity = 1.0,
  }) {
    if (progress <= 0.001 || opacity <= 0.001) return;
    final end = Offset.lerp(a, b, progress.clamp(0.0, 1.0))!;
    final p = Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(end.dx, end.dy);
    primaryPath(
      p,
      fillable: false,
      strokeScale: strokeScale,
      opacity: opacity,
    );
  }

  /// Draws a secondary accent line segment, optionally trimmed to [progress].
  void secondaryLine(
    Offset a,
    Offset b, {
    double progress = 1.0,
    double strokeScale = 1.0,
    double opacity = 1.0,
    bool cutoutInSolid = false,
  }) {
    if (progress <= 0.001 || opacity <= 0.001) return;
    final end = Offset.lerp(a, b, progress.clamp(0.0, 1.0))!;
    final p = Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(end.dx, end.dy);
    secondaryPath(
      p,
      fillable: false,
      strokeScale: strokeScale,
      opacity: opacity,
      cutoutInSolid: cutoutInSolid,
    );
  }

  /// Draws a primary circle.
  void primaryCircle(
    Offset center,
    double radius, {
    bool fillable = true,
    double linealFillAlpha = 0.12,
    double flatFillAlpha = 0.22,
    double strokeScale = 1.0,
    double opacity = 1.0,
  }) {
    if (radius <= 0.01) return;
    final p = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    primaryPath(
      p,
      fillable: fillable,
      linealFillAlpha: linealFillAlpha,
      flatFillAlpha: flatFillAlpha,
      strokeScale: strokeScale,
      opacity: opacity,
    );
  }

  /// Draws a secondary accent circle.
  void secondaryCircle(
    Offset center,
    double radius, {
    bool fillable = true,
    double linealFillAlpha = 0.24,
    double flatFillAlpha = 0.92,
    double strokeScale = 1.0,
    double opacity = 1.0,
    bool cutoutInSolid = false,
  }) {
    if (radius <= 0.01) return;
    final p = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    secondaryPath(
      p,
      fillable: fillable,
      linealFillAlpha: linealFillAlpha,
      flatFillAlpha: flatFillAlpha,
      strokeScale: strokeScale,
      opacity: opacity,
      cutoutInSolid: cutoutInSolid,
    );
  }

  /// Draws a primary rounded rectangle.
  void primaryRRect(
    RRect rrect, {
    bool fillable = true,
    double linealFillAlpha = 0.12,
    double flatFillAlpha = 0.22,
    double strokeScale = 1.0,
    double opacity = 1.0,
  }) {
    final p = Path()..addRRect(rrect);
    primaryPath(
      p,
      fillable: fillable,
      linealFillAlpha: linealFillAlpha,
      flatFillAlpha: flatFillAlpha,
      strokeScale: strokeScale,
      opacity: opacity,
    );
  }

  /// Draws a secondary rounded rectangle.
  void secondaryRRect(
    RRect rrect, {
    bool fillable = true,
    double linealFillAlpha = 0.24,
    double flatFillAlpha = 0.92,
    double strokeScale = 1.0,
    double opacity = 1.0,
    bool cutoutInSolid = false,
  }) {
    final p = Path()..addRRect(rrect);
    secondaryPath(
      p,
      fillable: fillable,
      linealFillAlpha: linealFillAlpha,
      flatFillAlpha: flatFillAlpha,
      strokeScale: strokeScale,
      opacity: opacity,
      cutoutInSolid: cutoutInSolid,
    );
  }

  /// Draws a solid accent dot (always filled, respects style channel).
  void secondaryDot(
    Offset center,
    double radius, {
    double opacity = 1.0,
    bool cutoutInSolid = false,
  }) {
    if (radius <= 0.01 || opacity <= 0.001) return;
    canvas.drawCircle(
      center,
      radius,
      _fillPaint(
        secondary: true,
        opacity: opacity,
        cutoutInSolid: cutoutInSolid,
      ),
    );
  }

  /// Draws a solid primary dot.
  void primaryDot(Offset center, double radius, {double opacity = 1.0}) {
    if (radius <= 0.01 || opacity <= 0.001) return;
    canvas.drawCircle(
      center,
      radius,
      _fillPaint(secondary: false, opacity: opacity),
    );
  }

  /// Executes [draw] inside a scoped canvas transform around [pivot].
  void withTransform({
    Offset pivot = const Offset(12, 12),
    Offset translate = Offset.zero,
    double angle = 0.0,
    double scale = 1.0,
    double? scaleX,
    double? scaleY,
    required VoidCallback draw,
  }) {
    canvas.save();
    if (translate != Offset.zero) {
      canvas.translate(translate.dx, translate.dy);
    }
    final sx = scaleX ?? scale;
    final sy = scaleY ?? scale;
    if (angle != 0.0 || sx != 1.0 || sy != 1.0) {
      canvas.translate(pivot.dx, pivot.dy);
      if (angle != 0.0) canvas.rotate(angle);
      if (sx != 1.0 || sy != 1.0) canvas.scale(sx, sy);
      canvas.translate(-pivot.dx, -pivot.dy);
    }
    draw();
    canvas.restore();
  }
}

// ── Motion Choreography Math Helpers (used by all 60 vector icon painters) ──

/// Smooth bell-shaped pulse: `0 -> 1 -> 0` over `[0, 1]`.
double iconPulse(double t) => math.sin(t.clamp(0.0, 1.0) * math.pi);

/// Smooth double pulse (`lub-dub`) like a heartbeat or double-tap ripple.
double iconDoublePulse(double t) {
  final x = t.clamp(0.0, 1.0);
  final p1 = iconInterval(x, 0.0, 0.42);
  final p2 = iconInterval(x, 0.36, 0.84);
  return math.max(
    math.sin(p1 * math.pi) * 0.95,
    math.sin(p2 * math.pi) * 0.62,
  );
}

/// Damped pendulum swing starting and ending cleanly at `0`.
double iconSwing(double t, {double cycles = 2.0, double decay = 2.2}) {
  final x = t.clamp(0.0, 1.0);
  final env = math.sin(x * math.pi) * math.exp(-decay * x * 0.65);
  return math.sin(x * math.pi * 2.0 * cycles) * env;
}

/// Maps `t` inside `[start, end]` to `[0, 1]`.
double iconInterval(double t, double start, double end) {
  if (end <= start) return t >= end ? 1.0 : 0.0;
  return ((t - start) / (end - start)).clamp(0.0, 1.0);
}

/// Smooth cubic ease-in-out curve on `[0, 1]`.
double iconEase(double t) {
  final x = t.clamp(0.0, 1.0);
  return x < 0.5 ? 4 * x * x * x : 1 - math.pow(-2 * x + 2, 3) / 2;
}

/// Springy overshoot curve that pops slightly above 1.0 then settles at 1.0.
double iconPop(double t) {
  final x = t.clamp(0.0, 1.0);
  const c1 = 1.70158;
  const c3 = c1 + 1.0;
  return 1 + c3 * math.pow(x - 1, 3) + c1 * math.pow(x - 1, 2);
}

/// Helper to build a crisp 4-point sparkle star path centered at [center].
Path iconSparklePath(Offset center, double radius) {
  final r = radius;
  final inner = r * 0.28;
  return Path()
    ..moveTo(center.dx, center.dy - r)
    ..quadraticBezierTo(
      center.dx + inner * 0.35,
      center.dy - inner * 0.35,
      center.dx + r,
      center.dy,
    )
    ..quadraticBezierTo(
      center.dx + inner * 0.35,
      center.dy + inner * 0.35,
      center.dx,
      center.dy + r,
    )
    ..quadraticBezierTo(
      center.dx - inner * 0.35,
      center.dy + inner * 0.35,
      center.dx - r,
      center.dy,
    )
    ..quadraticBezierTo(
      center.dx - inner * 0.35,
      center.dy - inner * 0.35,
      center.dx,
      center.dy - r,
    )
    ..close();
}
