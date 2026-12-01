import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'bits_icon_types.dart';

// ── 1. Home ──────────────────────────────────────────────────────────────────

final BitsIconData bitsIconHome = BitsIconData(
  id: 'home',
  name: 'Home',
  nameZh: '首页',
  category: BitsIconCategory.interfaceUi,
  tags: const [
    'home',
    'house',
    'main',
    'dashboard',
    'start',
    'index',
    'landing',
    '首页',
    '主页',
    '房子',
    '家',
  ],
  defaultDuration: const Duration(milliseconds: 950),
  paint: (g, t) {
    final p = iconPulse(t);
    final roofLift = -1.2 * p;
    final roofScale = 1.0 + 0.04 * p;

    // Chimney on the right roof slope (moves with roof).
    g.withTransform(
      pivot: const Offset(12, 8),
      translate: Offset(0, roofLift),
      scale: roofScale,
      draw: () {
        final chimney = Path()
          ..moveTo(15.5, 7.32)
          ..lineTo(15.5, 5.4)
          ..quadraticBezierTo(15.5, 4.9, 16.0, 4.9)
          ..lineTo(17.3, 4.9)
          ..quadraticBezierTo(17.8, 4.9, 17.8, 5.4)
          ..lineTo(17.8, 9.24)
          ..close();
        g.primaryPath(chimney, linealFillAlpha: 0.14, flatFillAlpha: 0.28);
      },
    );

    // Secondary chimney smoke puffs drifting up during mid-cycle.
    final puff1 = iconInterval(t, 0.12, 0.82);
    if (puff1 > 0.001 && puff1 < 0.999) {
      final a1 = math.sin(puff1 * math.pi);
      g.secondaryDot(
        Offset(16.7 + puff1 * 1.6, 4.6 - puff1 * 2.1),
        0.55 + 0.55 * a1,
        opacity: 0.9 * a1,
      );
    }
    final puff2 = iconInterval(t, 0.28, 0.95);
    if (puff2 > 0.001 && puff2 < 0.999) {
      final a2 = math.sin(puff2 * math.pi);
      g.secondaryDot(
        Offset(17.3 + puff2 * 2.1, 4.2 - puff2 * 1.9),
        0.42 + 0.42 * a2,
        opacity: 0.65 * a2,
      );
    }

    // Primary house body silhouette (aligns seamlessly with roof at t = 0).
    final body = Path()
      ..moveTo(5.6, 9.75)
      ..lineTo(12.0, 4.4)
      ..lineTo(18.4, 9.75)
      ..lineTo(18.4, 19.1)
      ..quadraticBezierTo(18.4, 20.4, 17.1, 20.4)
      ..lineTo(6.9, 20.4)
      ..quadraticBezierTo(5.6, 20.4, 5.6, 19.1)
      ..close();
    g.primaryPath(body);

    // Overhanging gable roof that lifts gently and settles back.
    g.withTransform(
      pivot: const Offset(12, 8),
      translate: Offset(0, roofLift),
      scale: roofScale,
      draw: () {
        final roof = Path()
          ..moveTo(3.2, 11.75)
          ..lineTo(12.0, 4.4)
          ..lineTo(20.8, 11.75);
        g.primaryPath(roof, fillable: false, strokeScale: 1.06);
      },
    );

    // Secondary arched doorway scaling slightly from its threshold.
    final doorPulse = math.sin(iconInterval(t, 0.14, 0.86) * math.pi);
    g.withTransform(
      pivot: const Offset(12, 20.4),
      scaleX: 1.0 - 0.06 * doorPulse,
      scaleY: 1.0 + 0.11 * doorPulse,
      draw: () {
        final door = Path()
          ..moveTo(9.8, 20.4)
          ..lineTo(9.8, 15.6)
          ..quadraticBezierTo(9.8, 13.7, 12.0, 13.7)
          ..quadraticBezierTo(14.2, 13.7, 14.2, 15.6)
          ..lineTo(14.2, 20.4)
          ..close();
        g.secondaryPath(
          door,
          linealFillAlpha: 0.28,
          flatFillAlpha: 0.92,
          cutoutInSolid: true,
        );
      },
    );
  },
);

// ── 2. Search ────────────────────────────────────────────────────────────────

