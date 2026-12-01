import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Tactile 3D animated desktop folder that opens on tap (or optional hover),
/// fanning out 3 floating paper cards that react subtly to cursor movement.
class FolderWidget extends StatefulWidget {
  const FolderWidget({
    super.key,
    this.color,
    this.size = 1.0,
    this.items = const [],
    this.openOnHover = false,
    this.initialOpen = false,
    this.label,
    this.onToggle,
  });

  /// Primary folder shell color. Defaults to theme primary.
  final Color? color;

  /// Scale multiplier (`1.0` renders a ~112x92 folder).
  final double size;

  /// Up to 3 custom widgets displayed on the floating paper cards inside.
  final List<Widget> items;

  /// When true, hovering automatically opens the folder.
  final bool openOnHover;

  /// Whether the folder starts opened.
  final bool initialOpen;

  /// Optional caption label rendered below the folder.
  final String? label;

  /// Called whenever the open state toggles.
  final ValueChanged<bool>? onToggle;

  @override
  State<FolderWidget> createState() => _FolderWidgetState();
}

class _FolderWidgetState extends State<FolderWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _openController;
  late bool _isOpen;
  bool _isHovered = false;
  Offset _pointerNorm = Offset.zero;

  @override
  void initState() {
    super.initState();
    _isOpen = widget.initialOpen;
    _openController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
      value: _isOpen ? 1.0 : 0.0,
    );
  }

  @override
  void dispose() {
    _openController.dispose();
    super.dispose();
  }

  void _setOpen(bool open) {
    if (_isOpen == open) return;
    _isOpen = open;
    final reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reducedMotion) {
      _openController.value = open ? 1.0 : 0.0;
    } else {
      if (open) {
        _openController.forward();
      } else {
        _openController.reverse();
      }
    }
    widget.onToggle?.call(open);
    setState(() {});
  }

  Color _darken(Color c, double amount) {
    final hsl = HSLColor.fromColor(c);
    return hsl
        .withLightness((hsl.lightness - amount).clamp(0.0, 1.0))
        .toColor();
  }

  Color _lighten(Color c, double amount) {
    final hsl = HSLColor.fromColor(c);
    return hsl
        .withLightness((hsl.lightness + amount).clamp(0.0, 1.0))
        .toColor();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final baseColor = widget.color ?? theme.primary;
    final backColor = _darken(baseColor, 0.14);
    final highlightColor = _lighten(baseColor, 0.08);

    final s = widget.size.clamp(0.5, 2.5);
    final folderW = 112.0 * s;
    final folderH = 84.0 * s;
    final stageW = folderW * 1.75;
    final stageH = folderH * 1.65;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) {
            setState(() => _isHovered = true);
            if (widget.openOnHover) _setOpen(true);
          },
          onHover: (event) {
            final nx = ((event.localPosition.dx / stageW) - 0.5) * 2.0;
            final ny = ((event.localPosition.dy / stageH) - 0.5) * 2.0;
            setState(() {
              _pointerNorm = Offset(nx.clamp(-1.0, 1.0), ny.clamp(-1.0, 1.0));
            });
          },
          onExit: (_) {
            setState(() {
              _isHovered = false;
              _pointerNorm = Offset.zero;
            });
            if (widget.openOnHover) _setOpen(false);
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _setOpen(!_isOpen),
            child: SizedBox(
              width: stageW,
              height: stageH,
              child: AnimatedBuilder(
                animation: _openController,
                builder: (context, _) {
                  final openT =
                      Curves.easeOutBack.transform(_openController.value);
                  final flapT =
                      Curves.easeOutCubic.transform(_openController.value);
                  final hoverLift = (_isHovered && !_isOpen) ? -4.0 * s : 0.0;

                  return Stack(
                    alignment: Alignment.bottomCenter,
                    clipBehavior: Clip.none,
                    children: [
                      // Soft ground shadow.
                      Positioned(
                        bottom: 4 * s,
                        child: Container(
                          width: folderW * (0.94 + openT * 0.12),
                          height: 14 * s,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black
                                    .withValues(alpha: theme.isDark ? 0.5 : 0.2),
                                blurRadius: 18 * s,
                                spreadRadius: 2 * s,
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Back plate + folder tab.
                      Positioned(
                        bottom: 12 * s - hoverLift,
                        child: SizedBox(
                          width: folderW,
                          height: folderH + 14 * s,
                          child: CustomPaint(
                            painter: _FolderBackPainter(
                              color: backColor,
                              scale: s,
                            ),
                          ),
                        ),
                      ),

                      // Three floating paper cards fanned out inside.
                      for (var i = 0; i < 3; i++)
                        _buildPaperCard(
                          index: i,
                          openT: openT,
                          folderW: folderW,
                          folderH: folderH,
                          scale: s,
                          hoverLift: hoverLift,
                          theme: theme,
                        ),

                      // Front 3D hinged cover flap.
                      Positioned(
                        bottom: 12 * s - hoverLift,
                        child: Transform(
                          alignment: Alignment.bottomCenter,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.0028)
                            ..multiply(
                              Matrix4.rotationX(
                                (flapT * 0.56) +
                                    (_isHovered && !_isOpen ? 0.12 : 0.0),
                              ),
                            ),
                          child: Container(
                            width: folderW,
                            height: folderH * 0.92,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [highlightColor, baseColor],
                              ),
                              borderRadius: BorderRadius.only(
                                topLeft: Radius.circular(6 * s),
                                topRight: Radius.circular(12 * s),
                                bottomLeft: Radius.circular(12 * s),
                                bottomRight: Radius.circular(12 * s),
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.24),
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.22),
                                  blurRadius: 12 * s,
                                  offset: Offset(0, 4 * s),
                                ),
                              ],
                            ),
                            child: Align(
                              alignment: Alignment.topLeft,
                              child: Container(
                                height: 2.5 * s,
                                margin: EdgeInsets.only(
                                  top: 8 * s,
                                  left: 12 * s,
                                  right: 26 * s,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.25),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        if (widget.label != null) ...[
          const SizedBox(height: 6),
          Text(
            widget.label!,
            style: TextStyle(
              color: theme.mutedForeground,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPaperCard({
    required int index,
    required double openT,
    required double folderW,
    required double folderH,
    required double scale,
    required double hoverLift,
    required BitsThemeData theme,
  }) {
    final paperW = folderW * (0.76 + index * 0.04);
    final paperH = folderH * (0.74 + index * 0.04);

    // Distinct fan targets for left, right, and center papers.
    final targetX = switch (index) {
      0 => -38.0 * scale,
      1 => 38.0 * scale,
      _ => 0.0,
    };
    final targetY = switch (index) {
      0 => -44.0 * scale,
      1 => -40.0 * scale,
      _ => -56.0 * scale,
    };
    final targetRotDeg = switch (index) {
      0 => -15.0,
      1 => 15.0,
      _ => 0.0,
    };

    // Subtle pointer parallax when folder is open.
    final parallaxFactor = (0.65 + index * 0.25) * openT;
    final magX = _pointerNorm.dx * 10.0 * scale * parallaxFactor;
    final magY = _pointerNorm.dy * 7.0 * scale * parallaxFactor;

    final dx = targetX * openT + magX;
    final dy = targetY * openT + magY;
    final rot = (targetRotDeg * openT + _pointerNorm.dx * 3.0 * openT) *
        math.pi /
        180.0;

    final paperColor = switch (index) {
      0 => const Color(0xFFE6E4F0),
      1 => const Color(0xFFF2F1F8),
      _ => Colors.white,
    };

    final customContent =
        index < widget.items.length ? widget.items[index] : null;

    return Positioned(
      bottom: 20 * scale - hoverLift,
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..multiply(Matrix4.translationValues(dx, dy, 0))
          ..multiply(Matrix4.rotationZ(rot)),
        child: Container(
          width: paperW,
          height: paperH,
          decoration: BoxDecoration(
            color: paperColor,
            borderRadius: BorderRadius.circular(9 * scale),
            border: Border.all(
              color: Colors.black.withValues(alpha: 0.08),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.16),
                blurRadius: 10 * scale,
                offset: Offset(0, 4 * scale),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(9 * scale),
            child: customContent ??
                Padding(
                  padding: EdgeInsets.all(8 * scale),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: paperW * 0.48,
                        height: 5 * scale,
                        decoration: BoxDecoration(
                          color: (widget.color ?? theme.primary)
                              .withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                      SizedBox(height: 5 * scale),
                      Container(
                        width: paperW * 0.72,
                        height: 4 * scale,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                      SizedBox(height: 4 * scale),
                      Container(
                        width: paperW * 0.56,
                        height: 4 * scale,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ],
                  ),
                ),
          ),
        ),
      ),
    );
  }
}

class _FolderBackPainter extends CustomPainter {
  _FolderBackPainter({required this.color, required this.scale});

  final Color color;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final tabW = size.width * 0.42;
    final tabH = 14.0 * scale;
    final r = 10.0 * scale;

    final path = Path()
      ..moveTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(tabW - r * 0.6, 0)
      ..quadraticBezierTo(tabW, 0, tabW + 6 * scale, tabH)
      ..lineTo(size.width - r, tabH)
      ..quadraticBezierTo(size.width, tabH, size.width, tabH + r)
      ..lineTo(size.width, size.height - r)
      ..quadraticBezierTo(
        size.width,
        size.height,
        size.width - r,
        size.height,
      )
      ..lineTo(r, size.height)
      ..quadraticBezierTo(0, size.height, 0, size.height - r)
      ..close();

    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_FolderBackPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.scale != scale;
}
