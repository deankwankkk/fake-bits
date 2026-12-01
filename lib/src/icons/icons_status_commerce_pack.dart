import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'bits_icon_types.dart';

// ── Status & Energy (9 icons) ─────────────────────────────────────────────────

/// Heart icon with Lordicon-style lub-dub double heartbeat, pulsing inner
/// highlight arc, and popping corner sparkles.
final BitsIconData bitsIconHeart = BitsIconData(
  id: 'heart',
  name: 'Heart',
  nameZh: '点赞收藏',
  category: BitsIconCategory.status,
  tags: const [
    'heart',
    'like',
    'love',
    'favorite',
    'wishlist',
    'health',
    'pulse',
    '点赞',
    '收藏',
    '爱心',
    '喜欢',
    '心动',
  ],
  defaultDuration: const Duration(milliseconds: 950),
  paint: (g, t) {
    final beat = iconDoublePulse(t);
    final scale = 1.0 + 0.16 * beat;

    final heart = Path()
      ..moveTo(12.0, 7.4)
      ..cubicTo(10.3, 4.6, 5.5, 4.7, 4.0, 7.8)
      ..cubicTo(2.7, 10.6, 4.6, 14.3, 12.0, 19.9)
      ..cubicTo(19.4, 14.3, 21.3, 10.6, 20.0, 7.8)
      ..cubicTo(18.5, 4.7, 13.7, 4.6, 12.0, 7.4)
      ..close();

    final highlight = Path()
      ..moveTo(6.7, 9.7)
      ..quadraticBezierTo(6.9, 7.4, 9.3, 7.3);

    g.withTransform(
      pivot: const Offset(12.0, 12.6),
      scale: scale,
      draw: () {
        g.primaryPath(heart);
        g.secondaryPath(
          highlight,
          fillable: false,
          cutoutInSolid: true,
          strokeScale: 0.85 + 0.18 * beat,
        );
      },
    );

    if (beat > 0.02) {
      final spark1 = iconSparklePath(
        Offset(19.5 + 0.7 * beat, 4.9 - 0.7 * beat),
        1.55 * beat,
      );
      g.secondaryPath(
        spark1,
        fillable: true,
        strokeScale: 0.65,
        opacity: (beat * 1.25).clamp(0.0, 1.0),
      );
    }

    final pop2 = iconPulse(iconInterval(t, 0.24, 0.88));
    if (pop2 > 0.02) {
      final spark2 = iconSparklePath(
        Offset(4.5 - 0.55 * pop2, 16.9 + 0.45 * pop2),
        1.25 * pop2,
      );
      g.secondaryPath(
        spark2,
        fillable: true,
        strokeScale: 0.6,
        opacity: (pop2 * 1.15).clamp(0.0, 1.0),
      );
    }
  },
);

/// 5-point star icon with crisp bounce, gentle rotational swing, inner star
/// glint, and radiating outer burst rays during pulse.
final BitsIconData bitsIconStar = BitsIconData(
  id: 'star',
  name: 'Star',
  nameZh: '星标',
  category: BitsIconCategory.status,
  tags: const [
    'star',
    'rating',
    'favorite',
    'bookmark',
    'featured',
    'award',
    'highlight',
    '星标',
    '评分',
    '收藏',
    '精选',
    '星星',
  ],
  defaultDuration: const Duration(milliseconds: 900),
  paint: (g, t) {
    final pulse = iconPulse(t);
    final swing = iconSwing(t, cycles: 1.5, decay: 2.0);
    final scale = 1.0 + 0.15 * pulse;
    final angle = 0.22 * swing;

    const center = Offset(12.0, 12.4);
    const outerR = 8.4;
    const innerR = 3.75;

    final star = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? outerR : innerR;
      final a = -math.pi / 2 + i * (math.pi / 5);
      final x = center.dx + r * math.cos(a);
      final y = center.dy + r * math.sin(a);
      if (i == 0) {
        star.moveTo(x, y);
      } else {
        star.lineTo(x, y);
      }
    }
    star.close();

    g.withTransform(
      pivot: center,
      angle: angle,
      scale: scale,
      draw: () {
        g.primaryPath(star);
        g.withTransform(
          pivot: center,
          angle: -0.35 * swing,
          scale: 1.0 + 0.22 * pulse,
          draw: () {
            final glint = iconSparklePath(center, 2.05);
            g.secondaryPath(
              glint,
              fillable: true,
              strokeScale: 0.72,
              cutoutInSolid: true,
            );
          },
        );
      },
    );

    if (pulse > 0.02) {
      final rayStart = 6.2 + 1.5 * pulse;
      final rayEnd = 7.4 + 2.3 * pulse;
      for (var i = 0; i < 5; i++) {
        final a = -math.pi / 2 + math.pi / 5 + i * (math.pi * 2 / 5) + angle * 0.5;
        final cosA = math.cos(a);
        final sinA = math.sin(a);
        g.secondaryLine(
          Offset(center.dx + rayStart * cosA, center.dy + rayStart * sinA),
          Offset(center.dx + rayEnd * cosA, center.dy + rayEnd * sinA),
          strokeScale: 0.78,
          opacity: (pulse * 1.1).clamp(0.0, 1.0),
        );
      }
    }
  },
);

