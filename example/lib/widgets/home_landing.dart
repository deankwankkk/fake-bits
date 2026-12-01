import 'package:fake_bits/fake_bits.dart';
import 'package:flutter/material.dart';

import '../demos/demo_entry.dart';
import '../l10n/site_i18n.dart';

/// High-impact, 100% dogfooded showcase landing page for **Fake Bits**.
///
/// Almost every visual surface, background, headline, button, metric, card,
/// marquee, icon, and interactive micro-widget on this page is powered
/// directly by `fake_bits`'s own real components:
/// `ClickSpark`, `AuroraBackground`, `AceternityBackgroundBeams`, `SparklesCore`,
/// `BitsStarBorder`, `ShinyText`, `GradientText`, `FlipWords`, `Magnet`,
/// `MovingBorderButton`, `CountUp`, `ElectricBorder`, `SpotlightCard`,
/// `HoloCard`, `GlareCard`, `EvervaultCard`, `InfiniteMovingCards`,
/// `BitsIcon`, `SquishSwitch`, `SpringCheck`, `PulseHeart`, `PeekRating`,
/// `CometDial`, `HoldButton`, `SplitFlapText`, `AiPromptComposer`,
/// `AiThinkingBlock`, `BitsInfiniteCanvas`, `BitsWorkflowEditor`, `AiCodeBlock`,
/// and `FakeBitsWordmark`.
class FakeBitsHomeView extends StatefulWidget {
  const FakeBitsHomeView({
    super.key,
    required this.demos,
    required this.onOpenDoc,
    required this.onOpenCatalog,
    required this.onOpenIcons,
    required this.onToggleLocale,
  });

  final List<DemoSpec> demos;
  final ValueChanged<String> onOpenDoc;
  final VoidCallback onOpenCatalog;
  final VoidCallback onOpenIcons;
  final VoidCallback onToggleLocale;

  @override
  State<FakeBitsHomeView> createState() => _FakeBitsHomeViewState();
}

class _FakeBitsHomeViewState extends State<FakeBitsHomeView> {
  int _stageIndex = 0;

