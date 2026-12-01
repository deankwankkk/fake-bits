import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'bits_icon_types.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Media & Audio Icons (6 icons)
// ─────────────────────────────────────────────────────────────────────────────

/// Play icon — outer circular frame with rounded play triangle that nudges
/// forward with a spring pop while the outer ring breathes subtly.
final BitsIconData bitsIconPlay = BitsIconData(
  id: 'play',
  name: 'Play',
  nameZh: '播放',
  category: BitsIconCategory.media,
  tags: const [
    'play',
    'start',
    'video',
    'media',
    'audio',
    'stream',
    'resume',
    '播放',
    '开始',
    '视频',
    '媒体',
    '音频',
  ],
  defaultDuration: const Duration(milliseconds: 850),
  paint: (BitsIconCanvas g, double t) {
    final ringBreath = 1.0 + 0.055 * iconPulse(t);
    final forward = iconPulse(iconInterval(t, 0.04, 0.70));
    final settle = iconPulse(iconInterval(t, 0.62, 0.96));
    final nudgeX = 1.35 * forward - 0.32 * settle;
    final triScale = 1.0 + 0.14 * forward - 0.04 * settle;

    // Primary outer circle frame.
    g.withTransform(
      pivot: const Offset(12, 12),
      scale: ringBreath,
      draw: () {
        g.primaryCircle(const Offset(12, 12), 8.6);
      },
    );

    // Secondary rounded play triangle (optically centered slightly right).
    final tri = Path()
      ..moveTo(10.0, 9.15)
      ..quadraticBezierTo(10.0, 8.2, 10.85, 8.68)
      ..lineTo(15.65, 11.42)
      ..quadraticBezierTo(16.45, 11.88, 16.45, 12.0)
      ..quadraticBezierTo(16.45, 12.12, 15.65, 12.58)
      ..lineTo(10.85, 15.32)
      ..quadraticBezierTo(10.0, 15.8, 10.0, 14.85)
      ..close();

    g.withTransform(
      pivot: const Offset(12.2, 12.0),
      translate: Offset(nudgeX, 0),
      scale: triScale,
      draw: () {
        g.secondaryPath(tri, cutoutInSolid: true);
      },
    );
  },
);

/// Pause icon — dual pill bars with alternating rhythmic vertical breath and
/// a gentle horizontal separation pulse.
final BitsIconData bitsIconPause = BitsIconData(
  id: 'pause',
  name: 'Pause',
  nameZh: '暂停',
  category: BitsIconCategory.media,
  tags: const [
    'pause',
    'hold',
    'break',
    'stop',
    'media',
    'audio',
    'video',
    '暂停',
    '停顿',
    '媒体',
    '音频',
    '视频',
  ],
  defaultDuration: const Duration(milliseconds: 850),
  paint: (BitsIconCanvas g, double t) {
    final pL = iconInterval(t, 0.0, 0.78);
    final pR = iconInterval(t, 0.22, 1.0);
    final waveL = math.sin(pL * math.pi * 2.0) * iconPulse(pL);
    final waveR = math.sin(pR * math.pi * 2.0) * iconPulse(pR);
    final sep = 0.85 * iconPulse(t);

    final leftBar = RRect.fromLTRBR(
      5.6,
      4.5,
      10.2,
      19.5,
      const Radius.circular(2.3),
    );
    final rightBar = RRect.fromLTRBR(
      13.8,
      4.5,
      18.4,
      19.5,
      const Radius.circular(2.3),
    );

    // Primary left pill bar.
    g.withTransform(
      pivot: const Offset(7.9, 12.0),
      translate: Offset(-sep, 0),
      scaleX: 1.0 - 0.05 * waveL,
      scaleY: 1.0 + 0.13 * waveL,
      draw: () {
        g.primaryRRect(leftBar);
      },
    );

    // Secondary right pill bar.
    g.withTransform(
      pivot: const Offset(16.1, 12.0),
      translate: Offset(sep, 0),
      scaleX: 1.0 - 0.05 * waveR,
      scaleY: 1.0 + 0.13 * waveR,
      draw: () {
        g.secondaryRRect(rightBar);
      },
    );
  },
);