final BitsIconData bitsIconSearch = BitsIconData(
  id: 'search',
  name: 'Search',
  nameZh: '搜索',
  category: BitsIconCategory.interfaceUi,
  tags: const [
    'search',
    'find',
    'magnifier',
    'magnifying',
    'loupe',
    'lookup',
    'query',
    'explore',
    '搜索',
    '查找',
    '放大镜',
    '检索',
  ],
  defaultDuration: const Duration(milliseconds: 950),
  paint: (g, t) {
    final env = iconPulse(t);
    final dx = math.sin(t * math.pi * 2.0) * 1.2 * env;
    final dy = math.sin(t * math.pi * 4.0) * 0.55 * env;
    final tilt = math.sin(t * math.pi * 2.0) * 0.13 * env;
    final scale = 1.0 + 0.045 * env;

    const lensCenter = Offset(10.6, 10.6);
    const lensRadius = 6.5;

    g.withTransform(
      pivot: const Offset(12, 12),
      translate: Offset(dx, dy),
      angle: tilt,
      scale: scale,
      draw: () {
        // Primary diagonal handle.
        g.primaryLine(
          const Offset(15.35, 15.35),
          const Offset(20.1, 20.1),
          strokeScale: 1.18,
        );

        // Primary magnifying glass ring.
        g.primaryCircle(
          lensCenter,
          lensRadius,
          linealFillAlpha: 0.11,
          flatFillAlpha: 0.2,
        );

        // Secondary curved inner lens glint sweeping smoothly around rim.
        final glintAngle = iconEase(t) * math.pi * 2.0;
        g.withTransform(
          pivot: lensCenter,
          angle: glintAngle,
          draw: () {
            const glintR = 4.05;
            final glintRect = Rect.fromCircle(
              center: lensCenter,
              radius: glintR,
            );
            final glint = Path()..addArc(glintRect, -2.55, 1.18);
            g.secondaryPath(
              glint,
              fillable: false,
              strokeScale: 0.96,
              cutoutInSolid: true,
            );

            // Tiny trailing shimmer dot on the glint arc during motion.
            if (env > 0.02) {
              const dotAngle = -2.82;
              g.secondaryDot(
                Offset(
                  lensCenter.dx + math.cos(dotAngle) * glintR,
                  lensCenter.dy + math.sin(dotAngle) * glintR,
                ),
                0.78 * env,
                opacity: 0.9 * env,
                cutoutInSolid: true,
              );
            }
          },
        );
      },
    );
  },
);

// ── 3. Settings ──────────────────────────────────────────────────────────────

Path _buildGearPath({
  required Offset center,
  required int teeth,
  required double rOuter,
  required double rInner,
}) {
  final path = Path();
  final step = (math.pi * 2.0) / teeth;

  Offset pt(double angle, double radius) => Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );

  for (int i = 0; i < teeth; i++) {
    final base = i * step - math.pi / 2.0;
    final p0 = pt(base - step * 0.30, rInner);
    final p1 = pt(base - step * 0.17, rOuter);
    final p2 = pt(base + step * 0.17, rOuter);
    final p3 = pt(base + step * 0.30, rInner);

    if (i == 0) {
      path.moveTo(p0.dx, p0.dy);
    } else {
      path.lineTo(p0.dx, p0.dy);
    }
    path
      ..lineTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy)
      ..lineTo(p3.dx, p3.dy);
  }
  path.close();
  return path;
}

final BitsIconData bitsIconSettings = BitsIconData(
  id: 'settings',
  name: 'Settings',
  nameZh: '设置',
  category: BitsIconCategory.interfaceUi,
  tags: const [
    'settings',
    'gear',
    'cog',
    'preferences',
    'config',
    'options',
    'system',
    '设置',
    '齿轮',
    '配置',
    '偏好',
  ],
  defaultDuration: const Duration(milliseconds: 950),
  paint: (g, t) {
    final eased = iconEase(t);
    final p = iconPulse(t);
    const center = Offset(12, 12);

    // 90° eased rotation matches 8-tooth 45° symmetry seamlessly at t = 1.0.
    g.withTransform(
      pivot: center,
      angle: eased * (math.pi / 2.0),
      scale: 1.0 + 0.055 * p,
      draw: () {
        final gear = _buildGearPath(
          center: center,
          teeth: 8,
          rOuter: 8.6,
          rInner: 6.45,
        );
        g.primaryPath(gear);
      },
    );

    // Secondary inner ring + hub dot with subtle counter-breath.
    g.withTransform(
      pivot: center,
      scale: 1.0 - 0.07 * p,
      draw: () {
        g.secondaryCircle(
          center,
          3.15,
          linealFillAlpha: 0.24,
          flatFillAlpha: 0.92,
          cutoutInSolid: true,
        );
        if (g.style != BitsIconStyle.systemSolid) {
          g.secondaryDot(center, 1.05);
        } else {
          g.primaryDot(center, 1.05);
        }
      },
    );
  },
);

