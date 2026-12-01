import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Trigger mode for starting the 2D gravity simulation in [FallingText].
enum FallingTextTrigger { auto, click, hover }

/// Interactive 2D physics text where words drop under gravity, bounce off walls
/// and each other, rotate, and respond to click impulses and drag flings.
/// Inspired by React Bits Falling Text.
class FallingText extends StatefulWidget {
  const FallingText(
    this.text, {
    super.key,
    this.highlightWords = const [],
    this.style,
    this.highlightStyle,
    this.trigger = FallingTextTrigger.auto,
    this.gravity = 980.0,
    this.restitution = 0.52,
    this.friction = 0.985,
    this.height = 280.0,
    this.backgroundColor,
    this.wordPadding = const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    this.wordSpacing = 8.0,
    this.lineSpacing = 8.0,
  });

  final String text;
  final List<String> highlightWords;
  final TextStyle? style;
  final TextStyle? highlightStyle;
  final FallingTextTrigger trigger;

  /// Downward gravitational acceleration in logical pixels per second squared.
  final double gravity;

  /// Bounce elasticity (`0.0` = no bounce, `0.95` = super bouncy).
  final double restitution;

  /// Per-frame velocity damping factor.
  final double friction;
  final double height;
  final Color? backgroundColor;
  final EdgeInsets wordPadding;
  final double wordSpacing;
  final double lineSpacing;

  @override
  State<FallingText> createState() => _FallingTextState();
}

class _WordBody {
  _WordBody({
    required this.word,
    required this.isHighlighted,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  final String word;
  final bool isHighlighted;
  double x;
  double y;
  double vx = 0.0;
  double vy = 0.0;
  double angle = 0.0;
  double angularVelocity = 0.0;
  final double width;
  final double height;

  double get halfW => width * 0.5;
  double get halfH => height * 0.5;
}

class _FallingTextState extends State<FallingText>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final math.Random _rng = math.Random();
  Duration _lastElapsed = Duration.zero;

  List<_WordBody> _bodies = [];
  double _lastLayoutWidth = -1.0;
  bool _started = false;
  int? _draggedIndex;
  Offset _dragOffset = Offset.zero;
  Offset _lastPointerPos = Offset.zero;
  Offset _pointerVelocity = Offset.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _started = widget.trigger == FallingTextTrigger.auto;
  }

