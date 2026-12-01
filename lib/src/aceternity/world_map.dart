import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Geographic connection arc between two latitude/longitude coordinates for
/// [WorldMap].
@immutable
class MapArc {
  const MapArc({
    required this.startLat,
    required this.startLng,
    required this.endLat,
    required this.endLng,
    this.label,
    this.startLabel,
    this.endLabel,
    this.color,
  });

  /// Starting latitude in degrees (`-90.0` to `90.0`).
  final double startLat;

  /// Starting longitude in degrees (`-180.0` to `180.0`).
  final double startLng;

  /// Ending latitude in degrees (`-90.0` to `90.0`).
  final double endLat;

  /// Ending longitude in degrees (`-180.0` to `180.0`).
  final double endLng;

  /// Optional route label.
  final String? label;

  /// Optional starting city label.
  final String? startLabel;

  /// Optional destination city label.
  final String? endLabel;

  /// Optional per-arc accent color override.
  final Color? color;
}

/// Programmatic dotted world map with animated curved glowing connection arcs
/// and pulsing city beacon rings, inspired by Aceternity UI's World Map.
///
/// Renders a crisp continent dot-matrix purely via [CustomPainter] with zero
/// external SVG or image assets, overlaid with quadratic-Bezier data arcs and
/// sonar-style pulsing city nodes.
class WorldMap extends StatefulWidget {
  const WorldMap({
    super.key,
    this.arcs = defaultArcs,
    this.lineColor = const Color(0xFF0EA5E9),
    this.dotColor,
    this.backgroundColor,
    this.animationSpeed = 1.0,
    this.showPulse = true,
    this.width,
    this.height,
    this.showLabels = false,
    this.borderRadius,
  });

  /// Default iconic global route arcs matching Aceternity UI's showcase.
  static const List<MapArc> defaultArcs = [
    MapArc(
      startLat: 64.2008,
      startLng: -149.4937,
      endLat: 34.0522,
      endLng: -118.2437,
      startLabel: 'Fairbanks',
      endLabel: 'Los Angeles',
    ),
    MapArc(
      startLat: 64.2008,
      startLng: -149.4937,
      endLat: -15.7975,
      endLng: -47.8919,
      endLabel: 'Brasilia',
    ),
    MapArc(
      startLat: -15.7975,
      startLng: -47.8919,
      endLat: 38.7223,
      endLng: -9.1393,
      endLabel: 'Lisbon',
    ),
    MapArc(
      startLat: 51.5074,
      startLng: -0.1278,
      endLat: 28.6139,
      endLng: 77.2090,
      startLabel: 'London',
      endLabel: 'New Delhi',
    ),
    MapArc(
      startLat: 28.6139,
      startLng: 77.2090,
      endLat: 43.1332,
      endLng: 131.9113,
      endLabel: 'Vladivostok',
    ),
    MapArc(
      startLat: 28.6139,
      startLng: 77.2090,
      endLat: -1.2921,
      endLng: 36.8219,
      endLabel: 'Nairobi',
    ),
  ];

  /// Animated curved connection arcs rendered over the dotted world map.
  final List<MapArc> arcs;

  /// Primary luminous color for the connection arcs and city beacons.
  final Color lineColor;

  /// Optional dot color override for the continent dot-matrix.
  final Color? dotColor;

  /// Optional canvas background fill override.
  final Color? backgroundColor;

  /// Multiplier controlling the speed of arc drawing and pulse rings.
  final double animationSpeed;

  /// Whether pulsing sonar beacon rings radiate around arc endpoints.
  final bool showPulse;

  /// Optional explicit width constraint.
  final double? width;

  /// Optional explicit height constraint.
  final double? height;

  /// Whether subtle city labels are displayed beside labeled endpoints.
  final bool showLabels;

  /// Optional corner radius clipping the map container.
  final BorderRadius? borderRadius;

  @override
  State<WorldMap> createState() => _WorldMapState();
}

