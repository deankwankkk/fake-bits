import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'bits_icon_types.dart';

// ── Private Geometry Helpers ─────────────────────────────────────────────────

/// Evaluates a cubic Bézier curve at normalized parameter [u] in `[0, 1]`.
Offset _evalCubic(Offset p0, Offset p1, Offset p2, Offset p3, double u) {
  final inv = 1.0 - u;
  final inv2 = inv * inv;
  final inv3 = inv2 * inv;
  final u2 = u * u;
  final u3 = u2 * u;
  return Offset(
    inv3 * p0.dx + 3 * inv2 * u * p1.dx + 3 * inv * u2 * p2.dx + u3 * p3.dx,
    inv3 * p0.dy + 3 * inv2 * u * p1.dy + 3 * inv * u2 * p2.dy + u3 * p3.dy,
  );
}

/// Builds an organic brain hemisphere path; mirrors horizontally when [right].
Path _brainHemispherePath({required bool right}) {
  double mx(double x) => right ? 24.0 - x : x;
  return Path()
    ..moveTo(mx(11.4), 5.8)
    ..cubicTo(mx(11.4), 3.6, mx(7.6), 3.4, mx(6.4), 5.5)
    ..cubicTo(mx(4.0), 5.8, mx(3.1), 8.6, mx(4.3), 10.8)
    ..cubicTo(mx(2.9), 12.6, mx(3.6), 15.8, mx(6.0), 16.6)
    ..cubicTo(mx(6.4), 19.4, mx(10.8), 20.0, mx(11.4), 17.6)
    ..lineTo(mx(11.4), 5.8)
    ..close();
}

/// Builds a front-facing meridian half-ellipse from north pole to south pole.
Path _globeMeridianArc(double dx) {
  const cy = 12.0;
  const r = 8.6;
  const k = 0.55228475;
  return Path()
    ..moveTo(12.0, cy - r)
    ..cubicTo(
      12.0 + dx * k,
      cy - r,
      12.0 + dx,
      cy - r * k,
      12.0 + dx,
      cy,
    )
    ..cubicTo(
      12.0 + dx,
      cy + r * k,
      12.0 + dx * k,
      cy + r,
      12.0,
      cy + r,
    );
}

// ── AI & Developer Icons (10) ────────────────────────────────────────────────

/// 1. Sparkles — central 4-point star flanked by two staggered twinkling stars.
final BitsIconData bitsIconSparkles = BitsIconData(
  id: 'sparkles',
  name: 'Sparkles',
  nameZh: 'AI 灵感',
  category: BitsIconCategory.aiAndTech,
  defaultDuration: const Duration(milliseconds: 950),
  tags: const [
    'ai',
    'sparkles',
    'magic',
    'stars',
    'inspiration',
    'generate',
    'llm',
    '灵感',
    '星光',
    '智能',
    '生成',
  ],
  paint: (BitsIconCanvas g, double t) {
    final mainPulse = iconPulse(t);
    final mainAngle = (math.pi / 4.0) * mainPulse;
    final mainScale = 1.0 + 0.09 * iconPulse(iconInterval(t, 0.06, 0.90));

    // Primary large central 4-point star.
    g.withTransform(
      pivot: const Offset(10.5, 12.2),
      angle: mainAngle,
      scale: mainScale,
      draw: () {
        g.primaryPath(iconSparklePath(const Offset(10.5, 12.2), 6.7));
      },
    );

    // Secondary upper-right 4-point star (staggered twinkle + counter-spin).
    final s1Dip = iconPulse(iconInterval(t, 0.04, 0.52));
    final s1Pop = iconPulse(iconInterval(t, 0.44, 0.96));
    final s1Scale = (1.0 - 0.52 * s1Dip + 0.26 * s1Pop).clamp(0.35, 1.35);
    final s1Angle = -(math.pi / 4.0) * iconPulse(iconInterval(t, 0.08, 0.92));

    g.withTransform(
      pivot: const Offset(18.2, 6.2),
      angle: s1Angle,
      scale: s1Scale,
      draw: () {
        g.secondaryPath(iconSparklePath(const Offset(18.2, 6.2), 2.8));
      },
    );

    // Secondary lower-right mini 4-point star (offset twinkle phase).
    final s2Pop = iconPulse(iconInterval(t, 0.04, 0.50));
    final s2Dip = iconPulse(iconInterval(t, 0.46, 0.96));
    final s2Scale = (1.0 + 0.28 * s2Pop - 0.50 * s2Dip).clamp(0.35, 1.35);
    final s2Angle = (math.pi / 4.0) * iconPulse(iconInterval(t, 0.14, 0.96));

    g.withTransform(
      pivot: const Offset(18.0, 17.6),
      angle: s2Angle,
      scale: s2Scale,
      draw: () {
        g.secondaryPath(iconSparklePath(const Offset(18.0, 17.6), 2.15));
      },
    );
  },
);

