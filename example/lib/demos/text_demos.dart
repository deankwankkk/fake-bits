import 'package:flutter/material.dart';
import 'package:fake_bits/fake_bits.dart';

import 'demo_entry.dart';

List<DemoSpec> buildTextDemos() => [
      DemoSpec(
        id: 'split_text',
        title: 'Split Text',
        subtitle: 'React Bits 1:1 拆分文字入场：支持 6 种入场动效、按字/词/行拆分、4 种交错起点、遮罩裁剪、悬停浮起与循环重播',
        badge: 'React Bits 1:1',
        category: DemoCategory.text,
        controls: const [
          DemoControl.select(
            key: 'effect',
            label: 'Effect',
            defaultValue: 'Rise',
            options: ['Rise', 'Fade', 'Blur', 'Flip', 'Pop', 'Skew'],
          ),
          DemoControl.select(
            key: 'splitType',
            label: 'Split Type',
            defaultValue: 'Chars',
            options: ['Chars', 'Words', 'Lines'],
          ),
          DemoControl.select(
            key: 'staggerFrom',
            label: 'Stagger From',
            defaultValue: 'Start',
            options: ['Start', 'Center', 'End', 'Random'],
          ),
          DemoControl.slider(
            key: 'staggerMs',
            label: 'Stagger Delay',
            defaultValue: 45,
            min: 10,
            max: 140,
            unit: 'ms',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'durationMs',
            label: 'Duration',
            defaultValue: 620,
            min: 200,
            max: 1400,
            unit: 'ms',
            decimals: 0,
          ),
          DemoControl.toggle(
            key: 'hoverLift',
            label: 'Hover Lift',
            defaultValue: true,
          ),
          DemoControl.toggle(
            key: 'mask',
            label: 'Overflow Mask',
            defaultValue: false,
          ),
          DemoControl.toggle(
            key: 'loop',
            label: 'Auto Loop',
            defaultValue: false,
          ),
        ],
        liveBuilder: (context, p, seed) {
          final effect = switch (p['effect'] as String? ?? 'Rise') {
            'Fade' => SplitTextEffect.fade,
            'Blur' => SplitTextEffect.blur,
            'Flip' => SplitTextEffect.flip,
            'Pop' => SplitTextEffect.pop,
            'Skew' => SplitTextEffect.skew,
            _ => SplitTextEffect.rise,
          };
          final splitType = switch (p['splitType'] as String? ?? 'Chars') {
            'Words' => SplitTextMode.words,
            'Lines' => SplitTextMode.lines,
            _ => SplitTextMode.chars,
          };
          final staggerFrom = switch (p['staggerFrom'] as String? ?? 'Start') {
            'Center' => SplitStaggerFrom.center,
            'End' => SplitStaggerFrom.end,
            'Random' => SplitStaggerFrom.random,
            _ => SplitStaggerFrom.start,
          };
          return SplitText(
            'Hello, Fake Bits!',
            key: ValueKey('split_${seed}_${p['effect']}_${p['splitType']}_${p['staggerFrom']}_${p['mask']}'),
            effect: effect,
            splitType: splitType,
            staggerFrom: staggerFrom,
            staggerDelay: Duration(milliseconds: ((p['staggerMs'] as double?) ?? 45).round()),
            itemDuration: Duration(milliseconds: ((p['durationMs'] as double?) ?? 620).round()),
            hoverLift: (p['hoverLift'] as bool?) ?? true,
            mask: (p['mask'] as bool?) ?? false,
            loop: (p['loop'] as bool?) ?? false,
            style: TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.2,
              color: BitsTheme.of(context).foreground,
            ),
          );
        },
        codeBuilder: (p) => '''SplitText(
  'Hello, Fake Bits!',
  effect: SplitTextEffect.${(p['effect'] as String).toLowerCase()},
  splitType: SplitTextMode.${(p['splitType'] as String).toLowerCase()},
  staggerFrom: SplitStaggerFrom.${(p['staggerFrom'] as String).toLowerCase()},
  staggerDelay: Duration(milliseconds: ${(p['staggerMs'] as double).round()}),
  itemDuration: Duration(milliseconds: ${(p['durationMs'] as double).round()}),
  hoverLift: ${p['hoverLift']},
  mask: ${p['mask']},
  loop: ${p['loop']},
)''',
        props: const [
          DemoPropDoc('effect', 'SplitTextEffect', 'rise', '入场动画类型（rise/fade/blur/flip/pop/skew）'),
          DemoPropDoc('splitType', 'SplitTextMode', 'chars', '拆分粒度（chars/words/lines）'),
          DemoPropDoc('staggerFrom', 'SplitStaggerFrom', 'start', '交错顺序起点（start/center/end/random）'),
          DemoPropDoc('hoverLift', 'bool', 'false', '鼠标悬停单字弹性上浮'),
          DemoPropDoc('mask', 'bool', 'false', '开启溢出裁剪遮罩入场'),
        ],
      ),
      DemoSpec(
        id: 'blur_text',
        title: 'Blur Text',
        subtitle: '高斯模糊到锐利清晰的交错聚焦显影',
        badge: 'ImageFilter',
        category: DemoCategory.text,
        builder: (context, seed) => BlurText(
          'Silky 120Hz Native Rendering',
          key: ValueKey('blur_$seed'),
          style: TextStyle(
            fontSize: 40,
            fontWeight: FontWeight.w700,
            color: BitsTheme.of(context).foreground,
          ),
        ),
        code: '''BlurText('Silky 120Hz Native Rendering', maxBlurSigma: 10)''',
      ),
      DemoSpec(
        id: 'shiny_text',
        title: 'Shiny Text',
        subtitle: '连续金属高光扫过字形',
        badge: 'ShaderMask',
        category: DemoCategory.text,
        builder: (context, _) {
          final theme = BitsTheme.of(context);
          return ShinyText(
            '✦ Crafted with Native Flutter Shaders ✦',
            baseColor: theme.isDark
                ? const Color(0xFFB5B5C8)
                : const Color(0xFF524B68),
            shineColor: theme.isDark ? Colors.white : theme.primary,
            style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700),
          );
        },
        code: '''ShinyText('✦ Crafted with Native Flutter Shaders ✦')''',
      ),
      DemoSpec(
        id: 'decrypted_text',
        title: 'Decrypted Text',
        subtitle: '悬停触发的密文字符乱码解码动画',
        badge: 'Cipher Reveal',
        category: DemoCategory.text,
        builder: (context, seed) => DecryptedText(
          'HOVER TO DECRYPT CIPHER',
          key: ValueKey('dec_$seed'),
          style: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w800,
            fontFamily: 'Menlo',
            color: BitsTheme.of(context).foreground,
          ),
        ),
        code: '''DecryptedText('HOVER TO DECRYPT CIPHER', trigger: DecryptTrigger.onHover)''',
      ),
      DemoSpec(
        id: 'circular_text',
        title: 'Circular Text',
        subtitle: '环形旋转文字徽章，悬停减速/加速',
        badge: 'Radial Spin',
        category: DemoCategory.text,
        builder: (_, _) => const CircularText(
          'FLUTTER • BITS • MOTION • SHADERS • ',
          radius: 88,
          onHover: CircularTextHoverBehavior.speedUp,
        ),
        code: '''CircularText('FLUTTER • BITS • MOTION • ', radius: 88)''',
      ),
      DemoSpec(
        id: 'true_focus',
        title: 'True Focus',
        subtitle: '单字清晰聚焦、其余模糊，发光四角框平滑追踪滑动',
        badge: 'Auto / Hover',
        category: DemoCategory.text,
        builder: (_, _) => const TrueFocus(
          'True Focus Motion',
          borderColor: Color(0xFF7DF9FF),
        ),
        code: '''TrueFocus('True Focus Motion', borderColor: Color(0xFF7DF9FF))''',
      ),
      DemoSpec(
        id: 'gradient_text',
        title: 'Gradient Text',
        subtitle: '流动的多色渐变文字与同步渐变边框',
        badge: 'ShaderMask',
        category: DemoCategory.text,
        builder: (_, _) => const GradientText(
          'Animated Iridescent Gradient',
          showBorder: true,
          colors: [Color(0xFF40FFAA), Color(0xFF4079FF), Color(0xFFFF4FD8), Color(0xFF40FFAA)],
          style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
        ),
        code: '''GradientText('Animated Iridescent Gradient', showBorder: true)''',
      ),
      DemoSpec(
        id: 'count_up',
        title: 'Count Up',
        subtitle: '带千分位与前后缀的平滑数字递增动画',
        badge: 'Metrics',
        category: DemoCategory.text,
        builder: (_, seed) => CountUp(
          key: ValueKey('cu_$seed'),
          from: 0,
          to: 128450,
          prefix: '\$',
          separator: ',',
          style: const TextStyle(fontSize: 54, fontWeight: FontWeight.w800, fontFamily: 'Menlo'),
        ),
        code: '''CountUp(from: 0, to: 128450, prefix: '\\\$', separator: ',')''',
      ),
      DemoSpec(
        id: 'rotating_text',
        title: 'Rotating Text',
        subtitle: '交错垂直翻滚切换的创意短语徽章',
        badge: 'Spring Badge',
        category: DemoCategory.text,
        builder: (context, _) {
          final theme = BitsTheme.of(context);
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Build ', style: TextStyle(fontSize: 38, fontWeight: FontWeight.w800, color: theme.foreground)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: theme.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: RotatingText(
                  texts: const ['Fluid', 'Native', 'Shader', '120Hz'],
                  style: TextStyle(fontSize: 36, fontWeight: FontWeight.w800, color: theme.primaryForeground),
                ),
              ),
              Text(' UI', style: TextStyle(fontSize: 38, fontWeight: FontWeight.w800, color: theme.foreground)),
            ],
          );
        },
        code: '''RotatingText(texts: ['Fluid', 'Native', 'Shader', '120Hz'])''',
      ),
      DemoSpec(
        id: 'glitch_text',
        title: 'Glitch Text',
        subtitle: '赛博朋克 RGB 色差分离与随机切片故障风文字',
        badge: 'Cyberpunk',
        category: DemoCategory.text,
        builder: (_, _) => const GlitchText(
          'FAKE BITS',
          style: TextStyle(fontSize: 54, fontWeight: FontWeight.w900, letterSpacing: 2),
        ),
        code: '''GlitchText('FAKE BITS', enableOnHover: false)''',
      ),
      DemoSpec(
        id: 'fuzzy_text',
        title: 'Fuzzy Text',
        subtitle: 'React Bits 1:1 扫描线噪点文字：支持水平/垂直/双向抖动、RGB 色散分离、定时故障脉冲、点击爆发与 FPS 调控',
        badge: 'React Bits 1:1',
        category: DemoCategory.text,
        controls: const [
          DemoControl.select(
            key: 'direction',
            label: 'Direction',
            defaultValue: 'Horizontal',
            options: ['Horizontal', 'Vertical', 'Both'],
          ),
          DemoControl.slider(
            key: 'baseIntensity',
            label: 'Base Intensity',
            defaultValue: 0.2,
            min: 0.0,
            max: 1.0,
            decimals: 2,
          ),
          DemoControl.slider(
            key: 'hoverIntensity',
            label: 'Hover Intensity',
            defaultValue: 0.55,
            min: 0.0,
            max: 1.0,
            decimals: 2,
          ),
          DemoControl.slider(
            key: 'fuzzRange',
            label: 'Fuzz Range',
            defaultValue: 30,
            min: 6,
            max: 70,
            unit: 'px',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'colorSplit',
            label: 'RGB Color Split',
            defaultValue: 0,
            min: 0,
            max: 12,
            unit: 'px',
            decimals: 1,
          ),
          DemoControl.slider(
            key: 'fps',
            label: 'FPS',
            defaultValue: 60,
            min: 12,
            max: 60,
            divisions: 4,
            decimals: 0,
          ),
          DemoControl.toggle(
            key: 'glitchMode',
            label: 'Glitch Bursts',
            defaultValue: false,
          ),
          DemoControl.toggle(
            key: 'clickEffect',
            label: 'Click Shockwave',
            defaultValue: true,
          ),
        ],
        liveBuilder: (_, p, _) {
          final dir = switch (p['direction'] as String? ?? 'Horizontal') {
            'Vertical' => FuzzyDirection.vertical,
            'Both' => FuzzyDirection.both,
            _ => FuzzyDirection.horizontal,
          };
          return FuzzyText(
            '404 · SIGNAL LOST',
            direction: dir,
            baseIntensity: (p['baseIntensity'] as double?) ?? 0.2,
            hoverIntensity: (p['hoverIntensity'] as double?) ?? 0.55,
            fuzzRange: (p['fuzzRange'] as double?) ?? 30,
            colorSplit: (p['colorSplit'] as double?) ?? 0,
            fps: ((p['fps'] as double?) ?? 60).round(),
            glitchMode: (p['glitchMode'] as bool?) ?? false,
            clickEffect: (p['clickEffect'] as bool?) ?? true,
            style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w900),
          );
        },
        codeBuilder: (p) => '''FuzzyText(
  '404 · SIGNAL LOST',
  direction: FuzzyDirection.${(p['direction'] as String).toLowerCase()},
  baseIntensity: ${(p['baseIntensity'] as double).toStringAsFixed(2)},
  hoverIntensity: ${(p['hoverIntensity'] as double).toStringAsFixed(2)},
  fuzzRange: ${(p['fuzzRange'] as double).round()},
  colorSplit: ${(p['colorSplit'] as double).toStringAsFixed(1)},
  fps: ${(p['fps'] as double).round()},
  glitchMode: ${p['glitchMode']},
  clickEffect: ${p['clickEffect']},
)''',
        props: const [
          DemoPropDoc('direction', 'FuzzyDirection', 'horizontal', '切片抖动方向（horizontal/vertical/both）'),
          DemoPropDoc('baseIntensity', 'double', '0.22', '静止状态抖动强度'),
          DemoPropDoc('hoverIntensity', 'double', '0.68', '鼠标悬停抖动强度'),
          DemoPropDoc('colorSplit', 'double', '0.0', 'RGB 色差分离像素偏移'),
          DemoPropDoc('glitchMode', 'bool', 'false', '周期性高强度故障爆发'),
        ],
      ),
      DemoSpec(
        id: 'scramble_text',
        title: 'Scramble Text',
        subtitle: '鼠标靠近半径内的字符实时乱码扰动并自动还原',
        badge: 'Pointer Field',
        category: DemoCategory.text,
        builder: (_, _) => const Padding(
          padding: EdgeInsets.symmetric(horizontal: 32),
          child: ScrambleText(
            'Move your cursor over this sentence to scramble characters dynamically.',
            radius: 90,
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w600, height: 1.5),
          ),
        ),
        code: '''ScrambleText('Move your cursor over this sentence...', radius: 90)''',
      ),
      DemoSpec(
        id: 'text_type',
        title: 'Text Type',
        subtitle: '多句循环打字机与闪烁光标动效',
        badge: 'Typewriter',
        category: DemoCategory.text,
        builder: (_, _) => const TextType(
          texts: [
            'Welcome to Fake Bits.',
            'Native GLSL Shaders on macOS.',
            '95+ Production Components.',
          ],
          style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700, fontFamily: 'Menlo'),
        ),
        code: '''TextType(texts: ['Welcome to Fake Bits.', 'Native GLSL Shaders.'])''',
      ),
      DemoSpec(
        id: 'curved_loop',
        title: 'Curved Loop',
        subtitle: '沿贝塞尔弧线无限循环流动的可拖拽跑马灯文字',
        badge: 'Bezier Path',
        category: DemoCategory.text,
        builder: (_, _) => const SizedBox(
          width: 720,
          height: 220,
          child: CurvedLoop(
            'FAKE BITS ✦ GPU SHADERS ✦ SPRING PHYSICS ✦ ',
            curveAmount: 70,
          ),
        ),
        code: '''CurvedLoop('FAKE BITS ✦ GPU SHADERS ✦ ', curveAmount: 70)''',
      ),
      DemoSpec(
        id: 'falling_text',
        title: 'Falling Text',
        subtitle: '带 2D 重力、碰撞反弹与点击冲击力的物理掉落文字',
        badge: '2D Physics',
        category: DemoCategory.text,
        builder: (_, seed) => SizedBox(
          width: 640,
          height: 360,
          child: FallingText(
            'Click anywhere to trigger gravity physics on Fake Bits words!',
            key: ValueKey('fall_$seed'),
            highlightWords: const ['gravity', 'Flutter', 'Bits'],
          ),
        ),
        code: '''FallingText('Click to drop words with gravity!', highlightWords: ['gravity'])''',
      ),
      DemoSpec(
        id: 'text_pressure',
        title: 'Text Pressure',
        subtitle: '随指针距离实时挤压伸缩字重与宽度的互动大标题',
        badge: 'Pointer Typography',
        category: DemoCategory.text,
        builder: (_, _) => const SizedBox(
          width: 680,
          height: 180,
          child: TextPressure('PRESSURE'),
        ),
        code: '''TextPressure('PRESSURE')''',
      ),
      DemoSpec(
        id: 'variable_proximity',
        title: 'Variable Proximity',
        subtitle: '指针邻近平滑插值字重与缩放（支持高斯衰减）',
        badge: 'Gaussian Falloff',
        category: DemoCategory.text,
        builder: (_, _) => const VariableProximity(
          'Hover smoothly across these letters',
          radius: 110,
          falloff: ProximityFalloff.gaussian,
          style: TextStyle(fontSize: 32),
        ),
        code: '''VariableProximity('Hover smoothly across these letters', radius: 110)''',
      ),
      DemoSpec(
        id: 'shuffle_text',
        title: 'Shuffle Text',
        subtitle: '老虎机式垂直字符滚动揭示动画',
        badge: 'Slot Reveal',
        category: DemoCategory.text,
        builder: (_, seed) => ShuffleText(
          'SHUFFLE REVEAL',
          key: ValueKey('shuf_$seed'),
          style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w900, letterSpacing: 2),
        ),
        code: '''ShuffleText('SHUFFLE REVEAL')''',
      ),
    ];