class _WorldMapState extends State<WorldMap> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;
  double _timeSeconds = 0.0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didUpdateWidget(WorldMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animationSpeed > 0 && !_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    } else if (widget.animationSpeed <= 0 && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 1 / 60
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastElapsed = elapsed;

    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations || widget.animationSpeed <= 0) {
      return;
    }

    _timeSeconds += dt * widget.animationSpeed.clamp(0.0, 5.0);
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final resolvedBg = widget.backgroundColor ?? theme.background;
    final resolvedDotColor = widget.dotColor ??
        (theme.isDark
            ? Colors.white.withValues(alpha: 0.34)
            : Colors.black.withValues(alpha: 0.28));

    Widget mapCanvas = CustomPaint(
      painter: _WorldMapPainter(
        arcs: widget.arcs,
        lineColor: widget.lineColor,
        dotColor: resolvedDotColor,
        labelColor: theme.mutedForeground,
        timeSeconds: disableAnimations ? 2.4 : _timeSeconds,
        showPulse: widget.showPulse && !disableAnimations,
        showLabels: widget.showLabels,
        isStatic: disableAnimations,
        isDark: theme.isDark,
      ),
    );

    Widget container;
    if (widget.width != null || widget.height != null) {
      container = SizedBox(
        width: widget.width,
        height: widget.height,
        child: ColoredBox(
          color: resolvedBg,
          child: RepaintBoundary(child: mapCanvas),
        ),
      );
    } else {
      container = AspectRatio(
        aspectRatio: 2.0,
        child: ColoredBox(
          color: resolvedBg,
          child: RepaintBoundary(child: mapCanvas),
        ),
      );
    }

    if (widget.borderRadius != null) {
      container = ClipRRect(
        borderRadius: widget.borderRadius!,
        child: container,
      );
    }

    return container;
  }
}

class _WorldMapPainter extends CustomPainter {
  const _WorldMapPainter({
    required this.arcs,
    required this.lineColor,
    required this.dotColor,
    required this.labelColor,
    required this.timeSeconds,
    required this.showPulse,
    required this.showLabels,
    required this.isStatic,
    required this.isDark,
  });

  final List<MapArc> arcs;
  final Color lineColor;
  final Color dotColor;
  final Color labelColor;
  final double timeSeconds;
  final bool showPulse;
  final bool showLabels;
  final bool isStatic;
  final bool isDark;

  static const double _minLat = -58.0;
  static const double _maxLat = 82.0;

  /// Precomputed normalized `(u, v)` landmass dot coordinates on a crisp
  /// diagonal dot-matrix grid.
  static final List<Offset> _landDots = _buildWorldDots();

  static Offset _project(double lat, double lng, Size size) {
    final u = ((lng + 180.0) / 360.0).clamp(0.0, 1.0);
    final v = ((_maxLat - lat) / (_maxLat - _minLat)).clamp(0.0, 1.0);
    return Offset(u * size.width, v * size.height);
  }

  static List<Offset> _buildWorldDots() {
    const cols = 114;
    const rows = 54;
    final dots = <Offset>[];

    for (int r = 0; r < rows; r++) {
      final v = (r + 0.5) / rows;
      final lat = _maxLat - v * (_maxLat - _minLat);
      final rowShift = r.isOdd ? 0.5 : 0.0;

      for (int c = 0; c < cols; c++) {
        final u = (c + 0.5 + rowShift) / cols;
        if (u > 0.998) continue;
        final lng = u * 360.0 - 180.0;

        if (_isLand(lng, lat)) {
          dots.add(Offset(u, v));
        }
      }
    }
    return dots;
  }

  static bool _isLand(double lng, double lat) {
    for (final poly in _continentPolygons) {
      if (_pointInPolygon(lng, lat, poly)) {
        return true;
      }
    }
    return false;
  }