/// 2. AI Bot — floating robot head, wagging antenna orb, and smooth blink.
final BitsIconData bitsIconBot = BitsIconData(
  id: 'bot',
  name: 'AI Bot',
  nameZh: '智能体',
  category: BitsIconCategory.aiAndTech,
  defaultDuration: const Duration(milliseconds: 950),
  tags: const [
    'bot',
    'robot',
    'ai',
    'agent',
    'assistant',
    'automation',
    'chatbot',
    '机器人',
    '智能体',
    '助手',
    '自动化',
  ],
  paint: (BitsIconCanvas g, double t) {
    final floatY = -0.85 * iconPulse(t);
    final antAngle = iconSwing(t, cycles: 2.0, decay: 1.7) * 0.34;
    final blink = iconPulse(iconInterval(t, 0.32, 0.66));
    final eyeScaleY = 1.0 - 0.82 * math.pow(blink, 1.3).toDouble();

    g.withTransform(
      translate: Offset(0, floatY),
      draw: () {
        // Secondary wagging antenna pivoting from top of head.
        g.withTransform(
          pivot: const Offset(12.0, 8.6),
          angle: antAngle,
          draw: () {
            g.secondaryLine(
              const Offset(12.0, 8.6),
              const Offset(12.0, 5.8),
            );
            g.secondaryCircle(const Offset(12.0, 4.7), 1.2);
          },
        );

        // Primary side ears flush with head.
        g.primaryRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTRB(3.0, 12.1, 5.0, 15.7),
            const Radius.circular(0.95),
          ),
        );
        g.primaryRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTRB(19.0, 12.1, 21.0, 15.7),
            const Radius.circular(0.95),
          ),
        );

        // Primary rounded robot head.
        g.primaryRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTRB(5.0, 8.6, 19.0, 19.2),
            const Radius.circular(3.3),
          ),
        );

        // Secondary glowing eyes with smooth blink.
        const leftEye = Offset(9.2, 13.5);
        const rightEye = Offset(14.8, 13.5);
        g.withTransform(
          pivot: leftEye,
          scaleY: eyeScaleY,
          draw: () => g.secondaryDot(leftEye, 1.3, cutoutInSolid: true),
        );
        g.withTransform(
          pivot: rightEye,
          scaleY: eyeScaleY,
          draw: () => g.secondaryDot(rightEye, 1.3, cutoutInSolid: true),
        );

        // Subtle secondary mouth bar.
        g.secondaryLine(
          const Offset(9.8, 16.5),
          const Offset(14.2, 16.5),
          strokeScale: 0.85,
          cutoutInSolid: true,
        );
      },
    );
  },
);

/// 3. Neural Brain — breathing hemispheres with travelling synapse signals.
final BitsIconData bitsIconBrain = BitsIconData(
  id: 'brain',
  name: 'Neural Brain',
  nameZh: '神经网络',
  category: BitsIconCategory.aiAndTech,
  defaultDuration: const Duration(milliseconds: 1050),
  tags: const [
    'brain',
    'neural',
    'ai',
    'intelligence',
    'mind',
    'think',
    'deep learning',
    '大脑',
    '神经网络',
    '思维',
    '深度学习',
    '智能',
  ],
  paint: (BitsIconCanvas g, double t) {
    final breath = iconPulse(t);
    final hemiScale = 1.0 + 0.038 * breath;
    final spread = 0.30 * breath;

    // Travelling neural impulse along the synapse arcs.
    final travel = iconInterval(t, 0.06, 0.94);
    final travelEnv = iconPulse(travel);
    final pulseHead = iconEase(travel);
    final pulseTail = (pulseHead - 0.42).clamp(0.0, 1.0);

    final n1Glow = iconPulse(iconInterval(t, 0.04, 0.42));
    final n2Glow = iconPulse(iconInterval(t, 0.30, 0.68));
    final n3Glow = iconPulse(iconInterval(t, 0.56, 0.94));

    void drawHemisphere({required bool right}) {
      double mx(double x) => right ? 24.0 - x : x;
      final pivot = Offset(mx(7.6), 11.8);
      final dx = right ? spread : -spread;

      g.withTransform(
        pivot: pivot,
        translate: Offset(dx, 0),
        scale: hemiScale,
        draw: () {
          // Primary organic hemisphere contour.
          g.primaryPath(_brainHemispherePath(right: right));

          // Secondary internal synapse arc & travelling signal.
          final synapsePath = Path()
            ..moveTo(mx(8.6), 7.6)
            ..quadraticBezierTo(mx(7.0), 9.6, mx(6.6), 11.8)
            ..quadraticBezierTo(mx(7.0), 13.9, mx(8.7), 15.6);

          g.secondaryPath(
            synapsePath,
            fillable: false,
            strokeScale: 0.72,
            opacity: 0.62,
            cutoutInSolid: true,
          );

          if (travelEnv > 0.01) {
            g.drawTrimmedPath(
              synapsePath,
              pulseTail,
              pulseHead,
              secondary: true,
              strokeScale: 1.05,
              opacity: travelEnv,
              cutoutInSolid: true,
            );
          }

          // Secondary neural nodes with sequential firing pulse.
          g.secondaryDot(
            Offset(mx(8.6), 7.6),
            0.95 + 0.42 * n1Glow,
            cutoutInSolid: true,
          );
          g.secondaryDot(
            Offset(mx(6.6), 11.8),
            0.95 + 0.42 * n2Glow,
            cutoutInSolid: true,
          );
          g.secondaryDot(
            Offset(mx(8.7), 15.6),
            0.95 + 0.42 * n3Glow,
            cutoutInSolid: true,
          );
        },
      );
    }

    drawHemisphere(right: false);
    drawHemisphere(right: true);
  },
);

