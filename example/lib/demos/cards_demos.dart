import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:fake_bits/fake_bits.dart';

import 'demo_entry.dart';

enum _ArtMotif { orbits, bauhaus, dial, meridian }

/// Editorial geometric poster/hardware card replacing generic flat icon cards.
class _EditorialArtCard extends StatelessWidget {
  const _EditorialArtCard({
    required this.indexLabel,
    required this.eyebrow,
    required this.title,
    required this.meta,
    required this.surface,
    required this.ink,
    required this.accent,
    required this.motif,
  });

  final String indexLabel;
  final String eyebrow;
  final String title;
  final String meta;
  final Color surface;
  final Color ink;
  final Color accent;
  final _ArtMotif motif;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: surface,
        border: Border.all(color: ink.withValues(alpha: 0.10)),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _GeometricArtPainter(
              motif: motif,
              ink: ink,
              accent: accent,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      indexLabel,
                      style: TextStyle(
                        fontFamily: 'Menlo',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                        color: ink.withValues(alpha: 0.55),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  eyebrow,
                  style: TextStyle(
                    fontFamily: 'Menlo',
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.5,
                    color: ink.withValues(alpha: 0.55),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.5,
                    height: 1.1,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 10),
                Container(height: 1, color: ink.withValues(alpha: 0.12)),
                const SizedBox(height: 8),
                Text(
                  meta,
                  style: TextStyle(
                    fontFamily: 'Menlo',
                    fontSize: 10,
                    color: ink.withValues(alpha: 0.48),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GeometricArtPainter extends CustomPainter {
  const _GeometricArtPainter({
    required this.motif,
    required this.ink,
    required this.accent,
  });

  final _ArtMotif motif;
  final Color ink;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final hairline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = ink.withValues(alpha: 0.12);
    final accentStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = accent.withValues(alpha: 0.55);

    switch (motif) {
      case _ArtMotif.orbits:
        final c = Offset(size.width * 0.62, size.height * 0.36);
        for (int i = 1; i <= 4; i++) {
          canvas.drawCircle(c, i * 24.0, i == 3 ? accentStroke : hairline);
        }
        canvas.drawLine(
          Offset(c.dx - 110, c.dy),
          Offset(c.dx + 110, c.dy),
          hairline,
        );
        canvas.drawLine(
          Offset(c.dx, c.dy - 110),
          Offset(c.dx, c.dy + 110),
          hairline,
        );

      case _ArtMotif.bauhaus:
        final fillSoft = Paint()..color = ink.withValues(alpha: 0.045);
        final accentFill = Paint()..color = accent.withValues(alpha: 0.85);
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(size.width * 0.72, size.height * 0.34),
            width: 140,
            height: 140,
          ),
          math.pi * 0.5,
          math.pi,
          true,
          fillSoft,
        );
        canvas.drawCircle(
          Offset(size.width * 0.74, size.height * 0.28),
          14,
          accentFill,
        );
        canvas.drawRect(
          Rect.fromLTWH(size.width * 0.14, size.height * 0.22, 64, 64),
          hairline,
        );

      case _ArtMotif.dial:
        final c = Offset(size.width * 0.56, size.height * 0.38);
        const r = 64.0;
        canvas.drawCircle(c, r, hairline);
        for (int i = 0; i < 24; i++) {
          final a = (i / 24.0) * math.pi * 2;
          final inner = i % 6 == 0 ? r - 12 : r - 6;
          canvas.drawLine(
            c + Offset(math.cos(a) * inner, math.sin(a) * inner),
            c + Offset(math.cos(a) * r, math.sin(a) * r),
            i == 2 ? accentStroke : hairline,
          );
        }

      case _ArtMotif.meridian:
        final c = Offset(size.width * 0.58, size.height * 0.36);
        const r = 68.0;
        canvas.drawCircle(c, r, hairline);
        for (final rx in [0.28, 0.58, 0.85]) {
          canvas.drawOval(
            Rect.fromCenter(center: c, width: r * 2 * rx, height: r * 2),
            hairline,
          );
        }
        canvas.drawOval(
          Rect.fromCenter(center: c, width: r * 2, height: r * 0.65),
          accentStroke,
        );
    }
  }

  @override
  bool shouldRepaint(_GeometricArtPainter oldDelegate) =>
      oldDelegate.motif != motif ||
      oldDelegate.ink != ink ||
      oldDelegate.accent != accent;
}

List<DemoSpec> buildCardsDemos() => [
      DemoSpec(
        id: 'holo_card',
        title: 'Holo Card',
        subtitle: '3D 阻尼弹簧倾斜 + GLSL 彩虹全息衍射箔膜 + 微闪星屑与高光',
        badge: 'GLSL · 3D',
        category: DemoCategory.cards,
        builder: (context, _) {
          final t = BitsTheme.of(context);
          final isInd = t.preset == BitsColorPreset.industrial;
          return HoloCard(
            width: 300,
            height: 400,
            borderRadius: BorderRadius.circular(t.radiusLg),
            shadowColor: const Color(0x40000000),
            child: _EditorialArtCard(
              indexLabel: 'NO. 001 / 250',
              eyebrow: isInd ? 'FIELD UNIT · OP-IV' : 'STUDIO PASS · EDITION IV',
              title: isInd ? 'Anodized\nPrism Deck' : 'Monolith\nFoil Series',
              meta: 'IMPELLER GLSL  ·  120HZ  ·  3D TILT',
              surface: const Color(0xFF141518),
              ink: const Color(0xFFF4F4F6),
              accent: isInd ? const Color(0xFFFF4D00) : const Color(0xFFD4D4D8),
              motif: _ArtMotif.orbits,
            ),
          );
        },
        code: '''HoloCard(width: 300, height: 400, child: YourCard())''',
      ),
      DemoSpec(
        id: 'spotlight_card',
        title: 'Spotlight Card',
        subtitle: '指针跟随径向聚光灯 + 同步动态照亮 1px 玻璃边框',
        badge: 'Pointer Glow',
        category: DemoCategory.cards,
        builder: (context, _) {
          final t = BitsTheme.of(context);
          final spot = t.isDark ? t.foreground : t.primary;
          return Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              for (final item in const [
                ('01 · RENDER', '120 fps', 'Impeller Metal 管线直出，待机自动停帧零功耗。'),
                ('02 · SURFACE', '1.0 px', '指针径向高光同步照亮表面与极细发丝边框。'),
              ])
                SizedBox(
                  width: 280,
                  child: SpotlightCard(
                    borderRadius: t.borderRadiusMd,
                    backgroundColor: t.surfaceElevated,
                    borderColor: t.border,
                    spotlightColor: spot,
                    spotlightOpacity: t.isDark ? 0.10 : 0.06,
                    borderGlowOpacity: t.isDark ? 0.45 : 0.40,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          item.$1,
                          style: TextStyle(
                            fontFamily: 'Menlo',
                            fontSize: 10.5,
                            letterSpacing: 1.0,
                            color: t.mutedForeground,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          item.$2,
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -1.0,
                            color: t.foreground,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item.$3,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.45,
                            color: t.mutedForeground,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
        code: '''SpotlightCard(child: YourContent())''',
      ),
      DemoSpec(
        id: 'electric_border',
        title: 'Electric Border',
        subtitle: '程序化电弧抖动（Electric）与流星扫光（Comet）双模式边框',
        badge: 'Procedural Arc',
        category: DemoCategory.cards,
        builder: (context, _) {
          final t = BitsTheme.of(context);
          final accent = t.preset == BitsColorPreset.swissPaper ||
                  t.preset == BitsColorPreset.vercel
              ? t.foreground
              : t.primary;
          return Wrap(
            spacing: 20,
            runSpacing: 20,
            children: [
              ElectricBorder(
                style: ElectricBorderStyle.electric,
                color: accent,
                secondaryColor: t.mutedForeground,
                backgroundColor: t.surfaceElevated,
                borderRadius: t.borderRadiusMd,
                child: Container(
                  width: 256,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('MODE 01', style: TextStyle(fontFamily: 'Menlo', fontSize: 10.5, color: t.mutedForeground)),
                      const SizedBox(height: 10),
                      Text('Electric Arc', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: t.foreground)),
                      const SizedBox(height: 6),
                      Text('多频法线扰动闭合路径。', style: TextStyle(fontSize: 12.5, color: t.mutedForeground)),
                    ],
                  ),
                ),
              ),
              ElectricBorder(
                style: ElectricBorderStyle.comet,
                color: accent,
                secondaryColor: t.borderStrong,
                backgroundColor: t.surfaceElevated,
                borderRadius: t.borderRadiusMd,
                child: Container(
                  width: 256,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('MODE 02', style: TextStyle(fontFamily: 'Menlo', fontSize: 10.5, color: t.mutedForeground)),
                      const SizedBox(height: 10),
                      Text('Comet Beam', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: t.foreground)),
                      const SizedBox(height: 6),
                      Text('平滑流光沿边框匀速环绕。', style: TextStyle(fontSize: 12.5, color: t.mutedForeground)),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
        code: '''ElectricBorder(style: ElectricBorderStyle.comet, child: YourCard())''',
      ),
      DemoSpec(
        id: 'star_border',
        title: 'Star Border',
        subtitle: '上下双向环绕星光尾迹胶囊按钮容器',
        badge: 'Starlight Orbit',
        category: DemoCategory.cards,
        builder: (context, _) {
          final t = BitsTheme.of(context);
          return BitsStarBorder(
            color: t.primary,
            backgroundColor: t.surfaceElevated,
            onTap: () {},
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.north_east_rounded, size: 15, color: t.foreground),
                const SizedBox(width: 8),
                Text(
                  'Explore Fake Bits',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: t.foreground),
                ),
              ],
            ),
          );
        },
        code: '''BitsStarBorder(child: Text('Explore Fake Bits'))''',
      ),
      DemoSpec(
        id: 'tilted_card',
        title: 'Tilted Card',
        subtitle: 'React Bits 1:1 3D 倾斜卡片：支持轴向约束、镜面反光、动态投影、视差悬浮层、点击 3D 翻转背面与微浮呼吸模式',
        badge: 'React Bits 1:1',
        category: DemoCategory.cards,
        controls: const [
          DemoControl.select(
            key: 'axis',
            label: 'Tilt Axis',
            defaultValue: 'Both',
            options: ['Both', 'X', 'Y'],
          ),
          DemoControl.slider(
            key: 'tilt',
            label: 'Tilt Angle',
            defaultValue: 14,
            min: 4,
            max: 28,
            unit: '°',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'scale',
            label: 'Scale on Hover',
            defaultValue: 1.05,
            min: 1.0,
            max: 1.16,
            decimals: 2,
          ),
          DemoControl.slider(
            key: 'glare',
            label: 'Glare Opacity',
            defaultValue: 0.45,
            min: 0.0,
            max: 0.9,
            decimals: 2,
          ),
          DemoControl.slider(
            key: 'shadow',
            label: 'Shadow Intensity',
            defaultValue: 0.45,
            min: 0.0,
            max: 1.0,
            decimals: 2,
          ),
          DemoControl.slider(
            key: 'parallax',
            label: 'Parallax Depth',
            defaultValue: 1.0,
            min: 0.0,
            max: 2.0,
            decimals: 1,
          ),
          DemoControl.toggle(
            key: 'flipOnClick',
            label: 'Flip on Click',
            defaultValue: true,
          ),
          DemoControl.toggle(
            key: 'floating',
            label: 'Ambient Floating',
            defaultValue: false,
          ),
          DemoControl.toggle(
            key: 'reverse',
            label: 'Reverse Tilt',
            defaultValue: false,
          ),
          DemoControl.toggle(
            key: 'showTooltip',
            label: 'Cursor Tooltip',
            defaultValue: true,
          ),
        ],
        liveBuilder: (_, p, _) {
          final axis = switch (p['axis'] as String? ?? 'Both') {
            'X' => TiltAxis.x,
            'Y' => TiltAxis.y,
            _ => TiltAxis.both,
          };
          return TiltedCard(
            width: 300,
            height: 320,
            axis: axis,
            rotateAmplitude: (p['tilt'] as double?) ?? 14,
            scaleOnHover: (p['scale'] as double?) ?? 1.05,
            glareOpacity: (p['glare'] as double?) ?? 0.45,
            shadowIntensity: (p['shadow'] as double?) ?? 0.45,
            parallaxStrength: (p['parallax'] as double?) ?? 1.0,
            flipOnClick: (p['flipOnClick'] as bool?) ?? true,
            floating: (p['floating'] as bool?) ?? false,
            reverse: (p['reverse'] as bool?) ?? false,
            showTooltip: (p['showTooltip'] as bool?) ?? true,
            captionText: 'CLICK TO FLIP · BLUE HOUR',
            overlayContent: Padding(
              padding: const EdgeInsets.all(22),
              child: Align(
                alignment: Alignment.topRight,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Color(0xFF111113),
                    size: 22,
                  ),
                ),
              ),
            ),
            backChild: const _EditorialArtCard(
              indexLabel: 'BACK SIDE',
              eyebrow: '3D FLIP SPEC',
              title: 'Open Sky\nTracklist',
              meta: '01 BLUE HOUR  ·  04:18',
              surface: Color(0xFF111318),
              ink: Color(0xFFF4F4F6),
              accent: Color(0xFF38BDF8),
              motif: _ArtMotif.orbits,
            ),
            child: const _EditorialArtCard(
              indexLabel: 'ALBUM 04',
              eyebrow: 'OPEN SKY',
              title: 'Blue\nHour',
              meta: 'CLICK TO FLIP  ·  3D PARALLAX',
              surface: Color(0xFF191816),
              ink: Color(0xFFF4F1EA),
              accent: Color(0xFFD97757),
              motif: _ArtMotif.bauhaus,
            ),
          );
        },
        codeBuilder: (p) => '''TiltedCard(
  width: 300,
  height: 320,
  axis: TiltAxis.${(p['axis'] as String).toLowerCase()},
  rotateAmplitude: ${(p['tilt'] as double).round()},
  scaleOnHover: ${(p['scale'] as double).toStringAsFixed(2)},
  glareOpacity: ${(p['glare'] as double).toStringAsFixed(2)},
  shadowIntensity: ${(p['shadow'] as double).toStringAsFixed(2)},
  parallaxStrength: ${(p['parallax'] as double).toStringAsFixed(1)},
  flipOnClick: ${p['flipOnClick']},
  floating: ${p['floating']},
  reverse: ${p['reverse']},
  child: frontCard,
  backChild: backCard,
)''',
        props: const [
          DemoPropDoc('axis', 'TiltAxis', 'both', '倾斜轴约束（both / x / y）'),
          DemoPropDoc('glareOpacity', 'double', '0.45', '镜面高光强度'),
          DemoPropDoc('flipOnClick', 'bool', 'false', '点击 180° 3D 翻转查看背面'),
          DemoPropDoc('floating', 'bool', 'false', '静止时自动柔和呼吸倾斜'),
        ],
      ),
      DemoSpec(
        id: 'pixel_card',
        title: 'Pixel Card',
        subtitle: '悬停从中心向外泛起微粒矩阵涟漪的卡片',
        badge: 'Pixel Matrix',
        category: DemoCategory.cards,
        builder: (context, _) {
          final t = BitsTheme.of(context);
          return Wrap(
            spacing: 18,
            runSpacing: 18,
            children: [
              PixelCard(
                variant: PixelCardVariant.defaultVariant,
                width: 224,
                height: 260,
                child: Center(
                  child: Text(
                    'Silver Matrix',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: t.foreground),
                  ),
                ),
              ),
              PixelCard(
                variant: PixelCardVariant.blue,
                width: 224,
                height: 260,
                child: Center(
                  child: Text(
                    'Cobalt Matrix',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: t.foreground),
                  ),
                ),
              ),
            ],
          );
        },
        code: '''PixelCard(variant: PixelCardVariant.defaultVariant, width: 224, height: 260, child: YourContent())''',
      ),
      DemoSpec(
        id: 'bounce_cards',
        title: 'Bounce Cards',
        subtitle: 'React Bits 1:1 弹簧扇形卡组：悬停某张时弹性扶正放大并推开相邻卡片，全部物理与几何参数可实时拖动调试',
        badge: 'React Bits 1:1',
        category: DemoCategory.cards,
        darkStage: true,
        stageHeight: 420,
        controls: const [
          DemoControl.slider(
            key: 'spread',
            label: 'Spread',
            defaultValue: 78,
            min: 35,
            max: 130,
            unit: 'px',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'rotation',
            label: 'Fan Rotation',
            defaultValue: 10,
            min: 0,
            max: 24,
            unit: '°',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'arc',
            label: 'Arch Offset',
            defaultValue: 12,
            min: 0,
            max: 50,
            unit: 'px',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'pushDistance',
            label: 'Push Distance',
            defaultValue: 145,
            min: 60,
            max: 220,
            unit: 'px',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'bounciness',
            label: 'Bounciness',
            defaultValue: 0.65,
            min: 0.0,
            max: 1.0,
            decimals: 2,
          ),
          DemoControl.slider(
            key: 'hoverScale',
            label: 'Hover Scale',
            defaultValue: 1.07,
            min: 1.0,
            max: 1.2,
            decimals: 2,
          ),
          DemoControl.slider(
            key: 'borderWidth',
            label: 'Border Width',
            defaultValue: 5,
            min: 0,
            max: 10,
            unit: 'px',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'radius',
            label: 'Corner Radius',
            defaultValue: 24,
            min: 6,
            max: 36,
            unit: 'px',
            decimals: 0,
          ),
          DemoControl.toggle(
            key: 'showShadow',
            label: 'Drop Shadow',
            defaultValue: true,
          ),
          DemoControl.toggle(
            key: 'enableHover',
            label: 'Enable Hover',
            defaultValue: true,
          ),
        ],
        liveBuilder: (_, p, _) => BounceCards(
          cardSize: 184,
          spread: (p['spread'] as double?) ?? 78,
          rotation: (p['rotation'] as double?) ?? 10,
          arc: (p['arc'] as double?) ?? 12,
          pushDistance: (p['pushDistance'] as double?) ?? 145,
          bounciness: (p['bounciness'] as double?) ?? 0.65,
          hoverScale: (p['hoverScale'] as double?) ?? 1.07,
          borderWidth: (p['borderWidth'] as double?) ?? 5,
          borderRadius: (p['radius'] as double?) ?? 24,
          showShadow: (p['showShadow'] as bool?) ?? true,
          enableHover: (p['enableHover'] as bool?) ?? true,
          cards: const [
            _EditorialArtCard(
              indexLabel: '01',
              eyebrow: 'SHADERS',
              title: 'Light\nField',
              meta: 'GLSL 460',
              surface: Color(0xFF161618),
              ink: Color(0xFFF4F4F6),
              accent: Color(0xFFE4E4E7),
              motif: _ArtMotif.orbits,
            ),
            _EditorialArtCard(
              indexLabel: '02',
              eyebrow: 'INDUSTRIAL',
              title: 'Dial\nSystem',
              meta: 'SPRING 240',
              surface: Color(0xFFECEAE3),
              ink: Color(0xFF141413),
              accent: Color(0xFFFF4D00),
              motif: _ArtMotif.dial,
            ),
            _EditorialArtCard(
              indexLabel: '03',
              eyebrow: 'EDITORIAL',
              title: 'Form &\nSpace',
              meta: 'SWISS GRID',
              surface: Color(0xFF1B1A18),
              ink: Color(0xFFF4F1EA),
              accent: Color(0xFFD97757),
              motif: _ArtMotif.bauhaus,
            ),
            _EditorialArtCard(
              indexLabel: '04',
              eyebrow: 'OPTICS',
              title: 'Globe\nArc',
              meta: '120 FPS',
              surface: Color(0xFF101714),
              ink: Color(0xFFECF3F0),
              accent: Color(0xFF2DD4BF),
              motif: _ArtMotif.meridian,
            ),
          ],
        ),
        codeBuilder: (p) => '''BounceCards(
  spread: ${(p['spread'] as double).round()},
  rotation: ${(p['rotation'] as double).round()},
  arc: ${(p['arc'] as double).round()},
  pushDistance: ${(p['pushDistance'] as double).round()},
  bounciness: ${(p['bounciness'] as double).toStringAsFixed(2)},
  hoverScale: ${(p['hoverScale'] as double).toStringAsFixed(2)},
  borderWidth: ${(p['borderWidth'] as double).round()},
  borderRadius: ${(p['radius'] as double).round()},
  showShadow: ${p['showShadow']},
  enableHover: ${p['enableHover']},
  cards: cards,
)''',
        props: const [
          DemoPropDoc('spread', 'double', '75.0', '卡片静止横向间距'),
          DemoPropDoc('pushDistance', 'double', '140.0', '悬停时推开两侧卡片的距离'),
          DemoPropDoc('bounciness', 'double', '0.6', '弹簧阻尼过冲弹性系数（0..1）'),
          DemoPropDoc('arc', 'double', '0.0', '扇形弧度纵向偏移'),
        ],
      ),
      DemoSpec(
        id: 'card_swap',
        title: 'Card Swap',
        subtitle: '3D 纵深自动轮播卡组（也可点击立即切牌）',
        badge: '3D Auto Deck',
        category: DemoCategory.cards,
        builder: (_, _) => const CardSwap(
          cards: [
            _EditorialArtCard(
              indexLabel: 'LAYER 01',
              eyebrow: 'ENGINE',
              title: 'Impeller GPU',
              meta: 'NATIVE METAL PIPELINE',
              surface: Color(0xFF141416),
              ink: Color(0xFFF5F5F7),
              accent: Color(0xFF0A84FF),
              motif: _ArtMotif.orbits,
            ),
            _EditorialArtCard(
              indexLabel: 'LAYER 02',
              eyebrow: 'TACTILE',
              title: 'Spring Physics',
              meta: 'ZERO-IDLE TICKER',
              surface: Color(0xFFECEBE6),
              ink: Color(0xFF141413),
              accent: Color(0xFFFF4D00),
              motif: _ArtMotif.dial,
            ),
            _EditorialArtCard(
              indexLabel: 'LAYER 03',
              eyebrow: 'SYSTEM',
              title: 'Design Tokens',
              meta: '5 CURATED PRESETS',
              surface: Color(0xFF191816),
              ink: Color(0xFFF4F1EA),
              accent: Color(0xFFC86D51),
              motif: _ArtMotif.bauhaus,
            ),
          ],
        ),
        code: '''CardSwap(cards: [card1, card2, card3])''',
      ),
      DemoSpec(
        id: 'card_stack',
        title: 'Card Stack',
        subtitle: '可拖拽滑走切牌的立体卡片堆叠',
        badge: 'Drag Physics',
        category: DemoCategory.cards,
        builder: (_, _) => const CardStack(
          sendToBackOnClick: true,
          cards: [
            _EditorialArtCard(
              indexLabel: '01 / 04',
              eyebrow: 'INTERACTION',
              title: 'Drag or\nClick Card',
              meta: 'SWIPE TO CYCLE',
              surface: Color(0xFF141416),
              ink: Color(0xFFF5F5F7),
              accent: Color(0xFFE4E4E7),
              motif: _ArtMotif.meridian,
            ),
            _EditorialArtCard(
              indexLabel: '02 / 04',
              eyebrow: 'INDUSTRIAL',
              title: 'Matte\nAluminum',
              meta: 'SPRING SNAP-BACK',
              surface: Color(0xFFECEBE6),
              ink: Color(0xFF141413),
              accent: Color(0xFFFF4D00),
              motif: _ArtMotif.dial,
            ),
            _EditorialArtCard(
              indexLabel: '03 / 04',
              eyebrow: 'EDITORIAL',
              title: 'Warm\nAlabaster',
              meta: 'ZERO DEPENDENCIES',
              surface: Color(0xFFFAF7F2),
              ink: Color(0xFF191816),
              accent: Color(0xFFB84A2C),
              motif: _ArtMotif.bauhaus,
            ),
            _EditorialArtCard(
              indexLabel: '04 / 04',
              eyebrow: 'PRECISION',
              title: 'Linear\nObsidian',
              meta: 'FLUTTER NATIVE',
              surface: Color(0xFF0E1014),
              ink: Color(0xFFF7F8F8),
              accent: Color(0xFF5E6AD2),
              motif: _ArtMotif.orbits,
            ),
          ],
        ),
        code: '''CardStack(sendToBackOnClick: true, cards: [card1, card2, card3])''',
      ),
      DemoSpec(
        id: 'circular_gallery',
        title: 'Circular Gallery',
        subtitle: '支持鼠标拖拽与滚轮惯性滑动的 3D 弧形旋转画廊',
        badge: '3D Arc Carousel',
        category: DemoCategory.cards,
        builder: (_, _) => const SizedBox(
          width: 760,
          child: CircularGallery(
            items: [
              CircularGalleryItem(title: '01 · Aurora', subtitle: 'GLSL Simplex', accentColor: Color(0xFF52525B)),
              CircularGalleryItem(title: '02 · Prism', subtitle: '3D Foil', accentColor: Color(0xFF3F3F46)),
              CircularGalleryItem(title: '03 · Silk', subtitle: 'Wave Cloth', accentColor: Color(0xFF57534E)),
              CircularGalleryItem(title: '04 · Warp', subtitle: '3D Velocity', accentColor: Color(0xFF334155)),
              CircularGalleryItem(title: '05 · Field', subtitle: 'MetaBalls', accentColor: Color(0xFF292524)),
            ],
          ),
        ),
        code: '''CircularGallery(bend: 3.0, items: [CircularGalleryItem(title: '01 · Aurora')])''',
      ),
      DemoSpec(
        id: 'magic_bento',
        title: 'Magic Bento',
        subtitle: '全局共享指针聚光灯同时照亮整个 Bento 网格边框 + 点击涟漪',
        badge: 'Global Spotlight',
        category: DemoCategory.cards,
        builder: (_, _) => const SizedBox(
          width: 680,
          child: MagicBento(
            items: [
              MagicBentoItem(title: 'GPU Shaders', label: '01', description: '9 compiled Impeller GLSL shaders.', icon: Icons.layers_outlined, columnSpan: 2),
              MagicBentoItem(title: '120 Hz', label: '02', description: 'Zero-idle tickers.', icon: Icons.speed_rounded),
              MagicBentoItem(title: '5 Presets', label: '03', description: 'Apple, Linear, Swiss, Industrial, Vercel.', icon: Icons.contrast_rounded),
              MagicBentoItem(title: 'Spring Physics', label: '04', description: 'Tactile feel across cards, docks & sliders.', icon: Icons.tune_rounded, columnSpan: 2),
            ],
          ),
        ),
        code: '''MagicBento(items: [MagicBentoItem(title: 'GPU Shaders', columnSpan: 2)])''',
      ),
      DemoSpec(
        id: 'chroma_grid',
        title: 'Chroma Grid',
        subtitle: '灰度幕布覆盖全网格，鼠标径向光斑滑过处实时显露色彩',
        badge: 'Spotlight Reveal',
        category: DemoCategory.cards,
        builder: (_, _) => const SizedBox(
          width: 640,
          child: ChromaGrid(
            items: [
              ChromaGridItem(title: 'Studio 01', subtitle: 'Shader Engine', handle: '@optics', icon: Icons.blur_on_rounded, borderColor: Color(0xFF3B82F6)),
              ChromaGridItem(title: 'Studio 02', subtitle: 'Industrial UI', handle: '@braun', icon: Icons.dialpad_rounded, borderColor: Color(0xFFFF4D00)),
              ChromaGridItem(title: 'Studio 03', subtitle: 'Editorial Grid', handle: '@swiss', icon: Icons.grid_view_rounded, borderColor: Color(0xFF14B8A6)),
            ],
          ),
        ),
        code: '''ChromaGrid(items: [ChromaGridItem(title: 'Studio 01', subtitle: 'Shader Engine')])''',
      ),
      DemoSpec(
        id: 'gooey_nav',
        title: 'Gooey Nav',
        subtitle: '切换标签时迸发微粒动效的灵动导航栏',
        badge: 'Particle Nav',
        category: DemoCategory.cards,
        builder: (_, _) => const _GooeyNavDemo(),
        code: '''GooeyNav(selectedIndex: index, onSelected: (i) {}, items: [GooeyNavItem(label: 'Home')])''',
      ),
      DemoSpec(
        id: 'flowing_menu',
        title: 'Flowing Menu',
        subtitle: '从鼠标进入的上/下边缘方向精准滑入无限跑马灯的交互菜单',
        badge: 'Edge Direction',
        category: DemoCategory.cards,
        builder: (_, _) => const SizedBox(
          width: 680,
          child: FlowingMenu(
            items: [
              FlowingMenuItem(text: 'GPU Shaders', subtitle: 'Impeller GLSL', icon: Icons.layers_outlined),
              FlowingMenuItem(text: 'Motion Physics', subtitle: 'Spring & Tilt', icon: Icons.waves_rounded),
              FlowingMenuItem(text: 'Custom Cursors', subtitle: 'Fluid Trails', icon: Icons.mouse_outlined),
            ],
          ),
        ),
        code: '''FlowingMenu(items: [FlowingMenuItem(text: 'GPU Shaders')])''',
      ),
      DemoSpec(
        id: 'animated_list',
        title: 'Animated List',
        subtitle: '交错淡入、方向键与悬停联动选中、上下边缘渐变遮罩的桌面列表',
        badge: 'Keyboard + Hover',
        category: DemoCategory.cards,
        builder: (_, _) => const SizedBox(
          width: 440,
          child: BitsAnimatedList<String>(
            items: [
              'HoloCard — 3D Prismatic Shader',
              'AuroraBackground — Simplex Noise',
              'SplashCursor — Fluid Paint Canvas',
              'MagicBento — Shared Spotlight Grid',
              'InteractiveDock — Cosine Magnification',
              'BitsCommandPalette — Fuzzy Search ⌘K',
            ],
          ),
        ),
        code: '''BitsAnimatedList<String>(items: ['Item 1', 'Item 2', 'Item 3'])''',
      ),
      DemoSpec(
        id: 'folder_widget',
        title: 'Folder Widget',
        subtitle: '点击或悬停展开 3D 立体文件夹，内部纸张卡片随指针微动扇出',
        badge: '3D Tactile',
        category: DemoCategory.cards,
        builder: (context, _) {
          final t = BitsTheme.of(context);
          return FolderWidget(
            size: 1.5,
            label: 'Click Folder to Open',
            color: t.preset == BitsColorPreset.industrial
                ? t.primary
                : (t.isDark ? const Color(0xFF3F3F46) : const Color(0xFF27272A)),
          );
        },
        code: '''FolderWidget(size: 1.5, label: 'Design Assets')''',
      ),
      DemoSpec(
        id: 'glass_surface',
        title: 'Glass Surface',
        subtitle: 'BackdropFilter 毛玻璃 + 细腻高光边缘的液态玻璃容器',
        badge: 'Liquid Glass',
        category: DemoCategory.cards,
        builder: (_, _) => SizedBox(
          width: 540,
          height: 310,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SilkBackground(
              color: const Color(0xFF475569),
              speed: 3.5,
              child: Center(
                child: GlassSurface(
                  width: 300,
                  height: 148,
                  child: const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Liquid Glass', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.white)),
                        SizedBox(height: 5),
                        Text('BackdropFilter · Specular Rim', style: TextStyle(fontSize: 12.5, color: Colors.white70)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        code: '''GlassSurface(blur: 14, chromaticIntensity: 0.45, child: YourContent())''',
      ),
      DemoSpec(
        id: 'rolling_counter',
        title: 'Rolling Counter',
        subtitle: '机械里程表式弹簧滚动数字计数器',
        badge: 'Spring Odometer',
        category: DemoCategory.cards,
        builder: (_, _) => const _RollingCounterDemo(),
        code: '''RollingCounter(value: count, prefix: '\$', useGrouping: true)''',
      ),
      DemoSpec(
        id: 'magnet',
        title: 'Magnet',
        subtitle: '可调力场半径的指针磁吸吸附 + 阻尼弹簧自动回弹',
        badge: 'Spring Physics',
        category: DemoCategory.cards,
        builder: (_, _) => Magnet(
          child: BitsButton(
            label: 'Magnetic Pull Button',
            leadingIcon: Icons.north_east_rounded,
            variant: BitsButtonVariant.primary,
            onPressed: () {},
          ),
        ),
        code: '''Magnet(padding: 48, magnetStrength: 2.5, child: YourButton())''',
      ),
      DemoSpec(
        id: 'interactive_dock',
        title: 'Interactive Dock',
        subtitle: 'macOS 风格余弦钟形曲线弹簧放大 Dock',
        badge: 'Spring Physics',
        category: DemoCategory.cards,
        builder: (_, _) => const _DockDemo(),
        code: '''InteractiveDock(items: [DockItem(icon: Icons.home, label: 'Home', onTap: () {})])''',
      ),
      DemoSpec(
        id: 'click_spark',
        title: 'Click Spark',
        subtitle: '点击画布任意位置迸发放射状粒子火花，零待机开销',
        badge: 'Zero-Idle Paint',
        category: DemoCategory.cards,
        fullBleed: true,
        builder: (context, _) {
          final t = BitsTheme.of(context);
          return ClickSpark(
            sparkColor: t.primary,
            sparkCount: 10,
            sparkRadius: 34,
            child: Center(
              child: Text(
                'Click Anywhere to Burst Sparks',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: t.foreground),
              ),
            ),
          );
        },
        code: '''ClickSpark(child: YourWidget())''',
      ),
    ];

class _GooeyNavDemo extends StatefulWidget {
  const _GooeyNavDemo();
  @override
  State<_GooeyNavDemo> createState() => _GooeyNavDemoState();
}

class _GooeyNavDemoState extends State<_GooeyNavDemo> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return GooeyNav(
      selectedIndex: _index,
      onSelected: (i) => setState(() => _index = i),
      items: const [
        GooeyNavItem(label: 'Overview', icon: Icons.home_outlined),
        GooeyNavItem(label: 'Shaders', icon: Icons.layers_outlined),
        GooeyNavItem(label: 'Motion', icon: Icons.waves_rounded),
        GooeyNavItem(label: 'Tokens', icon: Icons.tune_rounded),
      ],
    );
  }
}

class _RollingCounterDemo extends StatefulWidget {
  const _RollingCounterDemo();
  @override
  State<_RollingCounterDemo> createState() => _RollingCounterDemoState();
}

class _RollingCounterDemoState extends State<_RollingCounterDemo> {
  int _count = 2048;

  @override
  Widget build(BuildContext context) {
    final t = BitsTheme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        RollingCounter(
          value: _count,
          prefix: '\$',
          useGrouping: true,
          textStyle: TextStyle(
            fontSize: 52,
            fontWeight: FontWeight.w700,
            color: t.foreground,
          ),
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 10,
          children: [
            BitsButton(
              label: '- 137',
              variant: BitsButtonVariant.outline,
              onPressed: () => setState(() => _count = (_count - 137).clamp(0, 999999)),
            ),
            BitsButton(
              label: '+ 256',
              variant: BitsButtonVariant.primary,
              onPressed: () => setState(() => _count += 256),
            ),
            BitsButton(
              label: '+ 1024',
              variant: BitsButtonVariant.secondary,
              onPressed: () => setState(() => _count += 1024),
            ),
          ],
        ),
      ],
    );
  }
}

class _DockDemo extends StatefulWidget {
  const _DockDemo();
  @override
  State<_DockDemo> createState() => _DockDemoState();
}

class _DockDemoState extends State<_DockDemo> {
  int _active = 1;

  @override
  Widget build(BuildContext context) {
    final t = BitsTheme.of(context);
    const items = [
      (Icons.home_outlined, 'Home'),
      (Icons.layers_outlined, 'Studio'),
      (Icons.view_kanban_outlined, 'Board'),
      (Icons.account_tree_outlined, 'Workflows'),
      (Icons.terminal_rounded, 'Ops'),
      (Icons.tune_rounded, 'Settings'),
    ];
    return InteractiveDock(
      backgroundColor: t.isDark
          ? t.surfaceElevated.withValues(alpha: 0.92)
          : t.surface.withValues(alpha: 0.96),
      borderColor: t.border,
      itemBackgroundColor: t.secondary,
      items: [
        for (int i = 0; i < items.length; i++)
          DockItem(
            icon: items[i].$1,
            label: items[i].$2,
            accentColor: t.primary,
            isActive: _active == i,
            onTap: () => setState(() => _active = i),
          ),
      ],
    );
  }
}