// ── 4. Menu ──────────────────────────────────────────────────────────────────

final BitsIconData bitsIconMenu = BitsIconData(
  id: 'menu',
  name: 'Menu',
  nameZh: '菜单',
  category: BitsIconCategory.interfaceUi,
  tags: const [
    'menu',
    'hamburger',
    'navigation',
    'drawer',
    'bars',
    'list',
    'sidebar',
    '菜单',
    '导航',
    '抽屉',
    '列表',
  ],
  defaultDuration: const Duration(milliseconds: 850),
  paint: (g, t) {
    final pTop = math.sin(iconInterval(t, 0.0, 0.72) * math.pi);
    final pMid = math.sin(iconInterval(t, 0.12, 0.88) * math.pi);
    final pBot = math.sin(iconInterval(t, 0.24, 1.0) * math.pi);

    // Top primary bar: slight right slide & trim.
    g.primaryLine(
      Offset(4.0 + 2.4 * pTop, 6.4),
      Offset(20.0 - 0.6 * pTop, 6.4),
      strokeScale: 1.1,
    );

    // Middle secondary bar: expands smoothly & glides like a tactile toggle.
    g.secondaryLine(
      Offset(4.0 + 1.8 * pMid, 12.0),
      Offset(17.2 + 2.8 * pMid, 12.0),
      strokeScale: 1.1,
    );

    // Bottom primary bar: staggered follow slide.
    g.primaryLine(
      Offset(4.0 + 1.0 * pBot, 17.6),
      Offset(20.0 - 2.6 * pBot, 17.6),
      strokeScale: 1.1,
    );
  },
);

// ── 5. Close ─────────────────────────────────────────────────────────────────

final BitsIconData bitsIconClose = BitsIconData(
  id: 'close',
  name: 'Close',
  nameZh: '关闭',
  category: BitsIconCategory.interfaceUi,
  tags: const [
    'close',
    'cancel',
    'dismiss',
    'exit',
    'cross',
    'remove',
    'x',
    '关闭',
    '取消',
    '退出',
    '叉号',
  ],
  defaultDuration: const Duration(milliseconds: 780),
  paint: (g, t) {
    final p = iconPulse(t);
    // 180° eased spin keeps both primary & secondary strokes aligned at t=1.0
    // while passing cleanly through 90° with a crisp pinch-pop.
    final angle = iconEase(t) * math.pi;
    final scale = 1.0 - 0.14 * p;

    g.withTransform(
      pivot: const Offset(12, 12),
      angle: angle,
      scale: scale,
      draw: () {
        // Primary `\` stroke.
        g.primaryLine(
          const Offset(5.6, 5.6),
          const Offset(18.4, 18.4),
          strokeScale: 1.18,
        );
        // Secondary `/` stroke.
        g.secondaryLine(
          const Offset(18.4, 5.6),
          const Offset(5.6, 18.4),
          strokeScale: 1.18,
        );
      },
    );
  },
);

// ── 6. Check ─────────────────────────────────────────────────────────────────

final BitsIconData bitsIconCheck = BitsIconData(
  id: 'check',
  name: 'Check',
  nameZh: '完成',
  category: BitsIconCategory.interfaceUi,
  tags: const [
    'check',
    'done',
    'complete',
    'success',
    'confirm',
    'tick',
    'verify',
    'ok',
    '完成',
    '确认',
    '成功',
    '勾选',
    '对勾',
  ],
  defaultDuration: const Duration(milliseconds: 900),
  paint: (g, t) {
    final p = iconPulse(t);
    const center = Offset(12, 12);

    // Primary outer ring breathes softly.
    g.withTransform(
      pivot: center,
      scale: 1.0 + 0.065 * p,
      draw: () {
        g.primaryCircle(
          center,
          8.5,
          linealFillAlpha: 0.12,
          flatFillAlpha: 0.2,
        );
      },
    );

    final checkPath = Path()
      ..moveTo(8.1, 12.25)
      ..lineTo(10.8, 15.0)
      ..lineTo(16.1, 9.2);

    // Always complete at rest (t == 0 or t == 1); during playback it zips out
    // smoothly then redraws cleanly from start to end with a crisp finish pop.
    if (t <= 0.001 || t >= 0.999) {
      g.drawTrimmedPath(
        checkPath,
        0.0,
        1.0,
        secondary: true,
        strokeScale: 1.15,
        cutoutInSolid: true,
      );
      return;
    }

    if (t < 0.18) {
      final outT = iconEase(iconInterval(t, 0.0, 0.18));
      g.drawTrimmedPath(
        checkPath,
        outT,
        1.0,
        secondary: true,
        strokeScale: 1.15,
        opacity: 1.0 - outT * 0.85,
        cutoutInSolid: true,
      );
    } else {
      final drawT = iconEase(iconInterval(t, 0.18, 0.78));
      final finishPop = math.sin(iconInterval(t, 0.64, 1.0) * math.pi);
      g.withTransform(
        pivot: center,
        scale: 1.0 + 0.12 * finishPop,
        draw: () {
          g.drawTrimmedPath(
            checkPath,
            0.0,
            drawT,
            secondary: true,
            strokeScale: 1.15,
            cutoutInSolid: true,
          );
        },
      );
    }
  },
);