  // Interactive micro-physics playground state right on the homepage
  bool _microSwitch = true;
  bool _microCheck = true;
  bool _microLiked = true;
  int _microLikes = 128;
  int _microRating = 5;
  double _microDial = 0.72;
  int _flapIndex = 0;
  static const List<String> _flapWords = [
    'FAKE BITS',
    '120HZ UI ',
    'GLSL GPU ',
    '60 ICONS ',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final i18n = SiteI18n.of(context);
    final isDark = theme.isDark;

    return ClickSpark(
      sparkColor: isDark ? const Color(0xFF2DD4BF) : const Color(0xFF08A88A),
      sparkCount: 10,
      sparkRadius: 26,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── 1. Cinematic Full-Bleed Hero Theater ────────────────────────
            _buildHeroTheater(theme, i18n),

            // ── Main Content Container ──────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1140),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 36),

                      // ── 2. Live CountUp Telemetry Bar ─────────────────────
                      _buildMetricsBar(theme, i18n),

                      const SizedBox(height: 64),

                      // ── 3. ElectricBorder Interactive Command Theater ─────
                      _SectionHeader(
                        eyebrow: i18n.pick(
                          'INTERACTIVE SANDBOX',
                          '实时交互剧场',
                        ),
                        title: i18n.pick(
                          'Every primitive, alive on stage.',
                          '不只是静态截图，一切即刻可玩。',
                        ),
                        subtitle: i18n.pick(
                          'Drag canvas cards, run DAG workflows, compose AI prompts, or switch real-time GPU fragment shaders — powered natively by Fake Bits.',
                          '拖拽无限画布卡片、运行节点工作流、体验 AI 提示词工作台或实时切换原生 GPU 着色器——全部由 Fake Bits 组件直接驱动。',
                        ),
                      ),
                      const SizedBox(height: 24),
                      _GrandInteractiveStage(
                        activeIndex: _stageIndex,
                        onSelect: (i) => setState(() => _stageIndex = i),
                        onOpenDoc: widget.onOpenDoc,
                      ),

                      const SizedBox(height: 84),

                      // ── 4. Live Bento Showcase: Icons + Micro-Physics ─────
                      _SectionHeader(
                        eyebrow: i18n.pick(
                          'SIGNATURE BENTO',
                          '核心能力矩阵',
                        ),
                        title: i18n.pick(
                          'Animated dual-tone icons & tactile physics.',
                          '双色动效图标与 120Hz 物理触感微交互。',
                        ),
                        subtitle: i18n.pick(
                          'Hover any Lordicon-style vector icon or interact directly with spring switches, dials, and mechanical split-flaps below.',
                          '悬停任意 Lordicon 风格双色矢量图标，或直接拨动下方的弹性开关、旋钮、机械翻牌与心跳按钮。',
                        ),
                      ),
                      const SizedBox(height: 24),
                      _buildIconsAndMicroBento(theme, i18n),

                      const SizedBox(height: 84),

                      // ── 5. Spatial 3D & Optical Foil Cards Trio ───────────
                      _SectionHeader(
                        eyebrow: i18n.pick(
                          '3D & OPTICAL SHADERS',
                          '3D 空间与光学镀膜卡片',
                        ),
                        title: i18n.pick(
                          'Holographic foil, specular glare & cipher matrices.',
                          '全息光箔、镜面高光与加密字符矩阵。',
                        ),
                        subtitle: i18n.pick(
                          'Move your cursor across each card to feel 3D spring tilt, real-time GLSL diffraction, and radial cursor-masked typography.',
                          '移动鼠标划过下方卡片，实时感受 GLSL 全息衍射光箔、Linear 镜面反光与光标追踪加密矩阵。',
                        ),
                      ),
                      const SizedBox(height: 24),
                      _buildSpatialCardsRow(theme, i18n),

                      const SizedBox(height: 84),

                      // ── 6. Infinite Moving Component Marquee ──────────────
                      _SectionHeader(
                        eyebrow: i18n.pick(
                          'COMPONENT STREAM',
                          '组件矩阵长廊',
                        ),
                        title: i18n.pick(
                          '150+ ready-to-ship primitives.',
                          '150+ 开箱即用的高质感交互原语。',
                        ),
                        subtitle: i18n.pick(
                          'Hover to pause the stream, or click any card to jump directly into its live Customize playground.',
                          '悬停即可暂停浏览，点击任意卡片直接进入实时调参文档页。',
                        ),
                      ),
                      const SizedBox(height: 20),
                      _buildInfiniteMarquee(theme, i18n),

                      const SizedBox(height: 84),

                      // ── 7. Category Index with SpotlightCard Tiles ────────
                      _buildCategoryIndex(theme, i18n),

                      const SizedBox(height: 84),

                      // ── 8. Dramatic Install & CTA Banner ──────────────────
                      _buildBottomCtaBanner(theme, i18n),

                      const SizedBox(height: 56),

                      // ── 9. Footer ─────────────────────────────────────────
                      const BitsDivider(),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: Row(
                          children: [
                            const FakeBitsWordmark(
                              logoSize: 24,
                              fontSize: 14,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                i18n.footerTagline,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: theme.mutedForeground,
                                ),
                              ),
                            ),
                            BitsButton(
                              label: i18n.navComponents,
                              size: BitsButtonSize.sm,
                              variant: BitsButtonVariant.ghost,
                              onPressed: widget.onOpenCatalog,
                            ),
                            const SizedBox(width: 4),
                            BitsButton(
                              label: i18n.navIcons,
                              size: BitsButtonSize.sm,
                              variant: BitsButtonVariant.ghost,
                              onPressed: widget.onOpenIcons,
                            ),
                            const SizedBox(width: 4),
                            BitsButton(
                              label: i18n.isZh ? 'EN' : '中文',
                              size: BitsButtonSize.sm,
                              variant: BitsButtonVariant.ghost,
                              onPressed: widget.onToggleLocale,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Section 1: Cinematic Full-Bleed Hero Theater ──────────────────────────
  Widget _buildHeroTheater(BitsThemeData theme, SiteI18n i18n) {
    final isDark = theme.isDark;
    final heroBg = isDark ? const Color(0xFF050609) : const Color(0xFF090B12);

    return ClipRect(
      child: Container(
        constraints: const BoxConstraints(minHeight: 590),
        decoration: BoxDecoration(
          color: heroBg,
          border: Border(bottom: BorderSide(color: theme.border)),
        ),
        child: Stack(
          children: [
            // Layer 1: Real-time GLSL Aurora GPU Shader
            const Positioned.fill(
              child: RepaintBoundary(
                child: AuroraBackground(
                  backgroundColor: Color(0xFF050609),
                  colorStops: [
                    Color(0xFF10B981),
                    Color(0xFF06B6D4),
                    Color(0xFF6366F1),
                  ],
                  amplitude: 1.15,
                  blend: 0.62,
                  speed: 0.85,
                  height: 0.65,
                  brightness: 0.92,
                ),
              ),
            ),

            // Layer 2: Curved Aceternity Multi-Bezier Animated Beams
            const Positioned.fill(
              child: RepaintBoundary(
                child: IgnorePointer(
                  child: AceternityBackgroundBeams(
                    beamCount: 14,
                    speed: 0.9,
                    trackOpacity: 0.14,
                    strokeWidth: 1.1,
                    backgroundColor: Colors.transparent,
                    beamColors: [
                      Color(0xFF2DD4BF),
                      Color(0xFF38BDF8),
                      Color(0xFF818CF8),
                    ],
                  ),
                ),
              ),
            ),

            // Layer 3: Drifting Twinkling Starfield with Hover Repulsion
            const Positioned.fill(
              child: RepaintBoundary(
                child: SparklesCore(
                  particleDensity: 44,
                  minSize: 0.7,
                  maxSize: 2.1,
                  speed: 0.85,
                  particleColor: Color(0xFFD1FAE5),
                  backgroundColor: Colors.transparent,
                ),
              ),
            ),

            // Layer 4: Subtle radial vignette for razor-sharp typography legibility
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.45, 0.88, 1.0],
                      colors: [
                        heroBg.withValues(alpha: 0.12),
                        heroBg.withValues(alpha: 0.35),
                        heroBg.withValues(alpha: 0.85),
                        heroBg,
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Layer 5: Foreground Monumental Editorial Hero Content
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 980),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 76, 28, 72),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // StarBorder + Animated Sparkles Icon + ShinyText Badge
                      BitsStarBorder(
                        color: const Color(0xFF2DD4BF),
                        backgroundColor: const Color(0xCC0D1017),
                        borderRadius: BorderRadius.circular(999),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        onTap: widget.onOpenIcons,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            BitsIcon(
                              BitsIcons.sparkles,
                              size: 16,
                              style: BitsIconStyle.wiredOutline,
                              primaryColor: const Color(0xFFFAFAFA),
                              secondaryColor: const Color(0xFF2DD4BF),
                              trigger: BitsIconTrigger.loop,
                              delay: const Duration(milliseconds: 1200),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: ShinyText(
                                i18n.pick(
                                  'v0.1 · ${widget.demos.length} Components · 60 Animated Icons · 9 GLSL Shaders',
                                  'v0.1 · ${widget.demos.length} 个组件 · 60 个动效图标 · 9 个 GPU 着色器',
                                ),
                                baseColor: const Color(0xFFD4D4D8),
                                shineColor: Colors.white,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 30),

                      // Headline Line 1: Crisp Gradient Display Title
                      GradientText(
                        i18n.pick(
                          'Build Interfaces That Feel Alive',
                          '让每一次交互，都充满电影级生命力',
                        ),
                        colors: const [
                          Color(0xFFFFFFFF),
                          Color(0xFFE4E4E7),
                          Color(0xFF99F6E4),
                          Color(0xFFFFFFFF),
                        ],
                        duration: const Duration(seconds: 7),
                        style: TextStyle(
                          fontSize: i18n.isZh ? 48 : 58,
                          fontWeight: FontWeight.w800,
                          letterSpacing: i18n.isZh ? -1.2 : -2.2,
                          height: 1.12,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Headline Line 2: Kinetic FlipWords Showcase
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 10,
                        runSpacing: 6,
                        children: [
                          Text(
                            i18n.pick('Engineered with', '原生内置'),
                            style: TextStyle(
                              fontSize: i18n.isZh ? 24 : 26,
                              fontWeight: FontWeight.w500,
                              letterSpacing: -0.5,
                              color: const Color(0xFFA1A1AA),
                            ),
                          ),
                          FlipWords(
                            words: i18n.isZh
                                ? const [
                                    '实时 GPU 着色器',
                                    '120Hz 物理微交互',
                                    '60 个双色动效图标',
                                    'AI 与无限画布',
                                  ]
                                : const [
                                    'Real-Time GPU Shaders',
                                    '120Hz Micro Physics',
                                    '60 Animated Icons',
                                    'AI & Infinite Canvas',
                                  ],
                            accentColor: const Color(0xFF2DD4BF),
                            style: TextStyle(
                              fontSize: i18n.isZh ? 26 : 28,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.6,
                              color: const Color(0xFF2DD4BF),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 22),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 620),
                        child: Text(
                          i18n.heroSubtitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.65,
                            color: Color(0xFFA1A1AA),
                          ),
                        ),
                      ),

                      const SizedBox(height: 36),

                      // Magnetic + Orbiting MovingBorderButton CTAs
                      Wrap(
                        spacing: 14,
                        runSpacing: 14,
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Magnet(
                            padding: 36,
                            magnetStrength: 4.0,
                            child: MovingBorderButton(
                              onPressed: () => widget.onOpenDoc('split_text'),
                              glowColor: const Color(0xFF06B6D4),
                              secondaryGlowColor: const Color(0xFF10B981),
                              backgroundColor: const Color(0xFF0D1117),
                              borderTrackColor: const Color(0x33FFFFFF),
                              borderRadius: 12,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 22,
                                vertical: 13,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    i18n.ctaBrowse,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 16,
                                    color: Color(0xFF2DD4BF),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Magnet(
                            padding: 28,
                            magnetStrength: 4.5,
                            child: _HeroGlassButton(
                              label: i18n.ctaIndex,
                              leading: BitsIcon(
                                BitsIcons.grid,
                                size: 17,
                                primaryColor: Colors.white,
                                secondaryColor: const Color(0xFF38BDF8),
                                trigger: BitsIconTrigger.hover,
                              ),
                              onTap: widget.onOpenCatalog,
                            ),
                          ),
                          Magnet(
                            padding: 28,
                            magnetStrength: 4.5,
                            child: _HeroGlassButton(
                              label: i18n.ctaIcons,
                              leading: BitsIcon(
                                BitsIcons.rocket,
                                size: 17,
                                primaryColor: Colors.white,
                                secondaryColor: const Color(0xFF2DD4BF),
                                trigger: BitsIconTrigger.hover,
                              ),
                              onTap: widget.onOpenIcons,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Section 2: CountUp Telemetry Strip ────────────────────────────────────
  Widget _buildMetricsBar(BitsThemeData theme, SiteI18n i18n) {
    final metrics = [
      (widget.demos.length.toDouble(), '+', i18n.statComponents, BitsIcons.layers),
      (BitsIcons.all.length.toDouble(), '', i18n.pick('Animated Icons', '双色动效图标'), BitsIcons.sparkles),
      (9.0, '', i18n.statShaders, BitsIcons.flame),
      (0.0, '', i18n.statDeps, BitsIcons.shield),
    ];

    return SpotlightCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      borderRadius: BorderRadius.circular(18),
      backgroundColor: theme.surface,
      borderColor: theme.border,
      spotlightColor: const Color(0xFF10B981),
      spotlightOpacity: theme.isDark ? 0.16 : 0.10,
      borderGlowOpacity: 0.45,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 600;
          if (compact) {
            return Wrap(
              spacing: 16,
              runSpacing: 16,
              alignment: WrapAlignment.spaceAround,
              children: [
                for (final m in metrics)
                  SizedBox(
                    width: 130,
                    child: _MetricTile(
                      value: m.$1,
                      suffix: m.$2,
                      label: m.$3,
                      icon: m.$4,
                    ),
                  ),
              ],
            );
          }
          return Row(
            children: [
              for (int i = 0; i < metrics.length; i++) ...[
                Expanded(
                  child: _MetricTile(
                    value: metrics[i].$1,
                    suffix: metrics[i].$2,
                    label: metrics[i].$3,
                    icon: metrics[i].$4,
                  ),
                ),
                if (i < metrics.length - 1)
                  Container(width: 1, height: 40, color: theme.border),
              ],
            ],
          );
        },
      ),
    );
  }

  // ── Section 4: Live Icons + Micro-Physics Bento Grid ──────────────────────
  Widget _buildIconsAndMicroBento(BitsThemeData theme, SiteI18n i18n) {
    final spotlightIcons = [
      BitsIcons.bell,
      BitsIcons.rocket,
      BitsIcons.heart,
      BitsIcons.trash,
      BitsIcons.sparkles,
      BitsIcons.workflow,
      BitsIcons.lock,
      BitsIcons.search,
      BitsIcons.shield,
      BitsIcons.flame,
      BitsIcons.cpu,
      BitsIcons.globe,
    ];

    final iconsCard = SpotlightCard(
      padding: const EdgeInsets.all(24),
      borderRadius: BorderRadius.circular(20),
      backgroundColor: theme.surface,
      borderColor: theme.border,
      spotlightColor: const Color(0xFF08A88A),
      spotlightOpacity: theme.isDark ? 0.18 : 0.10,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      i18n.pick('60 Animated Vector Icons', '60 个双色动效矢量图标'),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                        color: theme.foreground,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      i18n.pick(
                        'Lordicon-inspired · 6 styles · Hover any icon',
                        '对标 Lordicon · 6 大渲染风格 · 悬停即动',
                      ),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: theme.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
              BitsButton(
                label: i18n.pick('Browse 60', '浏览全部'),
                trailingIcon: Icons.arrow_forward_rounded,
                size: BitsButtonSize.sm,
                variant: BitsButtonVariant.outline,
                onPressed: widget.onOpenIcons,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (int i = 0; i < spotlightIcons.length; i++)
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: widget.onOpenIcons,
                    child: Container(
                      width: 74,
                      height: 74,
                      decoration: BoxDecoration(
                        color: theme.background,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: theme.border),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          BitsIcon(
                            spotlightIcons[i],
                            size: 30,
                            style: i % 3 == 0
                                ? BitsIconStyle.wiredGradient
                                : BitsIconStyle.wiredOutline,
                            trigger: BitsIconTrigger.hover,
                            secondaryColor: i % 2 == 0
                                ? const Color(0xFF08A88A)
                                : const Color(0xFF06B6D4),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            i18n.isZh
                                ? spotlightIcons[i].nameZh
                                : spotlightIcons[i].name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              color: theme.mutedForeground,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );

    final microCard = SpotlightCard(
      padding: const EdgeInsets.all(24),
      borderRadius: BorderRadius.circular(20),
      backgroundColor: theme.surface,
      borderColor: theme.border,
      spotlightColor: const Color(0xFF6366F1),
      spotlightOpacity: theme.isDark ? 0.18 : 0.10,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      i18n.pick('Live Micro-Physics Lab', '物理微交互实验室'),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                        color: theme.foreground,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      i18n.pick(
                        'Try flipping, dialing & toggling live right here',
                        '可直接点击翻牌、旋转刻度盘、拨动弹性控件',
                      ),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: theme.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
              BitsButton(
                label: i18n.pick('Explore', '查看文档'),
                trailingIcon: Icons.arrow_forward_rounded,
                size: BitsButtonSize.sm,
                variant: BitsButtonVariant.outline,
                onPressed: () => widget.onOpenDoc('micro_squish_switch'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Mechanical SplitFlapText board (click to cycle!)
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () => setState(
                () => _flapIndex = (_flapIndex + 1) % _flapWords.length,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: SplitFlapText(
                  text: _flapWords[_flapIndex],
                  length: 9,
                  tileWidth: 34,
                  tileHeight: 46,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 16,
            runSpacing: 14,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SquishSwitch(
                value: _microSwitch,
                onChanged: (v) => setState(() => _microSwitch = v),
              ),
              SpringCheck(
                value: _microCheck,
                label: i18n.pick('120Hz Spring', '120Hz 弹簧'),
                onChanged: (v) => setState(() => _microCheck = v),
              ),
              PulseHeart(
                liked: _microLiked,
                count: _microLikes,
                onChanged: (v) => setState(() {
                  _microLiked = v;
                  _microLikes += v ? 1 : -1;
                }),
              ),
              PeekRating(
                rating: _microRating,
                onChanged: (v) => setState(() => _microRating = v),
              ),
              CometDial(
                value: _microDial,
                size: 56,
                onChanged: (v) => setState(() => _microDial = v),
              ),
              HoldButton(
                label: i18n.pick('Hold to Deploy', '长按发布'),
                onComplete: () {},
              ),
            ],
          ),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 860) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              iconsCard,
              const SizedBox(height: 18),
              microCard,
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: iconsCard),
              const SizedBox(width: 18),
              Expanded(child: microCard),
            ],
          ),
        );
      },
    );
  }

  // ── Section 5: 3D Optical Cards Trio (HoloCard + GlareCard + Evervault) ───
  Widget _buildSpatialCardsRow(BitsThemeData theme, SiteI18n i18n) {
    final holoTile = HoloCard(
      height: 290,
      borderRadius: BorderRadius.circular(22),
      onTap: () => widget.onOpenDoc('holo_card'),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0E1320), Color(0xFF140F2D), Color(0xFF091926)],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const FakeBitsLogo(size: 32, interactive: false),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x262DD4BF),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: const Color(0x552DD4BF)),
                  ),
                  child: const Text(
                    'GLSL FOIL',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: Color(0xFF5EEAD4),
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            const Text(
              'HoloCard',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.6,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              i18n.pick(
                'Real-time GPU iridescent diffraction foil with 3D perspective spring tilt.',
                '实时 GPU 全息衍射光箔与 3D 弹簧透视倾角。',
              ),
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.5,
                color: Color(0xFFA1A1AA),
              ),
            ),
          ],
        ),
      ),
    );

    final glareTile = GlareCard(
      height: 290,
      borderRadius: 22,
      backgroundColor: const Color(0xFF0C0D12),
      onTap: () => widget.onOpenDoc('aceternity_glare_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BitsIcon(
                BitsIcons.zap,
                size: 28,
                primaryColor: Colors.white,
                secondaryColor: const Color(0xFF38BDF8),
                trigger: BitsIconTrigger.loopOnHover,
              ),
              const Spacer(),
              const Text(
                'LINEAR SPECULAR',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.9,
                  color: Color(0xFF7DD3FC),
                ),
              ),
            ],
          ),
          const Spacer(),
          const Text(
            'GlareCard',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            i18n.pick(
              'Anisotropic metallic sheen tracking pointer angle in 3D space.',
              '追随光标角度的 3D 各向异性金属镜面高光。',
            ),
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: Color(0xFFA1A1AA),
            ),
          ),
        ],
      ),
    );

    final evervaultTile = MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => widget.onOpenDoc('aceternity_evervault_card'),
        child: EvervaultCard(
          height: 290,
          text: 'Fake Bits',
          borderRadius: 22,
          badgeSize: 132,
          backgroundColor: const Color(0xFF0A0B0F),
          gradientColors: const [
            Color(0xFF10B981),
            Color(0xFF06B6D4),
            Color(0xFF6366F1),
          ],
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 860) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              holoTile,
              const SizedBox(height: 16),
              glareTile,
              const SizedBox(height: 16),
              evervaultTile,
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: holoTile),
            const SizedBox(width: 18),
            Expanded(child: glareTile),
            const SizedBox(width: 18),
            Expanded(child: evervaultTile),
          ],
        );
      },
    );
  }

  // ── Section 6: InfiniteMovingCards Component Stream ───────────────────────
  Widget _buildInfiniteMarquee(BitsThemeData theme, SiteI18n i18n) {
    final highlights = [
      ('aurora', 'Aurora Shader', '实时极光 GPU 着色器', BitsIcons.flame, 'GLSL'),
      ('aceternity_pin_3d', '3D Animated Pin', '3D 悬浮图钉卡片', BitsIcons.compass, '3D'),
      ('workflow_editor', 'Workflow DAG', '节点工作流画布', BitsIcons.workflow, 'FLOW'),
      ('infinite_canvas', 'Infinite Canvas', '带小地图无限画布', BitsIcons.grid, 'CANVAS'),
      ('ai_prompt_composer', 'AI Prompt Box', '多模态提示词框', BitsIcons.bot, 'AI'),
      ('lanyard_card', 'Lanyard Physics', '物理绳索吊牌', BitsIcons.shield, 'PHYSICS'),
      ('slosh_gauge', 'Liquid Slosh', '流体晃动仪表', BitsIcons.zap, 'PHYSICS'),
      ('aceternity_world_map', 'World Map', '全球脉冲航线图', BitsIcons.globe, 'DATA'),
      ('bits_icon', '60 BitsIcons', 'Lordicon 动效图标', BitsIcons.bell, 'ICONS'),
    ];

    return InfiniteMovingCards(
      height: 118,
      speed: 38,
      gap: 14,
      edgeFadeWidth: 56,
      items: [
        for (final h in highlights)
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () => widget.onOpenDoc(h.$1),
              child: Container(
                width: 248,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: theme.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: theme.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.border),
                      ),
                      alignment: Alignment.center,
                      child: BitsIcon(
                        h.$4,
                        size: 24,
                        trigger: BitsIconTrigger.hover,
                        secondaryColor: const Color(0xFF10B981),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  h.$2,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: theme.foreground,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10B981)
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  h.$5,
                                  style: const TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF10B981),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            h.$3,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: theme.mutedForeground,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ── Section 7: Interactive Category Index with SpotlightCard Tiles ────────
  Widget _buildCategoryIndex(BitsThemeData theme, SiteI18n i18n) {
    final catIcons = <DemoCategory, BitsIconData>{
      DemoCategory.text: BitsIcons.edit,
      DemoCategory.cards: BitsIcons.layers,
      DemoCategory.micro: BitsIcons.sliders,
      DemoCategory.cursors: BitsIcons.wand,
      DemoCategory.backgrounds: BitsIcons.flame,
      DemoCategory.ai: BitsIcons.sparkles,
      DemoCategory.canvas: BitsIcons.grid,
      DemoCategory.workflow: BitsIcons.workflow,
      DemoCategory.widgets: BitsIcons.clock,
      DemoCategory.foundation: BitsIcons.check,
      DemoCategory.overlays: BitsIcons.compass,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: _SectionHeader(
                eyebrow: i18n.directoryEyebrow,
                title: i18n.directoryTitle,
                subtitle: i18n.pick(
                  'Jump directly into any category or open the full searchable card gallery.',
                  '按功能域快速直达任意组件文档，或进入全局可筛选卡片墙。',
                ),
              ),
            ),
            const SizedBox(width: 12),
            BitsButton(
              label: i18n.directoryViewAll,
              trailingIcon: Icons.arrow_forward_rounded,
              size: BitsButtonSize.sm,
              variant: BitsButtonVariant.outline,
              onPressed: widget.onOpenCatalog,
            ),
          ],
        ),
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 900
                ? 3
                : constraints.maxWidth >= 560
                    ? 2
                    : 1;
            const spacing = 14.0;
            final cardW =
                (constraints.maxWidth - spacing * (cols - 1)) / cols;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final cat in DemoCategory.values)
                  SizedBox(
                    width: cardW,
                    child: _CategorySpotlightCard(
                      label: i18n.categoryLabel(cat),
                      icon: catIcons[cat] ?? BitsIcons.sparkles,
                      items: widget.demos
                          .where((d) => d.category == cat)
                          .toList(),
                      onOpenDoc: widget.onOpenDoc,
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  // ── Section 8: Dramatic Bottom CTA Banner ─────────────────────────────────
  Widget _buildBottomCtaBanner(BitsThemeData theme, SiteI18n i18n) {
    return ElectricBorder(
      style: ElectricBorderStyle.comet,
      color: const Color(0xFF06B6D4),
      secondaryColor: const Color(0xFF10B981),
      borderRadius: BorderRadius.circular(24),
      backgroundColor: const Color(0xFF080A0F),
      strokeWidth: 1.5,
      glowBlur: 14,
      padding: const EdgeInsets.all(1.5),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22.5),
        child: Container(
          decoration: const BoxDecoration(color: Color(0xFF080A0F)),
          child: Stack(
            children: [
              const Positioned.fill(
                child: IgnorePointer(
                  child: SparklesCore(
                    particleDensity: 28,
                    particleColor: Color(0xFF99F6E4),
                    backgroundColor: Colors.transparent,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 36,
                  vertical: 42,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final stacked = constraints.maxWidth < 760;
                    final left = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          i18n.pick(
                            'Ship unforgettable Flutter interfaces today.',
                            '现在就把 Fake Bits 接入你的 Flutter 项目。',
                          ),
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.7,
                            height: 1.2,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          i18n.pick(
                            'Zero third-party dependencies. Native performance across iOS, Android, macOS, Windows, Linux & Web/WASM.',
                            '零第三方依赖，全平台原生流畅运行（iOS / Android / macOS / Windows / Linux / Web & WASM）。',
                          ),
                          style: const TextStyle(
                            fontSize: 13.5,
                            height: 1.6,
                            color: Color(0xFFA1A1AA),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            MovingBorderButton(
                              label: i18n.pick('Open Docs', '开始阅读文档'),
                              glowColor: const Color(0xFF10B981),
                              secondaryGlowColor: const Color(0xFF06B6D4),
                              backgroundColor: const Color(0xFF0F141C),
                              borderRadius: 10,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 11,
                              ),
                              onPressed: () => widget.onOpenDoc('split_text'),
                            ),
                            _HeroGlassButton(
                              label: i18n.pick('60 Icons', '动效图标库'),
                              onTap: widget.onOpenIcons,
                            ),
                          ],
                        ),
                      ],
                    );

                    const right = AiCodeBlock(
                      filename: 'pubspec.yaml',
                      language: 'yaml',
                      showLineNumbers: false,
                      code: '''dependencies:
  fake_bits:
    git:
      url: https://github.com/deankwankkk/fake-bits.git
      ref: master''',
                    );

                    if (stacked) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          left,
                          const SizedBox(height: 24),
                          right,
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(flex: 6, child: left),
                        const SizedBox(width: 32),
                        const Expanded(flex: 5, child: right),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Shared Helper Widgets ───────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          style: const TextStyle(
            fontFamily: 'Menlo',
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
            color: Color(0xFF10B981),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.8,
            height: 1.18,
            color: theme.foreground,
          ),
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Text(
            subtitle,
            style: TextStyle(
              fontSize: 14,
              height: 1.6,
              color: theme.mutedForeground,
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroGlassButton extends StatefulWidget {
  const _HeroGlassButton({
    required this.label,
    required this.onTap,
    this.leading,
  });

  final String label;
  final VoidCallback onTap;
  final Widget? leading;

  @override
  State<_HeroGlassButton> createState() => _HeroGlassButtonState();
}

class _HeroGlassButtonState extends State<_HeroGlassButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            color: _hovered
                ? const Color(0x26FFFFFF)
                : const Color(0x12FFFFFF),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _hovered
                  ? const Color(0x662DD4BF)
                  : const Color(0x2BFFFFFF),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.leading != null) ...[
                widget.leading!,
                const SizedBox(width: 8),
              ],
              Text(
                widget.label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.value,
    required this.suffix,
    required this.label,
    required this.icon,
  });

  final double value;
  final String suffix;
  final String label;
  final BitsIconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            BitsIcon(
              icon,
              size: 20,
              secondaryColor: const Color(0xFF10B981),
              trigger: BitsIconTrigger.hover,
            ),
            const SizedBox(width: 8),
            CountUp(
              to: value,
              suffix: suffix,
              duration: const Duration(milliseconds: 1500),
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -1.0,
                color: theme.foreground,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            color: theme.mutedForeground,
          ),
        ),
      ],
    );
  }
}