  @override
  void didUpdateWidget(FallingText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text ||
        oldWidget.highlightWords != widget.highlightWords ||
        oldWidget.trigger != widget.trigger) {
      _ticker.stop();
      _bodies = [];
      _lastLayoutWidth = -1.0;
      _draggedIndex = null;
      _started = widget.trigger == FallingTextTrigger.auto;
    }
  }

  void _initBodiesIfNeeded(
    double containerWidth,
    TextStyle baseStyle,
    TextStyle hlStyle,
    TextDirection textDirection,
  ) {
    if (containerWidth <= 0) return;
    if (_bodies.isNotEmpty && (containerWidth - _lastLayoutWidth).abs() < 4.0) {
      return;
    }
    _lastLayoutWidth = containerWidth;

    final rawWords = widget.text
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (rawWords.isEmpty) {
      _bodies = [];
      return;
    }

    final hlSet = widget.highlightWords.map((w) => w.toLowerCase()).toSet();

    // Measure each word pill.
    final measured = <({String word, bool hl, double w, double h})>[];
    for (final word in rawWords) {
      final clean = word.replaceAll(RegExp(r'[^\w]'), '').toLowerCase();
      final isHl = hlSet.contains(word.toLowerCase()) || hlSet.contains(clean);
      final tp = TextPainter(
        text: TextSpan(text: word, style: isHl ? hlStyle : baseStyle),
        textDirection: textDirection,
      )..layout();
      measured.add((
        word: word,
        hl: isHl,
        w: tp.width + widget.wordPadding.horizontal,
        h: tp.height + widget.wordPadding.vertical,
      ));
    }

    // Wrap into centered rows near the top of the arena.
    final maxLineW = (containerWidth - 24.0).clamp(80.0, double.infinity);
    final rows = <List<({String word, bool hl, double w, double h})>>[];
    var currentRow = <({String word, bool hl, double w, double h})>[];
    double currentW = 0.0;

    for (final item in measured) {
      final addW = currentRow.isEmpty ? item.w : widget.wordSpacing + item.w;
      if (currentRow.isNotEmpty && currentW + addW > maxLineW) {
        rows.add(currentRow);
        currentRow = [item];
        currentW = item.w;
      } else {
        currentRow.add(item);
        currentW += addW;
      }
    }
    if (currentRow.isNotEmpty) {
      rows.add(currentRow);
    }

    final created = <_WordBody>[];
    double yCursor = 24.0;
    for (final row in rows) {
      double rowW = 0.0;
      double rowH = 0.0;
      for (int i = 0; i < row.length; i++) {
        rowW += row[i].w + (i > 0 ? widget.wordSpacing : 0.0);
        if (row[i].h > rowH) rowH = row[i].h;
      }
      double xCursor = (containerWidth - rowW) * 0.5;
      for (final item in row) {
        created.add(
          _WordBody(
            word: item.word,
            isHighlighted: item.hl,
            x: xCursor + item.w * 0.5,
            y: yCursor + rowH * 0.5,
            width: item.w,
            height: item.h,
          ),
        );
        xCursor += item.w + widget.wordSpacing;
      }
      yCursor += rowH + widget.lineSpacing;
    }

    _bodies = created;
    if (_started) {
      _kickOffSimulation();
    }
  }

  void _kickOffSimulation() {
    for (final b in _bodies) {
      b.vx = (_rng.nextDouble() - 0.5) * 90.0;
      b.vy = (_rng.nextDouble() - 0.3) * 40.0;
      b.angularVelocity = (_rng.nextDouble() - 0.5) * 2.2;
    }
    if (!_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    }
  }

  void _triggerFall() {
    if (_started) return;
    _started = true;
    _kickOffSimulation();
    setState(() {});
  }

  void _applyRadialImpulse(Offset origin) {
    const radius = 190.0;
    for (final b in _bodies) {
      final dx = b.x - origin.dx;
      final dy = b.y - origin.dy;
      final dist = math.sqrt(dx * dx + dy * dy).clamp(12.0, 9999.0);
      if (dist < radius) {
        final strength = (1.0 - dist / radius) * 520.0;
        b.vx += (dx / dist) * strength;
        b.vy += ((dy / dist) * strength) - 260.0;
        b.angularVelocity += (_rng.nextDouble() - 0.5) * 6.0;
      }
    }
  }

  int? _hitTestBody(Offset pos) {
    for (int i = _bodies.length - 1; i >= 0; i--) {
      final b = _bodies[i];
      final dx = pos.dx - b.x;
      final dy = pos.dy - b.y;
      final cosA = math.cos(-b.angle);
      final sinA = math.sin(-b.angle);
      final localX = dx * cosA - dy * sinA;
      final localY = dx * sinA + dy * cosA;
      if (localX.abs() <= b.halfW + 4.0 && localY.abs() <= b.halfH + 4.0) {
        return i;
      }
    }
    return null;
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 0.016
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.001, 0.033);
    _lastElapsed = elapsed;

    final w = _lastLayoutWidth;
    final h = widget.height;
    if (w <= 0 || h <= 0 || _bodies.isEmpty) return;

    final bounce = widget.restitution.clamp(0.0, 0.95);
    final damp = widget.friction.clamp(0.9, 0.999);

    for (int i = 0; i < _bodies.length; i++) {
      final b = _bodies[i];
      if (i == _draggedIndex) continue;

      b.vy += widget.gravity * dt;
      b.x += b.vx * dt;
      b.y += b.vy * dt;
      b.angle += b.angularVelocity * dt;

      b.vx *= damp;
      b.angularVelocity *= 0.975;

      // Approximate rotated bounding half-extents.
      final cosA = math.cos(b.angle).abs();
      final sinA = math.sin(b.angle).abs();
      final effHalfW = b.halfW * cosA + b.halfH * sinA;
      final effHalfH = b.halfW * sinA + b.halfH * cosA;

      // Floor collision
      if (b.y + effHalfH > h) {
        b.y = h - effHalfH;
        if (b.vy.abs() > 35.0) {
          b.vy = -b.vy * bounce;
          b.angularVelocity += (b.vx * 0.008) * (1.0 - bounce);
        } else {
          b.vy = 0.0;
        }
        b.vx *= 0.86;
        // Settle angle gently toward nearest horizontal orientation on floor.
        final nearestFlat = (b.angle / math.pi).round() * math.pi;
        b.angle += (nearestFlat - b.angle) * (dt * 4.5).clamp(0.0, 1.0);
        b.angularVelocity *= 0.82;
      }

      // Ceiling collision
      if (b.y - effHalfH < 0.0) {
        b.y = effHalfH;
        if (b.vy < 0) b.vy = -b.vy * bounce;
      }

      // Left / right walls
      if (b.x - effHalfW < 0.0) {
        b.x = effHalfW;
        if (b.vx < 0) {
          b.vx = -b.vx * bounce;
          b.angularVelocity += (b.vy * 0.005);
        }
      } else if (b.x + effHalfW > w) {
        b.x = w - effHalfW;
        if (b.vx > 0) {
          b.vx = -b.vx * bounce;
          b.angularVelocity -= (b.vy * 0.005);
        }
      }
    }

    // Pairwise AABB impulse resolution so words stack and bounce off one another.
    for (int i = 0; i < _bodies.length; i++) {
      for (int j = i + 1; j < _bodies.length; j++) {
        final a = _bodies[i];
        final b = _bodies[j];
        final dx = b.x - a.x;
        final dy = b.y - a.y;
        final overlapX = (a.halfW + b.halfW) * 0.92 - dx.abs();
        final overlapY = (a.halfH + b.halfH) * 0.92 - dy.abs();

        if (overlapX > 0 && overlapY > 0) {
          final aPinned = i == _draggedIndex;
          final bPinned = j == _draggedIndex;
          final splitA = aPinned ? 0.0 : (bPinned ? 1.0 : 0.5);
          final splitB = bPinned ? 0.0 : (aPinned ? 1.0 : 0.5);

          if (overlapX < overlapY) {
            final sign = dx >= 0 ? 1.0 : -1.0;
            a.x -= sign * overlapX * splitA;
            b.x += sign * overlapX * splitB;

            final relVx = b.vx - a.vx;
            if (relVx * sign < 0) {
              final imp = -(1.0 + bounce * 0.65) * relVx * 0.5;
              if (!aPinned) a.vx -= imp;
              if (!bPinned) b.vx += imp;
            }
          } else {
            final sign = dy >= 0 ? 1.0 : -1.0;
            a.y -= sign * overlapY * splitA;
            b.y += sign * overlapY * splitB;

            final relVy = b.vy - a.vy;
            if (relVy * sign < 0) {
              final imp = -(1.0 + bounce * 0.5) * relVy * 0.5;
              if (!aPinned) a.vy -= imp;
              if (!bPinned) b.vy += imp;
              final spin = (dx * 0.012).clamp(-1.8, 1.8);
              if (!aPinned) a.angularVelocity -= spin * 0.12;
              if (!bPinned) b.angularVelocity += spin * 0.12;
            }
          }
        }
      }
    }

    setState(() {});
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
    final baseStyle = widget.style ??
        TextStyle(
          color: theme.foreground,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        );
    final hlStyle = widget.highlightStyle ??
        baseStyle.copyWith(color: theme.primary, fontWeight: FontWeight.w800);

    if (reduceMotion) {
      return Container(
        width: double.infinity,
        constraints: BoxConstraints(minHeight: widget.height),
        color: widget.backgroundColor ?? Colors.transparent,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(16),
        child: Text(
          widget.text,
          style: baseStyle,
          textAlign: TextAlign.center,
        ),
      );
    }

    final textDirection = Directionality.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth ? constraints.maxWidth : 480.0;
        _initBodiesIfNeeded(width, baseStyle, hlStyle, textDirection);

        return MouseRegion(
          cursor: _draggedIndex != null
              ? SystemMouseCursors.grabbing
              : SystemMouseCursors.grab,
          onEnter: (_) {
            if (widget.trigger == FallingTextTrigger.hover) {
              _triggerFall();
            }
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) {
              if (!_started) {
                _triggerFall();
              } else {
                _applyRadialImpulse(details.localPosition);
              }
            },
            onPanStart: (details) {
              if (!_started) {
                _triggerFall();
              }
              final hit = _hitTestBody(details.localPosition);
              if (hit != null) {
                _draggedIndex = hit;
                final b = _bodies[hit];
                _dragOffset = Offset(
                  b.x - details.localPosition.dx,
                  b.y - details.localPosition.dy,
                );
                b.vx = 0;
                b.vy = 0;
                b.angularVelocity = 0;
                _lastPointerPos = details.localPosition;
                _pointerVelocity = Offset.zero;
              }
            },
            onPanUpdate: (details) {
              if (_draggedIndex != null && _draggedIndex! < _bodies.length) {
                final b = _bodies[_draggedIndex!];
                final delta = details.localPosition - _lastPointerPos;
                _pointerVelocity = delta * 55.0;
                _lastPointerPos = details.localPosition;
                b.x = (details.localPosition.dx + _dragOffset.dx)
                    .clamp(b.halfW, width - b.halfW);
                b.y = (details.localPosition.dy + _dragOffset.dy)
                    .clamp(b.halfH, widget.height - b.halfH);
                setState(() {});
              }
            },
            onPanEnd: (details) {
              if (_draggedIndex != null && _draggedIndex! < _bodies.length) {
                final b = _bodies[_draggedIndex!];
                final v = details.velocity.pixelsPerSecond;
                final vx = v.dx.abs() > 10 ? v.dx : _pointerVelocity.dx;
                final vy = v.dy.abs() > 10 ? v.dy : _pointerVelocity.dy;
                b.vx = vx.clamp(-1100.0, 1100.0);
                b.vy = vy.clamp(-1100.0, 1100.0);
                b.angularVelocity = (b.vx * 0.006).clamp(-6.0, 6.0);
                _draggedIndex = null;
              }
            },
            onPanCancel: () {
              _draggedIndex = null;
            },
            child: ClipRect(
              child: Container(
                width: width,
                height: widget.height,
                color: widget.backgroundColor ?? Colors.transparent,
                child: Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    for (int i = 0; i < _bodies.length; i++)
                      _buildWordWidget(_bodies[i], baseStyle, hlStyle, theme),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildWordWidget(
    _WordBody b,
    TextStyle baseStyle,
    TextStyle hlStyle,
    BitsThemeData theme,
  ) {
    return Positioned(
      left: b.x - b.halfW,
      top: b.y - b.halfH,
      width: b.width,
      height: b.height,
      child: Transform.rotate(
        angle: b.angle,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: b.isHighlighted
                ? theme.primary.withValues(alpha: 0.16)
                : theme.surfaceElevated.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: b.isHighlighted
                  ? theme.primary.withValues(alpha: 0.55)
                  : theme.border.withValues(alpha: 0.75),
            ),
          ),
          child: Text(
            b.word,
            style: b.isHighlighted ? hlStyle : baseStyle,
            softWrap: false,
            overflow: TextOverflow.visible,
          ),
        ),
      ),
    );
  }
}