// ── 7. Plus ──────────────────────────────────────────────────────────────────

final BitsIconData bitsIconPlus = BitsIconData(
  id: 'plus',
  name: 'Plus',
  nameZh: '新建',
  category: BitsIconCategory.interfaceUi,
  tags: const [
    'plus',
    'add',
    'new',
    'create',
    'insert',
    'more',
    'compose',
    '新建',
    '添加',
    '新增',
    '加号',
    '创建',
  ],
  defaultDuration: const Duration(milliseconds: 820),
  paint: (g, t) {
    final p = iconPulse(t);
    const center = Offset(12, 12);

    // Primary rounded square frame breathes gently.
    g.withTransform(
      pivot: center,
      scale: 1.0 + 0.05 * p,
      draw: () {
        g.primaryRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3.6, 3.6, 16.8, 16.8),
            const Radius.circular(4.4),
          ),
        );
      },
    );

    // Secondary bold `+` cross rotates 90° cleanly with a springy pop.
    final anticipate = math.sin(iconInterval(t, 0.0, 0.25) * math.pi);
    final pop = math.sin(iconInterval(t, 0.2, 0.88) * math.pi);
    final crossScale = 1.0 - 0.08 * anticipate + 0.16 * pop;

    g.withTransform(
      pivot: center,
      angle: iconEase(t) * (math.pi / 2.0),
      scale: crossScale,
      draw: () {
        g.secondaryLine(
          const Offset(8.0, 12.0),
          const Offset(16.0, 12.0),
          strokeScale: 1.14,
          cutoutInSolid: true,
        );
        g.secondaryLine(
          const Offset(12.0, 8.0),
          const Offset(12.0, 16.0),
          strokeScale: 1.14,
          cutoutInSolid: true,
        );
      },
    );
  },
);

// ── 8. Trash ─────────────────────────────────────────────────────────────────

final BitsIconData bitsIconTrash = BitsIconData(
  id: 'trash',
  name: 'Trash',
  nameZh: '删除',
  category: BitsIconCategory.interfaceUi,
  tags: const [
    'trash',
    'delete',
    'remove',
    'bin',
    'garbage',
    'discard',
    'clear',
    'erase',
    '删除',
    '垃圾桶',
    '移除',
    '清空',
  ],
  defaultDuration: const Duration(milliseconds: 920),
  paint: (g, t) {
    final p = iconPulse(t);

    // Primary bin body tilts subtly counter-clockwise with gentle squash.
    g.withTransform(
      pivot: const Offset(12.0, 20.2),
      angle: -0.055 * p,
      scaleX: 1.0 + 0.025 * p,
      scaleY: 1.0 - 0.035 * p,
      draw: () {
        final bin = Path()
          ..moveTo(6.5, 9.0)
          ..lineTo(17.5, 9.0)
          ..lineTo(16.8, 19.4)
          ..quadraticBezierTo(16.7, 20.8, 15.3, 20.8)
          ..lineTo(8.7, 20.8)
          ..quadraticBezierTo(7.3, 20.8, 7.2, 19.4)
          ..close();
        g.primaryPath(bin);

        // Two vertical inner ribs compress slightly during open.
        final ribTop = 11.8 + 0.55 * p;
        final ribBot = 17.8 - 0.35 * p;
        g.secondaryLine(
          Offset(10.3, ribTop),
          Offset(10.5, ribBot),
          strokeScale: 0.94,
          cutoutInSolid: true,
        );
        g.secondaryLine(
          Offset(13.7, ribTop),
          Offset(13.5, ribBot),
          strokeScale: 0.94,
          cutoutInSolid: true,
        );
      },
    );

    // Secondary hinged lid + handle pivots open upward around right hinge.
    g.withTransform(
      pivot: const Offset(17.8, 8.0),
      translate: Offset(0, -0.45 * p),
      angle: 0.34 * p,
      draw: () {
        final handle = Path()
          ..moveTo(9.6, 8.0)
          ..lineTo(9.6, 6.5)
          ..quadraticBezierTo(9.6, 5.5, 10.6, 5.5)
          ..lineTo(13.4, 5.5)
          ..quadraticBezierTo(14.4, 5.5, 14.4, 6.5)
          ..lineTo(14.4, 8.0);
        g.secondaryPath(handle, linealFillAlpha: 0.2, flatFillAlpha: 0.72);
        g.secondaryLine(
          const Offset(5.2, 8.0),
          const Offset(18.8, 8.0),
          strokeScale: 1.06,
        );
      },
    );
  },
);