/// 4. Magic Wand — diagonal wand flicking with popping mini-sparkles at tip.
final BitsIconData bitsIconWand = BitsIconData(
  id: 'wand',
  name: 'Magic Wand',
  nameZh: '魔法棒',
  category: BitsIconCategory.aiAndTech,
  defaultDuration: const Duration(milliseconds: 900),
  tags: const [
    'wand',
    'magic',
    'ai',
    'enhance',
    'auto',
    'wizard',
    'retouch',
    '魔法棒',
    '魔杖',
    '智能增强',
    '一键美化',
  ],
  paint: (BitsIconCanvas g, double t) {
    final flickAngle = iconSwing(t, cycles: 1.5, decay: 1.6) * 0.22;

    // Diagonal wand drawn cleanly in local horizontal frame rotated -45°.
    g.withTransform(
      pivot: const Offset(5.4, 18.6),
      angle: -math.pi / 4.0 + flickAngle,
      draw: () {
        // Primary lower handle shaft.
        g.primaryRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTRB(4.0, 17.25, 16.0, 19.95),
            const Radius.circular(1.15),
          ),
        );
        // Secondary glowing tip cap.
        g.secondaryRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTRB(15.7, 17.25, 19.7, 19.95),
            const Radius.circular(1.15),
          ),
        );
      },
    );

    // Three twinkling secondary mini-sparkles around the wand tip (15.5, 8.5).
    const tip = Offset(15.5, 8.5);
    const sparkleSpecs = [
      (center: Offset(13.2, 4.6), radius: 1.85, start: 0.06, end: 0.72),
      (center: Offset(19.2, 5.4), radius: 2.05, start: 0.14, end: 0.84),
      (center: Offset(19.5, 11.4), radius: 1.65, start: 0.24, end: 0.94),
    ];

    for (var i = 0; i < sparkleSpecs.length; i++) {
      final spec = sparkleSpecs[i];
      final p = iconPulse(iconInterval(t, spec.start, spec.end));
      final dir = spec.center - tip;
      final len = dir.distance;
      final unit = len > 0 ? dir / len : Offset.zero;
      final offset = unit * (0.85 * p);
      final scale = 1.0 + 0.32 * p;
      final angle = (i.isEven ? 1.0 : -1.0) * (math.pi / 4.0) * p;

      g.withTransform(
        pivot: spec.center + offset,
        translate: offset,
        angle: angle,
        scale: scale,
        draw: () {
          g.secondaryPath(iconSparklePath(spec.center, spec.radius));
        },
      );
    }
  },
);

/// 5. Processor (CPU) — double-pulsing silicon core with rippling perimeter pins.
final BitsIconData bitsIconCpu = BitsIconData(
  id: 'cpu',
  name: 'Processor',
  nameZh: '芯片算力',
  category: BitsIconCategory.aiAndTech,
  defaultDuration: const Duration(milliseconds: 950),
  tags: const [
    'cpu',
    'chip',
    'processor',
    'hardware',
    'compute',
    'ai',
    'gpu',
    '芯片',
    '处理器',
    '算力',
    '硬件',
  ],
  paint: (BitsIconCanvas g, double t) {
    final corePulse = iconDoublePulse(t);
    final env = iconPulse(t);
    const offsets = [8.8, 12.0, 15.2];

    double pinBoost(int idx) {
      final phase = (t * 1.4 + idx / 12.0) % 1.0;
      return 0.75 * env * iconPulse(iconInterval(phase, 0.0, 0.55));
    }

    // 12 primary perimeter pins (3 per side), subtly rippling in length.
    for (var i = 0; i < 3; i++) {
      final pos = offsets[i];
      // Top pins (0..2)
      g.primaryLine(
        Offset(pos, 5.8),
        Offset(pos, 3.5 - pinBoost(i)),
      );
      // Right pins (3..5)
      g.primaryLine(
        Offset(18.2, pos),
        Offset(20.5 + pinBoost(3 + i), pos),
      );
      // Bottom pins (6..8)
      g.primaryLine(
        Offset(offsets[2 - i], 18.2),
        Offset(offsets[2 - i], 20.5 + pinBoost(6 + i)),
      );
      // Left pins (9..11)
      g.primaryLine(
        Offset(5.8, offsets[2 - i]),
        Offset(3.5 - pinBoost(9 + i), offsets[2 - i]),
      );
    }

    // Primary outer square package.
    g.withTransform(
      scale: 1.0 + 0.025 * corePulse,
      draw: () {
        g.primaryRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTRB(5.8, 5.8, 18.2, 18.2),
            const Radius.circular(2.2),
          ),
        );
      },
    );

    // Secondary inner silicon core pulsing rhythmically.
    g.withTransform(
      scale: 1.0 + 0.16 * corePulse,
      draw: () {
        g.secondaryRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTRB(9.2, 9.2, 14.8, 14.8),
            const Radius.circular(1.1),
          ),
          cutoutInSolid: true,
        );
      },
    );
  },
);

