import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Matrix/cyberpunk glowing monospace glyph grid with randomized character
/// mutations, smooth color glitch transitions, and soft edge vignettes.
class LetterGlitchBackground extends StatefulWidget {
  const LetterGlitchBackground({
    super.key,
    this.child,
    this.glitchColors = const [
      Color(0xFF2B4539),
      Color(0xFF61DCA3),
      Color(0xFF61B3DC),
    ],
    this.glitchInterval = const Duration(milliseconds: 55),
    this.smooth = true,
    this.outerVignette = true,
    this.centerVignette = false,
    this.fontSize = 15.0,
    this.characters =
        r'ABCDEFGHIJKLMNOPQRSTUVWXYZ!@#$&*()-_+=/[]{};:<>.,0123456789',
    this.backgroundColor = const Color(0xFF060010),
  });

  final Widget? child;
  final List<Color> glitchColors;
  final Duration glitchInterval;
  final bool smooth;
  final bool outerVignette;
  final bool centerVignette;
  final double fontSize;
  final String characters;
  final Color backgroundColor;

  @override
  State<LetterGlitchBackground> createState() => _LetterGlitchBackgroundState();
}

class _GlyphCell {
  _GlyphCell({
    required this.charIndex,
    required this.startColorIndex,
    required this.targetColorIndex,
    required this.progress,
  });

  int charIndex;
  int startColorIndex;
  int targetColorIndex;
  double progress; // 0..1
}

class _LetterGlitchBackgroundState extends State<LetterGlitchBackground>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final math.Random _rng = math.Random(2049);
  final List<_GlyphCell> _cells = [];

  int _cols = 0;
  int _rows = 0;
  double _cellWidth = 14.0;
  double _cellHeight = 20.0;
  double _accumMs = 0.0;
  Duration? _lastTick;
  Size _lastSize = Size.zero;

  // Cache TextPainters by (charIndex, colorArgb) for fast 60-120fps rendering
  final Map<int, TextPainter> _painterCache = {};
  double _cachedFontSize = 0.0;
  String _cachedChars = '';

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didUpdateWidget(LetterGlitchBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fontSize != widget.fontSize ||
        oldWidget.characters != widget.characters ||
        oldWidget.glitchColors != widget.glitchColors) {
      _clearPainterCache();
      if (!_lastSize.isEmpty) {
        _syncGrid(_lastSize);
      }
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clearPainterCache();
    super.dispose();
  }

  void _clearPainterCache() {
    for (final tp in _painterCache.values) {
      tp.dispose();
    }
    _painterCache.clear();
  }

  void _syncGrid(Size size) {
    _lastSize = size;
    _cellWidth = widget.fontSize * 0.78;
    _cellHeight = widget.fontSize * 1.32;
    _cols = (size.width / _cellWidth).ceil().clamp(1, 200);
    _rows = (size.height / _cellHeight).ceil().clamp(1, 160);

    final total = _cols * _rows;
    final charLen = math.max(1, widget.characters.length);
    final colorLen = math.max(1, widget.glitchColors.length);

    _cells.clear();
    for (int i = 0; i < total; i++) {
      final ci = _rng.nextInt(colorLen);
      _cells.add(
        _GlyphCell(
          charIndex: _rng.nextInt(charLen),
          startColorIndex: ci,
          targetColorIndex: ci,
          progress: 1.0,
        ),
      );
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == null
        ? 1 / 60.0
        : ((elapsed - _lastTick!).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastTick = elapsed;

    if (_cells.isEmpty) return;

    bool changed = false;
    final intervalMs = math.max(16, widget.glitchInterval.inMilliseconds);
    _accumMs += dt * 1000.0;

    if (_accumMs >= intervalMs) {
      _accumMs %= intervalMs;
      final charLen = math.max(1, widget.characters.length);
      final colorLen = math.max(1, widget.glitchColors.length);
      final updateCount = math.max(1, (_cells.length * 0.05).round());

      for (int i = 0; i < updateCount; i++) {
        final idx = _rng.nextInt(_cells.length);
        final cell = _cells[idx];
        cell.charIndex = _rng.nextInt(charLen);
        cell.startColorIndex = cell.targetColorIndex;
        cell.targetColorIndex = _rng.nextInt(colorLen);
        cell.progress = widget.smooth ? 0.0 : 1.0;
      }
      changed = true;
    }

    if (widget.smooth) {
      final step = dt * 3.8;
      for (final cell in _cells) {
        if (cell.progress < 1.0) {
          cell.progress = (cell.progress + step).clamp(0.0, 1.0);
          changed = true;
        }
      }
    }

    if (changed && mounted) {
      setState(() {});
    }
  }

  TextPainter _getGlyphPainter(int charIndex, Color color) {
    if (_cachedFontSize != widget.fontSize || _cachedChars != widget.characters) {
      _clearPainterCache();
      _cachedFontSize = widget.fontSize;
      _cachedChars = widget.characters;
    }

    // Keep cache bounded so memory stays tiny
    if (_painterCache.length > 2400) {
      _clearPainterCache();
    }

    final key = Object.hash(charIndex, color.toARGB32());
    return _painterCache.putIfAbsent(key, () {
      final ch = widget.characters.isEmpty
          ? '0'
          : widget.characters[charIndex % widget.characters.length];
      return TextPainter(
        text: TextSpan(
          text: ch,
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: widget.fontSize,
            fontWeight: FontWeight.w600,
            color: color,
            height: 1.0,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final colors = widget.glitchColors.isEmpty
        ? const [Color(0xFF61DCA3)]
        : widget.glitchColors;

    return ColoredBox(
      color: widget.backgroundColor,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          if (!size.isEmpty &&
              ((size.width - _lastSize.width).abs() > 2.0 ||
                  (size.height - _lastSize.height).abs() > 2.0)) {
            _syncGrid(size);
          }

          return Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: CustomPaint(
                  painter: _LetterGlitchPainter(
                    cells: _cells,
                    cols: _cols,
                    rows: _rows,
                    cellWidth: _cellWidth,
                    cellHeight: _cellHeight,
                    colors: colors,
                    backgroundColor: widget.backgroundColor,
                    outerVignette: widget.outerVignette,
                    centerVignette: widget.centerVignette,
                    staticMode: reduceMotion,
                    painterLookup: _getGlyphPainter,
                  ),
                ),
              ),
              if (widget.child != null) widget.child!,
            ],
          );
        },
      ),
    );
  }
}