/// Organic flame icon with outer sway & vertical stretch paired with a
/// double-frequency dancing inner flame tongue and rising ember.
final BitsIconData bitsIconFlame = BitsIconData(
  id: 'flame',
  name: 'Flame',
  nameZh: '热门火焰',
  category: BitsIconCategory.status,
  tags: const [
    'flame',
    'fire',
    'hot',
    'trending',
    'streak',
    'energy',
    'burn',
    '热门',
    '火焰',
    '爆款',
    '能量',
    '趋势',
  ],
  defaultDuration: const Duration(milliseconds: 950),
  paint: (g, t) {
    final env = iconPulse(t);
    final outerSway = 0.08 * math.sin(t * math.pi * 2.0) * env;
    final outerScaleY =
        1.0 + 0.07 * env + 0.04 * math.sin(t * math.pi * 4.0) * env;
    final outerScaleX = 1.0 - 0.03 * env;

    final innerSway = -0.14 * math.sin(t * math.pi * 4.0) * env;
    final innerScaleY =
        1.0 + 0.14 * env + 0.09 * math.sin(t * math.pi * 6.0) * env;
    final innerScaleX = 1.0 - 0.06 * env;

    final outerFlame = Path()
      ..moveTo(12.4, 3.4)
      ..cubicTo(15.2, 6.2, 18.8, 9.5, 18.8, 14.0)
      ..cubicTo(18.8, 18.0, 15.8, 20.6, 12.0, 20.6)
      ..cubicTo(8.1, 20.6, 5.2, 17.9, 5.2, 14.0)
      ..cubicTo(5.2, 11.4, 6.4, 9.2, 7.9, 7.6)
      ..cubicTo(7.9, 9.2, 8.6, 10.3, 9.5, 10.6)
      ..cubicTo(9.2, 7.9, 10.6, 5.2, 12.4, 3.4)
      ..close();

    final innerTongue = Path()
      ..moveTo(12.0, 11.2)
      ..cubicTo(13.8, 12.9, 14.9, 14.6, 14.9, 16.3)
      ..cubicTo(14.9, 18.0, 13.6, 19.1, 12.0, 19.1)
      ..cubicTo(10.4, 19.1, 9.1, 18.0, 9.1, 16.3)
      ..cubicTo(9.1, 14.6, 10.2, 12.9, 12.0, 11.2)
      ..close();

    g.withTransform(
      pivot: const Offset(12.0, 20.6),
      angle: outerSway,
      scaleX: outerScaleX,
      scaleY: outerScaleY,
      draw: () => g.primaryPath(outerFlame),
    );

    g.withTransform(
      pivot: const Offset(12.0, 19.1),
      angle: innerSway,
      scaleX: innerScaleX,
      scaleY: innerScaleY,
      draw: () => g.secondaryPath(innerTongue, cutoutInSolid: true),
    );

    if (env > 0.03) {
      g.secondaryDot(
        Offset(16.0 + 0.5 * math.sin(t * math.pi * 4.0), 5.6 - 1.7 * env),
        0.85 * env,
        opacity: env,
      );
    }
  },
);

