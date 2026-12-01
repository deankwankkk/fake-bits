import 'package:flutter/material.dart';
import 'package:fake_bits/fake_bits.dart';

import 'demo_entry.dart';

String _hexColor(Color c) =>
    'Color(0x${c.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()})';

/// Complete Aceternity UI 1:1 showcase suite, organized into unified functional
/// categories (Cards & 3D, Text Animations, Micro Interactions, Cursors & Scroll,
/// Backgrounds & Shaders) with full live Customize playground controls.
List<DemoSpec> buildAceternityDemos() => [
      // ─── CARDS & 3D ───────────────────────────────────────────────────────
      DemoSpec(
        id: 'aceternity_card_3d',
        title: '3D Card Effect',
        subtitle:
            'Aceternity UI 1:1 透视悬浮卡片：鼠标悬停倾斜卡片本体，内部标题、图像与按钮按各自 translateZ 深度分层浮起',
        badge: 'Aceternity · 3D',
        category: DemoCategory.cards,
        stageHeight: 460,
        controls: const [
          DemoControl.slider(
            key: 'sensitivity',
            label: 'Tilt Sensitivity',
            defaultValue: 18,
            min: 6,
            max: 32,
            unit: '°',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'zDepth',
            label: 'Layer Z Elevation',
            defaultValue: 60,
            min: 0,
            max: 110,
            unit: 'px',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'perspective',
            label: 'Perspective',
            defaultValue: 1000,
            min: 500,
            max: 1800,
            unit: 'px',
            decimals: 0,
          ),
          DemoControl.toggle(
            key: 'showGlare',
            label: 'Specular Glare',
            defaultValue: true,
          ),
        ],
        liveBuilder: (context, p, _) {
          final theme = BitsTheme.of(context);
          final z = (p['zDepth'] as double?) ?? 60;
          return Card3DContainer(
            perspective: (p['perspective'] as double?) ?? 1000,
            sensitivity: (p['sensitivity'] as double?) ?? 18,
            child: Card3DBody(
              width: 340,
              showGlare: (p['showGlare'] as bool?) ?? true,
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Card3DItem(
                    translateZ: z * 0.65,
                    elevationShadow: false,
                    child: Text(
                      'Make things float in air',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                        color: theme.foreground,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Card3DItem(
                    translateZ: z * 0.85,
                    elevationShadow: false,
                    child: Text(
                      'Hover over this card to unleash layered 3D perspective.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.45,
                        color: theme.mutedForeground,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card3DItem(
                    translateZ: z * 1.4,
                    shadowBorderRadius: 12,
                    child: Container(
                      height: 152,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF0F172A),
                            Color(0xFF1E293B),
                            Color(0xFF0E7490),
                          ],
                        ),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.auto_awesome, color: Colors.white70, size: 15),
                              SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'SPATIAL LAYER · Z-AXIS',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Menlo',
                                    fontSize: 10,
                                    letterSpacing: 1.1,
                                    color: Colors.white70,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Spacer(),
                          Text(
                            'Elevated Preview',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'True perspective foreshortening & drop depth',
                            style: TextStyle(fontSize: 11.5, color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Card3DItem(
                        translateZ: z * 0.45,
                        elevationShadow: false,
                        child: Text(
                          'Try now →',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: theme.foreground,
                          ),
                        ),
                      ),
                      Card3DItem(
                        translateZ: z * 0.55,
                        elevationShadow: false,
                        child: BitsButton(
                          label: 'Sign up',
                          size: BitsButtonSize.sm,
                          onPressed: () {},
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
        codeBuilder: (p) => '''Card3DContainer(
  perspective: ${(p['perspective'] as double).round()},
  sensitivity: ${(p['sensitivity'] as double).round()},
  child: Card3DBody(
    width: 340,
    showGlare: ${p['showGlare']},
    child: Column(
      children: [
        Card3DItem(translateZ: ${((p['zDepth'] as double) * 0.65).round()}, child: Text('Make things float in air')),
        Card3DItem(translateZ: ${((p['zDepth'] as double) * 1.4).round()}, child: previewWidget),
      ],
    ),
  ),
)''',
        props: const [
          DemoPropDoc('perspective', 'double', '1000.0', '3D 相机透视景深'),
          DemoPropDoc('sensitivity', 'double', '18.0', '最大倾斜角度（度）'),
          DemoPropDoc('Card3DItem.translateZ', 'double', '0.0', '子元素独立 Z 轴浮起深度'),
          DemoPropDoc('Card3DBody.showGlare', 'bool', 'true', '跟随鼠标的表面高光反射'),
        ],
      ),

      DemoSpec(
        id: 'aceternity_evervault_card',
        title: 'Evervault Card',
        subtitle:
            'Aceternity UI 1:1 加密密文光斑卡：四角十字标线、居中毛玻璃徽章，鼠标移动时径向蒙版动态刷新随机字符矩阵与多色渐变',
        badge: 'Aceternity · Cipher',
        category: DemoCategory.cards,
        stageHeight: 430,
        controls: const [
          DemoControl.slider(
            key: 'maskRadius',
            label: 'Spotlight Radius',
            defaultValue: 220,
            min: 100,
            max: 340,
            unit: 'px',
            decimals: 0,
          ),
          DemoControl.toggle(
            key: 'showCrosshairs',
            label: 'Corner Crosshairs (+)',
            defaultValue: true,
          ),
          DemoControl.select(
            key: 'palette',
            label: 'Gradient Palette',
            defaultValue: 'Emerald',
            options: ['Emerald', 'Cyan', 'Sunset', 'Mono'],
          ),
        ],
        liveBuilder: (_, p, _) {
          final palette = switch (p['palette'] as String? ?? 'Emerald') {
            'Cyan' => const [Color(0xFF06B6D4), Color(0xFF3B82F6), Color(0xFF8B5CF6)],
            'Sunset' => const [Color(0xFFF59E0B), Color(0xFFEC4899), Color(0xFF6366F1)],
            'Mono' => const [Color(0xFF52525B), Color(0xFFA1A1AA), Color(0xFF27272A)],
            _ => const [Color(0xFF10B981), Color(0xFF3B82F6), Color(0xFF6366F1)],
          };
          return EvervaultCard(
            text: 'hover',
            width: 310,
            height: 310,
            maskRadius: (p['maskRadius'] as double?) ?? 220,
            showCrosshairs: (p['showCrosshairs'] as bool?) ?? true,
            gradientColors: palette,
          );
        },
        codeBuilder: (p) => '''EvervaultCard(
  text: 'hover',
  width: 310,
  height: 310,
  maskRadius: ${(p['maskRadius'] as double).round()},
  showCrosshairs: ${p['showCrosshairs']},
)''',
        props: const [
          DemoPropDoc('text', 'String', "'hover'", '居中圆章标题'),
          DemoPropDoc('maskRadius', 'double', '220.0', '跟随光标的径向蒙版半径'),
          DemoPropDoc('showCrosshairs', 'bool', 'true', '四角 + 十字标线'),
          DemoPropDoc('gradientColors', 'List<Color>', 'emerald→indigo', '密文渐变光斑色带'),
        ],
      ),

      DemoSpec(
        id: 'aceternity_pin_3d',
        title: '3D Animated Pin',
        subtitle:
            'Aceternity UI 1:1 3D 悬浮图钉：悬停时卡片向后 3D 俯仰倾斜，同时向上升起发光竖针、黑色胶囊链接标与同心脉冲雷达波纹',
        badge: 'Aceternity · 3D Pin',
        category: DemoCategory.cards,
        darkStage: true,
        stageHeight: 460,
        controls: const [
          DemoControl.slider(
            key: 'tiltAngle',
            label: 'Tilt Angle',
            defaultValue: 40,
            min: 15,
            max: 60,
            unit: '°',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'hoverScale',
            label: 'Hover Scale',
            defaultValue: 0.85,
            min: 0.7,
            max: 1.0,
            decimals: 2,
          ),
          DemoControl.color(
            key: 'accentColor',
            label: 'Beam & Ripple Color',
            defaultValue: Color(0xFF06B6D4),
          ),
        ],
        liveBuilder: (_, p, _) => Pin3D(
          title: '/fakebits.dev',
          width: 280,
          height: 240,
          tiltAngle: (p['tiltAngle'] as double?) ?? 40,
          hoverScale: (p['hoverScale'] as double?) ?? 0.85,
          accentColor: (p['accentColor'] as Color?) ?? const Color(0xFF06B6D4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Fake Bits UI',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Customizable motion primitives & GLSL shaders.',
                style: TextStyle(fontSize: 12, color: Color(0xFFA1A1AA)),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF7C3AED),
                        Color(0xFF4F46E5),
                        Color(0xFF06B6D4),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        codeBuilder: (p) => '''Pin3D(
  title: '/fakebits.dev',
  tiltAngle: ${(p['tiltAngle'] as double).round()},
  hoverScale: ${(p['hoverScale'] as double).toStringAsFixed(2)},
  accentColor: ${_hexColor(p['accentColor'] as Color)},
  child: cardContent,
)''',
        props: const [
          DemoPropDoc('title', 'String', "'/fakebits.dev'", '悬停升起的悬浮胶囊标签'),
          DemoPropDoc('tiltAngle', 'double', '40.0', '悬停后卡片沿 X 轴俯仰角度'),
          DemoPropDoc('hoverScale', 'double', '0.85', '悬停时的透视缩放比例'),
          DemoPropDoc('accentColor', 'Color', '#06B6D4', '竖针激光束与脉冲波纹颜色'),
        ],
      ),

      DemoSpec(
        id: 'aceternity_wobble_card',
        title: 'Wobble Card',
        subtitle:
            'Aceternity UI 1:1 弹性果冻卡片：鼠标在卡内移动时外框平滑跟随、内层反向视差微缩放并叠加细腻胶片颗粒质感',
        badge: 'Aceternity · Spring',
        category: DemoCategory.cards,
        stageHeight: 390,
        controls: const [
          DemoControl.slider(
            key: 'translateStrength',
            label: 'Outer Translate',
            defaultValue: 14,
            min: 0,
            max: 30,
            unit: 'px',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'wobbleStrength',
            label: 'Inner Wobble',
            defaultValue: 16,
            min: 0,
            max: 32,
            unit: 'px',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'scaleOnHover',
            label: 'Hover Scale',
            defaultValue: 1.03,
            min: 1.0,
            max: 1.12,
            decimals: 2,
          ),
          DemoControl.toggle(
            key: 'showNoise',
            label: 'Film Grain Noise',
            defaultValue: true,
          ),
        ],
        liveBuilder: (_, p, _) => WobbleCard(
          width: 460,
          height: 230,
          backgroundColor: const Color(0xFF1E1B4B),
          translateStrength: (p['translateStrength'] as double?) ?? 14,
          wobbleStrength: (p['wobbleStrength'] as double?) ?? 16,
          scaleOnHover: (p['scaleOnHover'] as double?) ?? 1.03,
          showNoise: (p['showNoise'] as bool?) ?? true,
          padding: const EdgeInsets.all(28),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Zero-dependency Flutter motion.',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: 10),
              Text(
                'Move your pointer across this card to experience smooth counter-parallax wobble and subtle tactile grain.',
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.55,
                  color: Color(0xFFC7D2FE),
                ),
              ),
            ],
          ),
        ),
        codeBuilder: (p) => '''WobbleCard(
  translateStrength: ${(p['translateStrength'] as double).round()},
  wobbleStrength: ${(p['wobbleStrength'] as double).round()},
  scaleOnHover: ${(p['scaleOnHover'] as double).toStringAsFixed(2)},
  showNoise: ${p['showNoise']},
  child: content,
)''',
      ),

      DemoSpec(
        id: 'aceternity_focus_cards',
        title: 'Focus Cards',
        subtitle:
            'Aceternity UI 1:1 焦点虚化画廊：悬停任意卡片立即清晰聚焦并浮出标题，其余卡片平滑施加高斯模糊与轻度微缩',
        badge: 'Aceternity · Blur Focus',
        category: DemoCategory.cards,
        stageHeight: 400,
        controls: const [
          DemoControl.slider(
            key: 'blurAmount',
            label: 'Unfocused Blur',
            defaultValue: 4.5,
            min: 0,
            max: 12,
            unit: 'px',
            decimals: 1,
          ),
          DemoControl.slider(
            key: 'unfocusedScale',
            label: 'Unfocused Scale',
            defaultValue: 0.96,
            min: 0.85,
            max: 1.0,
            decimals: 2,
          ),
          DemoControl.slider(
            key: 'unfocusedOpacity',
            label: 'Unfocused Opacity',
            defaultValue: 0.62,
            min: 0.25,
            max: 1.0,
            decimals: 2,
          ),
        ],
        liveBuilder: (_, p, _) => SizedBox(
          width: 660,
          child: FocusCards(
            crossAxisCount: 3,
            cardHeight: 220,
            blurAmount: (p['blurAmount'] as double?) ?? 4.5,
            unfocusedScale: (p['unfocusedScale'] as double?) ?? 0.96,
            unfocusedOpacity: (p['unfocusedOpacity'] as double?) ?? 0.62,
            cards: const [
              FocusCardData(
                title: 'Alpine Ridge',
                subtitle: 'Zurich · 2400m',
                badge: '01',
                gradientColors: [Color(0xFF0F172A), Color(0xFF1E3A5F)],
              ),
              FocusCardData(
                title: 'Nordic Fjord',
                subtitle: 'Bergen · Mist',
                badge: '02',
                gradientColors: [Color(0xFF132A2E), Color(0xFF0F766E)],
              ),
              FocusCardData(
                title: 'Volcanic Ash',
                subtitle: 'Reykjavik · Dusk',
                badge: '03',
                gradientColors: [Color(0xFF27182B), Color(0xFF6D28D9)],
              ),
            ],
          ),
        ),
        codeBuilder: (p) => '''FocusCards(
  blurAmount: ${(p['blurAmount'] as double).toStringAsFixed(1)},
  unfocusedScale: ${(p['unfocusedScale'] as double).toStringAsFixed(2)},
  unfocusedOpacity: ${(p['unfocusedOpacity'] as double).toStringAsFixed(2)},
  cards: cards,
)''',
      ),

      DemoSpec(
        id: 'aceternity_infinite_moving_cards',
        title: 'Infinite Moving Cards',
        subtitle:
            'Aceternity UI 1:1 无限无缝滚动跑马灯：左右边缘柔和渐隐蒙版、平滑匀速循环、支持悬停缓停与反向切换',
        badge: 'Aceternity · Marquee',
        category: DemoCategory.cards,
        fullBleed: true,
        stageHeight: 280,
        controls: const [
          DemoControl.slider(
            key: 'speed',
            label: 'Scroll Speed',
            defaultValue: 52,
            min: 15,
            max: 140,
            unit: 'px/s',
            decimals: 0,
          ),
          DemoControl.toggle(
            key: 'reverse',
            label: 'Reverse Direction',
            defaultValue: false,
          ),
          DemoControl.toggle(
            key: 'pauseOnHover',
            label: 'Pause on Hover',
            defaultValue: true,
          ),
          DemoControl.slider(
            key: 'edgeFadeWidth',
            label: 'Edge Fade',
            defaultValue: 64,
            min: 0,
            max: 120,
            unit: 'px',
            decimals: 0,
          ),
        ],
        liveBuilder: (context, p, _) {
          final theme = BitsTheme.of(context);
          final quotes = [
            ('Linus T.', 'Engineering', 'Zero-dependency shaders compiled cleanly to WebAssembly on the first build.'),
            ('Sarah K.', 'Design Systems', 'Removing default Material hover shadows immediately elevated the whole craft.'),
            ('Devon R.', 'AI Platform', 'The Infinite Canvas + Workflow Node Editor replaced three separate JS libraries.'),
            ('Mina C.', 'Product', 'Live parameter tuning right under the preview cuts design review cycles in half.'),
          ];
          return Center(
            child: InfiniteMovingCards(
              speed: (p['speed'] as double?) ?? 52,
              reverse: (p['reverse'] as bool?) ?? false,
              pauseOnHover: (p['pauseOnHover'] as bool?) ?? true,
              edgeFadeWidth: (p['edgeFadeWidth'] as double?) ?? 64,
              height: 156,
              items: [
                for (final q in quotes)
                  Container(
                    width: 290,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: theme.surfaceElevated,
                      borderRadius: BorderRadius.circular(theme.radiusMd),
                      border: Border.all(color: theme.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            '"${q.$3}"',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.5,
                              color: theme.foreground,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${q.$1} · ${q.$2}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: theme.mutedForeground,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
        codeBuilder: (p) => '''InfiniteMovingCards(
  speed: ${(p['speed'] as double).round()},
  reverse: ${p['reverse']},
  pauseOnHover: ${p['pauseOnHover']},
  edgeFadeWidth: ${(p['edgeFadeWidth'] as double).round()},
  items: cards,
)''',
      ),

      // ─── TEXT ANIMATIONS ──────────────────────────────────────────────────
      DemoSpec(
        id: 'aceternity_text_generate',
        title: 'Text Generate Effect',
        subtitle:
            'Aceternity UI 1:1 逐词模糊浮现：每个单词依次从高斯模糊与透明状态柔和清晰显现，适配长段文案与 Hero 宣言',
        badge: 'Aceternity · Stagger',
        category: DemoCategory.text,
        stageHeight: 320,
        controls: const [
          DemoControl.slider(
            key: 'durationMs',
            label: 'Word Duration',
            defaultValue: 550,
            min: 180,
            max: 1200,
            unit: 'ms',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'staggerMs',
            label: 'Stagger Delay',
            defaultValue: 90,
            min: 20,
            max: 240,
            unit: 'ms',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'blurSigma',
            label: 'Blur Sigma',
            defaultValue: 10,
            min: 0,
            max: 18,
            unit: 'px',
            decimals: 0,
          ),
          DemoControl.toggle(
            key: 'enableBlur',
            label: 'Enable Blur Filter',
            defaultValue: true,
          ),
        ],
        liveBuilder: (context, p, seed) {
          final theme = BitsTheme.of(context);
          return SizedBox(
            width: 580,
            child: TextGenerateEffect(
              key: ValueKey('tge-$seed-${p['durationMs']}-${p['staggerMs']}-${p['enableBlur']}-${p['blurSigma']}'),
              words:
                  'Oxygen gets you high. In a catastrophic emergency, we are taking giant, panicked breaths of pure Flutter motion.',
              duration: Duration(milliseconds: ((p['durationMs'] as double?) ?? 550).round()),
              staggerDelay: Duration(milliseconds: ((p['staggerMs'] as double?) ?? 90).round()),
              enableBlur: (p['enableBlur'] as bool?) ?? true,
              blurSigma: (p['blurSigma'] as double?) ?? 10,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.5,
                height: 1.45,
                color: theme.foreground,
              ),
            ),
          );
        },
        codeBuilder: (p) => '''TextGenerateEffect(
  words: 'Oxygen gets you high...',
  duration: Duration(milliseconds: ${(p['durationMs'] as double).round()}),
  staggerDelay: Duration(milliseconds: ${(p['staggerMs'] as double).round()}),
  enableBlur: ${p['enableBlur']},
  blurSigma: ${(p['blurSigma'] as double).round()},
)''',
      ),

      DemoSpec(
        id: 'aceternity_flip_words',
        title: 'Flip Words',
        subtitle:
            'Aceternity UI 1:1 动感关键词翻转：旧词向上 3D 模糊弹出，新词逐字母弹性跃入，打造高辨识度动态主标题',
        badge: 'Aceternity · Kinetic',
        category: DemoCategory.text,
        stageHeight: 280,
        controls: const [
          DemoControl.slider(
            key: 'intervalMs',
            label: 'Cycle Interval',
            defaultValue: 2600,
            min: 1200,
            max: 5000,
            unit: 'ms',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'durationMs',
            label: 'Flip Duration',
            defaultValue: 560,
            min: 240,
            max: 1000,
            unit: 'ms',
            decimals: 0,
          ),
          DemoControl.color(
            key: 'accentColor',
            label: 'Word Accent',
            defaultValue: Color(0xFF06B6D4),
          ),
        ],
        liveBuilder: (context, p, _) {
          final theme = BitsTheme.of(context);
          return Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                'Build ',
                style: TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1.1,
                  color: theme.foreground,
                ),
              ),
              FlipWords(
                words: const ['better', 'faster', 'tactile', 'modern'],
                interval: Duration(milliseconds: ((p['intervalMs'] as double?) ?? 2600).round()),
                duration: Duration(milliseconds: ((p['durationMs'] as double?) ?? 560).round()),
                accentColor: (p['accentColor'] as Color?) ?? const Color(0xFF06B6D4),
                style: const TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1.1,
                ),
              ),
              Text(
                ' apps',
                style: TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1.1,
                  color: theme.foreground,
                ),
              ),
            ],
          );
        },
        codeBuilder: (p) => '''FlipWords(
  words: const ['better', 'faster', 'tactile', 'modern'],
  interval: Duration(milliseconds: ${(p['intervalMs'] as double).round()}),
  duration: Duration(milliseconds: ${(p['durationMs'] as double).round()}),
  accentColor: ${_hexColor(p['accentColor'] as Color)},
)''',
      ),

      DemoSpec(
        id: 'aceternity_text_hover',
        title: 'Text Hover Effect',
        subtitle:
            'Aceternity UI 1:1（x.ai 同款）巨幅描边显色文字：静止呈极简细线轮廓，光标掠过处通过径向蒙版点亮炫彩渐变描边',
        badge: 'Aceternity · x.ai',
        category: DemoCategory.text,
        darkStage: true,
        stageHeight: 300,
        controls: const [
          DemoControl.slider(
            key: 'spotlightRadius',
            label: 'Spotlight Radius',
            defaultValue: 160,
            min: 60,
            max: 300,
            unit: 'px',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'strokeWidth',
            label: 'Stroke Width',
            defaultValue: 1.8,
            min: 0.8,
            max: 4.0,
            unit: 'px',
            decimals: 1,
          ),
          DemoControl.toggle(
            key: 'automatic',
            label: 'Auto Sweep Demo',
            defaultValue: false,
          ),
        ],
        liveBuilder: (_, p, _) => SizedBox(
          width: 680,
          height: 220,
          child: TextHoverEffect(
            text: 'ACETERNITY',
            fontSize: 84,
            spotlightRadius: (p['spotlightRadius'] as double?) ?? 160,
            strokeWidth: (p['strokeWidth'] as double?) ?? 1.8,
            automatic: (p['automatic'] as bool?) ?? false,
          ),
        ),
        codeBuilder: (p) => '''TextHoverEffect(
  text: 'ACETERNITY',
  fontSize: 84,
  spotlightRadius: ${(p['spotlightRadius'] as double).round()},
  strokeWidth: ${(p['strokeWidth'] as double).toStringAsFixed(1)},
  automatic: ${p['automatic']},
)''',
      ),

      // ─── MICRO INTERACTIONS ───────────────────────────────────────────────
      DemoSpec(
        id: 'aceternity_moving_border',
        title: 'Moving Border Button',
        subtitle:
            'Aceternity UI 1:1 流光边框按钮：发光径向光球沿圆角矩形外轮廓精确路径持续环绕，支持速度、圆角与光色实时调节',
        badge: 'Aceternity · Button',
        category: DemoCategory.micro,
        darkStage: true,
        stageHeight: 280,
        controls: const [
          DemoControl.slider(
            key: 'durationMs',
            label: 'Orbit Duration',
            defaultValue: 2400,
            min: 700,
            max: 5000,
            unit: 'ms',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'borderRadius',
            label: 'Border Radius',
            defaultValue: 28,
            min: 6,
            max: 36,
            unit: 'px',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'borderWidth',
            label: 'Border Width',
            defaultValue: 1.8,
            min: 1.0,
            max: 3.5,
            unit: 'px',
            decimals: 1,
          ),
          DemoControl.color(
            key: 'glowColor',
            label: 'Glow Color',
            defaultValue: Color(0xFF0EA5E9),
          ),
        ],
        liveBuilder: (_, p, _) => MovingBorderButton(
          label: 'Borders are cool',
          duration: Duration(milliseconds: ((p['durationMs'] as double?) ?? 2400).round()),
          borderRadius: (p['borderRadius'] as double?) ?? 28,
          borderWidth: (p['borderWidth'] as double?) ?? 1.8,
          glowColor: (p['glowColor'] as Color?) ?? const Color(0xFF0EA5E9),
          onPressed: () {},
        ),
        codeBuilder: (p) => '''MovingBorderButton(
  label: 'Borders are cool',
  duration: Duration(milliseconds: ${(p['durationMs'] as double).round()}),
  borderRadius: ${(p['borderRadius'] as double).round()},
  borderWidth: ${(p['borderWidth'] as double).toStringAsFixed(1)},
  glowColor: ${_hexColor(p['glowColor'] as Color)},
  onPressed: () {},
)''',
      ),

      DemoSpec(
        id: 'aceternity_compare',
        title: 'Compare Slider',
        subtitle:
            'Aceternity UI 1:1 双视图对比滑杆：支持鼠标 Hover 跟随、拖拽与自动往返模式，分割线附带蓝紫微光粒子束与 ⋮ 把手',
        badge: 'Aceternity · Diff',
        category: DemoCategory.micro,
        darkStage: true,
        stageHeight: 420,
        controls: const [
          DemoControl.select(
            key: 'slideMode',
            label: 'Interaction Mode',
            defaultValue: 'Hover',
            options: ['Hover', 'Drag'],
          ),
          DemoControl.toggle(
            key: 'autoplay',
            label: 'Autoplay Sweep',
            defaultValue: false,
          ),
          DemoControl.toggle(
            key: 'showHandlebar',
            label: 'Show Handlebar',
            defaultValue: true,
          ),
          DemoControl.toggle(
            key: 'showSparkles',
            label: 'Divider Sparkles',
            defaultValue: true,
          ),
          DemoControl.color(
            key: 'dividerColor',
            label: 'Beam Color',
            defaultValue: Color(0xFF6366F1),
          ),
        ],
        liveBuilder: (_, p, _) => CompareSlider(
          width: 560,
          height: 310,
          slideMode: (p['slideMode'] as String?) == 'Drag'
              ? CompareSlideMode.drag
              : CompareSlideMode.hover,
          autoplay: (p['autoplay'] as bool?) ?? false,
          showHandlebar: (p['showHandlebar'] as bool?) ?? true,
          showSparkles: (p['showSparkles'] as bool?) ?? true,
          dividerColor: (p['dividerColor'] as Color?) ?? const Color(0xFF6366F1),
          firstChild: const _CompareCodePanel(
            title: 'before.dart · Standard Material',
            accent: Color(0xFF94A3B8),
            bg: Color(0xFF0F172A),
            lines: [
              'ElevatedButton(',
              '  onPressed: () {},',
              '  // Default ripple & gray hover shadow',
              '  child: Text("Deploy"),',
              ')',
            ],
          ),
          secondChild: const _CompareCodePanel(
            title: 'after.dart · Fake Bits 1:1',
            accent: Color(0xFF38BDF8),
            bg: Color(0xFF090D1F),
            lines: [
              'MovingBorderButton(',
              '  label: "Deploy to Edge",',
              '  glowColor: Color(0xFF0EA5E9),',
              '  duration: Duration(ms: 2200),',
              '  onPressed: () => deploy(),',
              ')',
            ],
          ),
        ),
        codeBuilder: (p) => '''CompareSlider(
  slideMode: CompareSlideMode.${(p['slideMode'] as String).toLowerCase()},
  autoplay: ${p['autoplay']},
  showHandlebar: ${p['showHandlebar']},
  showSparkles: ${p['showSparkles']},
  dividerColor: ${_hexColor(p['dividerColor'] as Color)},
  firstChild: beforeWidget,
  secondChild: afterWidget,
)''',
      ),

      // ─── ANIMATIONS & CURSORS ─────────────────────────────────────────────
      DemoSpec(
        id: 'aceternity_lens_zoom',
        title: 'Lens Magnifier',
        subtitle:
            'Aceternity UI 1:1 跟随放大镜：鼠标滑过任意卡片、图表或图像时出现高清晰圆形放大镜，可实时调节放大倍率与镜面尺寸',
        badge: 'Aceternity · Lens',
        category: DemoCategory.cursors,
        stageHeight: 400,
        controls: const [
          DemoControl.slider(
            key: 'zoomFactor',
            label: 'Zoom Factor',
            defaultValue: 2.0,
            min: 1.2,
            max: 3.5,
            unit: '×',
            decimals: 1,
          ),
          DemoControl.slider(
            key: 'lensSize',
            label: 'Lens Diameter',
            defaultValue: 168,
            min: 96,
            max: 240,
            unit: 'px',
            decimals: 0,
          ),
          DemoControl.toggle(
            key: 'enableLens',
            label: 'Enable Lens',
            defaultValue: true,
          ),
        ],
        liveBuilder: (_, p, _) => LensZoom(
          zoomFactor: (p['zoomFactor'] as double?) ?? 2.0,
          lensSize: (p['lensSize'] as double?) ?? 168,
          enableLens: (p['enableLens'] as bool?) ?? true,
          borderRadius: 18,
          child: Container(
            width: 440,
            height: 280,
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF09090B), Color(0xFF1E293B), Color(0xFF0F766E)],
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'OPTICAL INSPECTION · 120HZ',
                  style: TextStyle(
                    fontFamily: 'Menlo',
                    fontSize: 10,
                    letterSpacing: 1.4,
                    color: Color(0xFF5EEAD4),
                  ),
                ),
                Spacer(),
                Text(
                  'Hover anywhere to magnify',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Micro-typography, pixel borders, and vector curves stay razor sharp inside the optical lens.',
                  style: TextStyle(fontSize: 12.5, height: 1.5, color: Colors.white70),
                ),
              ],
            ),
          ),
        ),
        codeBuilder: (p) => '''LensZoom(
  zoomFactor: ${(p['zoomFactor'] as double).toStringAsFixed(1)},
  lensSize: ${(p['lensSize'] as double).round()},
  enableLens: ${p['enableLens']},
  child: targetWidget,
)''',
      ),

      DemoSpec(
        id: 'aceternity_tracing_beam',
        title: 'Tracing Beam',
        subtitle:
            'Aceternity UI 1:1 滚动光束轨道：左侧渐变流光随页面滚动进度弹性伸缩，也可直接在下方拖动 Progress 滑块预览轨迹变化',
        badge: 'Aceternity · Scroll Beam',
        category: DemoCategory.cursors,
        fullBleed: true,
        stageHeight: 420,
        controls: const [
          DemoControl.slider(
            key: 'progress',
            label: 'Manual Beam Progress',
            defaultValue: 0.45,
            min: 0.0,
            max: 1.0,
            decimals: 2,
          ),
          DemoControl.slider(
            key: 'strokeWidth',
            label: 'Beam Thickness',
            defaultValue: 2.4,
            min: 1.0,
            max: 5.0,
            unit: 'px',
            decimals: 1,
          ),
          DemoControl.toggle(
            key: 'useScroll',
            label: 'Drive by Scroll',
            defaultValue: false,
          ),
        ],
        liveBuilder: (context, p, _) {
          final theme = BitsTheme.of(context);
          final useScroll = (p['useScroll'] as bool?) ?? false;
          return TracingBeam(
            progress: useScroll ? null : ((p['progress'] as double?) ?? 0.45),
            strokeWidth: (p['strokeWidth'] as double?) ?? 2.4,
            padding: const EdgeInsets.fromLTRB(16, 20, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final item in const [
                  ('01 · Architecture', 'Unified 12-Category Component Taxonomy',
                      'Merging React Bits, Aceternity UI, AI primitives, Infinite Canvas, and Workflows into one zero-dependency package.'),
                  ('02 · Real-Time Shaders', '9 Impeller & WebGL Fragment Shaders',
                      'Aurora, Silk, Iridescence, Liquid Chrome, Plasma, Balatro, Orb, Dark Veil, and Holo Foil running at 120Hz.'),
                  ('03 · Live Customization', 'Every Parameter Updates Code & Stage',
                      'Drag sliders, flip switches, or swap palettes and copy the exact configured Dart snippet immediately.'),
                ]) ...[
                  BitsBadge(label: item.$1, variant: BitsBadgeVariant.outline),
                  const SizedBox(height: 8),
                  Text(
                    item.$2,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: theme.foreground,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.$3,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.6,
                      color: theme.mutedForeground,
                    ),
                  ),
                  const SizedBox(height: 26),
                ],
              ],
            ),
          );
        },
        codeBuilder: (p) => '''TracingBeam(
  strokeWidth: ${(p['strokeWidth'] as double).toStringAsFixed(1)},
  ${(p['useScroll'] as bool) ? '// Driven automatically by internal scroll' : 'progress: ${(p['progress'] as double).toStringAsFixed(2)},'}
  child: articleColumn,
)''',
      ),

      // ─── BACKGROUNDS & SHADERS ────────────────────────────────────────────
      DemoSpec(
        id: 'aceternity_lamp',
        title: 'Lamp Section Header',
        subtitle:
            'Aceternity UI 1:1（Linear 风格）顶灯分区光束：锐利顶部灯条展开双锥形柔和光束，标题优雅上浮进入光晕核心',
        badge: 'Aceternity · Hero Lamp',
        category: DemoCategory.backgrounds,
        fullBleed: true,
        darkStage: true,
        stageHeight: 420,
        controls: const [
          DemoControl.color(
            key: 'lampColor',
            label: 'Lamp Color',
            defaultValue: Color(0xFF06B6D4),
          ),
          DemoControl.slider(
            key: 'beamSpread',
            label: 'Beam Spread',
            defaultValue: 1.0,
            min: 0.4,
            max: 1.6,
            decimals: 2,
          ),
          DemoControl.slider(
            key: 'glowIntensity',
            label: 'Glow Intensity',
            defaultValue: 1.0,
            min: 0.3,
            max: 1.6,
            decimals: 2,
          ),
        ],
        liveBuilder: (_, p, seed) => LampContainer(
          key: ValueKey('lamp-$seed'),
          lampColor: (p['lampColor'] as Color?) ?? const Color(0xFF06B6D4),
          beamSpread: (p['beamSpread'] as double?) ?? 1.0,
          glowIntensity: (p['glowIntensity'] as double?) ?? 1.0,
          child: const Text(
            'Build lamps\nthe right way',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w700,
              letterSpacing: -1.2,
              height: 1.12,
              color: Color(0xFFE2E8F0),
            ),
          ),
        ),
        codeBuilder: (p) => '''LampContainer(
  lampColor: ${_hexColor(p['lampColor'] as Color)},
  beamSpread: ${(p['beamSpread'] as double).toStringAsFixed(2)},
  glowIntensity: ${(p['glowIntensity'] as double).toStringAsFixed(2)},
  child: Text('Build lamps\\nthe right way'),
)''',
      ),

      DemoSpec(
        id: 'aceternity_beams_collision',
        title: 'Background Beams Collision',
        subtitle:
            'Aceternity UI 1:1 碰撞流光束背景：多道炫彩流光坠落并在底部撞击爆裂出放射火花粒子，支持数量、速度与角度实时调节',
        badge: 'Aceternity · Beams',
        category: DemoCategory.backgrounds,
        fullBleed: true,
        darkStage: true,
        stageHeight: 400,
        controls: const [
          DemoControl.slider(
            key: 'beamCount',
            label: 'Beam Count',
            defaultValue: 8,
            min: 2,
            max: 18,
            divisions: 16,
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'speed',
            label: 'Fall Speed',
            defaultValue: 1.0,
            min: 0.3,
            max: 2.5,
            unit: '×',
            decimals: 1,
          ),
          DemoControl.slider(
            key: 'angle',
            label: 'Beam Angle',
            defaultValue: 0,
            min: -25,
            max: 25,
            unit: '°',
            decimals: 0,
          ),
          DemoControl.toggle(
            key: 'enableExplosion',
            label: 'Impact Sparks',
            defaultValue: true,
          ),
        ],
        liveBuilder: (_, p, _) => BackgroundBeamsCollision(
          beamCount: ((p['beamCount'] as double?) ?? 8).round(),
          speed: (p['speed'] as double?) ?? 1.0,
          angle: (p['angle'] as double?) ?? 0,
          enableExplosion: (p['enableExplosion'] as bool?) ?? true,
          child: const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Exploding Beams.',
                  style: TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1.1,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Watch particles burst on bottom impact',
                  style: TextStyle(fontSize: 14, color: Color(0xFF94A3B8)),
                ),
              ],
            ),
          ),
        ),
        codeBuilder: (p) => '''BackgroundBeamsCollision(
  beamCount: ${(p['beamCount'] as double).round()},
  speed: ${(p['speed'] as double).toStringAsFixed(1)},
  angle: ${(p['angle'] as double).round()},
  enableExplosion: ${p['enableExplosion']},
  child: heroContent,
)''',
      ),

      DemoSpec(
        id: 'aceternity_meteors',
        title: 'Meteors Background',
        subtitle:
            'Aceternity UI 1:1 流星雨卡片背景：亮核斜向划过并拖拽柔和渐隐尾迹，可实时调节流星密度、速度、尾迹长度与入射角',
        badge: 'Aceternity · Meteors',
        category: DemoCategory.backgrounds,
        fullBleed: true,
        darkStage: true,
        stageHeight: 380,
        controls: const [
          DemoControl.slider(
            key: 'count',
            label: 'Meteor Count',
            defaultValue: 22,
            min: 6,
            max: 50,
            divisions: 44,
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'speed',
            label: 'Speed',
            defaultValue: 1.0,
            min: 0.3,
            max: 2.6,
            unit: '×',
            decimals: 1,
          ),
          DemoControl.slider(
            key: 'tailLength',
            label: 'Tail Length',
            defaultValue: 96,
            min: 36,
            max: 180,
            unit: 'px',
            decimals: 0,
          ),
          DemoControl.color(
            key: 'meteorColor',
            label: 'Meteor Color',
            defaultValue: Color(0xFF94A3B8),
          ),
        ],
        liveBuilder: (_, p, _) => MeteorsBackground(
          count: ((p['count'] as double?) ?? 22).round(),
          speed: (p['speed'] as double?) ?? 1.0,
          tailLength: (p['tailLength'] as double?) ?? 96,
          meteorColor: (p['meteorColor'] as Color?) ?? const Color(0xFF94A3B8),
          child: const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Meteors because they are cool',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.7,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Tune count, speed, tail length, and tint live below.',
                    style: TextStyle(fontSize: 13.5, color: Color(0xFF94A3B8)),
                  ),
                ],
              ),
            ),
          ),
        ),
        codeBuilder: (p) => '''MeteorsBackground(
  count: ${(p['count'] as double).round()},
  speed: ${(p['speed'] as double).toStringAsFixed(1)},
  tailLength: ${(p['tailLength'] as double).round()},
  meteorColor: ${_hexColor(p['meteorColor'] as Color)},
  child: cardBody,
)''',
      ),

      DemoSpec(
        id: 'aceternity_ripple_grid',
        title: 'Background Ripple Grid',
        subtitle:
            'Aceternity UI 1:1 交互波纹网格：点击任意网格单元立即触发按欧氏距离向外扩散的光脉冲波纹，支持多重叠加波纹',
        badge: 'Aceternity · Interactive Grid',
        category: DemoCategory.backgrounds,
        fullBleed: true,
        darkStage: true,
        stageHeight: 400,
        controls: const [
          DemoControl.slider(
            key: 'cellSize',
            label: 'Cell Size',
            defaultValue: 46,
            min: 28,
            max: 72,
            unit: 'px',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'rippleSpeed',
            label: 'Ripple Speed',
            defaultValue: 1.0,
            min: 0.4,
            max: 2.4,
            unit: '×',
            decimals: 1,
          ),
          DemoControl.color(
            key: 'rippleColor',
            label: 'Ripple Color',
            defaultValue: Color(0xFF06B6D4),
          ),
          DemoControl.toggle(
            key: 'autoRipple',
            label: 'Auto Ambient Ripples',
            defaultValue: true,
          ),
        ],
        liveBuilder: (_, p, _) => BackgroundRippleGrid(
          cellSize: (p['cellSize'] as double?) ?? 46,
          rippleSpeed: (p['rippleSpeed'] as double?) ?? 1.0,
          rippleColor: (p['rippleColor'] as Color?) ?? const Color(0xFF06B6D4),
          autoRipple: (p['autoRipple'] as bool?) ?? true,
          child: const IgnorePointer(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Click any cell',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.9,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Radial shockwaves propagate across the matrix',
                    style: TextStyle(fontSize: 13.5, color: Color(0xFF94A3B8)),
                  ),
                ],
              ),
            ),
          ),
        ),
        codeBuilder: (p) => '''BackgroundRippleGrid(
  cellSize: ${(p['cellSize'] as double).round()},
  rippleSpeed: ${(p['rippleSpeed'] as double).toStringAsFixed(1)},
  rippleColor: ${_hexColor(p['rippleColor'] as Color)},
  autoRipple: ${p['autoRipple']},
)''',
      ),
    ];

class _CompareCodePanel extends StatelessWidget {
  const _CompareCodePanel({
    required this.title,
    required this.accent,
    required this.bg,
    required this.lines,
  });

  final String title;
  final Color accent;
  final Color bg;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: bg,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _TrafficDot(Color(0xFFFF5F56)),
              const SizedBox(width: 6),
              const _TrafficDot(Color(0xFFFFBD2E)),
              const SizedBox(width: 6),
              const _TrafficDot(Color(0xFF27C93F)),
              const SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(
                  fontFamily: 'Menlo',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          for (int i = 0; i < lines.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                children: [
                  SizedBox(
                    width: 24,
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(
                        fontFamily: 'Menlo',
                        fontSize: 12,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      lines[i],
                      style: const TextStyle(
                        fontFamily: 'Menlo',
                        fontSize: 12.5,
                        color: Color(0xFFE2E8F0),
                      ),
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

class _TrafficDot extends StatelessWidget {
  const _TrafficDot(this.color);
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 9,
      height: 9,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