class _CategorySpotlightCard extends StatelessWidget {
  const _CategorySpotlightCard({
    required this.label,
    required this.icon,
    required this.items,
    required this.onOpenDoc,
  });

  final String label;
  final BitsIconData icon;
  final List<DemoSpec> items;
  final ValueChanged<String> onOpenDoc;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final preview = items.take(5).toList();
    return SpotlightCard(
      padding: const EdgeInsets.all(18),
      borderRadius: BorderRadius.circular(16),
      backgroundColor: theme.surface,
      borderColor: theme.border,
      spotlightColor: const Color(0xFF06B6D4),
      spotlightOpacity: theme.isDark ? 0.16 : 0.09,
      onTap: items.isNotEmpty ? () => onOpenDoc(items.first.id) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BitsIcon(
                icon,
                size: 20,
                secondaryColor: const Color(0xFF10B981),
                trigger: BitsIconTrigger.hover,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                    color: theme.foreground,
                  ),
                ),
              ),
              Text(
                '${items.length}',
                style: TextStyle(
                  fontFamily: 'Menlo',
                  fontSize: 11.5,
                  color: theme.mutedForeground,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final item in preview)
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: () => onOpenDoc(item.id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: theme.background,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(color: theme.border),
                      ),
                      child: Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: theme.mutedForeground,
                        ),
                      ),
                    ),
                  ),
                ),
              if (items.length > preview.length)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    '+${items.length - preview.length}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF10B981),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Section 3: ElectricBorder Interactive Command Theater ───────────────────