/// Volume icon — speaker cone body with two curved acoustic wave arcs that
/// ripple outward with staggered scale and opacity.
final BitsIconData bitsIconVolume = BitsIconData(
  id: 'volume',
  name: 'Volume',
  nameZh: '音量',
  category: BitsIconCategory.media,
  tags: const [
    'volume',
    'sound',
    'audio',
    'speaker',
    'loud',
    'voice',
    'acoustic',
    '音量',
    '声音',
    '扬声器',
    '喇叭',
    '音频',
  ],
  defaultDuration: const Duration(milliseconds: 950),
  paint: (BitsIconCanvas g, double t) {
    final conePulse = iconDoublePulse(t);
    final w1 = iconPulse(iconInterval(t, 0.06, 0.68));
    final w2 = iconPulse(iconInterval(t, 0.24, 0.92));

    // Primary speaker cone body with clean rounded corners.
    final speaker = Path()
      ..moveTo(4.6, 9.2)
      ..lineTo(7.1, 9.2)
      ..lineTo(11.15, 5.75)
      ..quadraticBezierTo(11.9, 5.15, 11.9, 6.1)
      ..lineTo(11.9, 17.9)
      ..quadraticBezierTo(11.9, 18.85, 11.15, 18.25)
      ..lineTo(7.1, 14.8)
      ..lineTo(4.6, 14.8)
      ..quadraticBezierTo(3.5, 14.8, 3.5, 13.7)
      ..lineTo(3.5, 10.3)
      ..quadraticBezierTo(3.5, 9.2, 4.6, 9.2)
      ..close();

    g.withTransform(
      pivot: const Offset(8.2, 12.0),
      translate: Offset(-0.35 * conePulse, 0),
      scaleX: 1.0 + 0.045 * conePulse,
      scaleY: 1.0 + 0.065 * conePulse,
      draw: () {
        g.primaryPath(speaker);
      },
    );

    // Secondary inner acoustic wave arc.
    final innerArc = Path()
      ..addArc(
        Rect.fromCircle(center: const Offset(12.2, 12.0), radius: 3.3),
        -0.34 * math.pi,
        0.68 * math.pi,
      );
    g.withTransform(
      pivot: const Offset(12.2, 12.0),
      translate: Offset(0.95 * w1, 0),
      scale: 1.0 + 0.14 * w1,
      draw: () {
        g.secondaryPath(
          innerArc,
          fillable: false,
          opacity: 1.0 - 0.30 * w1,
        );
      },
    );

    // Secondary outer acoustic wave arc.
    final outerArc = Path()
      ..addArc(
        Rect.fromCircle(center: const Offset(12.2, 12.0), radius: 6.3),
        -0.36 * math.pi,
        0.72 * math.pi,
      );
    g.withTransform(
      pivot: const Offset(12.2, 12.0),
      translate: Offset(1.30 * w2, 0),
      scale: 1.0 + 0.15 * w2,
      draw: () {
        g.secondaryPath(
          outerArc,
          fillable: false,
          opacity: 1.0 - 0.42 * w2,
        );
      },
    );
  },
);

/// Music icon — beamed eighth notes that rock playfully with an upbeat bounce
/// while the two note heads bob slightly out of phase.
final BitsIconData bitsIconMusic = BitsIconData(
  id: 'music',
  name: 'Music',
  nameZh: '音乐',
  category: BitsIconCategory.media,
  tags: const [
    'music',
    'note',
    'song',
    'melody',
    'audio',
    'playlist',
    'rhythm',
    '音乐',
    '音符',
    '歌曲',
    '旋律',
    '歌单',
  ],
  defaultDuration: const Duration(milliseconds: 950),
  paint: (BitsIconCanvas g, double t) {
    final rock = iconSwing(t, cycles: 1.8, decay: 1.8) * 0.16;
    final bounceY = -1.2 * iconDoublePulse(t);
    final bobL = -0.65 * iconPulse(iconInterval(t, 0.0, 0.65));
    final bobR = -0.65 * iconPulse(iconInterval(t, 0.28, 0.92));

    g.withTransform(
      pivot: const Offset(12.4, 16.0),
      translate: Offset(0, bounceY),
      angle: rock,
      draw: () {
        // Primary beamed stems & top beam bar.
        final stems = Path()
          ..moveTo(9.2, 16.5 + bobL)
          ..lineTo(9.2, 6.2)
          ..lineTo(18.6, 4.4)
          ..lineTo(18.6, 14.7 + bobR);
        g.primaryPath(stems, fillable: false);

        // Secondary beam accent bar for classic eighth-note clarity.
        g.primaryLine(
          const Offset(9.2, 9.0),
          const Offset(18.6, 7.2),
          strokeScale: 0.9,
        );

        // Secondary left note head.
        g.withTransform(
          pivot: Offset(6.8, 16.9 + bobL),
          angle: -0.22,
          draw: () {
            final headL = Path()
              ..addOval(
                Rect.fromCenter(
                  center: Offset(6.8, 16.9 + bobL),
                  width: 5.0,
                  height: 4.0,
                ),
              );
            g.secondaryPath(headL);
          },
        );

        // Secondary right note head.
        g.withTransform(
          pivot: Offset(16.2, 15.1 + bobR),
          angle: -0.22,
          draw: () {
            final headR = Path()
              ..addOval(
                Rect.fromCenter(
                  center: Offset(16.2, 15.1 + bobR),
                  width: 5.0,
                  height: 4.0,
                ),
              );
            g.secondaryPath(headR);
          },
        );
      },
    );
  },
);

