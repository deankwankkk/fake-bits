import 'package:flutter/material.dart';
import 'package:fake_bits/fake_bits.dart';

import 'demo_entry.dart';

String _hexColor(Color c) =>
    'Color(0x${c.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()})';

/// P0 + P1 Aceternity UI 1:1 expansion demos with live Customize controls,
/// cleanly organized into functional categories (Backgrounds, Cards & 3D,
/// Text Animations, Micro Interactions, Overlays & Data).
List<DemoSpec> buildAceternityExpansionDemos() => [
      // ─── P0 BACKGROUNDS & LIGHT EFFECTS ───────────────────────────────────
      DemoSpec(
        id: 'aceternity_background_beams',
        title: 'Background Beams (Curved)',
        subtitle:
            'Aceternity UI 1:1 曲线 SVG 流光束（/components/background-beams）：数十条贝塞尔曲线轨道叠加多彩渐变细光脉冲，搭配 Waitlist Hero',
        badge: 'Aceternity 1:1',
        category: DemoCategory.backgrounds,
        fullBleed: true,
        darkStage: true,
        stageHeight: 430,
        controls: const [
          DemoControl.slider(
            key: 'beamCount',
            label: 'Curved Paths',
            defaultValue: 28,
            min: 10,
            max: 44,
            divisions: 17,
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'speed',
            label: 'Pulse Speed',
            defaultValue: 1.0,
            min: 0.3,
            max: 2.5,
            unit: '×',
            decimals: 1,
          ),
          DemoControl.slider(
            key: 'trackOpacity',
            label: 'Track Hairline',
            defaultValue: 0.14,
            min: 0.0,
            max: 0.35,
            decimals: 2,
          ),
          DemoControl.slider(
            key: 'strokeWidth',
            label: 'Stroke Width',
            defaultValue: 1.1,
            min: 0.6,
            max: 2.4,
            unit: 'px',
            decimals: 1,
          ),
        ],
        liveBuilder: (_, p, _) => AceternityBackgroundBeams(
          beamCount: ((p['beamCount'] as double?) ?? 28).round(),
          speed: (p['speed'] as double?) ?? 1.0,
          trackOpacity: (p['trackOpacity'] as double?) ?? 0.14,
          strokeWidth: (p['strokeWidth'] as double?) ?? 1.1,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Join the waitlist',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -1.3,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Zero-dependency Flutter motion primitives, GLSL shaders, and AI building blocks crafted for web and desktop.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.55,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const BitsInput(
                      hint: 'hi@fakebits.dev',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        codeBuilder: (p) => '''AceternityBackgroundBeams(
  beamCount: ${(p['beamCount'] as double).round()},
  speed: ${(p['speed'] as double).toStringAsFixed(1)},
  trackOpacity: ${(p['trackOpacity'] as double).toStringAsFixed(2)},
  strokeWidth: ${(p['strokeWidth'] as double).toStringAsFixed(1)},
  child: waitlistHero,
)''',
      ),

      DemoSpec(
        id: 'aceternity_sparkles',
        title: 'Sparkles Core',
        subtitle:
            'Aceternity UI 1:1 闪烁星尘粒子场：柔和呼吸星光、星芒十字闪点与悬停排斥响应',
        badge: 'Aceternity · Particles',
        category: DemoCategory.backgrounds,
        fullBleed: true,
        darkStage: true,
        stageHeight: 380,
        controls: const [
          DemoControl.slider(
            key: 'density',
            label: 'Particle Density',
            defaultValue: 90,
            min: 20,
            max: 180,
            divisions: 16,
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'speed',
            label: 'Drift Speed',
            defaultValue: 1.0,
            min: 0.2,
            max: 3.0,
            unit: '×',
            decimals: 1,
          ),
          DemoControl.color(
            key: 'color',
            label: 'Sparkle Color',
            defaultValue: Color(0xFFFFFFFF),
          ),
          DemoControl.toggle(
            key: 'repulse',
            label: 'Hover Repulse',
            defaultValue: true,
          ),
        ],
        liveBuilder: (_, p, _) => SparklesCore(
          particleDensity: ((p['density'] as double?) ?? 90).round(),
          speed: (p['speed'] as double?) ?? 1.0,
          particleColor: (p['color'] as Color?) ?? Colors.white,
          enableHoverRepulse: (p['repulse'] as bool?) ?? true,
          backgroundColor: const Color(0xFF050507),
          child: const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Fake Bits',
                  style: TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1.4,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 10),
                SizedBox(
                  width: 280,
                  height: 2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          Color(0xFF38BDF8),
                          Color(0xFF6366F1),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        codeBuilder: (p) => '''SparklesCore(
  particleDensity: ${(p['density'] as double).round()},
  speed: ${(p['speed'] as double).toStringAsFixed(1)},
  particleColor: ${_hexColor(p['color'] as Color)},
  enableHoverRepulse: ${p['repulse']},
)''',
      ),

      DemoSpec(
        id: 'aceternity_vortex',
        title: 'Vortex Background',
        subtitle:
            'Aceternity UI 1:1 旋涡流场丝带粒子：3D 梯度噪声驱动百条发光丝线围绕中心带螺旋奔涌',
        badge: 'Aceternity · Flow Field',
        category: DemoCategory.backgrounds,
        fullBleed: true,
        darkStage: true,
        stageHeight: 400,
        controls: const [
          DemoControl.slider(
            key: 'count',
            label: 'Particle Count',
            defaultValue: 180,
            min: 60,
            max: 320,
            divisions: 13,
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'baseHue',
            label: 'Base Hue',
            defaultValue: 220,
            min: 0,
            max: 360,
            unit: '°',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'rangeY',
            label: 'Band Height',
            defaultValue: 110,
            min: 40,
            max: 220,
            unit: 'px',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'baseSpeed',
            label: 'Flow Speed',
            defaultValue: 0.9,
            min: 0.2,
            max: 2.5,
            unit: '×',
            decimals: 1,
          ),
        ],
        liveBuilder: (_, p, _) => VortexBackground(
          particleCount: ((p['count'] as double?) ?? 180).round(),
          baseHue: (p['baseHue'] as double?) ?? 220,
          rangeY: (p['rangeY'] as double?) ?? 110,
          baseSpeed: (p['baseSpeed'] as double?) ?? 0.9,
          child: const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'The hell is this?',
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1.1,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Pure Dart 3D noise flow-field vortex at 120Hz',
                  style: TextStyle(fontSize: 14, color: Color(0xFFCBD5E1)),
                ),
              ],
            ),
          ),
        ),
        codeBuilder: (p) => '''VortexBackground(
  particleCount: ${(p['count'] as double).round()},
  baseHue: ${(p['baseHue'] as double).round()},
  rangeY: ${(p['rangeY'] as double).round()},
  baseSpeed: ${(p['baseSpeed'] as double).toStringAsFixed(1)},
)''',
      ),

      DemoSpec(
        id: 'aceternity_spotlight',
        title: 'Spotlight & Spotlight New',
        subtitle:
            'Aceternity UI 1:1 舞台斜射体积聚光灯：支持经典单束斜射与 Spotlight New 左右双束柔和摆动',
        badge: 'Aceternity · Hero',
        category: DemoCategory.backgrounds,
        fullBleed: true,
        darkStage: true,
        stageHeight: 390,
        controls: const [
          DemoControl.toggle(
            key: 'dualBeam',
            label: 'Dual Beam (Spotlight New)',
            defaultValue: true,
          ),
          DemoControl.slider(
            key: 'intensity',
            label: 'Beam Intensity',
            defaultValue: 0.3,
            min: 0.1,
            max: 0.65,
            decimals: 2,
          ),
          DemoControl.color(
            key: 'fillColor',
            label: 'Primary Light',
            defaultValue: Color(0xFFFFFFFF),
          ),
        ],
        liveBuilder: (_, p, seed) => AceternitySpotlight(
          key: ValueKey('spot-$seed'),
          dualBeam: (p['dualBeam'] as bool?) ?? true,
          intensity: (p['intensity'] as double?) ?? 0.3,
          fillColor: (p['fillColor'] as Color?) ?? Colors.white,
          child: const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Spotlight\nis the new trend.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1.3,
                    height: 1.1,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  'Toggle Dual Beam below to switch between Spotlight Classic & Spotlight New.',
                  style: TextStyle(fontSize: 13.5, color: Color(0xFF94A3B8)),
                ),
              ],
            ),
          ),
        ),
        codeBuilder: (p) => '''AceternitySpotlight(
  dualBeam: ${p['dualBeam']},
  intensity: ${(p['intensity'] as double).toStringAsFixed(2)},
  fillColor: ${_hexColor(p['fillColor'] as Color)},
  child: heroHeadline,
)''',
      ),

      // ─── P1 SCROLL & 3D CARDS / CAROUSELS ─────────────────────────────────
      DemoSpec(
        id: 'aceternity_macbook_scroll',
        title: 'MacBook Scroll (Fey.com)',
        subtitle:
            'Aceternity UI 1:1 Fey.com 同款 MacBook 展开滚动动画：随滚动或手动拖动 Progress 掀开屏幕并将界面跃出屏幕',
        badge: 'Aceternity · Scroll 3D',
        category: DemoCategory.cards,
        fullBleed: true,
        darkStage: true,
        stageHeight: 540,
        controls: const [
          DemoControl.slider(
            key: 'progress',
            label: 'Unfold Progress',
            defaultValue: 0.55,
            min: 0.0,
            max: 1.0,
            decimals: 2,
          ),
          DemoControl.toggle(
            key: 'showGradient',
            label: 'Ambient Gradient',
            defaultValue: true,
          ),
        ],
        liveBuilder: (_, p, _) => MacbookScroll(
          progress: (p['progress'] as double?) ?? 0.55,
          showGradient: (p['showGradient'] as bool?) ?? true,
          height: 540,
        ),
        codeBuilder: (p) => '''MacbookScroll(
  progress: ${(p['progress'] as double).toStringAsFixed(2)},
  showGradient: ${p['showGradient']},
)''',
      ),

      DemoSpec(
        id: 'aceternity_container_scroll',
        title: 'Container Scroll 3D',
        subtitle:
            'Aceternity UI 1:1 3D 平板容器滚动放平：随滚动进度由 20° 透视仰角平滑放平，标题同步优雅上浮',
        badge: 'Aceternity · Scroll 3D',
        category: DemoCategory.cards,
        fullBleed: true,
        darkStage: true,
        stageHeight: 500,
        controls: const [
          DemoControl.slider(
            key: 'progress',
            label: 'Scroll Progress',
            defaultValue: 0.35,
            min: 0.0,
            max: 1.0,
            decimals: 2,
          ),
          DemoControl.slider(
            key: 'maxTilt',
            label: 'Initial Tilt',
            defaultValue: 20,
            min: 8,
            max: 34,
            unit: '°',
            decimals: 0,
          ),
        ],
        liveBuilder: (_, p, _) => ContainerScrollAnimation(
          progress: (p['progress'] as double?) ?? 0.35,
          maxTiltDegrees: (p['maxTilt'] as double?) ?? 20,
          height: 500,
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0F172A), Color(0xFF1E1B4B), Color(0xFF0F766E)],
              ),
            ),
            padding: const EdgeInsets.all(24),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'FAKE BITS · STUDIO OS',
                  style: TextStyle(
                    fontFamily: 'Menlo',
                    fontSize: 10.5,
                    letterSpacing: 1.4,
                    color: Color(0xFF5EEAD4),
                  ),
                ),
                Spacer(),
                Text(
                  'Unleash the power of\nScroll Animations',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
        codeBuilder: (p) => '''ContainerScrollAnimation(
  progress: ${(p['progress'] as double).toStringAsFixed(2)},
  maxTiltDegrees: ${(p['maxTilt'] as double).round()},
  child: dashboardPreview,
)''',
      ),

      DemoSpec(
        id: 'aceternity_apple_carousel',
        title: 'Apple Cards Carousel',
        subtitle:
            'Aceternity UI 1:1 Apple 官网风格大图卡片轮播：平滑横滑轨道、右下角圆形切页按钮，点击任意卡片弹出全屏毛玻璃详情弹窗',
        badge: 'Aceternity · Apple',
        category: DemoCategory.cards,
        fullBleed: true,
        stageHeight: 480,
        builder: (_, _) => const Center(
          child: AppleCardsCarousel(
            cardWidth: 248,
            cardHeight: 356,
            cards: [
              AppleCardData(
                category: 'Artificial Intelligence',
                title: 'You can do more with AI.',
                gradientColors: [Color(0xFF0F172A), Color(0xFF1E3A8A)],
                accentColor: Color(0xFF38BDF8),
              ),
              AppleCardData(
                category: 'Productivity',
                title: 'Enhance your creative workflow.',
                gradientColors: [Color(0xFF18181B), Color(0xFF4C1D95)],
                accentColor: Color(0xFFA78BFA),
              ),
              AppleCardData(
                category: 'Product',
                title: 'Launching Fake Bits v0.4.',
                gradientColors: [Color(0xFF064E3B), Color(0xFF0F766E)],
                accentColor: Color(0xFF34D399),
              ),
              AppleCardData(
                category: 'Shaders',
                title: '120Hz Impeller WebGL.',
                gradientColors: [Color(0xFF451A03), Color(0xFF9A3412)],
                accentColor: Color(0xFFFBBF24),
              ),
            ],
          ),
        ),
        code: '''AppleCardsCarousel(cards: appleCards)''',
      ),

      DemoSpec(
        id: 'aceternity_glare_card',
        title: 'Glare Card (Linear)',
        subtitle:
            'Aceternity UI 1:1 Linear 同款虹彩箔面反光卡：细密斜纹微网格 + 随倾角变化的金属虹彩光谱 + 光标镜面反光',
        badge: 'Aceternity · Linear',
        category: DemoCategory.cards,
        darkStage: true,
        stageHeight: 450,
        controls: const [
          DemoControl.slider(
            key: 'tiltAngle',
            label: 'Tilt Angle',
            defaultValue: 16,
            min: 4,
            max: 28,
            unit: '°',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'glareOpacity',
            label: 'Foil Glare',
            defaultValue: 0.65,
            min: 0.1,
            max: 1.0,
            decimals: 2,
          ),
        ],
        liveBuilder: (_, p, _) => GlareCard(
          width: 300,
          height: 360,
          tiltAngle: (p['tiltAngle'] as double?) ?? 16,
          glareOpacity: (p['glareOpacity'] as double?) ?? 0.65,
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.diamond_outlined, color: Colors.white, size: 32),
              Spacer(),
              Text(
                'Linear Foil',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Iridescent metallic mesh shifting dynamically with cursor angle.',
                style: TextStyle(fontSize: 13, height: 1.5, color: Color(0xFF94A3B8)),
              ),
            ],
          ),
        ),
        codeBuilder: (p) => '''GlareCard(
  tiltAngle: ${(p['tiltAngle'] as double).round()},
  glareOpacity: ${(p['glareOpacity'] as double).toStringAsFixed(2)},
  child: cardBody,
)''',
      ),

      DemoSpec(
        id: 'aceternity_comet_card',
        title: 'Comet Card',
        subtitle:
            'Aceternity UI 1:1 Perplexity Comet 同款 3D 慧星倾斜卡：大景深俯仰位移、对角玻璃扫光与流光边缘高光',
        badge: 'Aceternity · Comet',
        category: DemoCategory.cards,
        darkStage: true,
        stageHeight: 440,
        controls: const [
          DemoControl.slider(
            key: 'rotateDepth',
            label: 'Rotate Depth',
            defaultValue: 17.5,
            min: 5,
            max: 30,
            unit: '°',
            decimals: 1,
          ),
          DemoControl.slider(
            key: 'translateDepth',
            label: 'Translate Shift',
            defaultValue: 20,
            min: 0,
            max: 40,
            unit: 'px',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'glareOpacity',
            label: 'Glass Glare',
            defaultValue: 0.4,
            min: 0.0,
            max: 0.9,
            decimals: 2,
          ),
        ],
        liveBuilder: (_, p, _) => CometCard(
          width: 300,
          height: 340,
          rotateDepth: (p['rotateDepth'] as double?) ?? 17.5,
          translateDepth: (p['translateDepth'] as double?) ?? 20,
          glareOpacity: (p['glareOpacity'] as double?) ?? 0.4,
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF0EA5E9), Color(0xFF4F46E5), Color(0xFF0F172A)],
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(Icons.blur_on_rounded, size: 54, color: Colors.white70),
                  ),
                ),
                const SizedBox(height: 14),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        'Comet Invitation',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
                      ),
                    ),
                    SizedBox(width: 8),
                    Text(
                      '#F7RA',
                      style: TextStyle(fontFamily: 'Menlo', fontSize: 12, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        codeBuilder: (p) => '''CometCard(
  rotateDepth: ${(p['rotateDepth'] as double).toStringAsFixed(1)},
  translateDepth: ${(p['translateDepth'] as double).round()},
  glareOpacity: ${(p['glareOpacity'] as double).toStringAsFixed(2)},
  child: invitationCard,
)''',
      ),

      DemoSpec(
        id: 'aceternity_card_hover_effect',
        title: 'Card Hover Effect',
        subtitle:
            'Aceternity UI 1:1 共享滑块卡片网格：悬停任意卡片时，底层柔和圆角高亮背板以弹性动画丝滑追踪滑动至当前卡片',
        badge: 'Aceternity · Shared Hover',
        category: DemoCategory.cards,
        stageHeight: 430,
        builder: (_, _) => SizedBox(
          width: 720,
          child: CardHoverEffect(
            crossAxisCount: 3,
            cardHeight: 158,
            items: const [
              HoverEffectItem(
                title: 'Stripe',
                description: 'Financial infrastructure built for global scale.',
                icon: Icons.credit_card_rounded,
              ),
              HoverEffectItem(
                title: 'Linear',
                description: 'Purpose-built tool for planning and building software.',
                icon: Icons.bolt_rounded,
              ),
              HoverEffectItem(
                title: 'Vercel',
                description: 'Develop, preview, and ship instant web apps.',
                icon: Icons.change_history_rounded,
              ),
              HoverEffectItem(
                title: 'Raycast',
                description: 'Blazingly fast extendable desktop launcher.',
                icon: Icons.terminal_rounded,
              ),
              HoverEffectItem(
                title: 'Figma',
                description: 'Collaborative infinite canvas for interface design.',
                icon: Icons.draw_outlined,
              ),
              HoverEffectItem(
                title: 'Fake Bits',
                description: '150+ native motion primitives & GLSL shaders.',
                icon: Icons.layers_rounded,
              ),
            ],
          ),
        ),
        code: '''CardHoverEffect(crossAxisCount: 3, items: items)''',
      ),

      DemoSpec(
        id: 'aceternity_expandable_card',
        title: 'Expandable Cards',
        subtitle:
            'Aceternity UI 1:1 可展开详情卡片列表：点击任意列表项平滑展开带大头图、详情文案与操作按钮的毛玻璃弹层',
        badge: 'Aceternity · Expandable',
        category: DemoCategory.cards,
        stageHeight: 380,
        builder: (_, _) => const ExpandableCardList(
          maxWidth: 560,
          items: [
            ExpandableCardItem(
              title: 'Impeller Fragment Shaders',
              subtitle: '9 Native GLSL Programs · 120Hz',
              description:
                  'Hardware-accelerated fragment shaders compiled cleanly for Apple Metal, Vulkan, and WebGL/WASM without any third-party packages.',
              ctaText: 'Inspect',
              icon: Icons.auto_awesome_rounded,
              gradientColors: [Color(0xFF312E81), Color(0xFF06B6D4)],
            ),
            ExpandableCardItem(
              title: 'Infinite Canvas Engine',
              subtitle: 'Pan · Zoom · Marquee · Minimap',
              description:
                  'Cursor-centered wheel zooming, grid snapping, multi-select marquee box, sticky notes, artboard frames, and live viewport minimap.',
              ctaText: 'Inspect',
              icon: Icons.grid_view_rounded,
              gradientColors: [Color(0xFF064E3B), Color(0xFF10B981)],
            ),
            ExpandableCardItem(
              title: 'Node Workflow Pipeline',
              subtitle: 'Bezier Ports · Topological Layout',
              description:
                  'Drag nodes, wire ports with cubic Bezier curves, auto-layout DAG topologies, and run live animated execution flows.',
              ctaText: 'Inspect',
              icon: Icons.account_tree_outlined,
              gradientColors: [Color(0xFF4C1D95), Color(0xFFEC4899)],
            ),
          ],
        ),
        code: '''ExpandableCardList(items: items)''',
      ),

      // ─── P1 TEXT, INPUT, BUTTON & DATA ────────────────────────────────────
      DemoSpec(
        id: 'aceternity_hero_highlight',
        title: 'Hero Highlight',
        subtitle:
            'Aceternity UI 1:1 荧光笔高亮主标题：背景点阵随光标径向点亮，关键词胶囊由左向右平滑涂抹展开',
        badge: 'Aceternity · Highlight',
        category: DemoCategory.text,
        fullBleed: true,
        stageHeight: 340,
        controls: const [
          DemoControl.slider(
            key: 'radius',
            label: 'Dot Spotlight Radius',
            defaultValue: 200,
            min: 80,
            max: 340,
            unit: 'px',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'durationMs',
            label: 'Sweep Duration',
            defaultValue: 1300,
            min: 400,
            max: 2400,
            unit: 'ms',
            decimals: 0,
          ),
        ],
        liveBuilder: (context, p, seed) {
          final theme = BitsTheme.of(context);
          return HeroHighlight(
            spotlightRadius: (p['radius'] as double?) ?? 200,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 10,
                  children: [
                    Text(
                      'With insomnia, nothing is real. Everything is a',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.7,
                        color: theme.foreground,
                      ),
                    ),
                    HighlightText(
                      key: ValueKey('hl-$seed-${p['durationMs']}'),
                      text: 'copy, of a copy, of a copy.',
                      duration: Duration(
                        milliseconds: ((p['durationMs'] as double?) ?? 1300).round(),
                      ),
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.7,
                        color: theme.foreground,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
        codeBuilder: (p) => '''HeroHighlight(
  spotlightRadius: ${(p['radius'] as double).round()},
  child: HighlightText(
    text: 'copy, of a copy, of a copy.',
    duration: Duration(milliseconds: ${(p['durationMs'] as double).round()}),
  ),
)''',
      ),

      DemoSpec(
        id: 'aceternity_text_reveal_card',
        title: 'Text Reveal Card',
        subtitle:
            'Aceternity UI 1:1 刮刮乐显影文字卡：鼠标横向划过暗色星尘卡面，沿发光细线揭开隐藏高光金句',
        badge: 'Aceternity · Wipe Reveal',
        category: DemoCategory.text,
        darkStage: true,
        stageHeight: 360,
        controls: const [
          DemoControl.toggle(
            key: 'showStars',
            label: 'Twinkling Stars',
            defaultValue: true,
          ),
          DemoControl.slider(
            key: 'starCount',
            label: 'Star Density',
            defaultValue: 65,
            min: 10,
            max: 140,
            divisions: 13,
            decimals: 0,
          ),
        ],
        liveBuilder: (_, p, _) => TextRevealCard(
          width: 560,
          title: 'Sometimes, you just need to see it.',
          description: 'Hover or drag across the card below to reveal the hidden message.',
          text: 'You know the business',
          revealText: 'I know the chemistry',
          showStars: (p['showStars'] as bool?) ?? true,
          starCount: ((p['starCount'] as double?) ?? 65).round(),
        ),
        codeBuilder: (p) => '''TextRevealCard(
  text: 'You know the business',
  revealText: 'I know the chemistry',
  showStars: ${p['showStars']},
  starCount: ${(p['starCount'] as double).round()},
)''',
      ),

      DemoSpec(
        id: 'aceternity_vanish_input',
        title: 'Vanish Input',
        subtitle:
            'Aceternity UI 1:1 粒子消散输入框：占位提示词轮播上滑切换，回车或点击提交后文字化为像素粒子群飘散消失',
        badge: 'Aceternity · Particle Input',
        category: DemoCategory.micro,
        stageHeight: 300,
        builder: (context, _) {
          final theme = BitsTheme.of(context);
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Ask Fake Bits Anything',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.7,
                  color: theme.foreground,
                ),
              ),
              const SizedBox(height: 22),
              PlaceholdersAndVanishInput(
                placeholders: const [
                  'Type anything and press Enter to watch it vanish...',
                  'How do GLSL shaders compile to WebAssembly?',
                  'Build an AI workflow node editor in Flutter',
                  'Compare React Bits vs Aceternity UI 1:1',
                ],
                onSubmit: (_) {},
              ),
            ],
          );
        },
        code: '''PlaceholdersAndVanishInput(
  placeholders: ['Ask anything...', 'Press Enter to vanish'],
  onSubmit: (value) => handlePrompt(value),
)''',
      ),

      DemoSpec(
        id: 'aceternity_stateful_button',
        title: 'Stateful Button',
        subtitle:
            'Aceternity UI 1:1 三态流转胶囊按钮：点击平滑形变进入加载旋转态，异步完成后绘制勾选徽章并自动复位',
        badge: 'Aceternity · Async CTA',
        category: DemoCategory.micro,
        stageHeight: 260,
        controls: const [
          DemoControl.color(
            key: 'color',
            label: 'Button Color',
            defaultValue: Color(0xFF10B981),
          ),
        ],
        liveBuilder: (_, p, _) => StatefulButton(
          label: 'Send message',
          loadingLabel: 'Sending...',
          successLabel: 'Sent!',
          color: (p['color'] as Color?) ?? const Color(0xFF10B981),
          onPressed: () async {
            await Future<void>.delayed(const Duration(milliseconds: 1200));
          },
        ),
        codeBuilder: (p) => '''StatefulButton(
  label: 'Send message',
  color: ${_hexColor(p['color'] as Color)},
  onPressed: () async => await submitAsync(),
)''',
      ),

      DemoSpec(
        id: 'aceternity_timeline',
        title: 'Aceternity Timeline',
        subtitle:
            'Aceternity UI 1:1 里程碑光束时间轴：左侧大字年份标头、发光渐变垂直轨道随滚动或 Progress 滑块动态点亮节点',
        badge: 'Aceternity · Timeline',
        category: DemoCategory.overlays,
        fullBleed: true,
        stageHeight: 450,
        controls: const [
          DemoControl.slider(
            key: 'progress',
            label: 'Beam Progress',
            defaultValue: 0.62,
            min: 0.0,
            max: 1.0,
            decimals: 2,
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
          return AceternityTimeline(
            progress: useScroll ? null : ((p['progress'] as double?) ?? 0.62),
            heading: 'Changelog from my journey',
            subheading: 'Track major milestones with a dynamic scroll-coupled beam.',
            entries: [
              TimelineEntry(
                title: 'v0.4',
                subtitle: 'React Bits + Aceternity 1:1',
                content: Text(
                  'Added 30+ 1:1 motion primitives, curved SVG beams, World Map, MacBook Scroll, and 12 React Bits Micro physics widgets.',
                  style: TextStyle(fontSize: 13.5, height: 1.55, color: theme.mutedForeground),
                ),
              ),
              TimelineEntry(
                title: 'v0.3',
                subtitle: 'AI · Infinite Canvas · Workflows',
                content: Text(
                  'Shipped 10 AI chat/reasoning components, full infinite canvas with minimap, and DAG workflow node editor.',
                  style: TextStyle(fontSize: 13.5, height: 1.55, color: theme.mutedForeground),
                ),
              ),
              TimelineEntry(
                title: 'v0.1',
                subtitle: 'Foundation + 9 GLSL Shaders',
                content: Text(
                  'Launched zero-dependency Foundation UI system, 5 curated themes, and 9 real-time Impeller/WebGL fragment shaders.',
                  style: TextStyle(fontSize: 13.5, height: 1.55, color: theme.mutedForeground),
                ),
              ),
            ],
          );
        },
        codeBuilder: (p) => '''AceternityTimeline(
  ${(p['useScroll'] as bool) ? '// Scroll-driven beam' : 'progress: ${(p['progress'] as double).toStringAsFixed(2)},'}
  entries: entries,
)''',
      ),

      DemoSpec(
        id: 'aceternity_world_map',
        title: 'World Map',
        subtitle:
            'Aceternity UI 1:1 程序化点阵世界地图：纯 Canvas 零外部素材绘制全球大陆点阵，叠加动态发光贝塞尔航线弧与脉冲城市信标',
        badge: 'Aceternity · Geo Viz',
        category: DemoCategory.overlays,
        fullBleed: true,
        darkStage: true,
        stageHeight: 420,
        controls: const [
          DemoControl.color(
            key: 'lineColor',
            label: 'Arc Color',
            defaultValue: Color(0xFF0EA5E9),
          ),
          DemoControl.slider(
            key: 'speed',
            label: 'Arc Speed',
            defaultValue: 1.0,
            min: 0.3,
            max: 2.5,
            unit: '×',
            decimals: 1,
          ),
          DemoControl.toggle(
            key: 'showPulse',
            label: 'City Pulse Rings',
            defaultValue: true,
          ),
          DemoControl.toggle(
            key: 'showLabels',
            label: 'City Labels',
            defaultValue: true,
          ),
        ],
        liveBuilder: (_, p, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: WorldMap(
              lineColor: (p['lineColor'] as Color?) ?? const Color(0xFF0EA5E9),
              animationSpeed: (p['speed'] as double?) ?? 1.0,
              showPulse: (p['showPulse'] as bool?) ?? true,
              showLabels: (p['showLabels'] as bool?) ?? true,
              backgroundColor: const Color(0xFF09090B),
            ),
          ),
        ),
        codeBuilder: (p) => '''WorldMap(
  lineColor: ${_hexColor(p['lineColor'] as Color)},
  animationSpeed: ${(p['speed'] as double).toStringAsFixed(1)},
  showPulse: ${p['showPulse']},
  showLabels: ${p['showLabels']},
)''',
      ),
    ];
