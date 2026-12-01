import 'dart:math' as math;

import 'package:fake_bits/fake_bits.dart';
import 'package:flutter/material.dart';

import '../demos/demo_entry.dart';
import '../theme/site_palette.dart';

/// Renders an immediately recognizable visual preview thumbnail for any
/// [DemoSpec] inside the Components Catalog grid.
///
/// - For overlay-trigger demos (Dialog, Sheet, Popover, Command Palette) and
///   mouse-triggered cursor demos that otherwise look empty at rest, renders a
///   crisp bespoke miniature preview synced to the active theme & preset.
/// - For all other 140+ components (3D cards, shaders, text effects, AI,
///   canvas, workflows, micro-physics, icons, foundation & widgets), renders
///   the **actual live widget** scaled cleanly inside a focus-isolated,
///   pointer-isolated, repaint-bounded miniature stage.
class CatalogVisualPreview extends StatelessWidget {
  const CatalogVisualPreview({
    super.key,
    required this.demo,
    required this.palette,
  });

  final DemoSpec demo;
  final SiteAccentPalette palette;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final custom = _buildBespokeThumbnail(demo.id, theme, palette);
    if (custom != null) {
      return RepaintBoundary(
        child: ExcludeSemantics(
          child: IgnorePointer(child: custom),
        ),
      );
    }

    final useDark = demo.darkStage || theme.isDark;
    final stageBg = demo.darkStage
        ? const Color(0xFF07080D)
        : (theme.isDark ? const Color(0xFF0A0B10) : theme.background);

    final previewTheme = demo.darkStage && !theme.isDark
        ? BitsThemeData.fromPreset(
            theme.preset,
            brightness: Brightness.dark,
            locale: theme.locale,
          )
        : theme;

    // Virtual desktop stage dimensions scaled proportionally into the card slot
    final double virtualW = demo.fullBleed ? 480 : 560;
    final double virtualH = demo.fullBleed
        ? 290
        : demo.stageHeight.clamp(280.0, 420.0);