/// Camera icon — body with top viewfinder bump, circular lens whose iris
/// contracts/expands like a shutter click, and a shutter flash dot that flares.
final BitsIconData bitsIconCamera = BitsIconData(
  id: 'camera',
  name: 'Camera',
  nameZh: '相机',
  category: BitsIconCategory.media,
  tags: const [
    'camera',
    'photo',
    'capture',
    'shutter',
    'lens',
    'snapshot',
    'picture',
    '相机',
    '拍照',
    '摄影',
    '镜头',
    '快门',
  ],
  defaultDuration: const Duration(milliseconds: 900),
  paint: (BitsIconCanvas g, double t) {
    final press = iconPulse(iconInterval(t, 0.12, 0.46));
    final irisClose = iconPulse(iconInterval(t, 0.16, 0.56));
    final irisRebound = iconPulse(iconInterval(t, 0.52, 0.88));
    final flash = iconPulse(iconInterval(t, 0.22, 0.62));
    final lensScale = 1.0 - 0.34 * irisClose + 0.08 * irisRebound;

    // Subtle top-left shutter button that depresses on click.
    g.primaryLine(
      Offset(5.2, 6.4 + 0.75 * press),
      Offset(6.9, 6.4 + 0.75 * press),
      strokeScale: 0.95,
    );

    g.withTransform(
      pivot: const Offset(12, 13),
      translate: Offset(0, 0.45 * press),
      draw: () {
        // Primary camera body + top viewfinder bump.
        final body = Path()
          ..moveTo(5.2, 7.8)
          ..lineTo(7.8, 7.8)
          ..lineTo(9.0, 5.7)
          ..quadraticBezierTo(9.35, 5.2, 9.95, 5.2)
          ..lineTo(14.05, 5.2)
          ..quadraticBezierTo(14.65, 5.2, 15.0, 5.7)
          ..lineTo(16.2, 7.8)
          ..lineTo(18.8, 7.8)
          ..quadraticBezierTo(20.8, 7.8, 20.8, 9.8)
          ..lineTo(20.8, 17.0)
          ..quadraticBezierTo(20.8, 19.0, 18.8, 19.0)
          ..lineTo(5.2, 19.0)
          ..quadraticBezierTo(3.2, 19.0, 3.2, 17.0)
          ..lineTo(3.2, 9.8)
          ..quadraticBezierTo(3.2, 7.8, 5.2, 7.8)
          ..close();
        g.primaryPath(body);

        // Secondary circular lens with shutter iris motion.
        g.withTransform(
          pivot: const Offset(12.0, 13.4),
          scale: lensScale,
          draw: () {
            g.secondaryCircle(
              const Offset(12.0, 13.4),
              3.35,
              cutoutInSolid: true,
            );
            // Crisp center pupil dot inside lens.
            if (g.style == BitsIconStyle.systemSolid) {
              g.primaryDot(const Offset(12.0, 13.4), 1.25);
            } else {
              g.secondaryDot(const Offset(12.0, 13.4), 0.95);
            }
          },
        );

        // Secondary top-right shutter flash dot + transient flare sparkle.
        const flashCenter = Offset(17.7, 10.4);
        g.secondaryDot(
          flashCenter,
          0.9 + 0.45 * flash,
          cutoutInSolid: true,
        );
        if (flash > 0.04) {
          g.secondaryPath(
            iconSparklePath(flashCenter, 2.5 * flash),
            opacity: flash,
            strokeScale: 0.72,
            cutoutInSolid: true,
          );
        }
      },
    );
  },
);

/// Image icon — rounded photo frame with a mountain ridge that subtly
/// parallaxes while the sun rises slightly and glows.
final BitsIconData bitsIconImage = BitsIconData(
  id: 'image',
  name: 'Image',
  nameZh: '图片',
  category: BitsIconCategory.media,
  tags: const [
    'image',
    'photo',
    'picture',
    'gallery',
    'landscape',
    'mountain',
    'media',
    '图片',
    '照片',
    '相册',
    '图像',
    '风景',
  ],
  defaultDuration: const Duration(milliseconds: 950),
  paint: (BitsIconCanvas g, double t) {
    final p = iconPulse(t);
    final sunLift = -1.1 * iconPulse(iconInterval(t, 0.04, 0.88));
    final parallaxX = -0.65 * math.sin(t * math.pi * 2.0) * p;
    final ridgeLift = -0.55 * p;

    final frame = RRect.fromLTRBR(
      3.2,
      4.0,
      20.8,
      20.0,
      const Radius.circular(2.8),
    );
    final innerClip = RRect.fromLTRBR(
      3.9,
      4.7,
      20.1,
      19.3,
      const Radius.circular(2.1),
    );

    g.withTransform(
      pivot: const Offset(12, 12),
      scale: 1.0 + 0.025 * p,
      draw: () {
        // Primary rounded photo frame.
        g.primaryRRect(frame);

        // Clip interior sun & mountain parallax cleanly inside the frame.
        g.canvas.save();
        g.canvas.clipRRect(innerClip);

        // Secondary sun circle rising slightly with a subtle glow ring.
        final sunCenter = Offset(15.6 + 0.35 * p, 8.6 + sunLift);
        if (p > 0.04) {
          g.secondaryCircle(
            sunCenter,
            1.6 + 1.35 * p,
            fillable: false,
            strokeScale: 0.65,
            opacity: 0.45 * p,
            cutoutInSolid: true,
          );
        }
        g.withTransform(
          pivot: sunCenter,
          scale: 1.0 + 0.18 * p,
          draw: () {
            g.secondaryCircle(
              sunCenter,
              1.6,
              cutoutInSolid: true,
            );
          },
        );

        // Secondary mountain ridge line with subtle parallax.
        final mountains = Path()
          ..moveTo(3.4 + parallaxX * 0.5, 18.6)
          ..lineTo(9.1 + parallaxX, 11.9 + ridgeLift)
          ..lineTo(12.5 + parallaxX * 0.8, 15.1 + ridgeLift * 0.5)
          ..lineTo(15.5 + parallaxX * 0.45, 12.7 + ridgeLift * 0.7)
          ..lineTo(20.6 + parallaxX * 0.3, 18.6);
        g.secondaryPath(
          mountains,
          fillable: false,
          cutoutInSolid: true,
        );

        g.canvas.restore();
      },
    );
  },
);