class _GrandInteractiveStage extends StatefulWidget {
  const _GrandInteractiveStage({
    required this.activeIndex,
    required this.onSelect,
    required this.onOpenDoc,
  });

  final int activeIndex;
  final ValueChanged<int> onSelect;
  final ValueChanged<String> onOpenDoc;

  @override
  State<_GrandInteractiveStage> createState() => _GrandInteractiveStageState();
}

class _GrandInteractiveStageState extends State<_GrandInteractiveStage> {
  int _shaderIndex = 0;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final i18n = SiteI18n.of(context);

    final tabs = [
      (i18n.stageTabAi, 'ai_prompt_composer', BitsIcons.bot),
      (i18n.stageTabCanvas, 'infinite_canvas', BitsIcons.grid),
      (i18n.stageTabWorkflow, 'workflow_editor', BitsIcons.workflow),
      (i18n.pick('GPU Shaders', '实时着色器'), 'aurora', BitsIcons.flame),
    ];

    return ElectricBorder(
      style: ElectricBorderStyle.comet,
      color: const Color(0xFF2DD4BF),
      secondaryColor: const Color(0xFF6366F1),
      borderRadius: BorderRadius.circular(20),
      backgroundColor: theme.surface,
      strokeWidth: 1.4,
      glowBlur: 12,
      padding: const EdgeInsets.all(1.5),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18.5),
        child: Container(
          decoration: BoxDecoration(color: theme.surface),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Stage Header Chrome
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: theme.background,
                  border: Border(bottom: BorderSide(color: theme.border)),
                ),
                child: Row(
                  children: [
                    // Studio window dots
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final c in const [
                          Color(0xFFEF4444),
                          Color(0xFFF59E0B),
                          Color(0xFF10B981),
                        ])
                          Container(
                            width: 8.5,
                            height: 8.5,
                            margin: const EdgeInsets.only(right: 6),
                            decoration: BoxDecoration(
                              color: c.withValues(alpha: 0.75),
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (int i = 0; i < tabs.length; i++) ...[
                              _StageTabChip(
                                label: tabs[i].$1,
                                icon: tabs[i].$3,
                                active: widget.activeIndex == i,
                                onTap: () => widget.onSelect(i),
                              ),
                              if (i < tabs.length - 1)
                                const SizedBox(width: 6),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    BitsButton(
                      label: i18n.stageOpenDocs,
                      trailingIcon: Icons.north_east_rounded,
                      size: BitsButtonSize.sm,
                      variant: BitsButtonVariant.ghost,
                      onPressed: () =>
                          widget.onOpenDoc(tabs[widget.activeIndex].$2),
                    ),
                  ],
                ),
              ),

              // Live Interactive Viewport
              SizedBox(
                height: 460,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  switchInCurve: Curves.easeOutCubic,
                  child: switch (widget.activeIndex) {
                    0 => _buildAiStage(theme, i18n),
                    1 => _buildCanvasStage(theme, i18n),
                    2 => _buildWorkflowStage(),
                    _ => _buildShaderStage(i18n),
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAiStage(BitsThemeData theme, SiteI18n i18n) {
    return Container(
      key: const ValueKey('stage_ai'),
      color: theme.background,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AiThinkingBlock(
                durationLabel: '1.2s',
                initiallyExpanded: true,
                summary: i18n.pick(
                  'Synthesizing 120Hz motion primitives',
                  '正在编排 120Hz 物理动效与着色器',
                ),
                steps: i18n.isZh
                    ? const [
                        '加载 9 个原生 FragmentProgram GLSL 着色器',
                        '绑定 60 个双色矢量动效图标与弹簧物理控制器',
                        '通过 Flutter Web / WASM 与桌面端零依赖验证',
                      ]
                    : const [
                        'Compile 9 native FragmentProgram GLSL shaders',
                        'Bind 60 dual-tone animated vector icons & springs',
                        'Verify zero-dependency build for Web/WASM & desktop',
                      ],
              ),
              const SizedBox(height: 14),
              AiPromptComposer(
                placeholder: i18n.pick(
                  'Ask Fake Bits to assemble an interactive dashboard...',
                  '输入指令，例如：用 Fake Bits 拼装一个带工作流的 AI 控制台...',
                ),
                modelLabel: 'Fake Bits Studio',
                onSend: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCanvasStage(BitsThemeData theme, SiteI18n i18n) {
    return BitsInfiniteCanvas(
      key: const ValueKey('stage_canvas'),
      showMinimap: true,
      showToolbar: true,
      items: [
        CanvasItem(
          id: 'frame_hero',
          position: const Offset(48, 38),
          size: const Size(340, 220),
          child: CanvasFrame(
            title: 'Fake Bits Spatial Board',
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                i18n.pick(
                  'Drag nodes, zoom with scroll wheel, and pan freely across the infinite vector workspace.',
                  '支持自由拖拽卡片、滚轮无级缩放与小地图全局导航。',
                ),
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.5,
                  color: theme.mutedForeground,
                ),
              ),
            ),
          ),
        ),
        CanvasItem(
          id: 'sticky_1',
          position: const Offset(430, 56),
          size: const Size(195, 130),
          child: CanvasStickyNote(
            initialTone: StickyNoteTone.warmSand,
            initialText: i18n.pick(
              'Zero third-party deps · Pure Flutter 120Hz',
              '零第三方依赖 · 纯 Flutter 120Hz 原生渲染',
            ),
          ),
        ),
        CanvasItem(
          id: 'sticky_2',
          position: const Offset(445, 210),
          size: const Size(195, 118),
          child: CanvasStickyNote(
            initialTone: StickyNoteTone.sage,
            initialText: i18n.pick(
              '60 Lordicon-style animated dual-tone icons',
              '内置 60 个双色动效矢量图标与 9 个 GLSL 着色器',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWorkflowStage() {
    return const BitsWorkflowEditor(
      key: ValueKey('stage_workflow'),
      nodes: [
        WorkflowNode(
          id: 'trigger',
          title: 'Webhook Trigger',
          subtitle: 'POST /events',
          type: WorkflowNodeType.trigger,
          status: WorkflowNodeStatus.success,
          position: Offset(44, 150),
        ),
        WorkflowNode(
          id: 'llm',
          title: 'Reasoning Agent',
          subtitle: 'Gemini Pro',
          type: WorkflowNodeType.llm,
          status: WorkflowNodeStatus.running,
          position: Offset(340, 68),
        ),
        WorkflowNode(
          id: 'tool',
          title: 'Design Token Check',
          subtitle: 'Zero warnings',
          type: WorkflowNodeType.tool,
          status: WorkflowNodeStatus.success,
          position: Offset(340, 232),
        ),
        WorkflowNode(
          id: 'out',
          title: 'Deploy Edge CDN',
          subtitle: 'WASM Ready',
          type: WorkflowNodeType.output,
          status: WorkflowNodeStatus.success,
          position: Offset(650, 150),
        ),
      ],
      edges: [
        WorkflowEdge(
          id: 'e1',
          sourceId: 'trigger',
          targetId: 'llm',
          active: true,
        ),
        WorkflowEdge(
          id: 'e2',
          sourceId: 'trigger',
          targetId: 'tool',
        ),
        WorkflowEdge(
          id: 'e3',
          sourceId: 'llm',
          targetId: 'out',
          active: true,
        ),
        WorkflowEdge(
          id: 'e4',
          sourceId: 'tool',
          targetId: 'out',
        ),
      ],
    );
  }

  Widget _buildShaderStage(SiteI18n i18n) {
    final shaderSpecs = [
      ('Aurora', 'aurora'),
      ('Silk', 'silk'),
      ('Orb', 'orb'),
      ('Liquid Chrome', 'liquid_chrome'),
    ];

    final bg = switch (_shaderIndex) {
      0 => const AuroraBackground(
          colorStops: [
            Color(0xFF10B981),
            Color(0xFF06B6D4),
            Color(0xFF8B5CF6),
          ],
          amplitude: 1.25,
          height: 0.72,
        ),
      1 => const SilkBackground(
          color: Color(0xFF10B981),
          speed: 3.6,
        ),
      2 => const OrbBackground(),
      _ => const LiquidChromeBackground(
          baseColor: Color(0xFF14B8A6),
          speed: 0.45,
        ),
    };

    return Stack(
      key: const ValueKey('stage_shader'),
      children: [
        Positioned.fill(child: RepaintBoundary(child: bg)),
        Positioned(
          left: 24,
          right: 24,
          bottom: 24,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xB8090B10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0x33FFFFFF)),
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.center,
                children: [
                  for (int i = 0; i < shaderSpecs.length; i++)
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: () => setState(() => _shaderIndex = i),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: _shaderIndex == i
                                ? const Color(0xFF10B981)
                                : const Color(0x1AFFFFFF),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            shaderSpecs[i].$1,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _shaderIndex == i
                                  ? const Color(0xFF04110D)
                                  : Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StageTabChip extends StatefulWidget {
  const _StageTabChip({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final BitsIconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  State<_StageTabChip> createState() => _StageTabChipState();
}

class _StageTabChipState extends State<_StageTabChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = BitsTheme.of(context);
    final activeBg = t.foreground.withValues(alpha: t.isDark ? 0.12 : 0.08);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: widget.active ? activeBg : activeBg.withValues(alpha: 0.0),
            borderRadius: BorderRadius.circular(t.radiusSm),
            border: Border.all(
              color: widget.active
                  ? t.borderStrong
                  : t.borderStrong.withValues(alpha: 0.0),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              BitsIcon(
                widget.icon,
                size: 14,
                primaryColor:
                    widget.active ? t.foreground : t.mutedForeground,
                secondaryColor: const Color(0xFF10B981),
                trigger: BitsIconTrigger.hover,
              ),
              const SizedBox(width: 6),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight:
                      widget.active ? FontWeight.w600 : FontWeight.w500,
                  color: widget.active || _hovered
                      ? t.foreground
                      : t.mutedForeground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
