import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Item descriptor for a single row inside [FlowingMenu].
@immutable
class FlowingMenuItem {
  const FlowingMenuItem({
    required this.text,
    this.subtitle,
    this.accentColor,
    this.icon,
    this.badge,
    this.onTap,
  });

  final String text;
  final String? subtitle;
  final Color? accentColor;
  final IconData? icon;
  final Widget? badge;
  final VoidCallback? onTap;
}

/// Full-width interactive menu rows where hovering slides in an infinite
/// scrolling marquee ribbon from the exact edge (top or bottom) the cursor
/// entered, and slides it back out toward the exit edge.
class FlowingMenu extends StatelessWidget {
  const FlowingMenu({
    super.key,
    required this.items,
    this.rowHeight = 76,
    this.marqueeSpeed = 72,
    this.marqueeBackgroundColor,
    this.marqueeTextColor,
    this.textColor,
    this.borderColor,
    this.textStyle,
    this.onItemTap,
  });

  /// Menu rows displayed vertically.
  final List<FlowingMenuItem> items;

  /// Height of each interactive menu row.
  final double rowHeight;

  /// Horizontal marquee speed in logical pixels per second.
  final double marqueeSpeed;

  /// Background color of the sliding marquee ribbon.
  final Color? marqueeBackgroundColor;

  /// Text color inside the marquee ribbon.
  final Color? marqueeTextColor;

  /// Resting row label text color.
  final Color? textColor;

  /// Hairline divider color between rows.
  final Color? borderColor;

  /// Optional label text style override.
  final TextStyle? textStyle;

  /// Global tap callback receiving the row index.
  final ValueChanged<int>? onItemTap;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final divider = borderColor ?? theme.border;
    final baseTextColor = textColor ?? theme.foreground;
    final ribbonBg = marqueeBackgroundColor ??
        (theme.isDark ? Colors.white : theme.foreground);
    final ribbonFg = marqueeTextColor ??
        (theme.isDark ? const Color(0xFF0A0614) : theme.background);

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: divider, width: 1),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < items.length; i++)
            _FlowingMenuRow(
              item: items[i],
              height: rowHeight,
              marqueeSpeed: marqueeSpeed,
              dividerColor: divider,
              baseTextColor: baseTextColor,
              ribbonBg: ribbonBg,
              ribbonFg: ribbonFg,
              textStyle: textStyle,
              onTap: () {
                items[i].onTap?.call();
                onItemTap?.call(i);
              },
            ),
        ],
      ),
    );
  }
}

class _FlowingMenuRow extends StatefulWidget {
  const _FlowingMenuRow({
    required this.item,
    required this.height,
    required this.marqueeSpeed,
    required this.dividerColor,
    required this.baseTextColor,
    required this.ribbonBg,
    required this.ribbonFg,
    required this.textStyle,
    required this.onTap,
  });

  final FlowingMenuItem item;
  final double height;
  final double marqueeSpeed;
  final Color dividerColor;
  final Color baseTextColor;
  final Color ribbonBg;
  final Color ribbonFg;
  final TextStyle? textStyle;
  final VoidCallback onTap;

  @override
  State<_FlowingMenuRow> createState() => _FlowingMenuRowState();
}