// ─────────────────────────────────────────────────────────────────────────────
// Files & Canvas Icons (9 icons)
// ─────────────────────────────────────────────────────────────────────────────

/// Folder icon — back folder tab & shell paired with a front flap that tilts
/// open slightly while an inner document peeks up cleanly and settles back.
final BitsIconData bitsIconFolder = BitsIconData(
  id: 'folder',
  name: 'Folder',
  nameZh: '文件夹',
  category: BitsIconCategory.filesAndCanvas,
  tags: const [
    'folder',
    'directory',
    'files',
    'storage',
    'archive',
    'organize',
    '文件夹',
    '目录',
    '文件',
    '归档',
    '存储',
  ],
  defaultDuration: const Duration(milliseconds: 950),
  paint: (BitsIconCanvas g, double t) {
    final openP = iconPulse(iconInterval(t, 0.04, 0.94));
    final docP = iconPulse(iconInterval(t, 0.12, 0.86));
    final docLift = -2.35 * docP;

    // Primary back folder tab & shell.
    final backShell = Path()
      ..moveTo(4.8, 5.2)
      ..lineTo(8.9, 5.2)
      ..quadraticBezierTo(9.7, 5.2, 10.2, 5.85)
      ..lineTo(11.3, 7.2)
      ..lineTo(18.6, 7.2)
      ..quadraticBezierTo(20.2, 7.2, 20.2, 8.8)
      ..lineTo(20.2, 17.6)
      ..quadraticBezierTo(20.2, 19.2, 18.6, 19.2)
      ..lineTo(4.8, 19.2)
      ..quadraticBezierTo(3.2, 19.2, 3.2, 17.6)
      ..lineTo(3.2, 6.8)
      ..quadraticBezierTo(3.2, 5.2, 4.8, 5.2)
      ..close();
    g.primaryPath(backShell);

    // Secondary peeking document edge tucked behind the front flap.
    final docSheet = RRect.fromLTRBR(
      6.0,
      9.4 + docLift,
      17.4,
      14.2 + docLift * 0.35,
      const Radius.circular(1.3),
    );
    g.secondaryRRect(
      docSheet,
      linealFillAlpha: 0.18,
      flatFillAlpha: 0.65,
      strokeScale: 0.88,
      cutoutInSolid: true,
    );

    // Secondary front flap that tilts open slightly from the bottom hinge.
    final frontFlap = Path()
      ..moveTo(4.8, 10.8)
      ..lineTo(19.2, 10.8)
      ..quadraticBezierTo(20.8, 10.8, 20.6, 12.4)
      ..lineTo(20.2, 17.6)
      ..quadraticBezierTo(20.1, 19.2, 18.6, 19.2)
      ..lineTo(4.8, 19.2)
      ..quadraticBezierTo(3.2, 19.2, 3.2, 17.6)
      ..lineTo(3.2, 12.4)
      ..quadraticBezierTo(3.2, 10.8, 4.8, 10.8)
      ..close();

    g.withTransform(
      pivot: const Offset(11.8, 19.2),
      translate: Offset(0.45 * openP, 0),
      angle: 0.045 * openP,
      scaleY: 1.0 - 0.13 * openP,
      draw: () {
        if (g.style == BitsIconStyle.systemSolid) {
          // Preserve a crisp cutout seam along the front flap lip in solid mode.
          g.secondaryLine(
            const Offset(3.8, 10.8),
            const Offset(19.8, 10.8),
            strokeScale: 0.95,
            cutoutInSolid: true,
          );
        } else {
          g.secondaryPath(frontFlap);
        }
      },
    );
  },
);