/// 6. Terminal — crisp window frame with nudging prompt chevron & blinking cursor.
final BitsIconData bitsIconTerminal = BitsIconData(
  id: 'terminal',
  name: 'Terminal',
  nameZh: '终端',
  category: BitsIconCategory.aiAndTech,
  defaultDuration: const Duration(milliseconds: 950),
  tags: const [
    'terminal',
    'console',
    'cli',
    'shell',
    'command',
    'bash',
    'dev',
    '终端',
    '命令行',
    '控制台',
    '开发',
  ],
  paint: (BitsIconCanvas g, double t) {
    // Primary rounded terminal window frame.
    g.primaryRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(3.0, 4.4, 21.0, 19.6),
        const Radius.circular(2.6),
      ),
    );

    // Prompt chevron nudges forward crisply.
    final nudge = 1.15 * iconPulse(iconInterval(t, 0.04, 0.44)) +
        0.55 * iconPulse(iconInterval(t, 0.48, 0.82));
    final chevron = Path()
      ..moveTo(6.8, 9.2)
      ..lineTo(10.3, 12.0)
      ..lineTo(6.8, 14.8);

    g.withTransform(
      translate: Offset(nudge, 0),
      draw: () {
        g.secondaryPath(
          chevron,
          fillable: false,
          cutoutInSolid: true,
        );
      },
    );

    // Underscore cursor blinks crisply twice, resting solid at t = 0 and t = 1.
    final dip1 = iconPulse(iconInterval(t, 0.12, 0.42));
    final dip2 = iconPulse(iconInterval(t, 0.56, 0.86));
    final blinkOff = math.max(
      math.pow(dip1, 0.55).toDouble(),
      math.pow(dip2, 0.55).toDouble(),
    );
    final cursorOpacity = (1.0 - blinkOff).clamp(0.0, 1.0);

    g.secondaryLine(
      const Offset(12.2, 14.8),
      const Offset(17.2, 14.8),
      opacity: cursorOpacity,
      cutoutInSolid: true,
    );
  },
);

/// 7. Code — breathing angle brackets flanking a springy tilting slash.
final BitsIconData bitsIconCode = BitsIconData(
  id: 'code',
  name: 'Code',
  nameZh: '代码',
  category: BitsIconCategory.aiAndTech,
  defaultDuration: const Duration(milliseconds: 850),
  tags: const [
    'code',
    'developer',
    'programming',
    'html',
    'syntax',
    'brackets',
    '代码',
    '编程',
    '开发',
    '源码',
  ],
  paint: (BitsIconCanvas g, double t) {
    final expand = 1.05 * iconPulse(iconInterval(t, 0.0, 0.70)) -
        0.32 * iconPulse(iconInterval(t, 0.60, 1.0));
    final slashAngle = iconSwing(t, cycles: 1.0, decay: 1.45) * 0.44;
    final slashScale = 1.0 + 0.08 * iconPulse(t);

    final leftBracket = Path()
      ..moveTo(8.2, 7.6)
      ..lineTo(3.9, 12.0)
      ..lineTo(8.2, 16.4);
    final rightBracket = Path()
      ..moveTo(15.8, 7.6)
      ..lineTo(20.1, 12.0)
      ..lineTo(15.8, 16.4);

    // Primary `<` and `>` angle brackets breathing outward.
    g.withTransform(
      translate: Offset(-expand, 0),
      draw: () => g.primaryPath(leftBracket, fillable: false),
    );
    g.withTransform(
      translate: Offset(expand, 0),
      draw: () => g.primaryPath(rightBracket, fillable: false),
    );

    // Secondary `/` center slash with snappy tilt rebound.
    g.withTransform(
      angle: slashAngle,
      scale: slashScale,
      draw: () {
        g.secondaryLine(
          const Offset(13.8, 6.2),
          const Offset(10.2, 17.8),
        );
      },
    );
  },
);