  static bool _pointInPolygon(double x, double y, List<List<double>> poly) {
    var inside = false;
    for (int i = 0, j = poly.length - 1; i < poly.length; j = i++) {
      final xi = poly[i][0];
      final yi = poly[i][1];
      final xj = poly[j][0];
      final yj = poly[j][1];

      final intersects = ((yi > y) != (yj > y)) &&
          (x < (xj - xi) * (y - yi) / ((yj - yi) == 0 ? 1e-9 : (yj - yi)) + xi);
      if (intersects) inside = !inside;
    }
    return inside;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    // 1. Render crisp dotted continent silhouette with soft vertical edge mask.
    final dotRadius = (size.width / 460.0).clamp(0.85, 2.1);
    final dotPaint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    for (final uv in _landDots) {
      // Soft top/bottom vignette mask matching Aceternity's vertical gradient mask.
      final edgeAlpha = math.min(
        (uv.dy / 0.10).clamp(0.0, 1.0),
        ((1.0 - uv.dy) / 0.10).clamp(0.0, 1.0),
      );
      if (edgeAlpha <= 0.02) continue;

      dotPaint.color = dotColor.withValues(
        alpha: (dotColor.a * edgeAlpha).clamp(0.0, 1.0),
      );
      canvas.drawCircle(
        Offset(uv.dx * size.width, uv.dy * size.height),
        dotRadius,
        dotPaint,
      );
    }

    if (arcs.isEmpty) return;

    // 2. Render animated quadratic-Bezier glowing connection arcs.
    final cycleLength = 4.6 + arcs.length * 0.42;
    final drawnBeacons = <String, _BeaconNode>{};

    for (int i = 0; i < arcs.length; i++) {
      final arc = arcs[i];
      final accent = arc.color ?? lineColor;
      final start = _project(arc.startLat, arc.startLng, size);
      final end = _project(arc.endLat, arc.endLng, size);

      final midX = (start.dx + end.dx) * 0.5;
      final dist = (end - start).distance;
      final lift = math.min(size.height * 0.24, math.max(18.0, dist * 0.30));
      final control = Offset(midX, math.min(start.dy, end.dy) - lift);

      final fullPath = Path()
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);

      // Subtle resting guide curve
      final guidePaint = Paint()
        ..color = accent.withValues(alpha: isDark ? 0.14 : 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(fullPath, guidePaint);

      double headT;
      double tailT;
      double sparkT = -1.0;

      if (isStatic) {
        headT = 1.0;
        tailT = 0.0;
      } else {
        final localT = (timeSeconds - i * 0.42) % cycleLength;
        final t = localT < 0 ? localT + cycleLength : localT;

        if (t < 1.25) {
          // Smooth staggered draw-in
          headT = Curves.easeInOutCubic.transform((t / 1.25).clamp(0.0, 1.0));
          tailT = 0.0;
        } else if (t < 3.45) {
          // Hold illuminated + glide luminous data spark along curve
          headT = 1.0;
          tailT = 0.0;
          sparkT = Curves.easeInOutSine
              .transform(((t - 1.35) / 1.85).clamp(0.0, 1.0));
        } else if (t < 4.25) {
          // Smooth fade/erase from origin to destination
          headT = 1.0;
          tailT = Curves.easeInCubic
              .transform(((t - 3.45) / 0.80).clamp(0.0, 1.0));
        } else {
          headT = 0.0;
          tailT = 0.0;
        }
      }

      if (headT > tailT + 0.002) {
        final metrics = fullPath.computeMetrics().toList();
        if (metrics.isNotEmpty) {
          final metric = metrics.first;
          final activePath = metric.extractPath(
            metric.length * tailT,
            metric.length * headT,
          );

          final bounds = Rect.fromPoints(start, end).inflate(lift + 12);
          final arcShader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              accent.withValues(alpha: 0.18),
              accent,
              accent,
              accent.withValues(alpha: 0.18),
            ],
            stops: const [0.0, 0.12, 0.88, 1.0],
          ).createShader(bounds);

          // Soft atmospheric glow stroke
          final glowPaint = Paint()
            ..shader = arcShader
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.6
            ..strokeCap = StrokeCap.round
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5);
          canvas.drawPath(activePath, glowPaint);

          // Crisp luminous core stroke
          final corePaint = Paint()
            ..shader = arcShader
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.45
            ..strokeCap = StrokeCap.round;
          canvas.drawPath(activePath, corePaint);

          // Leading head spark during draw-in OR data packet spark during hold
          final orbPos = sparkT >= 0.0 && sparkT < 1.0
              ? metric.getTangentForOffset(metric.length * sparkT)?.position
              : (headT < 0.995
                  ? metric.getTangentForOffset(metric.length * headT)?.position
                  : null);

          if (orbPos != null) {
            final sparkGlow = Paint()
              ..color = accent.withValues(alpha: 0.65)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
            canvas.drawCircle(orbPos, 4.2, sparkGlow);

            final sparkCore = Paint()
              ..color = Color.lerp(accent, Colors.white, 0.72)!;
            canvas.drawCircle(orbPos, 1.9, sparkCore);
          }
        }
      }

      // Deduplicate city beacon coordinates
      final startKey =
          '${arc.startLat.toStringAsFixed(2)},${arc.startLng.toStringAsFixed(2)}';
      final endKey =
          '${arc.endLat.toStringAsFixed(2)},${arc.endLng.toStringAsFixed(2)}';

      drawnBeacons.putIfAbsent(
        startKey,
        () => _BeaconNode(
          position: start,
          color: accent,
          phase: i * 0.55,
          label: arc.startLabel,
        ),
      );
      drawnBeacons.putIfAbsent(
        endKey,
        () => _BeaconNode(
          position: end,
          color: accent,
          phase: i * 0.55 + 0.35,
          label: arc.endLabel ?? arc.label,
        ),
      );
    }

    // 3. Render pulsing city beacon rings & solid endpoint dots.
    final coreDotPaint = Paint()..style = PaintingStyle.fill;
    final pulsePaint = Paint()..style = PaintingStyle.fill;

    for (final node in drawnBeacons.values) {
      if (showPulse) {
        final p = (timeSeconds * 0.62 + node.phase) % 1.0;
        final radius = 2.4 + p * 8.2;
        final alpha = ((1.0 - p) * (1.0 - p) * 0.58).clamp(0.0, 1.0);
        pulsePaint.color = node.color.withValues(alpha: alpha);
        canvas.drawCircle(node.position, radius, pulsePaint);
      }

      coreDotPaint.color = node.color;
      canvas.drawCircle(node.position, 2.6, coreDotPaint);

      coreDotPaint.color = Colors.white.withValues(alpha: isDark ? 0.85 : 0.7);
      canvas.drawCircle(node.position, 1.0, coreDotPaint);

      if (showLabels && node.label != null && node.label!.isNotEmpty) {
        final tp = TextPainter(
          text: TextSpan(
            text: node.label!,
            style: TextStyle(
              color: labelColor,
              fontSize: 10,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.1,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          Offset(
            (node.position.dx - tp.width * 0.5)
                .clamp(4.0, math.max(4.0, size.width - tp.width - 4.0)),
            (node.position.dy + 6.0)
                .clamp(4.0, math.max(4.0, size.height - tp.height - 4.0)),
          ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_WorldMapPainter oldDelegate) {
    return oldDelegate.timeSeconds != timeSeconds ||
        oldDelegate.arcs != arcs ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.dotColor != dotColor ||
        oldDelegate.showPulse != showPulse ||
        oldDelegate.showLabels != showLabels ||
        oldDelegate.isStatic != isStatic ||
        oldDelegate.isDark != isDark;
  }

  /// Geographically accurate simplified continent & major island polygons in
  /// `[longitude, latitude]` degrees.
  static const List<List<List<double>>> _continentPolygons = [
    // North America (Alaska, Canada, USA, Mexico, Central America)
    [
      [-166.0, 60.0],
      [-165.0, 68.5],
      [-156.0, 71.2],
      [-140.0, 69.8],
      [-126.0, 69.8],
      [-110.0, 68.5],
      [-94.0, 68.0],
      [-88.0, 63.0],
      [-93.0, 59.0],
      [-82.0, 52.0],
      [-78.0, 56.0],
      [-77.0, 62.0],
      [-65.0, 60.0],
      [-55.5, 52.0],
      [-60.0, 46.5],
      [-66.5, 44.5],
      [-70.0, 41.8],
      [-74.0, 40.5],
      [-75.5, 35.2],
      [-81.0, 31.0],
      [-80.2, 25.4],
      [-82.2, 25.5],
      [-83.5, 29.8],
      [-90.0, 29.0],
      [-97.0, 26.0],
      [-97.0, 19.0],
      [-90.5, 21.0],
      [-87.0, 21.2],
      [-88.2, 16.0],
      [-83.5, 15.0],
      [-83.0, 10.0],
      [-78.0, 8.2],
      [-80.5, 7.6],
      [-85.5, 10.2],
      [-92.5, 14.8],
      [-105.0, 19.0],
      [-109.5, 23.8],
      [-115.0, 30.8],
      [-117.2, 32.5],
      [-122.4, 37.8],
      [-124.5, 42.0],
      [-124.5, 48.5],
      [-131.0, 54.0],
      [-138.0, 59.0],
      [-150.0, 60.2],
      [-160.0, 55.5],
      [-165.0, 58.5],
    ],
    // Baffin Island
    [
      [-84.0, 72.5],
      [-72.0, 72.0],
      [-62.0, 66.0],
      [-66.0, 62.5],
      [-76.0, 64.0],
      [-82.0, 69.0],
    ],
    // Victoria Island
    [
      [-118.0, 72.5],
      [-104.0, 72.5],
      [-102.0, 69.0],
      [-116.0, 69.2],
    ],
    // Ellesmere Island
    [
      [-88.0, 81.0],
      [-68.0, 81.5],
      [-74.0, 76.2],
      [-86.0, 76.8],
    ],
    // Greenland
    [
      [-51.5, 60.0],
      [-42.0, 60.0],
      [-34.0, 67.5],
      [-20.0, 74.0],
      [-16.0, 81.0],
      [-38.0, 82.0],
      [-58.0, 81.0],
      [-72.0, 76.8],
      [-56.0, 70.0],
      [-52.0, 64.0],
    ],
    // Cuba / Greater Antilles
    [
      [-84.5, 22.0],
      [-74.5, 20.0],
      [-74.2, 20.8],
      [-82.5, 23.2],
    ],
    // South America
    [
      [-78.0, 9.0],
      [-72.0, 11.5],
      [-62.0, 10.5],
      [-50.0, 1.8],
      [-35.0, -5.8],
      [-34.8, -10.0],
      [-39.0, -15.5],
      [-41.0, -22.8],
      [-48.5, -26.5],
      [-53.0, -34.0],
      [-58.0, -38.5],
      [-65.0, -42.5],
      [-67.5, -50.5],
      [-69.0, -55.0],
      [-74.0, -53.0],
      [-74.2, -42.0],
      [-72.0, -33.0],
      [-71.0, -19.5],
      [-77.5, -12.0],
      [-81.2, -5.0],
      [-80.0, 1.0],
      [-78.0, 5.0],
    ],
    // Iceland
    [
      [-24.0, 63.8],
      [-14.0, 64.0],
      [-14.2, 66.4],
      [-23.2, 66.2],
    ],
    // Great Britain
    [
      [-5.5, 50.0],
      [1.8, 51.2],
      [1.6, 53.0],
      [-1.5, 55.6],
      [-2.0, 58.6],
      [-5.5, 58.3],
      [-5.2, 54.8],
      [-4.8, 52.2],
    ],
    // Ireland
    [
      [-10.2, 51.5],
      [-6.0, 52.0],
      [-5.8, 55.2],
      [-9.8, 54.5],
    ],
    // Eurasia (Europe, Scandinavia, Siberia, China, India, Arabia, SE Asia)
    [
      [-9.5, 37.0],
      [-9.2, 43.2],
      [-1.8, 43.5],
      [-4.5, 48.2],
      [2.0, 51.0],
      [8.2, 54.0],
      [9.5, 57.2],
      [11.2, 55.0],
      [14.0, 54.0],
      [19.0, 55.0],
      [21.0, 58.5],
      [24.5, 60.0],
      [21.5, 63.0],
      [25.5, 65.8],
      [21.0, 64.0],
      [18.0, 60.0],
      [16.0, 56.2],
      [12.5, 56.0],
      [10.5, 59.2],
      [5.5, 59.0],
      [5.0, 62.2],
      [10.0, 64.5],
      [15.0, 68.5],
      [25.0, 71.2],
      [31.5, 70.0],
      [41.0, 67.5],
      [44.0, 66.0],
      [53.0, 68.5],
      [66.0, 70.5],
      [76.0, 72.8],
      [90.0, 74.5],
      [105.0, 77.2],
      [120.0, 73.5],
      [140.0, 72.5],
      [160.0, 70.0],
      [178.0, 66.8],
      [170.0, 60.2],
      [162.5, 56.0],
      [156.5, 51.0],
      [156.0, 57.5],
      [148.0, 59.5],
      [138.0, 54.5],
      [141.0, 49.0],
      [135.5, 44.0],
      [131.5, 42.5],
      [129.0, 39.0],
      [129.5, 35.0],
      [126.2, 34.5],
      [125.5, 38.2],
      [122.0, 40.2],
      [118.0, 39.2],
      [122.2, 37.0],
      [120.2, 34.0],
      [122.0, 31.0],
      [120.0, 26.0],
      [114.2, 22.2],
      [108.0, 21.0],
      [109.2, 13.0],
      [106.0, 9.0],
      [103.0, 10.2],
      [100.5, 13.5],
      [100.8, 8.0],
      [104.2, 1.2],
      [102.0, 2.4],
      [98.8, 8.0],
      [98.0, 16.0],
      [94.2, 16.0],
      [92.0, 22.0],
      [88.0, 22.0],
      [85.2, 19.5],
      [80.3, 13.0],
      [77.5, 8.0],
      [74.8, 13.0],
      [72.8, 19.2],
      [69.0, 22.2],
      [66.2, 25.0],
      [57.2, 26.0],
      [50.0, 30.0],
      [48.5, 28.0],
      [55.5, 25.2],
      [60.0, 22.2],
      [53.0, 16.0],
      [45.0, 12.6],
      [43.2, 12.8],
      [39.0, 21.5],
      [34.8, 29.2],
      [34.2, 31.5],
      [36.0, 36.6],
      [27.0, 36.8],
      [26.2, 40.5],
      [24.0, 40.4],
      [23.8, 37.8],
      [22.0, 36.6],
      [20.0, 39.8],
      [14.0, 45.6],
      [13.4, 43.4],
      [16.2, 41.0],
      [18.4, 40.0],
      [16.0, 38.0],
      [13.4, 41.0],
      [9.0, 44.4],
      [5.0, 43.3],
      [3.0, 42.5],
      [0.0, 38.5],
      [-5.5, 36.0],
    ],
    // Africa
    [
      [-5.8, 35.8],
      [3.0, 36.8],
      [10.8, 37.0],
      [11.2, 33.0],
      [20.0, 32.5],
      [32.5, 31.2],
      [34.0, 28.0],
      [38.0, 21.0],
      [43.0, 12.0],
      [51.2, 11.8],
      [45.0, 2.0],
      [41.0, -2.0],
      [40.2, -11.0],
      [40.5, -16.0],
      [35.0, -24.5],
      [30.0, -31.2],
      [20.0, -34.8],
      [18.0, -34.0],
      [15.0, -26.0],
      [12.0, -17.0],
      [12.0, -6.0],
      [9.2, 4.0],
      [3.0, 6.2],
      [-4.0, 5.0],
      [-8.0, 4.5],
      [-13.5, 9.2],
      [-17.5, 14.8],
      [-16.2, 21.0],
      [-11.0, 29.0],
      [-8.0, 33.2],
    ],
    // Madagascar
    [
      [49.2, -12.0],
      [50.4, -16.0],
      [47.0, -25.2],
      [43.8, -25.0],
      [44.0, -18.0],
      [47.0, -14.0],
    ],
    // Sri Lanka
    [
      [80.0, 9.6],
      [81.8, 7.5],
      [80.5, 5.9],
      [79.7, 7.6],
    ],
    // Japan (Honshu & Kyushu)
    [
      [130.0, 31.2],
      [132.2, 33.0],
      [136.0, 34.0],
      [140.8, 35.6],
      [141.8, 40.6],
      [140.0, 41.2],
      [138.0, 37.6],
      [134.0, 35.6],
      [130.2, 33.8],
    ],
    // Japan (Hokkaido)
    [
      [140.0, 41.8],
      [145.6, 43.2],
      [144.2, 45.2],
      [141.2, 45.2],
      [140.0, 43.0],
    ],
    // Taiwan
    [
      [120.1, 22.1],
      [121.8, 25.3],
      [121.9, 23.4],
      [120.8, 21.9],
    ],
    // Philippines
    [
      [119.8, 18.4],
      [122.6, 17.0],
      [125.8, 10.2],
      [126.2, 6.4],
      [122.4, 6.8],
      [120.4, 14.0],
    ],
    // Sumatra
    [
      [95.4, 5.6],
      [99.2, 3.0],
      [105.8, -5.8],
      [104.0, -5.8],
      [98.0, 0.5],
      [95.0, 4.0],
    ],
    // Java
    [
      [105.5, -6.1],
      [114.5, -7.7],
      [114.0, -8.7],
      [106.0, -7.3],
    ],
    // Borneo
    [
      [109.0, 1.6],
      [115.2, 5.2],
      [118.8, 6.2],
      [118.2, 1.0],
      [116.2, -3.9],
      [111.0, -3.3],
      [109.0, -1.0],
    ],
    // Sulawesi
    [
      [119.0, -5.2],
      [121.4, -4.0],
      [125.2, 1.5],
      [122.0, 1.0],
      [118.8, -1.0],
    ],
    // New Guinea
    [
      [131.0, -1.5],
      [136.0, -2.0],
      [141.2, -2.6],
      [147.2, -6.5],
      [150.6, -10.2],
      [147.0, -9.6],
      [141.0, -8.6],
      [136.0, -4.6],
      [132.0, -3.0],
    ],
    // Australia
    [
      [114.0, -22.0],
      [122.2, -18.0],
      [131.0, -12.0],
      [136.2, -12.0],
      [137.0, -15.6],
      [141.0, -15.2],
      [142.6, -10.8],
      [146.2, -17.2],
      [153.2, -26.0],
      [153.6, -28.5],
      [150.6, -36.5],
      [146.2, -38.8],
      [140.0, -38.0],
      [136.0, -35.0],
      [130.0, -31.8],
      [122.0, -34.0],
      [115.0, -34.2],
      [113.5, -26.0],
    ],
    // Tasmania
    [
      [144.8, -40.7],
      [148.4, -41.0],
      [147.2, -43.5],
      [145.2, -42.6],
    ],
    // New Zealand (North Island)
    [
      [172.8, -34.6],
      [178.2, -37.8],
      [175.5, -41.5],
      [173.8, -39.2],
      [174.4, -37.0],
    ],
    // New Zealand (South Island)
    [
      [172.8, -40.8],
      [174.2, -41.6],
      [170.0, -46.4],
      [166.6, -46.0],
      [170.0, -43.0],
    ],
  ];
}

class _BeaconNode {
  const _BeaconNode({
    required this.position,
    required this.color,
    required this.phase,
    required this.label,
  });

  final Offset position;
  final Color color;
  final double phase;
  final String? label;
}