/// Document icon — page outline with a folded top-right dog-ear corner that
/// subtly flexes while three interior text lines sweep and redraw sequentially.
final BitsIconData bitsIconFile = BitsIconData(
  id: 'file',
  name: 'Document',
  nameZh: '文档',
  category: BitsIconCategory.filesAndCanvas,
  tags: const [
    'file',
    'document',
    'page',
    'paper',
    'text',
    'note',
    'sheet',
    '文档',
    '文件',
    '纸张',
    '笔记',
    '页面',
  ],
  defaultDuration: const Duration(milliseconds: 1000),
  paint: (BitsIconCanvas g, double t) {
    final pageBreath = 1.0 + 0.025 * iconPulse(t);
    final foldFlex = iconPulse(iconInterval(t, 0.0, 0.62));

    g.withTransform(
      pivot: const Offset(12, 12),
      scale: pageBreath,
      draw: () {
        // Primary page outline with top-right dog-ear bevel.
        final page = Path()
          ..moveTo(7.0, 3.2)
          ..lineTo(13.8, 3.2)
          ..lineTo(18.8, 8.2)
          ..lineTo(18.8, 19.0)
          ..quadraticBezierTo(18.8, 20.8, 17.0, 20.8)
          ..lineTo(7.0, 20.8)
          ..quadraticBezierTo(5.2, 20.8, 5.2, 19.0)
          ..lineTo(5.2, 5.0)
          ..quadraticBezierTo(5.2, 3.2, 7.0, 3.2)
          ..close();
        g.primaryPath(page);

        // Dog-ear corner fold that subtly flexes.
        final foldX = 13.8 - 0.55 * foldFlex;
        final foldY = 8.2 + 0.55 * foldFlex;
        final dogEar = Path()
          ..moveTo(13.8, 3.2)
          ..lineTo(foldX, foldY - 0.8)
          ..quadraticBezierTo(foldX, foldY, foldX + 0.8, foldY)
          ..lineTo(18.8, 8.2);
        if (g.style == BitsIconStyle.systemSolid) {
          g.secondaryPath(
            dogEar,
            fillable: false,
            strokeScale: 0.9,
            cutoutInSolid: true,
          );
        } else {
          g.primaryPath(dogEar, fillable: false, strokeScale: 0.92);
        }

        // Secondary 3 text lines sweeping out and redrawing sequentially.
        const lines = <(Offset, Offset)>[
          (Offset(8.2, 11.4), Offset(13.2, 11.4)),
          (Offset(8.2, 14.4), Offset(15.8, 14.4)),
          (Offset(8.2, 17.4), Offset(14.2, 17.4)),
        ];

        for (var i = 0; i < lines.length; i++) {
          final (a, b) = lines[i];
          final linePath = Path()
            ..moveTo(a.dx, a.dy)
            ..lineTo(b.dx, b.dy);

          final start = 0.04 + i * 0.12;
          final mid = start + 0.24;
          final end = mid + 0.36;

          if (t <= mid) {
            final u = iconEase(iconInterval(t, start, mid));
            g.drawTrimmedPath(
              linePath,
              u,
              1.0,
              secondary: true,
              cutoutInSolid: true,
            );
          } else {
            final u = iconEase(iconInterval(t, mid, end));
            g.drawTrimmedPath(
              linePath,
              0.0,
              u,
              secondary: true,
              cutoutInSolid: true,
            );
          }
        }
      },
    );
  },
);

/// Upload icon — bottom tray bracket with an upward arrow that lifts cleanly,
/// dips slightly, and springs back into the tray.
final BitsIconData bitsIconUpload = BitsIconData(
  id: 'upload',
  name: 'Upload',
  nameZh: '上传',
  category: BitsIconCategory.filesAndCanvas,
  tags: const [
    'upload',
    'export',
    'send',
    'publish',
    'share',
    'cloud',
    'arrow',
    '上传',
    '导出',
    '发布',
    '发送',
    '箭头',
  ],
  defaultDuration: const Duration(milliseconds: 900),
  paint: (BitsIconCanvas g, double t) {
    final dip = iconPulse(iconInterval(t, 0.0, 0.24));
    final lift = iconPulse(iconInterval(t, 0.16, 0.78));
    final settle = iconPulse(iconInterval(t, 0.70, 0.98));

    final arrowY = 0.75 * dip - 2.35 * lift + 0.5 * settle;
    final trayReact = 0.045 * (dip + settle);

    // Primary bottom tray bracket.
    final tray = Path()
      ..moveTo(4.2, 15.2)
      ..lineTo(4.2, 18.0)
      ..quadraticBezierTo(4.2, 19.8, 6.0, 19.8)
      ..lineTo(18.0, 19.8)
      ..quadraticBezierTo(19.8, 19.8, 19.8, 18.0)
      ..lineTo(19.8, 15.2);

    g.withTransform(
      pivot: const Offset(12.0, 19.2),
      scaleX: 1.0 + trayReact,
      scaleY: 1.0 - trayReact * 0.7,
      draw: () {
        g.primaryPath(tray, fillable: false);
      },
    );

    // Secondary upward arrow shaft & chevron.
    final chevron = Path()
      ..moveTo(7.7, 9.2)
      ..lineTo(12.0, 4.9)
      ..lineTo(16.3, 9.2);

    g.withTransform(
      pivot: const Offset(12.0, 10.2),
      translate: Offset(0, arrowY),
      scaleY: 1.0 + 0.08 * lift,
      draw: () {
        g.secondaryLine(const Offset(12.0, 15.6), const Offset(12.0, 5.1));
        g.secondaryPath(chevron, fillable: false);
      },
    );
  },
);