/// 8. Workflow — 3 connected nodes with glowing energy pulses gliding along wires.
final BitsIconData bitsIconWorkflow = BitsIconData(
  id: 'workflow',
  name: 'Workflow',
  nameZh: '工作流',
  category: BitsIconCategory.aiAndTech,
  defaultDuration: const Duration(milliseconds: 1050),
  tags: const [
    'workflow',
    'pipeline',
    'nodes',
    'automation',
    'flow',
    'agent',
    'graph',
    '工作流',
    '流程',
    '节点',
    '自动化',
    '编排',
  ],
  paint: (BitsIconCanvas g, double t) {
    const startPt = Offset(8.6, 12.0);
    const topEnd = Offset(15.4, 6.8);
    const botEnd = Offset(15.4, 17.2);
    const c1 = Offset(12.2, 12.0);
    const topC2 = Offset(11.8, 6.8);
    const botC2 = Offset(11.8, 17.2);

    // Secondary curved Bézier connecting wires.
    final topWire = Path()
      ..moveTo(startPt.dx, startPt.dy)
      ..cubicTo(c1.dx, c1.dy, topC2.dx, topC2.dy, topEnd.dx, topEnd.dy);
    final botWire = Path()
      ..moveTo(startPt.dx, startPt.dy)
      ..cubicTo(c1.dx, c1.dy, botC2.dx, botC2.dy, botEnd.dx, botEnd.dy);

    g.secondaryPath(topWire, fillable: false, strokeScale: 0.9);
    g.secondaryPath(botWire, fillable: false, strokeScale: 0.9);

    // Flowing energy dots gliding along both curved wires during t in (0, 1).
    final flowTop = iconInterval(t, 0.12, 0.74);
    final flowBot = iconInterval(t, 0.20, 0.82);
    final topAlpha = iconPulse(flowTop);
    final botAlpha = iconPulse(flowBot);

    if (topAlpha > 0.01) {
      final dotTop = _evalCubic(startPt, c1, topC2, topEnd, iconEase(flowTop));
      g.secondaryDot(dotTop, 1.35, opacity: topAlpha);
    }
    if (botAlpha > 0.01) {
      final dotBot = _evalCubic(startPt, c1, botC2, botEnd, iconEase(flowBot));
      g.secondaryDot(dotBot, 1.35, opacity: botAlpha);
    }

    // Primary left trigger node + staggered right action nodes.
    final leftPop = 1.0 + 0.11 * iconPulse(iconInterval(t, 0.0, 0.34));
    final topPop = 1.0 + 0.11 * iconPulse(iconInterval(t, 0.60, 0.94));
    final botPop = 1.0 + 0.11 * iconPulse(iconInterval(t, 0.66, 1.0));

    g.withTransform(
      pivot: const Offset(5.8, 12.0),
      scale: leftPop,
      draw: () {
        g.primaryRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTRB(3.0, 9.2, 8.6, 14.8),
            const Radius.circular(1.7),
          ),
        );
      },
    );

    g.withTransform(
      pivot: const Offset(18.2, 6.8),
      scale: topPop,
      draw: () {
        g.primaryRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTRB(15.4, 4.0, 21.0, 9.6),
            const Radius.circular(1.7),
          ),
        );
      },
    );

    g.withTransform(
      pivot: const Offset(18.2, 17.2),
      scale: botPop,
      draw: () {
        g.primaryRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTRB(15.4, 14.4, 21.0, 20.0),
            const Radius.circular(1.7),
          ),
        );
      },
    );
  },
);

/// 9. Lightning (Zap) — high-voltage jitter charge + scale flash with flaring sparks.
final BitsIconData bitsIconZap = BitsIconData(
  id: 'zap',
  name: 'Lightning',
  nameZh: '闪电',
  category: BitsIconCategory.aiAndTech,
  defaultDuration: const Duration(milliseconds: 850),
  tags: const [
    'zap',
    'lightning',
    'bolt',
    'flash',
    'fast',
    'power',
    'energy',
    'speed',
    '闪电',
    '速度',
    '能量',
    '快速',
    '电力',
  ],
  paint: (BitsIconCanvas g, double t) {
    final chargeEnv = iconPulse(iconInterval(t, 0.04, 0.56));
    final jitterX = math.sin(t * math.pi * 10.0) * 0.55 * chargeEnv;
    final jitterY = math.cos(t * math.pi * 8.0) * 0.25 * chargeEnv;
    final flash = iconPulse(iconInterval(t, 0.34, 0.80));
    final flare = iconPulse(iconInterval(t, 0.28, 0.88));

    final bolt = Path()
      ..moveTo(13.2, 3.2)
      ..lineTo(6.0, 12.8)
      ..lineTo(11.6, 12.8)
      ..lineTo(10.6, 20.8)
      ..lineTo(18.0, 11.2)
      ..lineTo(12.4, 11.2)
      ..close();

    // Primary iconic lightning bolt.
    g.withTransform(
      translate: Offset(jitterX, jitterY),
      scale: 1.0 + 0.11 * flash,
      draw: () => g.primaryPath(bolt),
    );

    // Secondary flanking electric sparks flaring outward on flash.
    g.secondaryLine(
      Offset(6.4 - 0.75 * flare, 7.6 - 0.45 * flare),
      Offset(4.5 - 1.05 * flare, 6.6 - 0.65 * flare),
      strokeScale: 0.9,
    );
    g.secondaryLine(
      Offset(17.6 + 0.75 * flare, 16.4 + 0.45 * flare),
      Offset(19.5 + 1.05 * flare, 17.4 + 0.65 * flare),
      strokeScale: 0.9,
    );
    g.secondaryDot(
      Offset(18.2 + 0.85 * flare, 6.2 - 0.75 * flare),
      0.85 + 0.35 * flare,
    );
    g.secondaryDot(
      Offset(5.8 - 0.85 * flare, 17.8 + 0.75 * flare),
      0.85 + 0.35 * flare,
    );
  },
);