/// Lordicon-signature 45°-angled rocket with hull, side fins, porthole,
/// flickering exhaust flame tear, and diagonal thrust streaks.
final BitsIconData bitsIconRocket = BitsIconData(
  id: 'rocket',
  name: 'Rocket',
  nameZh: '火箭启动',
  category: BitsIconCategory.status,
  tags: const [
    'rocket',
    'launch',
    'deploy',
    'boost',
    'fast',
    'startup',
    'ship',
    '火箭',
    '启动',
    '发布',
    '加速',
    '上线',
  ],
  defaultDuration: const Duration(milliseconds: 950),
  paint: (g, t) {
    final env = iconPulse(t);
    final thrust = -1.45 * env + 0.42 * math.sin(t * math.pi * 8.0) * env;
    final jitterX = 0.22 * math.sin(t * math.pi * 10.0) * env;

    final hull = Path()
      ..moveTo(12.0, 3.2)
      ..cubicTo(14.5, 5.4, 15.3, 8.2, 15.2, 12.3)
      ..lineTo(14.2, 15.1)
      ..lineTo(9.8, 15.1)
      ..lineTo(8.8, 12.3)
      ..cubicTo(8.7, 8.2, 9.5, 5.4, 12.0, 3.2)
      ..close();

    final leftFin = Path()
      ..moveTo(8.8, 11.4)
      ..lineTo(6.3, 13.8)
      ..lineTo(6.9, 15.5)
      ..lineTo(9.8, 14.8)
      ..close();

    final rightFin = Path()
      ..moveTo(15.2, 11.4)
      ..lineTo(17.7, 13.8)
      ..lineTo(17.1, 15.5)
      ..lineTo(14.2, 14.8)
      ..close();

    final exhaust = Path()
      ..moveTo(10.6, 16.0)
      ..quadraticBezierTo(12.0, 16.6, 13.4, 16.0)
      ..cubicTo(13.8, 17.8, 13.0, 19.3, 12.0, 20.5)
      ..cubicTo(11.0, 19.3, 10.2, 17.8, 10.6, 16.0)
      ..close();

    g.withTransform(
      pivot: const Offset(12.0, 12.0),
      angle: math.pi / 4.0,
      draw: () {
        // Exhaust flame flickers and extends dynamically along the thrust axis.
        g.withTransform(
          pivot: const Offset(12.0, 16.0),
          translate: Offset(jitterX * 0.5, thrust * 0.6),
          scaleX: 1.0 + 0.1 * env,
          scaleY: 1.0 + 0.34 * env + 0.16 * math.sin(t * math.pi * 10.0) * env,
          draw: () => g.secondaryPath(exhaust),
        );

        // Diagonal thrust streaks zip past the nozzle during ignition.
        if (env > 0.03) {
          final streakShift = 1.6 * env;
          g.secondaryLine(
            Offset(8.1, 16.8 + streakShift),
            Offset(8.1, 19.1 + streakShift),
            strokeScale: 0.78,
            opacity: 0.85 * env,
          );
          g.secondaryLine(
            Offset(15.9, 16.8 + streakShift),
            Offset(15.9, 19.1 + streakShift),
            strokeScale: 0.78,
            opacity: 0.85 * env,
          );
        }

        // Rocket hull, fins, and porthole vibrate along the 45° thrust vector.
        g.withTransform(
          translate: Offset(jitterX, thrust),
          draw: () {
            g.primaryPath(leftFin);
            g.primaryPath(rightFin);
            g.primaryPath(hull);
            g.secondaryCircle(
              const Offset(12.0, 9.6),
              1.65,
              cutoutInSolid: true,
            );
          },
        );
      },
    );
  },
);

/// Championship trophy icon with cup body, handles, pedestal, center emblem,
/// victorious lift & rock swing, and celebratory sparkles.
final BitsIconData bitsIconTrophy = BitsIconData(
  id: 'trophy',
  name: 'Trophy',
  nameZh: '荣誉奖杯',
  category: BitsIconCategory.status,
  tags: const [
    'trophy',
    'award',
    'winner',
    'champion',
    'prize',
    'achievement',
    'rank',
    '荣誉',
    '奖杯',
    '冠军',
    '成就',
    '排行',
  ],
  defaultDuration: const Duration(milliseconds: 950),
  paint: (g, t) {
    final pulse = iconPulse(t);
    final swing = iconSwing(t, cycles: 2.0, decay: 2.0);

    final cup = Path()
      ..moveTo(7.2, 4.9)
      ..lineTo(16.8, 4.9)
      ..lineTo(16.6, 9.2)
      ..cubicTo(16.5, 12.4, 14.6, 14.1, 12.0, 14.1)
      ..cubicTo(9.4, 14.1, 7.5, 12.4, 7.4, 9.2)
      ..close();

    final leftHandle = Path()
      ..moveTo(7.3, 6.2)
      ..cubicTo(4.0, 6.2, 3.8, 10.6, 7.5, 11.0);

    final rightHandle = Path()
      ..moveTo(16.7, 6.2)
      ..cubicTo(20.0, 6.2, 20.2, 10.6, 16.5, 11.0);

    final pedestal = RRect.fromLTRBR(
      8.0,
      17.4,
      16.0,
      20.2,
      const Radius.circular(1.2),
    );

    g.withTransform(
      pivot: const Offset(12.0, 18.8),
      translate: Offset(0.0, -1.15 * pulse),
      angle: 0.16 * swing,
      draw: () {
        g.primaryPath(leftHandle, fillable: false);
        g.primaryPath(rightHandle, fillable: false);
        g.primaryLine(const Offset(12.0, 14.1), const Offset(12.0, 17.4));
        g.primaryRRect(pedestal);
        g.primaryPath(cup);

        g.withTransform(
          pivot: const Offset(12.0, 9.2),
          scale: 1.0 + 0.22 * pulse,
          draw: () {
            final emblem = iconSparklePath(const Offset(12.0, 9.2), 2.1);
            g.secondaryPath(
              emblem,
              fillable: true,
              strokeScale: 0.72,
              cutoutInSolid: true,
            );
          },
        );
      },
    );

    if (pulse > 0.03) {
      final leftSpark = iconSparklePath(
        Offset(5.8 - 0.5 * pulse, 3.6 - 0.6 * pulse),
        1.35 * pulse,
      );
      final rightSpark = iconSparklePath(
        Offset(18.2 + 0.5 * pulse, 3.6 - 0.6 * pulse),
        1.35 * pulse,
      );
      g.secondaryPath(
        leftSpark,
        fillable: true,
        strokeScale: 0.6,
        opacity: (pulse * 1.15).clamp(0.0, 1.0),
      );
      g.secondaryPath(
        rightSpark,
        fillable: true,
        strokeScale: 0.6,
        opacity: (pulse * 1.15).clamp(0.0, 1.0),
      );
      g.secondaryDot(
        Offset(12.0, 2.7 - 0.6 * pulse),
        0.75 * pulse,
        opacity: pulse,
      );
    }
  },
);