/// Download icon — bottom tray bracket with a downward arrow that drops cleanly
/// toward the tray with a soft bounce while the tray subtly widens on impact.
final BitsIconData bitsIconDownload = BitsIconData(
  id: 'download',
  name: 'Download',
  nameZh: '下载',
  category: BitsIconCategory.filesAndCanvas,
  tags: const [
    'download',
    'save',
    'import',
    'install',
    'receive',
    'arrow',
    '下载',
    '保存',
    '导入',
    '安装',
    '箭头',
  ],
  defaultDuration: const Duration(milliseconds: 900),
  paint: (BitsIconCanvas g, double t) {
    final preLift = iconPulse(iconInterval(t, 0.0, 0.22));
    final drop = iconPulse(iconInterval(t, 0.16, 0.66));
    final rebound = iconPulse(iconInterval(t, 0.56, 0.86));
    final settleDrop = iconPulse(iconInterval(t, 0.74, 0.98));

    final arrowY = -0.95 * preLift + 2.15 * drop - 0.6 * rebound + 0.4 * settleDrop;
    final impact = iconPulse(iconInterval(t, 0.28, 0.72));

    // Primary bottom tray bracket widening subtly on impact.
    final tray = Path()
      ..moveTo(4.2, 15.2)
      ..lineTo(4.2, 18.0)
      ..quadraticBezierTo(4.2, 19.8, 6.0, 19.8)
      ..lineTo(18.0, 19.8)
      ..quadraticBezierTo(19.8, 19.8, 19.8, 18.0)
      ..lineTo(19.8, 15.2);

    g.withTransform(
      pivot: const Offset(12.0, 19.4),
      translate: Offset(0, 0.45 * impact),
      scaleX: 1.0 + 0.095 * impact,
      scaleY: 1.0 - 0.08 * impact,
      draw: () {
        g.primaryPath(tray, fillable: false);
      },
    );

    // Secondary downward arrow shaft & chevron.
    final chevron = Path()
      ..moveTo(7.7, 10.6)
      ..lineTo(12.0, 14.9)
      ..lineTo(16.3, 10.6);

    g.withTransform(
      pivot: const Offset(12.0, 10.0),
      translate: Offset(0, arrowY),
      scaleY: 1.0 + 0.07 * drop - 0.04 * impact,
      draw: () {
        g.secondaryLine(const Offset(12.0, 4.3), const Offset(12.0, 14.7));
        g.secondaryPath(chevron, fillable: false);
      },
    );
  },
);

/// Cloud icon — fluffy vector cloud contour that floats gently while an inner
/// sync chevron pulses smoothly.
final BitsIconData bitsIconCloud = BitsIconData(
  id: 'cloud',
  name: 'Cloud',
  nameZh: '云端',
  category: BitsIconCategory.filesAndCanvas,
  tags: const [
    'cloud',
    'sync',
    'server',
    'storage',
    'backup',
    'online',
    'weather',
    '云端',
    '云同步',
    '存储',
    '备份',
    '服务器',
  ],
  defaultDuration: const Duration(milliseconds: 1000),
  paint: (BitsIconCanvas g, double t) {
    final p = iconPulse(t);
    final floatY = -1.2 * p;
    final driftX = 0.35 * iconSwing(t, cycles: 1.0, decay: 1.2);
    final innerPulse = iconDoublePulse(t);

    // Primary fluffy vector cloud contour.
    final cloud = Path()
      ..moveTo(7.0, 18.2)
      ..lineTo(17.2, 18.2)
      ..cubicTo(19.6, 18.2, 21.0, 16.5, 21.0, 14.4)
      ..cubicTo(21.0, 12.4, 19.5, 10.8, 17.5, 10.6)
      ..cubicTo(17.0, 7.6, 14.5, 5.8, 11.6, 5.8)
      ..cubicTo(8.5, 5.8, 6.2, 8.0, 5.9, 10.9)
      ..cubicTo(4.1, 11.3, 3.0, 12.8, 3.0, 14.6)
      ..cubicTo(3.0, 16.6, 4.7, 18.2, 7.0, 18.2)
      ..close();

    g.withTransform(
      pivot: const Offset(12.0, 12.6),
      translate: Offset(driftX, floatY),
      draw: () {
        g.primaryPath(cloud);

        // Secondary inner sync/upload mini-chevron pulsing gently.
        final chevron = Path()
          ..moveTo(9.8, 13.5)
          ..lineTo(12.0, 11.3)
          ..lineTo(14.2, 13.5);

        g.withTransform(
          pivot: const Offset(12.0, 13.4),
          translate: Offset(0, -0.8 * innerPulse),
          scale: 1.0 + 0.14 * innerPulse,
          draw: () {
            g.secondaryLine(
              const Offset(12.0, 15.5),
              const Offset(12.0, 11.6),
              strokeScale: 0.92,
              cutoutInSolid: true,
            );
            g.secondaryPath(
              chevron,
              fillable: false,
              strokeScale: 0.92,
              cutoutInSolid: true,
            );
          },
        );
      },
    );
  },
);