// ── 9. Edit ──────────────────────────────────────────────────────────────────

final BitsIconData bitsIconEdit = BitsIconData(
  id: 'edit',
  name: 'Edit',
  nameZh: '编辑',
  category: BitsIconCategory.interfaceUi,
  tags: const [
    'edit',
    'pencil',
    'write',
    'compose',
    'modify',
    'rename',
    'draw',
    'pen',
    '编辑',
    '铅笔',
    '修改',
    '书写',
    '重命名',
  ],
  defaultDuration: const Duration(milliseconds: 1050),
  paint: (g, t) {
    final prepT = iconEase(iconInterval(t, 0.0, 0.14));
    final writeT = iconEase(iconInterval(t, 0.14, 0.74));
    final returnT = iconEase(iconInterval(t, 0.74, 1.0));

    // Animated secondary writing baseline along bottom.
    final linePath = Path()
      ..moveTo(4.0, 20.0)
      ..lineTo(20.0, 20.0);

    if (t <= 0.001 || t >= 0.999) {
      g.drawTrimmedPath(linePath, 0.0, 1.0, secondary: true, strokeScale: 1.05);
    } else if (t < 0.14) {
      g.drawTrimmedPath(
        linePath,
        0.0,
        1.0 - 0.88 * prepT,
        secondary: true,
        strokeScale: 1.05,
      );
    } else {
      g.drawTrimmedPath(
        linePath,
        0.0,
        0.12 + 0.88 * writeT,
        secondary: true,
        strokeScale: 1.05,
      );
    }

    // Pencil travel along baseline, scribbling then lifting back to rest.
    final travelX = (writeT * 5.8) * (1.0 - returnT);
    final writeEnv = math.sin(writeT * math.pi);
    final scribbleY = -math.sin(writeT * math.pi * 6.0).abs() * 0.5 * writeEnv;
    final scribbleAngle = math.sin(writeT * math.pi * 6.0) * 0.1 * writeEnv;
    final dipY = 0.55 * math.sin(prepT * math.pi);
    final liftReturnY = -1.45 * math.sin(returnT * math.pi);

    const tipOrigin = Offset(4.7, 17.5);

    g.withTransform(
      pivot: tipOrigin,
      translate: Offset(travelX, dipY + scribbleY + liftReturnY),
      angle: -math.pi / 4.0 + scribbleAngle,
      draw: () {
        final tx = tipOrigin.dx;
        final ty = tipOrigin.dy;

        // Primary pencil body silhouette (horizontal in local frame, rotated -45°).
        final body = Path()
          ..moveTo(tx, ty)
          ..lineTo(tx + 3.2, ty - 1.85)
          ..lineTo(tx + 11.4, ty - 1.85)
          ..quadraticBezierTo(tx + 12.9, ty - 1.85, tx + 12.9, ty - 0.45)
          ..lineTo(tx + 12.9, ty + 0.45)
          ..quadraticBezierTo(tx + 12.9, ty + 1.85, tx + 11.4, ty + 1.85)
          ..lineTo(tx + 3.2, ty + 1.85)
          ..close();
        g.primaryPath(body);

        // Secondary graphite tip & ferrule collar band.
        final tip = Path()
          ..moveTo(tx, ty)
          ..lineTo(tx + 3.1, ty - 1.72)
          ..lineTo(tx + 3.1, ty + 1.72)
          ..close();
        g.secondaryPath(
          tip,
          linealFillAlpha: 0.34,
          flatFillAlpha: 0.92,
          cutoutInSolid: true,
        );
        g.secondaryLine(
          Offset(tx + 9.8, ty - 1.72),
          Offset(tx + 9.8, ty + 1.72),
          strokeScale: 0.94,
          cutoutInSolid: true,
        );
      },
    );
  },
);

// ── 10. Copy ─────────────────────────────────────────────────────────────────