/// Sun icon with breathing center core and 8 radial sunbeams rotating cleanly
/// by 45° for a seamless loop.
final BitsIconData bitsIconSun = BitsIconData(
  id: 'sun',
  name: 'Sun',
  nameZh: '浅色太阳',
  category: BitsIconCategory.status,
  tags: const [
    'sun',
    'light',
    'day',
    'brightness',
    'theme',
    'weather',
    'sunny',
    '浅色',
    '太阳',
    '亮色',
    '白天',
    '主题',
  ],
  defaultDuration: const Duration(milliseconds: 950),
  paint: (g, t) {
    final pulse = iconPulse(t);
    final rot = iconEase(t) * (math.pi / 4.0);
    const center = Offset(12.0, 12.0);

    g.primaryCircle(center, 4.3 + 0.42 * pulse);

    final rStart = 6.9 + 0.35 * pulse;
    final rEnd = 9.0 + 0.65 * pulse;
    for (var i = 0; i < 8; i++) {
      final a = rot + i * (math.pi / 4.0);
      final cosA = math.cos(a);
      final sinA = math.sin(a);
      g.secondaryLine(
        Offset(center.dx + rStart * cosA, center.dy + rStart * sinA),
        Offset(center.dx + rEnd * cosA, center.dy + rEnd * sinA),
      );
    }
  },
);

/// Smooth crescent moon cradling two out-of-phase twinkling 4-point stars.
final BitsIconData bitsIconMoon = BitsIconData(
  id: 'moon',
  name: 'Moon',
  nameZh: '深色月亮',
  category: BitsIconCategory.status,
  tags: const [
    'moon',
    'dark',
    'night',
    'sleep',
    'theme',
    'crescent',
    'stars',
    '深色',
    '月亮',
    '暗黑',
    '夜间',
    '主题',
  ],
  defaultDuration: const Duration(milliseconds: 1000),
  paint: (g, t) {
    final swing = iconSwing(t, cycles: 1.5, decay: 1.8);
    final twinkle1 = iconPulse(iconInterval(t, 0.0, 0.66));
    final twinkle2 = iconPulse(iconInterval(t, 0.32, 0.98));

    final crescent = Path()
      ..moveTo(9.83, 4.86)
      ..arcToPoint(
        const Offset(18.38, 16.00),
        radius: const Radius.circular(7.6),
        largeArc: true,
        clockwise: false,
      )
      ..arcToPoint(
        const Offset(9.83, 4.86),
        radius: const Radius.circular(7.15),
        largeArc: false,
        clockwise: true,
      )
      ..close();

    g.withTransform(
      pivot: const Offset(11.8, 12.2),
      angle: 0.14 * swing,
      draw: () => g.primaryPath(crescent),
    );

    const star1Center = Offset(16.2, 7.5);
    g.withTransform(
      pivot: star1Center,
      angle: 0.25 * twinkle1,
      scale: 1.0 + 0.32 * twinkle1,
      draw: () {
        g.secondaryPath(
          iconSparklePath(star1Center, 2.05),
          fillable: true,
          strokeScale: 0.72,
        );
      },
    );

    const star2Center = Offset(19.3, 10.6);
    g.withTransform(
      pivot: star2Center,
      angle: -0.25 * twinkle2,
      scale: 1.0 + 0.38 * twinkle2,
      draw: () {
        g.secondaryPath(
          iconSparklePath(star2Center, 1.3),
          fillable: true,
          strokeScale: 0.65,
        );
      },
    );
  },
);