/// Layers icon — isometric top diamond plane with stacked middle and bottom
/// chevron layers that accordion-expand vertically apart and stack back cleanly.
final BitsIconData bitsIconLayers = BitsIconData(
  id: 'layers',
  name: 'Layers',
  nameZh: '图层',
  category: BitsIconCategory.filesAndCanvas,
  tags: const [
    'layers',
    'stack',
    'design',
    'canvas',
    'depth',
    'layout',
    'ui',
    '图层',
    '堆叠',
    '画布',
    '设计',
    '层级',
  ],
  defaultDuration: const Duration(milliseconds: 950),
  paint: (BitsIconCanvas g, double t) {
    final expand = iconPulse(iconInterval(t, 0.0, 0.84));
    final settle = iconPulse(iconInterval(t, 0.78, 1.0));
    final spread = 1.6 * expand - 0.22 * settle;
    final midNudge = 0.22 * math.sin(t * math.pi * 2.0) * iconPulse(t);

    // Secondary bottom stacked chevron layer.
    final bottomLayer = Path()
      ..moveTo(3.8, 15.4)
      ..lineTo(12.0, 19.6)
      ..lineTo(20.2, 15.4);
    g.withTransform(
      pivot: const Offset(12.0, 17.5),
      translate: Offset(0, spread),
      draw: () {
        g.secondaryPath(bottomLayer, fillable: false);
      },
    );

    // Secondary middle stacked chevron layer.
    final middleLayer = Path()
      ..moveTo(3.8, 12.2)
      ..lineTo(12.0, 16.4)
      ..lineTo(20.2, 12.2);
    g.withTransform(
      pivot: const Offset(12.0, 14.3),
      translate: Offset(0, midNudge),
      scaleX: 1.0 + 0.03 * expand,
      draw: () {
        g.secondaryPath(middleLayer, fillable: false);
      },
    );

    // Primary top diamond plane.
    final topPlane = Path()
      ..moveTo(12.0, 4.4)
      ..lineTo(20.2, 8.6)
      ..lineTo(12.0, 12.8)
      ..lineTo(3.8, 8.6)
      ..close();
    g.withTransform(
      pivot: const Offset(12.0, 8.6),
      translate: Offset(0, -spread),
      scale: 1.0 + 0.04 * expand,
      draw: () {
        g.primaryPath(topPlane);
      },
    );
  },
);

/// Grid icon — 2×2 rounded square tiles alternating primary and secondary
/// channels with a staggered pop and subtle clockwise orbital nudge.
final BitsIconData bitsIconGrid = BitsIconData(
  id: 'grid',
  name: 'Grid',
  nameZh: '网格画布',
  category: BitsIconCategory.filesAndCanvas,
  tags: const [
    'grid',
    'dashboard',
    'layout',
    'canvas',
    'tiles',
    'apps',
    'matrix',
    '网格',
    '画布',
    '布局',
    '仪表盘',
    '宫格',
  ],
  defaultDuration: const Duration(milliseconds: 950),
  paint: (BitsIconCanvas g, double t) {
    final orbitAngle = 0.075 * iconPulse(t);

    final pTL = iconPulse(iconInterval(t, 0.00, 0.56));
    final pTR = iconPulse(iconInterval(t, 0.14, 0.70));
    final pBR = iconPulse(iconInterval(t, 0.28, 0.84));
    final pBL = iconPulse(iconInterval(t, 0.42, 0.98));

    const r = Radius.circular(1.8);
    final tl = RRect.fromLTRBR(4.0, 4.0, 10.8, 10.8, r);
    final tr = RRect.fromLTRBR(13.2, 4.0, 20.0, 10.8, r);
    final br = RRect.fromLTRBR(13.2, 13.2, 20.0, 20.0, r);
    final bl = RRect.fromLTRBR(4.0, 13.2, 10.8, 20.0, r);

    g.withTransform(
      pivot: const Offset(12, 12),
      angle: orbitAngle,
      draw: () {
        // Top-left (primary).
        g.withTransform(
          pivot: const Offset(7.4, 7.4),
          translate: Offset(0.75 * pTL, -0.35 * pTL),
          scale: 1.0 + 0.11 * pTL,
          draw: () => g.primaryRRect(tl),
        );

        // Top-right (secondary).
        g.withTransform(
          pivot: const Offset(16.6, 7.4),
          translate: Offset(0.35 * pTR, 0.75 * pTR),
          scale: 1.0 + 0.11 * pTR,
          draw: () => g.secondaryRRect(tr),
        );

        // Bottom-right (primary).
        g.withTransform(
          pivot: const Offset(16.6, 16.6),
          translate: Offset(-0.75 * pBR, 0.35 * pBR),
          scale: 1.0 + 0.11 * pBR,
          draw: () => g.primaryRRect(br),
        );

        // Bottom-left (secondary).
        g.withTransform(
          pivot: const Offset(7.4, 16.6),
          translate: Offset(-0.35 * pBL, -0.75 * pBL),
          scale: 1.0 + 0.11 * pBL,
          draw: () => g.secondaryRRect(bl),
        );
      },
    );
  },
);