/// 10. Globe — sphere with equator and true 3D horizontally sweeping meridians.
final BitsIconData bitsIconGlobe = BitsIconData(
  id: 'globe',
  name: 'Globe',
  nameZh: '全球网络',
  category: BitsIconCategory.aiAndTech,
  defaultDuration: const Duration(milliseconds: 1100),
  tags: const [
    'globe',
    'world',
    'earth',
    'network',
    'internet',
    'web',
    'global',
    'i18n',
    '全球',
    '网络',
    '地球',
    '国际化',
  ],
  paint: (BitsIconCanvas g, double t) {
    const r = 8.6;

    // Primary sphere outline.
    g.primaryCircle(const Offset(12.0, 12.0), r);

    // Equator line (carved cleanly as cutout in solid mode).
    if (g.style == BitsIconStyle.systemSolid) {
      g.secondaryLine(
        const Offset(12.0 - r, 12.0),
        const Offset(12.0 + r, 12.0),
        strokeScale: 0.92,
        cutoutInSolid: true,
      );
    } else {
      g.primaryLine(
        const Offset(12.0 - r, 12.0),
        const Offset(12.0 + r, 12.0),
        strokeScale: 0.92,
      );
    }

    // Secondary rotating vertical meridians spaced 60° apart so t=0 and t=1
    // show the exact symmetric ±30° (±0.5R) classic meridian ellipse.
    final shift = iconEase(t) * (math.pi / 3.0);
    const baseAngles = [-math.pi / 2.0, -math.pi / 6.0, math.pi / 6.0];

    for (final base in baseAngles) {
      final theta = base + shift;
      if (theta <= -math.pi / 2.0 + 0.01 || theta >= math.pi / 2.0 - 0.01) {
        continue;
      }
      final rimDist = (math.pi / 2.0) - theta.abs();
      final opacity = (rimDist / 0.28).clamp(0.0, 1.0);
      final dx = r * math.sin(theta);

      g.secondaryPath(
        _globeMeridianArc(dx),
        fillable: false,
        strokeScale: 0.92,
        opacity: opacity,
        cutoutInSolid: true,
      );
    }
  },
);

// ── Communication Icons (5) ──────────────────────────────────────────────────

/// 11. Bell — Lordicon signature damped pendulum swing, lagging clapper, and rings.
final BitsIconData bitsIconBell = BitsIconData(
  id: 'bell',
  name: 'Bell',
  nameZh: '通知铃铛',
  category: BitsIconCategory.communication,
  defaultDuration: const Duration(milliseconds: 950),
  tags: const [
    'bell',
    'notification',
    'alert',
    'ring',
    'alarm',
    'reminder',
    '铃铛',
    '通知',
    '提醒',
    '消息',
  ],
  paint: (BitsIconCanvas g, double t) {
    final bellAngle = iconSwing(t, cycles: 2.5) * 0.28;
    final clapperAngle =
        iconSwing((t - 0.06).clamp(0.0, 1.0), cycles: 2.5) * 0.34;
    final ringWave = iconPulse(iconInterval(t, 0.08, 0.84));

    // Secondary lagging bottom clapper pivoting from top loop (12, 4).
    g.withTransform(
      pivot: const Offset(12.0, 4.0),
      angle: clapperAngle,
      draw: () {
        final clapper = Path()
          ..moveTo(9.8, 17.0)
          ..cubicTo(10.0, 20.5, 14.0, 20.5, 14.2, 17.0)
          ..close();
        g.secondaryPath(clapper);
      },
    );

    // Primary bell dome + crown loop pivoting from (12, 4).
    g.withTransform(
      pivot: const Offset(12.0, 4.0),
      angle: bellAngle,
      draw: () {
        final crown = Path()
          ..moveTo(10.7, 5.0)
          ..cubicTo(10.7, 3.2, 13.3, 3.2, 13.3, 5.0);
        g.primaryPath(crown, fillable: false);

        final dome = Path()
          ..moveTo(4.9, 17.0)
          ..cubicTo(6.3, 15.5, 6.7, 13.6, 6.7, 10.6)
          ..cubicTo(6.7, 7.2, 9.0, 5.0, 12.0, 5.0)
          ..cubicTo(15.0, 5.0, 17.3, 7.2, 17.3, 10.6)
          ..cubicTo(17.3, 13.6, 17.7, 15.5, 19.1, 17.0)
          ..close();
        g.primaryPath(dome);
      },
    );

    // Secondary crisp sound-wave arcs popping on left & right when ringing.
    if (ringWave > 0.01) {
      final push = 0.75 * ringWave;
      final leftWave = Path()
        ..moveTo(4.7 - push, 7.2)
        ..quadraticBezierTo(3.2 - push, 9.6, 4.7 - push, 12.0);
      final rightWave = Path()
        ..moveTo(19.3 + push, 7.2)
        ..quadraticBezierTo(20.8 + push, 9.6, 19.3 + push, 12.0);

      g.secondaryPath(
        leftWave,
        fillable: false,
        strokeScale: 0.88,
        opacity: ringWave,
      );
      g.secondaryPath(
        rightWave,
        fillable: false,
        strokeScale: 0.88,
        opacity: ringWave,
      );
    }
  },
);