/// Heraldic security shield with confident pulse and crisp redrawing
/// checkmark that remains 100% visible at rest.
final BitsIconData bitsIconShield = BitsIconData(
  id: 'shield',
  name: 'Shield',
  nameZh: '安全防护',
  category: BitsIconCategory.status,
  tags: const [
    'shield',
    'security',
    'protect',
    'verified',
    'safe',
    'trust',
    'guard',
    '安全',
    '防护',
    '认证',
    '隐私',
    '保障',
  ],
  defaultDuration: const Duration(milliseconds: 950),
  paint: (g, t) {
    final pulse = iconPulse(t);

    final shield = Path()
      ..moveTo(12.0, 3.2)
      ..quadraticBezierTo(15.6, 5.1, 19.2, 5.9)
      ..lineTo(19.2, 11.4)
      ..cubicTo(19.2, 16.0, 16.2, 19.0, 12.0, 20.8)
      ..cubicTo(7.8, 19.0, 4.8, 16.0, 4.8, 11.4)
      ..lineTo(4.8, 5.9)
      ..quadraticBezierTo(8.4, 5.1, 12.0, 3.2)
      ..close();

    final check = Path()
      ..moveTo(8.6, 11.9)
      ..lineTo(11.1, 14.4)
      ..lineTo(15.7, 9.5);

    g.withTransform(
      pivot: const Offset(12.0, 12.0),
      scale: 1.0 + 0.09 * pulse,
      draw: () {
        g.primaryPath(shield);

        if (t <= 0.001 || t >= 0.999) {
          g.drawTrimmedPath(
            check,
            0.0,
            1.0,
            secondary: true,
            cutoutInSolid: true,
          );
        } else if (t < 0.25) {
          final wipeOut = iconEase(iconInterval(t, 0.0, 0.24));
          g.drawTrimmedPath(
            check,
            wipeOut,
            1.0,
            secondary: true,
            cutoutInSolid: true,
          );
        } else {
          final drawIn = iconEase(iconInterval(t, 0.28, 0.84));
          final settlePop = 1.0 + 0.08 * iconPulse(iconInterval(t, 0.72, 1.0));
          g.withTransform(
            pivot: const Offset(12.0, 12.0),
            scale: settlePop,
            draw: () {
              g.drawTrimmedPath(
                check,
                0.0,
                drawIn,
                secondary: true,
                cutoutInSolid: true,
              );
            },
          );
        }
      },
    );
  },
);

/// Rounded warning triangle with urgent micro-shake and bouncing exclamation
/// stem & dot.
final BitsIconData bitsIconAlert = BitsIconData(
  id: 'alert',
  name: 'Alert',
  nameZh: '告警提示',
  category: BitsIconCategory.status,
  tags: const [
    'alert',
    'warning',
    'caution',
    'error',
    'danger',
    'exclamation',
    'notice',
    '告警',
    '警告',
    '提示',
    '异常',
    '风险',
  ],
  defaultDuration: const Duration(milliseconds: 850),
  paint: (g, t) {
    final pulse = iconPulse(t);
    final shake = iconSwing(t, cycles: 3.0, decay: 2.0);
    final bounce = iconDoublePulse(t);

    final triangle = Path()
      ..moveTo(10.6, 5.0)
      ..quadraticBezierTo(12.0, 2.6, 13.4, 5.0)
      ..lineTo(20.0, 17.0)
      ..quadraticBezierTo(21.3, 19.4, 18.6, 19.4)
      ..lineTo(5.4, 19.4)
      ..quadraticBezierTo(2.7, 19.4, 4.0, 17.0)
      ..close();

    g.withTransform(
      pivot: const Offset(12.0, 13.5),
      translate: Offset(0.55 * shake, -0.35 * pulse),
      angle: 0.14 * shake,
      scale: 1.0 + 0.05 * pulse,
      draw: () {
        g.primaryPath(triangle);
        g.secondaryLine(
          Offset(12.0, 9.2 - 0.85 * bounce),
          Offset(12.0, 13.4 - 0.55 * bounce),
          cutoutInSolid: true,
        );
        g.secondaryDot(
          Offset(12.0, 16.4 - 0.2 * bounce),
          1.05 * (1.0 + 0.25 * bounce),
          cutoutInSolid: true,
        );
      },
    );
  },
);