/// Compass icon — circular bezel with cardinal ticks and a diamond needle that
/// spins with a damped magnetic hunt before locking back north-east.
final BitsIconData bitsIconCompass = BitsIconData(
  id: 'compass',
  name: 'Compass',
  nameZh: '罗盘导航',
  category: BitsIconCategory.filesAndCanvas,
  tags: const [
    'compass',
    'navigate',
    'explore',
    'direction',
    'map',
    'discover',
    'safari',
    '罗盘',
    '导航',
    '指南针',
    '探索',
    '发现',
  ],
  defaultDuration: const Duration(milliseconds: 1100),
  paint: (BitsIconCanvas g, double t) {
    final bezelScale = 1.0 + 0.03 * iconPulse(t);
    final spin = iconEase(iconInterval(t, 0.0, 0.58)) * math.pi * 2.0;
    final hunt = iconSwing(
          iconInterval(t, 0.42, 1.0),
          cycles: 2.0,
          decay: 2.3,
        ) *
        0.58;
    final needleAngle = math.pi / 4.0 + spin + hunt;

    // Primary circular compass bezel + cardinal ticks.
    g.withTransform(
      pivot: const Offset(12, 12),
      scale: bezelScale,
      draw: () {
        g.primaryCircle(const Offset(12, 12), 8.6);

        const ticks = <(Offset, Offset)>[
          (Offset(12.0, 3.6), Offset(12.0, 4.9)),
          (Offset(20.4, 12.0), Offset(19.1, 12.0)),
          (Offset(12.0, 20.4), Offset(12.0, 19.1)),
          (Offset(3.6, 12.0), Offset(4.9, 12.0)),
        ];
        for (final (a, b) in ticks) {
          if (g.style == BitsIconStyle.systemSolid) {
            g.secondaryLine(a, b, strokeScale: 0.72, cutoutInSolid: true);
          } else {
            g.primaryLine(a, b, strokeScale: 0.72);
          }
        }
      },
    );

    // Secondary diamond compass needle pointing north-east at rest.
    final needle = Path()
      ..moveTo(12.0, 7.2)
      ..lineTo(13.85, 12.0)
      ..lineTo(12.0, 16.8)
      ..lineTo(10.15, 12.0)
      ..close();

    g.withTransform(
      pivot: const Offset(12, 12),
      angle: needleAngle,
      draw: () {
        g.secondaryPath(needle, cutoutInSolid: true);
        // Mechanical center pivot pin.
        if (g.style == BitsIconStyle.systemSolid) {
          g.primaryDot(const Offset(12, 12), 0.75);
        } else {
          g.secondaryDot(const Offset(12, 12), 0.75);
        }
      },
    );
  },
);

/// Bookmark icon — notched ribbon silhouette with an inner mini-star accent
/// that stretches downward elastically and pops cleanly back into place.
final BitsIconData bitsIconBookmark = BitsIconData(
  id: 'bookmark',
  name: 'Bookmark',
  nameZh: '收藏书签',
  category: BitsIconCategory.filesAndCanvas,
  tags: const [
    'bookmark',
    'save',
    'favorite',
    'collect',
    'ribbon',
    'pin',
    'mark',
    '收藏',
    '书签',
    '标记',
    '保存',
    '精选',
  ],
  defaultDuration: const Duration(milliseconds: 900),
  paint: (BitsIconCanvas g, double t) {
    final stretch = iconPulse(iconInterval(t, 0.0, 0.56));
    final rebound = iconSwing(
      iconInterval(t, 0.36, 1.0),
      cycles: 1.5,
      decay: 2.5,
    );
    final sy = 1.0 + 0.095 * stretch + 0.045 * rebound;
    final sx = 1.0 - 0.055 * stretch - 0.025 * rebound;
    final starPop = iconPulse(iconInterval(t, 0.14, 0.86));

    // Primary notched ribbon silhouette pinned from the top edge.
    final ribbon = Path()
      ..moveTo(7.6, 3.6)
      ..lineTo(16.4, 3.6)
      ..quadraticBezierTo(18.2, 3.6, 18.2, 5.4)
      ..lineTo(18.2, 19.6)
      ..lineTo(12.0, 15.6)
      ..lineTo(5.8, 19.6)
      ..lineTo(5.8, 5.4)
      ..quadraticBezierTo(5.8, 3.6, 7.6, 3.6)
      ..close();

    g.withTransform(
      pivot: const Offset(12.0, 3.6),
      scaleX: sx,
      scaleY: sy,
      draw: () {
        g.primaryPath(ribbon);

        // Secondary mini-star accent inside the ribbon.
        g.withTransform(
          pivot: const Offset(12.0, 9.7),
          angle: 0.32 * iconPulse(t),
          scale: 1.0 + 0.24 * starPop,
          draw: () {
            g.secondaryPath(
              iconSparklePath(const Offset(12.0, 9.7), 2.55),
              strokeScale: 0.86,
              cutoutInSolid: true,
            );
          },
        );
      },
    );
  },
);

/// All 15 animated vector icons spanning Media & Audio (6) and
/// Files & Canvas (9).
final List<BitsIconData> mediaFilesIconsPack = [
  bitsIconPlay,
  bitsIconPause,
  bitsIconVolume,
  bitsIconMusic,
  bitsIconCamera,
  bitsIconImage,
  bitsIconFolder,
  bitsIconFile,
  bitsIconUpload,
  bitsIconDownload,
  bitsIconCloud,
  bitsIconLayers,
  bitsIconGrid,
  bitsIconCompass,
  bitsIconBookmark,
];
