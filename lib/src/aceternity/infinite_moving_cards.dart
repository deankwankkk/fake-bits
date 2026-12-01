import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Seamless infinite horizontal marquee inspired by Aceternity UI's
/// Infinite Moving Cards.
///
/// Continuously scrolls [items] horizontally with configurable [speed],
/// [reverse] direction, smooth [pauseOnHover] deceleration, and a `ShaderMask`
/// alpha edge fade on both sides.
class InfiniteMovingCards extends StatefulWidget {
  const InfiniteMovingCards({
    super.key,
    required this.items,
    this.speed = 48.0,
    this.reverse = false,
    this.pauseOnHover = true,
    this.gap = 16.0,
    this.edgeFadeWidth = 64.0,
    this.height,
    this.verticalPadding = 8.0,
  });

  /// Widgets scrolled endlessly along the horizontal track.
  final List<Widget> items;

  /// Scroll velocity in logical pixels per second.
  final double speed;

  /// When true, scrolls left-to-right instead of right-to-left.
  final bool reverse;

  /// Whether hovering pauses scrolling smoothly.
  final bool pauseOnHover;

  /// Horizontal gap in logical pixels between consecutive cards.
  final double gap;

  /// Width in logical pixels of the linear alpha fade on the left and right edges.
  final double edgeFadeWidth;

  /// Optional explicit height constraint.
  final double? height;

  /// Vertical padding around the card strip so shadows aren't clipped.
  final double verticalPadding;

  @override
  State<InfiniteMovingCards> createState() => _InfiniteMovingCardsState();
}

class _InfiniteMovingCardsState extends State<InfiniteMovingCards>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final GlobalKey _stripKey = GlobalKey();
  Duration _lastElapsed = Duration.zero;

  double _cycleWidth = 0.0;
  double _scrollOffset = 0.0;
  double _speedFactor = 1.0;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureStrip());
  }

  @override
  void didUpdateWidget(InfiniteMovingCards oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length ||
        oldWidget.gap != widget.gap ||
        oldWidget.items != widget.items) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _measureStrip());
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _measureStrip() {
    if (!mounted) return;
    final box = _stripKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize && box.size.width > 0) {
      final measured = box.size.width;
      if ((measured - _cycleWidth).abs() > 0.5) {
        setState(() {
          _cycleWidth = measured;
          if (_cycleWidth > 0) {
            _scrollOffset = _scrollOffset % _cycleWidth;
          }
        });
      }
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 1 / 60
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastElapsed = elapsed;

    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final targetFactor =
        (disableAnimations || (_isHovered && widget.pauseOnHover)) ? 0.0 : 1.0;

    // Smooth deceleration/acceleration when pausing on hover.
    final alpha = 1.0 - math.exp(-10.0 * dt);
    _speedFactor += (targetFactor - _speedFactor) * alpha;
    if ((_speedFactor - targetFactor).abs() < 0.001) {
      _speedFactor = targetFactor;
    }

    if (_cycleWidth <= 0) {
      _measureStrip();
      return;
    }

    final delta = widget.speed.abs() * _speedFactor * dt;
    if (delta > 0.0001) {
      setState(() {
        _scrollOffset = (_scrollOffset + delta) % _cycleWidth;
      });
    }
  }

  Widget _buildSingleCycle({Key? key}) {
    return Row(
      key: key,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final item in widget.items)
          Padding(
            padding: EdgeInsets.only(right: widget.gap),
            child: item,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();

    return MouseRegion(
      onEnter: (_) => _isHovered = true,
      onExit: (_) => _isHovered = false,
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final viewportWidth = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : 800.0;
            final copies = _cycleWidth > 0
                ? (viewportWidth / _cycleWidth).ceil() + 2
                : 2;

            final translateX = _cycleWidth > 0
                ? (widget.reverse
                    ? -_cycleWidth + _scrollOffset
                    : -_scrollOffset)
                : 0.0;

            Widget track = Padding(
              padding: EdgeInsets.symmetric(vertical: widget.verticalPadding),
              child: ClipRect(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const NeverScrollableScrollPhysics(),
                  child: Transform.translate(
                    offset: Offset(translateX, 0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildSingleCycle(key: _stripKey),
                        for (var i = 1; i < copies; i++) _buildSingleCycle(),
                      ],
                    ),
                  ),
                ),
              ),
            );

            if (widget.edgeFadeWidth > 0 && viewportWidth > 0) {
              final fadeFraction =
                  (widget.edgeFadeWidth / viewportWidth).clamp(0.0, 0.45);
              track = ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (bounds) {
                  return LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: const [
                      Colors.transparent,
                      Colors.white,
                      Colors.white,
                      Colors.transparent,
                    ],
                    stops: [
                      0.0,
                      fadeFraction,
                      1.0 - fadeFraction,
                      1.0,
                    ],
                  ).createShader(bounds);
                },
                child: track,
              );
            }

            return track;
          },
        ),
      ),
    );
  }
}