// ── Commerce & Time (6 icons) ─────────────────────────────────────────────────

/// Information circle icon with gentle pulse and a playful hopping `i` dot.
final BitsIconData bitsIconInfo = BitsIconData(
  id: 'info',
  name: 'Info',
  nameZh: '信息说明',
  category: BitsIconCategory.commerceAndTime,
  tags: const [
    'info',
    'information',
    'about',
    'help',
    'details',
    'tooltip',
    'faq',
    '信息',
    '说明',
    '详情',
    '帮助',
    '关于',
  ],
  defaultDuration: const Duration(milliseconds: 850),
  paint: (g, t) {
    final pulse = iconPulse(t);
    final hop = iconDoublePulse(t);

    g.withTransform(
      pivot: const Offset(12.0, 12.0),
      scale: 1.0 + 0.07 * pulse,
      draw: () {
        g.primaryCircle(const Offset(12.0, 12.0), 8.4);
      },
    );

    g.withTransform(
      pivot: const Offset(12.0, 16.2),
      scaleY: 1.0 + 0.08 * pulse,
      draw: () {
        g.secondaryLine(
          const Offset(12.0, 11.4),
          const Offset(12.0, 16.2),
          cutoutInSolid: true,
        );
      },
    );

    g.secondaryDot(
      Offset(12.0, 8.1 - 1.3 * hop),
      1.05 * (1.0 + 0.16 * hop),
      cutoutInSolid: true,
    );
  },
);

/// Dual-arc sync / refresh icon performing a silky 360° clockwise rotation.
final BitsIconData bitsIconRefresh = BitsIconData(
  id: 'refresh',
  name: 'Refresh',
  nameZh: '刷新同步',
  category: BitsIconCategory.commerceAndTime,
  tags: const [
    'refresh',
    'sync',
    'reload',
    'update',
    'rotate',
    'retry',
    'repeat',
    '刷新',
    '同步',
    '重载',
    '更新',
    '循环',
  ],
  defaultDuration: const Duration(milliseconds: 900),
  paint: (g, t) {
    final angle = iconEase(t) * math.pi * 2.0;
    final scale = 1.0 + 0.05 * iconPulse(t);

    const center = Offset(12.0, 12.0);
    const radius = 7.4;
    final rect = Rect.fromCircle(center: center, radius: radius);

    Path buildCurvedArrow(double startAngle, double sweepAngle) {
      final endAngle = startAngle + sweepAngle;
      final tip = Offset(
        center.dx + radius * math.cos(endAngle),
        center.dy + radius * math.sin(endAngle),
      );
      // Tangent direction along clockwise arc at endAngle.
      final tangentAngle = endAngle + math.pi / 2.0;
      const headLen = 2.65;
      const spread = 0.68;
      final wing1 = Offset(
        tip.dx - headLen * math.cos(tangentAngle - spread),
        tip.dy - headLen * math.sin(tangentAngle - spread),
      );
      final wing2 = Offset(
        tip.dx - headLen * math.cos(tangentAngle + spread),
        tip.dy - headLen * math.sin(tangentAngle + spread),
      );
      return Path()
        ..addArc(rect, startAngle, sweepAngle)
        ..moveTo(wing1.dx, wing1.dy)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(wing2.dx, wing2.dy);
    }

    // Top primary arrow (sweeping clockwise from ~10 o'clock to ~2:30).
    final topArrow = buildCurvedArrow(-2.72, 2.42);
    // Bottom secondary arrow (exact 180° counterpart).
    final bottomArrow = buildCurvedArrow(-2.72 + math.pi, 2.42);

    g.withTransform(
      pivot: center,
      angle: angle,
      scale: scale,
      draw: () {
        g.primaryPath(topArrow, fillable: false);
        g.secondaryPath(bottomArrow, fillable: false);
      },
    );
  },
);

