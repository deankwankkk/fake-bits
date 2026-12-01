import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Item descriptor for [GooeyNav].
@immutable
class GooeyNavItem {
  const GooeyNavItem({
    required this.label,
    this.icon,
  });

  final String label;
  final IconData? icon;
}

class _GooeyParticle {
  _GooeyParticle({
    required this.origin,
    required this.startOffset,
    required this.endOffset,
    required this.radius,
    required this.color,
    required this.duration,
  });

  final Offset origin;
  final Offset startOffset;
  final Offset endOffset;
  final double radius;
  final Color color;
  final double duration;
  double age = 0;

  double get progress => (age / duration).clamp(0.0, 1.0);
  bool get isDead => age >= duration;
}

/// Navigation bar with a liquid active pill and celebratory glowing particle
/// bursts when switching tabs (inspired by React Bits Gooey Nav).
class GooeyNav extends StatefulWidget {
  const GooeyNav({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.particleCount = 15,
    this.colors,
    this.animationDuration = const Duration(milliseconds: 520),
    this.pillColor,
    this.activeTextColor,
    this.inactiveTextColor,
    this.backgroundColor,
    this.borderRadius,
    this.padding = const EdgeInsets.all(6),
  });

  /// Navigation tab items.
  final List<GooeyNavItem> items;

  /// Currently active tab index.
  final int selectedIndex;

  /// Invoked when a tab is clicked.
  final ValueChanged<int> onSelected;

  /// Number of celebratory gooey particles emitted per tab transition.
  final int particleCount;

  /// Color palette for burst particles. Defaults to theme primary/accent hues.
  final List<Color>? colors;

  /// Duration of the liquid pill slide.
  final Duration animationDuration;

  /// Background fill color of the active liquid pill.
  final Color? pillColor;

  /// Text/icon color for the selected tab.
  final Color? activeTextColor;

  /// Text/icon color for unselected tabs.
  final Color? inactiveTextColor;

  /// Outer nav container background.
  final Color? backgroundColor;

  /// Corner radius of the outer track and pill.
  final BorderRadius? borderRadius;

  /// Inner track padding.
  final EdgeInsetsGeometry padding;

  @override
  State<GooeyNav> createState() => _GooeyNavState();
}

class _GooeyNavState extends State<GooeyNav> with TickerProviderStateMixin {
  late final AnimationController _pillController;
  late final Ticker _particleTicker;
  final GlobalKey _stackKey = GlobalKey();
  late List<GlobalKey> _itemKeys;

  Rect? _fromRect;
  Rect? _toRect;
  Rect? _currentRect;
  final List<_GooeyParticle> _particles = [];
  Duration _lastParticleTick = Duration.zero;
  int _hoveredIndex = -1;
  final math.Random _rng = math.Random();