final BitsIconData bitsIconCopy = BitsIconData(
  id: 'copy',
  name: 'Copy',
  nameZh: '复制',
  category: BitsIconCategory.interfaceUi,
  tags: const [
    'copy',
    'duplicate',
    'clone',
    'clipboard',
    'paste',
    'document',
    'files',
    '复制',
    '拷贝',
    '剪贴板',
    '副本',
  ],
  defaultDuration: const Duration(milliseconds: 880),
  paint: (g, t) {
    final p = math.sin(iconEase(t) * math.pi);
    final ox = -1.45 * p;
    final oy = -1.45 * p;

    // Secondary overlapping back card wrapping cleanly behind front card.
    final bx = 4.4 + ox;
    final by = 4.0 + oy;
    const r = 2.0;
    final backCard = Path()
      ..moveTo(8.6, by + 12.2)
      ..lineTo(bx + r, by + 12.2)
      ..quadraticBezierTo(bx, by + 12.2, bx, by + 12.2 - r)
      ..lineTo(bx, by + r)
      ..quadraticBezierTo(bx, by, bx + r, by)
      ..lineTo(bx + 10.8 - r, by)
      ..quadraticBezierTo(bx + 10.8, by, bx + 10.8, by + r)
      ..lineTo(bx + 10.8, 7.6);
    g.secondaryPath(backCard, fillable: false, strokeScale: 1.05);

    // Primary front rounded document card subtly pulses.
    g.withTransform(
      pivot: const Offset(14.1, 13.8),
      translate: Offset(0.45 * p, 0.45 * p),
      scale: 1.0 + 0.045 * p,
      draw: () {
        g.primaryRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(8.6, 7.6, 11.0, 12.4),
            const Radius.circular(2.2),
          ),
        );

        // Subtle secondary text lines inside the front card.
        g.secondaryLine(
          const Offset(11.3, 12.2),
          const Offset(16.9, 12.2),
          strokeScale: 0.88,
          cutoutInSolid: true,
        );
        g.secondaryLine(
          const Offset(11.3, 15.4),
          const Offset(15.2, 15.4),
          strokeScale: 0.88,
          cutoutInSolid: true,
        );
      },
    );
  },
);

// ── 11. Filter ───────────────────────────────────────────────────────────────

final BitsIconData bitsIconFilter = BitsIconData(
  id: 'filter',
  name: 'Filter',
  nameZh: '筛选',
  category: BitsIconCategory.interfaceUi,
  tags: const [
    'filter',
    'funnel',
    'sort',
    'refine',
    'sieve',
    'facet',
    'query',
    '筛选',
    '过滤',
    '漏斗',
    '排序',
  ],
  defaultDuration: const Duration(milliseconds: 950),
  paint: (g, t) {
    final p = iconPulse(t);
    final wobble = iconSwing(t, cycles: 1.5, decay: 2.0) * 0.085;

    // Secondary top intake bar dips slightly as items enter the funnel.
    final barTrim = 1.4 * p;
    g.secondaryLine(
      Offset(4.0 + barTrim, 4.3 + 0.7 * p),
      Offset(20.0 - barTrim, 4.3 + 0.7 * p),
      strokeScale: 1.08,
    );

    // Primary funnel silhouette.
    g.withTransform(
      pivot: const Offset(12, 11),
      angle: wobble,
      draw: () {
        final funnel = Path()
          ..moveTo(4.4, 6.4)
          ..lineTo(19.6, 6.4)
          ..lineTo(13.9, 12.7)
          ..lineTo(13.9, 17.8)
          ..lineTo(10.1, 19.4)
          ..lineTo(10.1, 12.7)
          ..close();
        g.primaryPath(funnel);
      },
    );

    // Falling filtered secondary droplet below spout during animation.
    final dropT = iconInterval(t, 0.22, 0.92);
    if (dropT > 0.001 && dropT < 0.999) {
      final dropEase = dropT * dropT;
      final dropAlpha = math.sin(dropT * math.pi);
      final dropY = 17.8 + 3.4 * dropEase;
      final dropR = 0.65 + 0.75 * math.sin(math.min(dropT * 1.4, 1.0) * math.pi * 0.5);

      final droplet = Path()
        ..moveTo(12.0, dropY - dropR * 1.35)
        ..quadraticBezierTo(
          12.0 + dropR,
          dropY,
          12.0,
          dropY + dropR,
        )
        ..quadraticBezierTo(
          12.0 - dropR,
          dropY,
          12.0,
          dropY - dropR * 1.35,
        )
        ..close();
      g.secondaryPath(
        droplet,
        linealFillAlpha: 0.45,
        flatFillAlpha: 0.95,
        strokeScale: 0.85,
        opacity: dropAlpha,
      );
    }
  },
);