/// Analog clock icon with a full 360° minute hand sweep and subtle hour hand
/// tick that settles seamlessly back to rest.
final BitsIconData bitsIconClock = BitsIconData(
  id: 'clock',
  name: 'Clock',
  nameZh: '时钟',
  category: BitsIconCategory.commerceAndTime,
  tags: const [
    'clock',
    'time',
    'watch',
    'timer',
    'schedule',
    'history',
    'duration',
    '时钟',
    '时间',
    '计时',
    '历史',
    '倒计时',
  ],
  defaultDuration: const Duration(milliseconds: 950),
  paint: (g, t) {
    final pulse = iconPulse(t);
    const center = Offset(12.0, 12.0);

    final minuteAngle = -math.pi / 2.0 + iconEase(t) * math.pi * 2.0;
    final hourAngle = math.pi / 6.0 + (math.pi / 6.0) * pulse;

    g.withTransform(
      pivot: center,
      scale: 1.0 + 0.04 * pulse,
      draw: () {
        g.primaryCircle(center, 8.4);

        // Minute hand (longer).
        g.secondaryLine(
          center,
          Offset(
            center.dx + 4.9 * math.cos(minuteAngle),
            center.dy + 4.9 * math.sin(minuteAngle),
          ),
          cutoutInSolid: true,
        );

        // Hour hand (shorter).
        g.secondaryLine(
          center,
          Offset(
            center.dx + 3.3 * math.cos(hourAngle),
            center.dy + 3.3 * math.sin(hourAngle),
          ),
          cutoutInSolid: true,
        );

        // Center pin.
        g.secondaryDot(center, 1.05, cutoutInSolid: true);
      },
    );
  },
);

/// Calendar card icon with bobbing top binding rings, header divider bar, and
/// a popping active date highlight dot that slides across.
final BitsIconData bitsIconCalendar = BitsIconData(
  id: 'calendar',
  name: 'Calendar',
  nameZh: '日历排期',
  category: BitsIconCategory.commerceAndTime,
  tags: const [
    'calendar',
    'date',
    'schedule',
    'event',
    'booking',
    'plan',
    'deadline',
    '日历',
    '排期',
    '日程',
    '预约',
    '日期',
  ],
  defaultDuration: const Duration(milliseconds: 950),
  paint: (g, t) {
    final pulse = iconPulse(t);
    final swing = iconSwing(t, cycles: 1.5, decay: 2.2);
    final pop = iconDoublePulse(t);

    final card = RRect.fromLTRBR(
      3.8,
      5.8,
      20.2,
      20.2,
      const Radius.circular(2.4),
    );

    g.withTransform(
      pivot: const Offset(12.0, 13.0),
      angle: 0.04 * swing,
      draw: () {
        // Card frame.
        g.primaryRRect(card);

        // Top binding rings bob gently upward.
        final ringLift = -0.95 * pulse;
        g.primaryLine(
          Offset(8.2, 3.6 + ringLift),
          Offset(8.2, 7.1 + ringLift * 0.45),
        );
        g.primaryLine(
          Offset(15.8, 3.6 + ringLift),
          Offset(15.8, 7.1 + ringLift * 0.45),
        );

        // Header divider bar.
        g.secondaryLine(
          const Offset(4.4, 10.2),
          const Offset(19.6, 10.2),
          cutoutInSolid: true,
        );

        // Subtle neighboring date indicators.
        g.secondaryDot(
          const Offset(8.0, 15.2),
          0.75,
          opacity: 0.45,
          cutoutInSolid: true,
        );
        g.secondaryDot(
          const Offset(16.0, 15.2),
          0.75,
          opacity: 0.45,
          cutoutInSolid: true,
        );

        // Highlighted active date dot pops and slides across.
        g.secondaryDot(
          Offset(12.0 + 3.8 * pulse, 15.2 - 0.5 * pop),
          1.55 * (1.0 + 0.22 * pop),
          cutoutInSolid: true,
        );
      },
    );
  },
);

/// Shopping cart icon that rolls forward with playful tilt, spinning wheels,
/// and a popping item badge inside the basket.
final BitsIconData bitsIconCart = BitsIconData(
  id: 'cart',
  name: 'Cart',
  nameZh: '购物车',
  category: BitsIconCategory.commerceAndTime,
  tags: const [
    'cart',
    'shopping',
    'shop',
    'store',
    'buy',
    'checkout',
    'ecommerce',
    'order',
    '购物车',
    '商城',
    '购买',
    '下单',
    '电商',
  ],
  defaultDuration: const Duration(milliseconds: 950),
  paint: (g, t) {
    final forward = iconPulse(iconInterval(t, 0.0, 0.88));
    final swing = iconSwing(t, cycles: 1.5, decay: 2.0);
    final itemPop = iconPulse(iconInterval(t, 0.14, 0.84));
    final wheelRot = iconEase(t) * math.pi * 2.0;

    final rollX = 1.55 * forward - 0.45 * swing;
    final tilt = -0.10 * swing;

    final handle = Path()
      ..moveTo(3.2, 5.4)
      ..lineTo(5.7, 5.4)
      ..lineTo(6.4, 8.0);

    final basket = Path()
      ..moveTo(6.4, 8.0)
      ..lineTo(19.6, 8.0)
      ..lineTo(18.0, 14.8)
      ..lineTo(8.0, 14.8)
      ..close();

    final itemBadge = RRect.fromLTRBR(
      10.4,
      9.9,
      15.8,
      12.9,
      const Radius.circular(1.0),
    );

    void drawWheel(Offset wheelCenter) {
      g.secondaryCircle(wheelCenter, 1.45);
      // Tiny rotating spoke/hub mark makes wheel spin visually crisp.
      g.secondaryLine(
        wheelCenter,
        Offset(
          wheelCenter.dx + 1.0 * math.cos(wheelRot),
          wheelCenter.dy + 1.0 * math.sin(wheelRot),
        ),
        strokeScale: 0.62,
        cutoutInSolid: true,
      );
    }

    g.withTransform(
      pivot: const Offset(9.3, 18.8),
      translate: Offset(rollX, 0.0),
      angle: tilt,
      draw: () {
        g.primaryPath(handle, fillable: false);
        g.primaryPath(basket);

        // Popping item badge inside basket.
        g.withTransform(
          pivot: const Offset(13.1, 11.4),
          translate: Offset(0.0, -1.75 * itemPop),
          scale: 1.0 + 0.12 * itemPop,
          draw: () {
            g.secondaryRRect(itemBadge, cutoutInSolid: true);
          },
        );

        drawWheel(const Offset(9.3, 18.8));
        drawWheel(const Offset(16.9, 18.8));
      },
    );
  },
);