  @override
  void initState() {
    super.initState();
    _itemKeys = List.generate(widget.items.length, (_) => GlobalKey());
    _pillController = AnimationController(
      vsync: this,
      duration: widget.animationDuration,
    )..addListener(_onPillTick);
    _particleTicker = createTicker(_onParticleTick);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncPillRect(animate: false, emitParticles: false);
    });
  }

  @override
  void didUpdateWidget(GooeyNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length) {
      _itemKeys = List.generate(widget.items.length, (_) => GlobalKey());
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _syncPillRect(animate: false, emitParticles: false);
      });
    } else if (oldWidget.selectedIndex != widget.selectedIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _syncPillRect(animate: true, emitParticles: true);
      });
    }
    if (oldWidget.animationDuration != widget.animationDuration) {
      _pillController.duration = widget.animationDuration;
    }
  }

  @override
  void dispose() {
    _pillController.dispose();
    _particleTicker.dispose();
    super.dispose();
  }

  Rect? _measureItem(int index) {
    if (index < 0 || index >= _itemKeys.length) return null;
    final stackBox =
        _stackKey.currentContext?.findRenderObject() as RenderBox?;
    final itemBox =
        _itemKeys[index].currentContext?.findRenderObject() as RenderBox?;
    if (stackBox == null || itemBox == null || !itemBox.hasSize) return null;
    final topLeft = itemBox.localToGlobal(Offset.zero, ancestor: stackBox);
    return topLeft & itemBox.size;
  }

  void _syncPillRect({required bool animate, required bool emitParticles}) {
    if (!mounted) return;
    final target = _measureItem(widget.selectedIndex);
    if (target == null) return;

    final reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!animate || _currentRect == null || reducedMotion) {
      setState(() {
        _fromRect = target;
        _toRect = target;
        _currentRect = target;
      });
      return;
    }

    _fromRect = _currentRect;
    _toRect = target;
    _pillController.forward(from: 0);

    if (emitParticles && widget.particleCount > 0) {
      _spawnParticles(target);
    }
  }

  void _onPillTick() {
    if (_fromRect == null || _toRect == null || !mounted) return;
    final t = Curves.easeOutBack.transform(_pillController.value);
    // Subtle liquid stretch at midpoint of travel.
    final stretch = math.sin(_pillController.value * math.pi) * 0.14;
    final lerped = Rect.lerp(_fromRect, _toRect, t)!;
    final extraW = lerped.width * stretch;
    final shrinkH = lerped.height * (stretch * 0.35);

    setState(() {
      _currentRect = Rect.fromCenter(
        center: lerped.center,
        width: lerped.width + extraW,
        height: math.max(24, lerped.height - shrinkH),
      );
    });
  }

  void _spawnParticles(Rect targetRect) {
    final theme = BitsTheme.of(context);
    final palette = (widget.colors != null && widget.colors!.isNotEmpty)
        ? widget.colors!
        : <Color>[
            theme.primary,
            theme.accent,
            Colors.white,
            const Color(0xFFF472B6),
          ];

    final center = targetRect.center;
    final count = widget.particleCount;
    for (var i = 0; i < count; i++) {
      final baseAngle = (2 * math.pi * i) / count;
      final angle = baseAngle + (_rng.nextDouble() - 0.5) * 0.45;
      final startDist = 12.0 + _rng.nextDouble() * 16.0;
      final endDist = 34.0 + _rng.nextDouble() * 34.0;
      final rx = math.cos(angle);
      final ry = math.sin(angle);
      final start = Offset(
        rx * (targetRect.width * 0.32 + startDist * 0.3),
        ry * (targetRect.height * 0.35 + startDist * 0.3),
      );
      final end = Offset(
        rx * (targetRect.width * 0.45 + endDist),
        ry * (targetRect.height * 0.45 + endDist * 0.72),
      );

      _particles.add(
        _GooeyParticle(
          origin: center,
          startOffset: start,
          endOffset: end,
          radius: 3.0 + _rng.nextDouble() * 4.5,
          color: palette[_rng.nextInt(palette.length)],
          duration: 0.48 + _rng.nextDouble() * 0.36,
        ),
      );
    }

    if (!_particleTicker.isActive) {
      _lastParticleTick = Duration.zero;
      _particleTicker.start();
    }
  }

  void _onParticleTick(Duration elapsed) {
    final dt = _lastParticleTick == Duration.zero
        ? 1 / 60
        : ((elapsed - _lastParticleTick).inMicroseconds / 1000000.0)
            .clamp(0.001, 0.05);
    _lastParticleTick = elapsed;

    for (final p in _particles) {
      p.age += dt;
    }
    _particles.removeWhere((p) => p.isDead);

    if (_particles.isEmpty) {
      _particleTicker.stop();
    }

    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final radius = widget.borderRadius ?? BorderRadius.circular(999);
    final pillColor = widget.pillColor ??
        (theme.isDark ? Colors.white : theme.primary);
    final activeText = widget.activeTextColor ??
        (theme.isDark ? const Color(0xFF0A0614) : Colors.white);
    final inactiveText = widget.inactiveTextColor ?? theme.foreground;
    final bg = widget.backgroundColor ?? theme.surface;

    return Container(
      padding: widget.padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius,
        border: Border.all(color: theme.border, width: 1),
        boxShadow: theme.floatingShadow,
      ),
      child: Stack(
        key: _stackKey,
        clipBehavior: Clip.none,
        children: [
          // Celebratory glowing gooey particle burst layer.
          if (_particles.isNotEmpty)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _GooeyParticlePainter(particles: _particles),
                ),
              ),
            ),

          // Sliding liquid pill behind active tab.
          if (_currentRect != null)
            Positioned(
              left: _currentRect!.left,
              top: _currentRect!.top,
              width: _currentRect!.width,
              height: _currentRect!.height,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: pillColor,
                    borderRadius: radius,
                    boxShadow: [
                      BoxShadow(
                        color: pillColor.withValues(alpha: 0.35),
                        blurRadius: 18,
                        spreadRadius: -2,
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Interactive tab row.
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < widget.items.length; i++)
                _buildTab(
                  index: i,
                  item: widget.items[i],
                  isSelected: i == widget.selectedIndex,
                  isHovered: i == _hoveredIndex,
                  activeText: activeText,
                  inactiveText: inactiveText,
                  radius: radius,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTab({
    required int index,
    required GooeyNavItem item,
    required bool isSelected,
    required bool isHovered,
    required Color activeText,
    required Color inactiveText,
    required BorderRadius radius,
  }) {
    final textColor = isSelected
        ? activeText
        : inactiveText.withValues(alpha: isHovered ? 1.0 : 0.78);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hoveredIndex = index),
      onExit: (_) {
        if (_hoveredIndex == index) {
          setState(() => _hoveredIndex = -1);
        }
      },
      child: GestureDetector(
        key: _itemKeys[index],
        behavior: HitTestBehavior.opaque,
        onTap: () => widget.onSelected(index),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 220),
            style: TextStyle(
              color: textColor,
              fontSize: 14,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              letterSpacing: 0.15,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (item.icon != null) ...[
                  Icon(item.icon, size: 16, color: textColor),
                  const SizedBox(width: 7),
                ],
                Text(item.label),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GooeyParticlePainter extends CustomPainter {
  _GooeyParticlePainter({required this.particles});

  final List<_GooeyParticle> particles;

  @override
  void paint(Canvas canvas, Size size) {
    final glowPaint = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    final corePaint = Paint();

    for (final p in particles) {
      final t = p.progress;
      final moveT = Curves.easeOutCubic.transform(t);
      final scale = t < 0.25
          ? Curves.easeOut.transform(t / 0.25)
          : (1.0 - Curves.easeIn.transform((t - 0.25) / 0.75));
      final opacity = (1.0 - Curves.easeInQuad.transform(t)).clamp(0.0, 1.0);
      final pos = p.origin + Offset.lerp(p.startOffset, p.endOffset, moveT)!;
      final r = p.radius * scale;
      if (r <= 0.2) continue;

      glowPaint.color = p.color.withValues(alpha: opacity * 0.55);
      canvas.drawCircle(pos, r * 1.85, glowPaint);

      corePaint.color = p.color.withValues(alpha: opacity);
      canvas.drawCircle(pos, r, corePaint);
    }
  }

  @override
  bool shouldRepaint(_GooeyParticlePainter oldDelegate) => true;
}
