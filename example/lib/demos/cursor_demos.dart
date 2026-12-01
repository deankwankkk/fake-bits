import 'package:flutter/material.dart';
import 'package:fake_bits/fake_bits.dart';

import 'demo_entry.dart';

List<DemoSpec> buildCursorDemos() => [
      DemoSpec(
        id: 'splash_cursor',
        title: 'Splash Cursor',
        subtitle: 'React Bits 1:1 炫彩流体笔刷：支持涡旋强度、笔刷尺寸、拖尾持久度、彩虹渐变与点击飞溅爆发实时调节',
        badge: 'React Bits 1:1',
        category: DemoCategory.cursors,
        fullBleed: true,
        darkStage: true,
        controls: const [
          DemoControl.slider(
            key: 'size',
            label: 'Plume Size',
            defaultValue: 1.0,
            min: 0.4,
            max: 2.2,
            unit: '×',
            decimals: 1,
          ),
          DemoControl.slider(
            key: 'swirl',
            label: 'Swirl Vorticity',
            defaultValue: 3.0,
            min: 0.0,
            max: 8.0,
            decimals: 1,
          ),
          DemoControl.slider(
            key: 'dissipation',
            label: 'Trail Persistence',
            defaultValue: 0.96,
            min: 0.88,
            max: 0.99,
            decimals: 2,
          ),
          DemoControl.toggle(
            key: 'rainbow',
            label: 'Rainbow Cycle',
            defaultValue: true,
          ),
          DemoControl.toggle(
            key: 'clickSplash',
            label: 'Click Splash Burst',
            defaultValue: true,
          ),
        ],
        liveBuilder: (_, p, _) => SplashCursor(
          size: (p['size'] as double?) ?? 1.0,
          swirl: (p['swirl'] as double?) ?? 3.0,
          dissipation: (p['dissipation'] as double?) ?? 0.96,
          rainbow: (p['rainbow'] as bool?) ?? true,
          clickSplash: (p['clickSplash'] as bool?) ?? true,
          child: const Center(
            child: Text(
              'Move & Click for Fluid Splash',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Colors.white70),
            ),
          ),
        ),
        codeBuilder: (p) => '''SplashCursor(
  size: ${(p['size'] as double).toStringAsFixed(1)},
  swirl: ${(p['swirl'] as double).toStringAsFixed(1)},
  dissipation: ${(p['dissipation'] as double).toStringAsFixed(2)},
  rainbow: ${p['rainbow']},
  clickSplash: ${p['clickSplash']},
  child: YourCanvas(),
)''',
      ),
      DemoSpec(
        id: 'blob_cursor',
        title: 'Blob Cursor',
        subtitle: '弹簧串联的有机发光果冻拖尾光标',
        badge: 'Spring Trail',
        category: DemoCategory.cursors,
        fullBleed: true,
        builder: (_, _) => const BlobCursor(
          child: Center(
            child: Text(
              'Move Pointer for Gooey Blob Trail',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: Colors.white70),
            ),
          ),
        ),
        code: '''BlobCursor(trailCount: 3, child: YourPage())''',
      ),
      DemoSpec(
        id: 'pixel_trail',
        title: 'Pixel Trail',
        subtitle: '鼠标滑过点亮彩色像素方块并渐隐收缩',
        badge: 'Retro Grid',
        category: DemoCategory.cursors,
        fullBleed: true,
        builder: (_, _) => const PixelTrail(
          rainbow: true,
          child: Center(
            child: Text(
              'Draw Rainbow Pixels with Cursor',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: Colors.white70),
            ),
          ),
        ),
        code: '''PixelTrail(rainbow: true, gridSize: 28, child: YourPage())''',
      ),
      DemoSpec(
        id: 'target_cursor',
        title: 'Target Cursor',
        subtitle: '科幻旋转四角瞄准框，点击锁定收缩',
        badge: 'Sci-Fi Reticle',
        category: DemoCategory.cursors,
        fullBleed: true,
        builder: (_, _) => const TargetCursor(
          child: Center(
            child: Text(
              'Move & Click to Lock Target',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: Colors.white70),
            ),
          ),
        ),
        code: '''TargetCursor(child: YourTargetArea())''',
      ),
      DemoSpec(
        id: 'crosshair_cursor',
        title: 'Crosshair Cursor',
        subtitle: '全画幅精密十字参考线与实时坐标读数',
        badge: 'Precision UI',
        category: DemoCategory.cursors,
        fullBleed: true,
        builder: (_, _) => const CrosshairCursor(
          showCoordinates: true,
          child: Center(
            child: Text(
              'Precision Crosshair Coordinates',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: Colors.white70),
            ),
          ),
        ),
        code: '''CrosshairCursor(showCoordinates: true, child: YourArea())''',
      ),
      DemoSpec(
        id: 'ribbon_cursor',
        title: 'Ribbon Cursor',
        subtitle: '多股弹性渐变丝带平滑追踪鼠标轨迹',
        badge: 'Elastic Ribbons',
        category: DemoCategory.cursors,
        fullBleed: true,
        builder: (_, _) => const RibbonCursor(
          child: Center(
            child: Text(
              'Swipe Across to Paint Ribbons',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: Colors.white70),
            ),
          ),
        ),
        code: '''RibbonCursor(child: YourArea())''',
      ),
      DemoSpec(
        id: 'magnet_lines',
        title: 'Magnet Lines',
        subtitle: '实时全部指向指针位置的矢量磁针矩阵',
        badge: 'Vector Field',
        category: DemoCategory.cursors,
        builder: (_, _) => const MagnetLines(
          rows: 9,
          columns: 12,
          size: Size(520, 380),
        ),
        code: '''MagnetLines(rows: 9, columns: 12, size: Size(520, 380))''',
      ),
      DemoSpec(
        id: 'meta_balls',
        title: 'Meta Balls',
        subtitle: '有机液态融球随鼠标靠近融合与分离',
        badge: 'Liquid Field',
        category: DemoCategory.cursors,
        fullBleed: true,
        builder: (_, _) => const MetaBalls(
          color: Color(0xFF9F7AEA),
          cursorBallColor: Color(0xFF38BDF8),
        ),
        code: '''MetaBalls(color: Color(0xFF9F7AEA), cursorBallColor: Color(0xFF38BDF8))''',
      ),
      DemoSpec(
        id: 'glare_hover',
        title: 'Glare Hover',
        subtitle: '悬停时斜向扫过镜面玻璃反光的包装器',
        badge: 'Specular Sweep',
        category: DemoCategory.cursors,
        builder: (_, _) => GlareHover(
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: 320,
            height: 200,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF1F163B), Color(0xFF111827)]),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white24),
            ),
            child: const Text(
              'Hover for Specular Glare',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        code: '''GlareHover(borderRadius: BorderRadius.circular(20), child: YourCard())''',
      ),
      DemoSpec(
        id: 'noise_overlay',
        title: 'Noise Overlay',
        subtitle: '可调透明度与帧率的胶片颗粒质感叠层',
        badge: 'Film Grain',
        category: DemoCategory.cursors,
        fullBleed: true,
        builder: (_, _) => const NoiseOverlay(
          opacity: 0.14,
          child: Center(
            child: Text(
              'Tactile Film Grain Overlay',
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        code: '''NoiseOverlay(opacity: 0.14, child: YourBackground())''',
      ),
    ];