/// Credit card icon performing a crisp subtle 3D perspective squash/tilt
/// while its EMV chip highlights and a diagonal sheen sweeps across.
final BitsIconData bitsIconCreditCard = BitsIconData(
  id: 'credit_card',
  name: 'Card',
  nameZh: '银行卡',
  category: BitsIconCategory.commerceAndTime,
  tags: const [
    'credit card',
    'card',
    'payment',
    'pay',
    'billing',
    'wallet',
    'finance',
    'checkout',
    '银行卡',
    '支付',
    '账单',
    '钱包',
    '信用卡',
  ],
  defaultDuration: const Duration(milliseconds: 950),
  paint: (g, t) {
    final pulse = iconPulse(t);
    final swing = iconSwing(t, cycles: 1.5, decay: 2.0);

    final cardFrame = RRect.fromLTRBR(
      3.0,
      5.6,
      21.0,
      18.4,
      const Radius.circular(2.2),
    );

    final chip = RRect.fromLTRBR(
      5.8,
      12.4,
      9.8,
      15.4,
      const Radius.circular(0.85),
    );

    g.withTransform(
      pivot: const Offset(12.0, 12.0),
      translate: Offset(0.0, -0.55 * pulse),
      angle: -0.09 * swing,
      scaleX: 1.0 - 0.22 * pulse,
      scaleY: 1.0 + 0.04 * pulse,
      draw: () {
        g.primaryRRect(cardFrame);

        // Magnetic stripe across upper band.
        g.secondaryLine(
          const Offset(3.4, 9.3),
          const Offset(20.6, 9.3),
          strokeScale: 1.15,
          cutoutInSolid: true,
        );

        // Glowing EMV chip.
        g.withTransform(
          pivot: const Offset(7.8, 13.9),
          scale: 1.0 + 0.14 * pulse,
          draw: () {
            g.secondaryRRect(chip, cutoutInSolid: true);
          },
        );

        // Subtle card number dash on lower-right.
        g.secondaryLine(
          const Offset(13.2, 14.5),
          const Offset(18.0, 14.5),
          strokeScale: 0.85,
          cutoutInSolid: true,
        );

        // Subtle diagonal sheen streak during tilt.
        if (pulse > 0.04) {
          final sweep = iconEase(t);
          final sx = 6.0 + 11.5 * sweep;
          g.secondaryLine(
            Offset((sx - 1.2).clamp(4.4, 19.6), 16.6),
            Offset((sx + 1.4).clamp(4.4, 19.6), 11.6),
            strokeScale: 0.65,
            opacity: 0.65 * pulse,
            cutoutInSolid: true,
          );
        }
      },
    );
  },
);

/// Complete Status & Commerce icon pack (15 icons: 9 Status + 6 Commerce & Time).
final List<BitsIconData> statusCommerceIconsPack = <BitsIconData>[
  bitsIconHeart,
  bitsIconStar,
  bitsIconFlame,
  bitsIconRocket,
  bitsIconTrophy,
  bitsIconSun,
  bitsIconMoon,
  bitsIconShield,
  bitsIconAlert,
  bitsIconInfo,
  bitsIconRefresh,
  bitsIconClock,
  bitsIconCalendar,
  bitsIconCart,
  bitsIconCreditCard,
];