/// 12. Mail — tilted envelope with smoothly hinged opening V-flap & inner accent.
final BitsIconData bitsIconMail = BitsIconData(
  id: 'mail',
  name: 'Mail',
  nameZh: '邮件',
  category: BitsIconCategory.communication,
  defaultDuration: const Duration(milliseconds: 900),
  tags: const [
    'mail',
    'email',
    'envelope',
    'inbox',
    'message',
    'letter',
    '邮件',
    '邮箱',
    '信封',
    '收件箱',
  ],
  paint: (BitsIconCanvas g, double t) {
    final open = iconPulse(t);
    final tilt = iconSwing(t, cycles: 1.0, decay: 1.6) * 0.08;
    final shiftY = 0.65 * open;

    g.withTransform(
      pivot: const Offset(12.0, 13.0),
      translate: Offset(0, shiftY),
      angle: tilt,
      draw: () {
        // Primary rounded envelope body.
        g.primaryRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTRB(3.0, 6.4, 21.0, 18.8),
            const Radius.circular(2.1),
          ),
        );

        // Subtle secondary inner message accent line peeking upward as flap opens.
        final peekY = 15.6 - 1.5 * open;
        g.secondaryLine(
          Offset(8.8, peekY),
          Offset(15.2, peekY),
          strokeScale: 0.82,
          opacity: 0.72 + 0.28 * open,
          cutoutInSolid: true,
        );

        // Secondary V-flap hinged at top edge (y = 7.0), lifting cleanly upward.
        final flapTipY = 13.1 - 10.1 * open;
        final flap = Path()
          ..moveTo(3.7, 7.0)
          ..lineTo(12.0, flapTipY)
          ..lineTo(20.3, 7.0);

        g.secondaryPath(
          flap,
          fillable: false,
          cutoutInSolid: flapTipY >= 6.8,
        );
      },
    );
  },
);

/// 13. Send — paper plane pulling back, surging diagonally up-right with wind trails.
final BitsIconData bitsIconSend = BitsIconData(
  id: 'send',
  name: 'Send',
  nameZh: '发送',
  category: BitsIconCategory.communication,
  defaultDuration: const Duration(milliseconds: 950),
  tags: const [
    'send',
    'paper plane',
    'share',
    'submit',
    'deliver',
    'message',
    '发送',
    '纸飞机',
    '投递',
    '分享',
  ],
  paint: (BitsIconCanvas g, double t) {
    final pullback = iconPulse(iconInterval(t, 0.0, 0.34));
    final surge = iconPulse(iconInterval(t, 0.24, 0.94));
    final along = -0.82 * pullback + 1.32 * surge;
    final dx = along * 0.85;
    final dy = -along * 0.85;
    final tilt = -0.05 * pullback + 0.04 * surge;
    final scale = 1.0 - 0.04 * pullback + 0.05 * surge;

    // Subtle secondary wind speed trails appearing behind tail during surge.
    final trail = iconPulse(iconInterval(t, 0.28, 0.86));
    if (trail > 0.01) {
      final trailStart = (iconInterval(t, 0.34, 0.86) * 0.6).clamp(0.0, 0.7);
      final trailEnd = (0.35 + 0.65 * iconInterval(t, 0.26, 0.68)).clamp(0.0, 1.0);
      final wake1 = Path()
        ..moveTo(3.8, 17.4)
        ..lineTo(7.4, 13.8);
      final wake2 = Path()
        ..moveTo(6.4, 20.0)
        ..lineTo(10.0, 16.4);

      g.drawTrimmedPath(
        wake1,
        trailStart,
        trailEnd,
        secondary: true,
        strokeScale: 0.82,
        opacity: trail * 0.9,
      );
      g.drawTrimmedPath(
        wake2,
        trailStart,
        trailEnd,
        secondary: true,
        strokeScale: 0.82,
        opacity: trail * 0.9,
      );
    }

    // Primary sleek paper-plane body + secondary fold crease.
    g.withTransform(
      translate: Offset(dx, dy),
      angle: tilt,
      scale: scale,
      draw: () {
        final plane = Path()
          ..moveTo(20.1, 3.9)
          ..lineTo(3.5, 9.7)
          ..lineTo(10.6, 13.4)
          ..lineTo(14.3, 20.5)
          ..close();
        g.primaryPath(plane);

        g.secondaryLine(
          const Offset(10.6, 13.4),
          const Offset(19.4, 4.6),
          strokeScale: 0.92,
          cutoutInSolid: true,
        );
      },
    );
  },
);