class _LetterGlitchPainter extends CustomPainter {
  const _LetterGlitchPainter({
    required this.cells,
    required this.cols,
    required this.rows,
    required this.cellWidth,
    required this.cellHeight,
    required this.colors,
    required this.backgroundColor,
    required this.outerVignette,
    required this.centerVignette,
    required this.staticMode,
    required this.painterLookup,
  });

  final List<_GlyphCell> cells;
  final int cols;
  final int rows;
  final double cellWidth;
  final double cellHeight;
  final List<Color> colors;
  final Color backgroundColor;
  final bool outerVignette;
  final bool centerVignette;
  final bool staticMode;
  final TextPainter Function(int charIndex, Color color) painterLookup;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || cells.isEmpty) return;

    final rect = Offset.zero & size;
    final len = colors.length;

    for (int i = 0; i < cells.length; i++) {
      final cell = cells[i];
      final col = i % cols;
      final row = i ~/ cols;
      final x = col * cellWidth;
      final y = row * cellHeight;
      if (x > size.width || y > size.height) continue;

      final startColor = colors[cell.startColorIndex % len];
      final targetColor = colors[cell.targetColorIndex % len];

      // Quantize transition to 8 steps for near-100% TextPainter cache hits
      final q = staticMode ? 1.0 : ((cell.progress * 8.0).round() / 8.0);
      final color = q >= 1.0
          ? targetColor
          : Color.lerp(startColor, targetColor, q)!;

      final tp = painterLookup(cell.charIndex, color);
      tp.paint(canvas, Offset(x, y));
    }

    if (outerVignette) {
      final outer = Paint()
        ..shader = RadialGradient(
          center: Alignment.center,
          radius: 0.9,
          colors: [
            Colors.transparent,
            backgroundColor.withValues(alpha: 0.55),
            backgroundColor.withValues(alpha: 0.96),
          ],
          stops: const [0.35, 0.78, 1.0],
        ).createShader(rect);
      canvas.drawRect(rect, outer);
    }

    if (centerVignette) {
      final center = Paint()
        ..shader = RadialGradient(
          center: Alignment.center,
          radius: 0.65,
          colors: [
            backgroundColor.withValues(alpha: 0.85),
            backgroundColor.withValues(alpha: 0.35),
            Colors.transparent,
          ],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(rect);
      canvas.drawRect(rect, center);
    }
  }

  @override
  bool shouldRepaint(_LetterGlitchPainter oldDelegate) => true;
}