// ── 12. Sliders ──────────────────────────────────────────────────────────────

final BitsIconData bitsIconSliders = BitsIconData(
  id: 'sliders',
  name: 'Sliders',
  nameZh: '调节',
  category: BitsIconCategory.interfaceUi,
  tags: const [
    'sliders',
    'tune',
    'adjust',
    'controls',
    'equalizer',
    'mixer',
    'parameters',
    '调节',
    '滑块',
    '参数',
    '均衡器',
    '调优',
  ],
  defaultDuration: const Duration(milliseconds: 1000),
  paint: (g, t) {
    final wave = math.sin(t * math.pi * 2.0);
    final knobPop = 1.0 + 0.08 * wave.abs();
    const railLeft = 3.8;
    const railRight = 20.2;
    const knobRadius = 2.05;

    void drawRow(double y, double knobX) {
      final leftEnd = knobX - knobRadius;
      final rightStart = knobX + knobRadius;
      if (leftEnd > railLeft + 0.2) {
        g.primaryLine(Offset(railLeft, y), Offset(leftEnd, y));
      }
      if (rightStart < railRight - 0.2) {
        g.primaryLine(Offset(rightStart, y), Offset(railRight, y));
      }
      g.withTransform(
        pivot: Offset(knobX, y),
        scale: knobPop,
        draw: () {
          g.secondaryCircle(
            Offset(knobX, y),
            knobRadius,
            linealFillAlpha: 0.3,
            flatFillAlpha: 0.94,
            cutoutInSolid: false,
          );
        },
      );
    }

    // Top slides right, middle slides left, bottom slides right seamlessly.
    drawRow(6.2, 9.6 + 3.0 * wave);
    drawRow(12.0, 14.4 - 3.0 * wave);
    drawRow(17.8, 10.4 + 3.2 * wave);
  },
);

// ── 13. Lock ─────────────────────────────────────────────────────────────────

final BitsIconData bitsIconLock = BitsIconData(
  id: 'lock',
  name: 'Lock',
  nameZh: '锁定',
  category: BitsIconCategory.interfaceUi,
  tags: const [
    'lock',
    'secure',
    'security',
    'private',
    'password',
    'padlock',
    'protect',
    'privacy',
    '锁定',
    '安全',
    '密码',
    '私密',
    '保护',
  ],
  defaultDuration: const Duration(milliseconds: 900),
  paint: (g, t) {
    // Shackle lifts smoothly during first half then snaps down firmly.
    final lift = math.sin(iconInterval(t, 0.0, 0.56) * math.pi);
    final impactT = iconInterval(t, 0.48, 1.0);
    final squash = math.sin(impactT * math.pi) * math.exp(-2.2 * impactT);

    // Secondary U-shackle behind padlock body.
    g.withTransform(
      translate: Offset(0, -1.35 * lift + 0.35 * squash),
      draw: () {
        final shackle = Path()
          ..moveTo(8.4, 10.6)
          ..lineTo(8.4, 7.6)
          ..arcTo(
            Rect.fromCircle(center: const Offset(12.0, 7.6), radius: 3.6),
            math.pi,
            math.pi,
            false,
          )
          ..lineTo(15.6, 10.6);
        g.secondaryPath(shackle, fillable: false, strokeScale: 1.08);
      },
    );

    // Primary padlock body + inner keyhole with subtle click squash/rebound.
    g.withTransform(
      pivot: const Offset(12.0, 20.2),
      translate: Offset(0, 0.5 * squash),
      scaleX: 1.0 + 0.075 * squash,
      scaleY: 1.0 - 0.085 * squash,
      draw: () {
        g.primaryRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(5.2, 10.4, 13.6, 10.0),
            const Radius.circular(2.5),
          ),
        );

        g.withTransform(
          pivot: const Offset(12.0, 15.4),
          scale: 1.0 + 0.14 * squash,
          draw: () {
            g.secondaryDot(
              const Offset(12.0, 14.4),
              1.35,
              cutoutInSolid: true,
            );
            g.secondaryLine(
              const Offset(12.0, 15.2),
              const Offset(12.0, 17.5),
              strokeScale: 0.98,
              cutoutInSolid: true,
            );
          },
        );
      },
    );
  },
);

// ── 14. Unlock ───────────────────────────────────────────────────────────────