/// 14. Chat — squashing speech bubble with 3 staggered bouncing typing dots.
final BitsIconData bitsIconChat = BitsIconData(
  id: 'chat',
  name: 'Chat',
  nameZh: '对话气泡',
  category: BitsIconCategory.communication,
  defaultDuration: const Duration(milliseconds: 950),
  tags: const [
    'chat',
    'message',
    'comment',
    'bubble',
    'talk',
    'support',
    'typing',
    '对话',
    '聊天',
    '气泡',
    '评论',
    '消息',
  ],
  paint: (BitsIconCanvas g, double t) {
    final squash = iconPulse(iconInterval(t, 0.0, 0.56));
    final bubble = Path()
      ..moveTo(6.6, 4.2)
      ..lineTo(17.4, 4.2)
      ..quadraticBezierTo(20.8, 4.2, 20.8, 7.6)
      ..lineTo(20.8, 13.8)
      ..quadraticBezierTo(20.8, 17.2, 17.4, 17.2)
      ..lineTo(8.5, 17.2)
      ..lineTo(4.0, 20.0)
      ..lineTo(4.7, 16.0)
      ..quadraticBezierTo(3.2, 15.0, 3.2, 13.2)
      ..lineTo(3.2, 7.6)
      ..quadraticBezierTo(3.2, 4.2, 6.6, 4.2)
      ..close();

    g.withTransform(
      pivot: const Offset(6.5, 18.2),
      scaleX: 1.0 + 0.042 * squash,
      scaleY: 1.0 - 0.042 * squash,
      draw: () {
        // Primary speech bubble with bottom-left tail.
        g.primaryPath(bubble);

        // Secondary 3 typing dots with smooth staggered wave bounce.
        const dotXs = [8.2, 12.0, 15.8];
        for (var i = 0; i < 3; i++) {
          final start = 0.08 + i * 0.16;
          final bounce = iconPulse(iconInterval(t, start, start + 0.46));
          g.secondaryDot(
            Offset(dotXs[i], 10.7 - 2.1 * bounce),
            1.15 + 0.18 * bounce,
            cutoutInSolid: true,
          );
        }
      },
    );
  },
);

/// 15. Microphone — pulsing capsule head, U-stand cradle, and rippling sound arcs.
final BitsIconData bitsIconMic = BitsIconData(
  id: 'mic',
  name: 'Microphone',
  nameZh: '麦克风',
  category: BitsIconCategory.communication,
  defaultDuration: const Duration(milliseconds: 950),
  tags: const [
    'mic',
    'microphone',
    'voice',
    'audio',
    'record',
    'podcast',
    'speak',
    '麦克风',
    '语音',
    '录音',
    '音频',
  ],
  paint: (BitsIconCanvas g, double t) {
    final pulse = iconDoublePulse(t);
    final wave1 = iconPulse(iconInterval(t, 0.06, 0.68));
    final wave2 = iconPulse(iconInterval(t, 0.22, 0.90));

    // Primary U-stand cradle + stem + base foot.
    final cradle = Path()
      ..moveTo(6.4, 10.4)
      ..lineTo(6.4, 10.8)
      ..arcToPoint(
        const Offset(17.6, 10.8),
        radius: const Radius.circular(5.6),
        clockwise: false,
      )
      ..lineTo(17.6, 10.4);
    g.primaryPath(cradle, fillable: false);
    g.primaryLine(const Offset(12.0, 16.4), const Offset(12.0, 20.4));
    g.primaryLine(const Offset(8.6, 20.4), const Offset(15.4, 20.4));

    // Secondary rounded microphone capsule head pulsing gently.
    g.withTransform(
      pivot: const Offset(12.0, 8.5),
      translate: Offset(0, -0.35 * pulse),
      scaleX: 1.0 + 0.08 * pulse,
      scaleY: 1.0 + 0.06 * pulse,
      draw: () {
        g.secondaryRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTRB(9.2, 3.4, 14.8, 13.6),
            const Radius.circular(2.8),
          ),
        );
      },
    );

    // Secondary flanking acoustic wave arcs rippling outward when active.
    if (wave1 > 0.01) {
      final d = 0.55 * wave1;
      final innerL = Path()
        ..moveTo(6.5 - d, 5.5)
        ..quadraticBezierTo(5.2 - d, 7.4, 6.5 - d, 9.3);
      final innerR = Path()
        ..moveTo(17.5 + d, 5.5)
        ..quadraticBezierTo(18.8 + d, 7.4, 17.5 + d, 9.3);
      g.secondaryPath(
        innerL,
        fillable: false,
        strokeScale: 0.82,
        opacity: wave1,
      );
      g.secondaryPath(
        innerR,
        fillable: false,
        strokeScale: 0.82,
        opacity: wave1,
      );
    }

    if (wave2 > 0.01) {
      final d = 0.65 * wave2;
      final outerL = Path()
        ..moveTo(4.4 - d, 4.5)
        ..quadraticBezierTo(2.9 - d, 7.4, 4.4 - d, 10.3);
      final outerR = Path()
        ..moveTo(19.6 + d, 4.5)
        ..quadraticBezierTo(21.1 + d, 7.4, 19.6 + d, 10.3);
      g.secondaryPath(
        outerL,
        fillable: false,
        strokeScale: 0.82,
        opacity: wave2 * 0.85,
      );
      g.secondaryPath(
        outerR,
        fillable: false,
        strokeScale: 0.82,
        opacity: wave2 * 0.85,
      );
    }
  },
);

/// Complete pack of 15 AI & Developer + Communication animated vector icons.
final List<BitsIconData> commAiIconsPack = [
  // AI & Developer (10)
  bitsIconSparkles,
  bitsIconBot,
  bitsIconBrain,
  bitsIconWand,
  bitsIconCpu,
  bitsIconTerminal,
  bitsIconCode,
  bitsIconWorkflow,
  bitsIconZap,
  bitsIconGlobe,
  // Communication (5)
  bitsIconBell,
  bitsIconMail,
  bitsIconSend,
  bitsIconChat,
  bitsIconMic,
];