class _FlowingMenuRowState extends State<_FlowingMenuRow>
    with TickerProviderStateMixin {
  late final AnimationController _slideController;
  late final Ticker _marqueeTicker;

  // -1.0 = top edge, +1.0 = bottom edge
  double _edgeSign = -1.0;
  bool _isHovered = false;
  double _marqueeOffset = 0.0;
  Duration _lastTick = Duration.zero;

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
    _marqueeTicker = createTicker(_onMarqueeTick);
  }

  @override
  void dispose() {
    _slideController.dispose();
    _marqueeTicker.dispose();
    super.dispose();
  }

  void _onMarqueeTick(Duration elapsed) {
    final dt = _lastTick == Duration.zero
        ? 1 / 60
        : ((elapsed - _lastTick).inMicroseconds / 1000000.0)
            .clamp(0.001, 0.05);
    _lastTick = elapsed;

    if (!mounted) return;
    setState(() {
      _marqueeOffset += widget.marqueeSpeed * dt;
    });
  }

  void _handleEnter(PointerEvent event) {
    final fromTop = event.localPosition.dy < widget.height * 0.5;
    final reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    setState(() {
      _isHovered = true;
      _edgeSign = fromTop ? -1.0 : 1.0;
    });

    if (reducedMotion) {
      _slideController.value = 1.0;
    } else {
      _slideController.forward();
      if (!_marqueeTicker.isActive) {
        _lastTick = Duration.zero;
        _marqueeTicker.start();
      }
    }
  }

  void _handleExit(PointerEvent event) {
    final toTop = event.localPosition.dy < widget.height * 0.5;
    final reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    setState(() {
      _isHovered = false;
      _edgeSign = toTop ? -1.0 : 1.0;
    });

    if (reducedMotion) {
      _slideController.value = 0.0;
      _marqueeTicker.stop();
    } else {
      _slideController.reverse().whenComplete(() {
        if (!_isHovered && mounted) {
          _marqueeTicker.stop();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final accent = widget.item.accentColor ?? theme.primary;
    final labelStyle = widget.textStyle ??
        TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: widget.baseTextColor,
        );

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: _handleEnter,
      onExit: _handleExit,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          height: widget.height,
          width: double.infinity,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: widget.dividerColor, width: 1),
            ),
          ),
          child: ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Resting menu label.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    children: [
                      if (widget.item.icon != null) ...[
                        Icon(
                          widget.item.icon,
                          size: 20,
                          color: widget.baseTextColor.withValues(alpha: 0.7),
                        ),
                        const SizedBox(width: 14),
                      ],
                      Expanded(
                        child: Text(
                          widget.item.text.toUpperCase(),
                          style: labelStyle.copyWith(color: widget.baseTextColor),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (widget.item.subtitle != null)
                        Text(
                          widget.item.subtitle!,
                          style: TextStyle(
                            color: theme.mutedForeground,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                    ],
                  ),
                ),

                // Edge-aware sliding marquee ribbon overlay.
                AnimatedBuilder(
                  animation: _slideController,
                  builder: (context, child) {
                    if (_slideController.value <= 0.001) {
                      return const SizedBox.shrink();
                    }
                    final t = Curves.easeOutExpo.transform(_slideController.value);
                    final offsetY = _edgeSign * (1.0 - t) * widget.height;
                    return Transform.translate(
                      offset: Offset(0, offsetY),
                      child: child,
                    );
                  },
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: widget.ribbonBg),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        const segmentWidth = 260.0;
                        final wrappedShift = _marqueeOffset % segmentWidth;
                        final repeatCount =
                            (constraints.maxWidth / segmentWidth).ceil() + 2;

                        return ClipRect(
                          child: OverflowBox(
                            alignment: Alignment.centerLeft,
                            maxWidth: double.infinity,
                            child: Transform.translate(
                              offset: Offset(-wrappedShift, 0),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  for (var i = 0; i < repeatCount; i++)
                                    SizedBox(
                                      width: segmentWidth,
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceEvenly,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              widget.item.text.toUpperCase(),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: labelStyle.copyWith(
                                                color: widget.ribbonFg,
                                              ),
                                            ),
                                          ),
                                          widget.item.badge ??
                                              Container(
                                                width: 44,
                                                height: 24,
                                                alignment: Alignment.center,
                                                decoration: BoxDecoration(
                                                  gradient: LinearGradient(
                                                    colors: [
                                                      accent,
                                                      theme.accent,
                                                    ],
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(999),
                                                ),
                                                child: Icon(
                                                  widget.item.icon ??
                                                      Icons.north_east_rounded,
                                                  size: 14,
                                                  color: Colors.white,
                                                ),
                                              ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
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