    final liveChild = DemoParamScope(
      onUpdateParam: (_, _) {},
      child: BitsTheme(
        data: previewTheme,
        child: Builder(
          builder: (stageCtx) {
            final built = demo.buildStage(
              stageCtx,
              demo.initialParams(),
              0,
            );
            if (demo.fullBleed) {
              return SizedBox(
                width: virtualW,
                height: virtualH,
                child: built,
              );
            }
            return SizedBox(
              width: virtualW,
              height: virtualH,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: built,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );

    return RepaintBoundary(
      child: ExcludeSemantics(
        child: ExcludeFocus(
          child: IgnorePointer(
            child: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: BoxDecoration(
                color: stageBg,
                gradient: !demo.fullBleed
                    ? RadialGradient(
                        center: const Alignment(0.0, -0.6),
                        radius: 1.25,
                        colors: [
                          palette.primary.withValues(
                            alpha: useDark ? 0.10 : 0.06,
                          ),
                          stageBg,
                        ],
                      )
                    : null,
              ),
              child: demo.fullBleed
                  ? FittedBox(
                      fit: BoxFit.cover,
                      clipBehavior: Clip.hardEdge,
                      child: liveChild,
                    )
                  : FittedBox(
                      fit: BoxFit.contain,
                      child: liveChild,
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget? _buildBespokeThumbnail(
    String id,
    BitsThemeData theme,
    SiteAccentPalette pal,
  ) {
    return switch (id) {
      'bits_overlays' => _MiniOverlaysPreview(theme: theme, pal: pal),
      'bits_popover_menu' => _MiniPopoverMenuPreview(theme: theme, pal: pal),
      'bits_command_palette' =>
        _MiniCommandPalettePreview(theme: theme, pal: pal),
      'splash_cursor' => _MiniCursorArtPreview(
          kind: _CursorArtKind.splash,
          pal: pal,
        ),
      'blob_cursor' => _MiniCursorArtPreview(
          kind: _CursorArtKind.blob,
          pal: pal,
        ),
      'pixel_trail' => _MiniCursorArtPreview(
          kind: _CursorArtKind.pixel,
          pal: pal,
        ),
      'target_cursor' => _MiniCursorArtPreview(
          kind: _CursorArtKind.target,
          pal: pal,
        ),
      'crosshair_cursor' => _MiniCursorArtPreview(
          kind: _CursorArtKind.crosshair,
          pal: pal,
        ),
      'ribbon_cursor' => _MiniCursorArtPreview(
          kind: _CursorArtKind.ribbon,
          pal: pal,
        ),
      _ => null,
    };
  }
}

class _MiniOverlaysPreview extends StatelessWidget {
  const _MiniOverlaysPreview({required this.theme, required this.pal});
  final BitsThemeData theme;
  final SiteAccentPalette pal;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: theme.background,
      padding: const EdgeInsets.all(14),
      child: Stack(
        children: [
          // Miniature Dialog Card
          Center(
            child: Container(
              width: 190,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.surface,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: pal.primary.withValues(alpha: 0.4)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: theme.isDark ? 0.45 : 0.12),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: pal.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Confirm Action',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: theme.foreground,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    height: 5,
                    width: 140,
                    decoration: BoxDecoration(
                      color: theme.border,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    height: 5,
                    width: 96,
                    decoration: BoxDecoration(
                      color: theme.border.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        width: 36,
                        height: 16,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: theme.border),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        width: 44,
                        height: 16,
                        decoration: BoxDecoration(
                          color: pal.primary,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Floating Toast Pill at bottom-right
          Positioned(
            right: 4,
            bottom: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: theme.surfaceElevated,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: pal.primary.withValues(alpha: 0.5)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle_rounded, size: 10, color: pal.primary),
                  const SizedBox(width: 4),
                  Text(
                    'Saved',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: theme.foreground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniPopoverMenuPreview extends StatelessWidget {
  const _MiniPopoverMenuPreview({required this.theme, required this.pal});
  final BitsThemeData theme;
  final SiteAccentPalette pal;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: theme.background,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: theme.surface,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: theme.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Actions',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: theme.foreground,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.expand_more_rounded, size: 12, color: pal.primary),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: 158,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: theme.surface,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: pal.primary.withValues(alpha: 0.35)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _menuRow(Icons.copy_rounded, 'Duplicate', true),
                _menuRow(Icons.share_outlined, 'Share link', false),
                _menuRow(Icons.delete_outline_rounded, 'Archive', false),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuRow(IconData icon, String label, bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4.5),
      decoration: BoxDecoration(
        color: active ? pal.primary.withValues(alpha: 0.14) : null,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        children: [
          Icon(icon, size: 11, color: active ? pal.primary : theme.mutedForeground),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
              color: active ? theme.foreground : theme.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniCommandPalettePreview extends StatelessWidget {
  const _MiniCommandPalettePreview({required this.theme, required this.pal});
  final BitsThemeData theme;
  final SiteAccentPalette pal;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: theme.background,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(14),
      child: Container(
        width: 215,
        decoration: BoxDecoration(
          color: theme.surface,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: pal.primary.withValues(alpha: 0.42)),
          boxShadow: [
            BoxShadow(
              color: pal.primary.withValues(alpha: theme.isDark ? 0.18 : 0.10),
              blurRadius: 18,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
              child: Row(
                children: [
                  Icon(Icons.search_rounded, size: 12, color: pal.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Jump to component...',
                      style: TextStyle(
                        fontSize: 9.5,
                        color: theme.mutedForeground,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: theme.background,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: theme.border),
                    ),
                    child: Text(
                      '⌘K',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontFamily: 'Menlo',
                        color: theme.mutedForeground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: theme.border),
            Padding(
              padding: const EdgeInsets.all(5),
              child: Column(
                children: [
                  _cmdRow('Aurora Shader', 'GLSL', true),
                  _cmdRow('Workflow DAG', 'Flow', false),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cmdRow(String title, String tag, bool selected) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
      decoration: BoxDecoration(
        color: selected ? pal.primary.withValues(alpha: 0.15) : null,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected ? theme.foreground : theme.mutedForeground,
              ),
            ),
          ),
          Text(
            tag,
            style: TextStyle(
              fontSize: 8.5,
              fontFamily: 'Menlo',
              color: selected ? pal.primary : theme.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }
}

enum _CursorArtKind { splash, blob, pixel, target, crosshair, ribbon }

class _MiniCursorArtPreview extends StatelessWidget {
  const _MiniCursorArtPreview({required this.kind, required this.pal});

  final _CursorArtKind kind;
  final SiteAccentPalette pal;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF07080D),
      child: CustomPaint(
        painter: _CursorArtPainter(kind: kind, pal: pal),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _CursorArtPainter extends CustomPainter {
  const _CursorArtPainter({required this.kind, required this.pal});

  final _CursorArtKind kind;
  final SiteAccentPalette pal;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width * 0.52, size.height * 0.5);
    switch (kind) {
      case _CursorArtKind.splash:
        for (final (offset, r, color) in [
          (Offset(-34, 14), 48.0, pal.primary),
          (Offset(14, -12), 54.0, pal.secondary),
          (Offset(42, 16), 36.0, pal.tertiary),
        ]) {
          final p = c + offset;
          canvas.drawCircle(
            p,
            r,
            Paint()
              ..shader = RadialGradient(
                colors: [
                  color.withValues(alpha: 0.65),
                  color.withValues(alpha: 0.0),
                ],
              ).createShader(Rect.fromCircle(center: p, radius: r)),
          );
        }
      case _CursorArtKind.blob:
        for (int i = 0; i < 4; i++) {
          final p = Offset(
            size.width * (0.28 + i * 0.14),
            size.height * (0.58 - math.sin(i * 0.9) * 0.16),
          );
          final r = 10.0 + i * 5.0;
          canvas.drawCircle(
            p,
            r,
            Paint()
              ..color = Color.lerp(pal.secondary, pal.primary, i / 3)!
                  .withValues(alpha: 0.35 + i * 0.18),
          );
        }
      case _CursorArtKind.pixel:
        for (int i = 0; i < 9; i++) {
          final t = i / 8.0;
          final x = size.width * (0.18 + t * 0.64);
          final y = size.height * (0.64 - math.sin(t * math.pi) * 0.32);
          final sz = 7.0 + t * 9.0;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(x, y), width: sz, height: sz),
              const Radius.circular(2),
            ),
            Paint()
              ..color = Color.lerp(pal.secondary, pal.primary, t)!
                  .withValues(alpha: 0.25 + t * 0.72),
          );
        }
      case _CursorArtKind.target:
        final rect = Rect.fromCenter(center: c, width: 112, height: 42);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(10)),
          Paint()..color = const Color(0xFF141722),
        );
        final stroke = Paint()
          ..color = pal.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round;
        const k = 12.0;
        final b = rect.inflate(10);
        // 4 targeting corner brackets
        canvas.drawPath(
          Path()
            ..moveTo(b.left, b.top + k)
            ..lineTo(b.left, b.top)
            ..lineTo(b.left + k, b.top)
            ..moveTo(b.right - k, b.top)
            ..lineTo(b.right, b.top)
            ..lineTo(b.right, b.top + k)
            ..moveTo(b.left, b.bottom - k)
            ..lineTo(b.left, b.bottom)
            ..lineTo(b.left + k, b.bottom)
            ..moveTo(b.right - k, b.bottom)
            ..lineTo(b.right, b.bottom)
            ..lineTo(b.right, b.bottom - k),
          stroke,
        );
      case _CursorArtKind.crosshair:
        final linePaint = Paint()
          ..color = pal.primary.withValues(alpha: 0.65)
          ..strokeWidth = 1.0;
        canvas.drawLine(Offset(0, c.dy), Offset(size.width, c.dy), linePaint);
        canvas.drawLine(Offset(c.dx, 0), Offset(c.dx, size.height), linePaint);
        canvas.drawCircle(
          c,
          14,
          Paint()
            ..color = pal.secondary
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
        canvas.drawCircle(c, 3, Paint()..color = pal.primary);
      case _CursorArtKind.ribbon:
        final path = Path()..moveTo(size.width * 0.1, size.height * 0.68);
        path.cubicTo(
          size.width * 0.34,
          size.height * 0.14,
          size.width * 0.64,
          size.height * 0.86,
          size.width * 0.88,
          size.height * 0.30,
        );
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 10
            ..strokeCap = StrokeCap.round
            ..shader = LinearGradient(
              colors: [
                pal.secondary.withValues(alpha: 0.15),
                pal.primary,
                pal.tertiary,
              ],
            ).createShader(Offset.zero & size),
        );
    }
  }

  @override
  bool shouldRepaint(covariant _CursorArtPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.pal != pal;
}