final BitsIconData bitsIconUnlock = BitsIconData(
  id: 'unlock',
  name: 'Unlock',
  nameZh: '解锁',
  category: BitsIconCategory.interfaceUi,
  tags: const [
    'unlock',
    'open',
    'access',
    'padlock',
    'key',
    'permission',
    'release',
    '解锁',
    '打开',
    '权限',
    '开锁',
  ],
  defaultDuration: const Duration(milliseconds: 900),
  paint: (g, t) {
    final p = iconPulse(t);

    // Secondary open U-shackle lifts higher and pivots open cleanly around left leg.
    g.withTransform(
      pivot: const Offset(8.4, 10.4),
      translate: Offset(0, -0.65 * p),
      angle: -0.26 * p,
      draw: () {
        final shackle = Path()
          ..moveTo(8.4, 10.6)
          ..lineTo(8.4, 7.6)
          ..arcTo(
            Rect.fromCircle(center: const Offset(12.0, 7.6), radius: 3.6),
            math.pi,
            math.pi,
            false,
          )
          ..lineTo(15.6, 8.2);
        g.secondaryPath(shackle, fillable: false, strokeScale: 1.08);
      },
    );

    // Primary padlock body tilts slightly as shackle springs open.
    g.withTransform(
      pivot: const Offset(12.0, 15.4),
      angle: 0.04 * p,
      draw: () {
        g.primaryRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(5.2, 10.4, 13.6, 10.0),
            const Radius.circular(2.5),
          ),
        );

        // Secondary keyhole pulses brightly.
        g.withTransform(
          pivot: const Offset(12.0, 15.4),
          scale: 1.0 + 0.16 * p,
          draw: () {
            g.secondaryDot(
              const Offset(12.0, 14.4),
              1.35,
              cutoutInSolid: true,
            );
            g.secondaryLine(
              const Offset(12.0, 15.2),
              const Offset(12.0, 17.5),
              strokeScale: 0.98,
              cutoutInSolid: true,
            );
          },
        );
      },
    );
  },
);

// ── 15. Eye ──────────────────────────────────────────────────────────────────

final BitsIconData bitsIconEye = BitsIconData(
  id: 'eye',
  name: 'Eye',
  nameZh: '查看',
  category: BitsIconCategory.interfaceUi,
  tags: const [
    'eye',
    'view',
    'watch',
    'preview',
    'visible',
    'show',
    'look',
    'inspect',
    'visibility',
    '查看',
    '预览',
    '眼睛',
    '可见',
    '显示',
  ],
  defaultDuration: const Duration(milliseconds: 980),
  paint: (g, t) {
    // Smooth realistic blink centered at t = 0.45.
    final blinkWave = math.sin(iconInterval(t, 0.28, 0.62) * math.pi);
    final blink = blinkWave * blinkWave;
    final eyeScaleY = 1.0 - 0.88 * blink;

    // Subtle iris glance right before blink, then left after reopening.
    final glanceRight = math.sin(iconInterval(t, 0.0, 0.34) * math.pi);
    final glanceLeft = math.sin(iconInterval(t, 0.58, 1.0) * math.pi);
    final glanceX = 1.35 * glanceRight - 1.15 * glanceLeft;

    g.withTransform(
      pivot: const Offset(12, 12),
      scaleY: eyeScaleY,
      draw: () {
        // Primary almond eye contour.
        final almond = Path()
          ..moveTo(2.8, 12.0)
          ..cubicTo(5.6, 5.8, 18.4, 5.8, 21.2, 12.0)
          ..cubicTo(18.4, 18.2, 5.6, 18.2, 2.8, 12.0)
          ..close();
        g.primaryPath(almond);

        // Secondary iris + crisp pupil gliding inside the eye.
        final irisOpacity = ((eyeScaleY - 0.14) / 0.22).clamp(0.0, 1.0);
        if (irisOpacity > 0.01) {
          final irisCenter = Offset(12.0 + glanceX, 12.0);
          g.secondaryCircle(
            irisCenter,
            3.1,
            linealFillAlpha: 0.28,
            flatFillAlpha: 0.92,
            opacity: irisOpacity,
            cutoutInSolid: true,
          );
          g.primaryDot(
            Offset(12.0 + glanceX * 1.12, 12.0),
            1.28,
            opacity: irisOpacity,
          );
        }
      },
    );
  },
);

/// Complete 15-icon Interface & UI pack (`BitsIconCategory.interfaceUi`).
final List<BitsIconData> uiIconsPack = [
  bitsIconHome,
  bitsIconSearch,
  bitsIconSettings,
  bitsIconMenu,
  bitsIconClose,
  bitsIconCheck,
  bitsIconPlus,
  bitsIconTrash,
  bitsIconEdit,
  bitsIconCopy,
  bitsIconFilter,
  bitsIconSliders,
  bitsIconLock,
  bitsIconUnlock,
  bitsIconEye,
];
