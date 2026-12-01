import 'dart:async';

import 'package:fake_bits/fake_bits.dart';
import 'package:flutter/material.dart';

import '../demos/demo_entry.dart';
import '../l10n/site_i18n.dart';
import '../theme/site_palette.dart';
import 'scroll_perf_scope.dart';

/// High-impact, 100% dogfooded, theme-reactive showcase landing page for
/// **Fake Bits**.
///
/// Every shader, spotlight, curved beam, sparkle particle, electric border,
/// moving border button, 3D foil card, icon, and metric reacts live to BOTH
/// Light/Dark mode and all 5 [BitsColorPreset] design languages.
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
  bool _heroAmbientReady = false;
  Timer? _heroAmbientTimer;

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
  void initState() {
    super.initState();
    // Defer heavy WebGL shader & particle layer mount until after first paint
    // so initial landing and immediate scrolling never stall.
    _heroAmbientTimer = Timer(const Duration(milliseconds: 160), () {
      if (mounted) {
        setState(() => _heroAmbientReady = true);
      }
    });
  }

  @override
  void dispose() {
    _heroAmbientTimer?.cancel();
    super.dispose();
  }

  Widget _wrapContentSection(Widget child, {bool pauseOnScroll = true}) {
    final centered = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1140),
          child: child,
        ),
      ),
    );
    return RepaintBoundary(
      child: pauseOnScroll ? ScrollPausedTicker(child: centered) : centered,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final i18n = SiteI18n.of(context);
    final pal = SiteAccentPalette.of(theme);

    // Lazy sliver sections: only visible sections mount & run shaders/tickers,
    // eliminating first-paint freeze and offscreen GPU burn during scrolling.
    final sectionBuilders = <Widget Function()>[
      // 0: Cinematic Theme-Reactive Full-Bleed Hero Theater
      () => RepaintBoundary(
            child: ScrollPausedTicker(
              child: _buildHeroTheater(theme, i18n, pal),
            ),
          ),

      // 1: Live CountUp Telemetry Bar
      () => _wrapContentSection(
            Padding(
              padding: const EdgeInsets.only(top: 36),
              child: _buildMetricsBar(theme, i18n, pal),
            ),
          ),

      // 2: ElectricBorder Interactive Command Theater
      () => _wrapContentSection(
            Padding(
              padding: const EdgeInsets.only(top: 68),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                    accentColor: pal.primary,
                  ),
                  const SizedBox(height: 24),
                  _GrandInteractiveStage(
                    activeIndex: _stageIndex,
                    onSelect: (i) => setState(() => _stageIndex = i),
                    onOpenDoc: widget.onOpenDoc,
                  ),
                ],
              ),
            ),
          ),

      // 3: Live Bento Showcase: Icons + Micro-Physics
      () => _wrapContentSection(
            Padding(
              padding: const EdgeInsets.only(top: 84),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                    accentColor: pal.primary,
                  ),
                  const SizedBox(height: 24),
                  _buildIconsAndMicroBento(theme, i18n, pal),
                ],
              ),
            ),
          ),

      // 4: Spatial 3D & Optical Foil Cards Trio
      () => _wrapContentSection(
            Padding(
              padding: const EdgeInsets.only(top: 84),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                    accentColor: pal.primary,
                  ),
                  const SizedBox(height: 24),
                  _buildSpatialCardsRow(theme, i18n, pal),
                ],
              ),
            ),
          ),

      // 5: Infinite Moving Component Marquee
      () => _wrapContentSection(
            Padding(
              padding: const EdgeInsets.only(top: 84),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SectionHeader(
                    eyebrow: i18n.pick(
                      'COMPONENT STREAM',
                      '组件矩阵长廊',
                    ),
                    title: i18n.pick(
                      '${widget.demos.length}+ ready-to-ship primitives.',
                      '${widget.demos.length}+ 开箱即用的高质感交互原语。',
                    ),
                    subtitle: i18n.pick(
                      'Hover to pause the stream, or click any card to jump directly into its live Customize playground.',
                      '悬停即可暂停浏览，点击任意卡片直接进入实时调参文档页。',
                    ),
                    accentColor: pal.primary,
                  ),
                  const SizedBox(height: 20),
                  _buildInfiniteMarquee(theme, i18n, pal),
                ],
              ),
            ),
          ),

      // 6: Category Index with SpotlightCard Tiles
      () => _wrapContentSection(
            Padding(
              padding: const EdgeInsets.only(top: 84),
              child: _buildCategoryIndex(theme, i18n, pal),
            ),
          ),

      // 7: Dramatic Install & CTA Banner
      () => _wrapContentSection(
            Padding(
              padding: const EdgeInsets.only(top: 84),
              child: _buildBottomCtaBanner(theme, i18n, pal),
            ),
          ),

      // 8: Footer
      () => _wrapContentSection(
            Padding(
              padding: const EdgeInsets.only(top: 56),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const BitsDivider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Row(
                      children: [
                        FakeBitsLogo(
                          size: 24,
                          accentStartColor: pal.primary,
                          accentEndColor: pal.secondary,
                        ),
                        const SizedBox(width: 10),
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
            pauseOnScroll: false,
          ),
    ];

    return ScrollPerfScope(
      child: CustomScrollView(
        slivers: [
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) => sectionBuilders[index](),
              childCount: sectionBuilders.length,
              addAutomaticKeepAlives: false,
            ),
          ),
        ],
      ),
    );
  }

  // ── Section 1: Theme-Reactive Cinematic Full-Bleed Hero Theater ───────────
  Widget _buildHeroTheater(
    BitsThemeData theme,
    SiteI18n i18n,
    SiteAccentPalette pal,
  ) {
    final isDark = pal.isDark;
    final subColor = theme.mutedForeground;

    return ClipRect(
      child: Container(
        constraints: const BoxConstraints(minHeight: 610),
        decoration: BoxDecoration(
          color: pal.heroBase,
          border: Border(
            bottom: BorderSide(
              color: pal.primary.withValues(alpha: isDark ? 0.25 : 0.18),
            ),
          ),
        ),
        child: Stack(
          children: [
            // Layer 0: Instant zero-cost volumetric aurora + spotlight wash so
            // Frame 0 renders rich visuals immediately with zero shader stall.
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.0, -0.82),
                      radius: 1.32,
                      colors: [
                        pal.primary.withValues(alpha: isDark ? 0.28 : 0.22),
                        pal.secondary.withValues(alpha: isDark ? 0.15 : 0.12),
                        pal.tertiary.withValues(alpha: isDark ? 0.08 : 0.06),
                        pal.heroBase.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Layer 1 (deferred 160ms): Live GPU Aurora Shader in Dark mode
            if (isDark && _heroAmbientReady)
              Positioned.fill(
                child: RepaintBoundary(
                  child: AuroraBackground(
                    backgroundColor: pal.heroBase,
                    colorStops: pal.auroraStops,
                    amplitude: 1.2,
                    blend: 0.65,
                    speed: 0.85,
                    height: 0.68,
                    brightness: 0.95,
                  ),
                ),
              ),

            // Layer 2 (deferred 160ms): Curved Multi-Bezier Animated Beams
            if (_heroAmbientReady)
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: AceternityBackgroundBeams(
                      beamCount: 10,
                      speed: 0.9,
                      trackOpacity: isDark ? 0.14 : 0.09,
                      strokeWidth: 1.1,
                      backgroundColor: Colors.transparent,
                      beamColors: pal.beamColors,
                    ),
                  ),
                ),
              ),

            // Layer 3 (deferred 160ms): Lightweight Twinkling Starfield
            if (_heroAmbientReady)
              Positioned.fill(
                child: RepaintBoundary(
                  child: SparklesCore(
                    particleDensity: 24,
                    minSize: 0.7,
                    maxSize: 2.1,
                    speed: 0.85,
                    particleColor: pal.sparkleColor,
                    backgroundColor: Colors.transparent,
                  ),
                ),
              ),

            // Layer 5: Edge blend into page background so transition is seamless
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.52, 0.90, 1.0],
                      colors: [
                        pal.heroBase.withValues(alpha: 0.05),
                        pal.heroBase.withValues(alpha: isDark ? 0.28 : 0.12),
                        theme.background.withValues(alpha: 0.85),
                        theme.background,
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Layer 6: Monumental Hero Content + Interactive 3D Floating Strip
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1060),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 72, 28, 60),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // StarBorder + Animated Sparkles Icon + ShinyText Badge
                      BitsStarBorder(
                        color: pal.primary,
                        backgroundColor: pal.badgeSurface,
                        borderRadius: BorderRadius.circular(999),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 6.5,
                        ),
                        onTap: widget.onOpenIcons,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            BitsIcon(
                              BitsIcons.sparkles,
                              size: 16,
                              style: BitsIconStyle.wiredOutline,
                              primaryColor: theme.foreground,
                              secondaryColor: pal.primary,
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
                                baseColor: isDark
                                    ? const Color(0xFFD4D4D8)
                                    : const Color(0xFF3F3F46),
                                shineColor: isDark ? Colors.white : pal.primary,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Monumental Gradient Headline
                      GradientText(
                        i18n.pick(
                          'Build Interfaces That Feel Alive',
                          '让每一次交互，都充满电影级生命力',
                        ),
                        colors: pal.headlineGradient,
                        duration: const Duration(seconds: 6),
                        style: TextStyle(
                          fontSize: i18n.isZh ? 50 : 60,
                          fontWeight: FontWeight.w800,
                          letterSpacing: i18n.isZh ? -1.4 : -2.4,
                          height: 1.10,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Kinetic FlipWords Sub-Headline
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 10,
                        runSpacing: 6,
                        children: [
                          Text(
                            i18n.pick('Engineered with', '原生内置'),
                            style: TextStyle(
                              fontSize: i18n.isZh ? 23 : 26,
                              fontWeight: FontWeight.w500,
                              letterSpacing: -0.5,
                              color: subColor,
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
                            accentColor: pal.primary,
                            style: TextStyle(
                              fontSize: i18n.isZh ? 25 : 28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                              color: pal.primary,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 620),
                        child: Text(
                          i18n.heroSubtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.65,
                            color: subColor,
                          ),
                        ),
                      ),

                      const SizedBox(height: 34),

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
                              glowColor: pal.secondary,
                              secondaryGlowColor: pal.primary,
                              backgroundColor: isDark
                                  ? const Color(0xFF0D1117)
                                  : theme.foreground,
                              borderTrackColor:
                                  pal.primary.withValues(alpha: 0.35),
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
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? Colors.white
                                          : theme.background,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 16,
                                    color: pal.primary,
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
                              palette: pal,
                              leading: BitsIcon(
                                BitsIcons.grid,
                                size: 17,
                                primaryColor: theme.foreground,
                                secondaryColor: pal.secondary,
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
                              palette: pal,
                              leading: BitsIcon(
                                BitsIcons.rocket,
                                size: 17,
                                primaryColor: theme.foreground,
                                secondaryColor: pal.primary,
                                trigger: BitsIconTrigger.hover,
                              ),
                              onTap: widget.onOpenIcons,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 44),

                      // Interactive Above-The-Fold Highlight Pills
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        alignment: WrapAlignment.center,
                        children: [
                          _HeroFeatureChip(
                            icon: BitsIcons.flame,
                            title: i18n.pick('9 GLSL Shaders', '9 个 GPU 着色器'),
                            subtitle: 'Metal · Vulkan · WASM',
                            palette: pal,
                            onTap: () => widget.onOpenDoc('aurora'),
                          ),
                          _HeroFeatureChip(
                            icon: BitsIcons.bell,
                            title: i18n.pick('60 Animated Icons', '60 个动效图标'),
                            subtitle: 'Wired · System · 7 Triggers',
                            palette: pal,
                            onTap: widget.onOpenIcons,
                          ),
                          _HeroFeatureChip(
                            icon: BitsIcons.workflow,
                            title: i18n.pick('AI & Workflows', 'AI · 画布 · 工作流'),
                            subtitle: 'DAG · Minimap · Prompts',
                            palette: pal,
                            onTap: () => widget.onOpenDoc('workflow_editor'),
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
  Widget _buildMetricsBar(
    BitsThemeData theme,
    SiteI18n i18n,
    SiteAccentPalette pal,
  ) {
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
      spotlightColor: pal.primary,
      spotlightOpacity: pal.isDark ? 0.18 : 0.12,
      borderGlowOpacity: 0.55,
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
                      accentColor: pal.primary,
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
                    accentColor: pal.primary,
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
  Widget _buildIconsAndMicroBento(
    BitsThemeData theme,
    SiteI18n i18n,
    SiteAccentPalette pal,
  ) {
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
      spotlightColor: pal.primary,
      spotlightOpacity: pal.isDark ? 0.20 : 0.12,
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
                            secondaryColor:
                                i % 2 == 0 ? pal.primary : pal.secondary,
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
      spotlightColor: pal.secondary,
      spotlightOpacity: pal.isDark ? 0.20 : 0.12,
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
                activeColor: pal.primary,
                onChanged: (v) => setState(() => _microSwitch = v),
              ),
              SpringCheck(
                value: _microCheck,
                activeColor: pal.primary,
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
                accentColor: pal.primary,
                onChanged: (v) => setState(() => _microDial = v),
              ),
              HoldButton(
                label: i18n.pick('Hold to Deploy', '长按发布'),
                fillColor: pal.primary,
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

  // ── Section 5: Theme-Reactive 3D Optical Cards Trio ───────────────────────
  Widget _buildSpatialCardsRow(
    BitsThemeData theme,
    SiteI18n i18n,
    SiteAccentPalette pal,
  ) {
    final isDark = pal.isDark;
    final cardSurface = isDark ? pal.cardBase : theme.surface;

    final holoTile = HoloCard(
      height: 290,
      borderRadius: BorderRadius.circular(22),
      borderColor: pal.primary.withValues(alpha: isDark ? 0.35 : 0.25),
      shadowColor: pal.primary.withValues(alpha: isDark ? 0.35 : 0.16),
      onTap: () => widget.onOpenDoc('holo_card'),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [
                    pal.cardBase,
                    Color.lerp(pal.cardBase, pal.primary, 0.18)!,
                    Color.lerp(pal.cardBase, pal.secondary, 0.16)!,
                  ]
                : [
                    cardSurface,
                    Color.lerp(cardSurface, pal.primary, 0.08)!,
                    Color.lerp(cardSurface, pal.secondary, 0.10)!,
                  ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                FakeBitsLogo(
                  size: 32,
                  interactive: false,
                  accentStartColor: pal.primary,
                  accentEndColor: pal.secondary,
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: pal.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: pal.primary.withValues(alpha: 0.42),
                    ),
                  ),
                  child: Text(
                    'GLSL FOIL',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: pal.primary,
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              'HoloCard',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.6,
                color: theme.foreground,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              i18n.pick(
                'Real-time GPU iridescent diffraction foil with 3D perspective spring tilt.',
                '实时 GPU 全息衍射光箔与 3D 弹簧透视倾角。',
              ),
              style: TextStyle(
                fontSize: 12.5,
                height: 1.5,
                color: theme.mutedForeground,
              ),
            ),
          ],
        ),
      ),
    );

    final glareTile = GlareCard(
      height: 290,
      borderRadius: 22,
      backgroundColor: cardSurface,
      foilColors: pal.auroraStops,
      onTap: () => widget.onOpenDoc('aceternity_glare_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BitsIcon(
                BitsIcons.zap,
                size: 28,
                primaryColor: theme.foreground,
                secondaryColor: pal.secondary,
                trigger: BitsIconTrigger.loopOnHover,
              ),
              const Spacer(),
              Text(
                'LINEAR SPECULAR',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.9,
                  color: pal.secondary,
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            'GlareCard',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
              color: theme.foreground,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            i18n.pick(
              'Anisotropic metallic sheen tracking pointer angle in 3D space.',
              '追随光标角度的 3D 各向异性金属镜面高光。',
            ),
            style: TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: theme.mutedForeground,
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
          backgroundColor: cardSurface,
          borderColor: theme.border,
          gradientColors: pal.auroraStops,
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
  Widget _buildInfiniteMarquee(
    BitsThemeData theme,
    SiteI18n i18n,
    SiteAccentPalette pal,
  ) {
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
                        secondaryColor: pal.primary,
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
                                  color: pal.primary.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  h.$5,
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color: pal.primary,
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
  Widget _buildCategoryIndex(
    BitsThemeData theme,
    SiteI18n i18n,
    SiteAccentPalette pal,
  ) {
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
                accentColor: pal.primary,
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
                      palette: pal,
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

  // ── Section 8: Theme-Reactive Bottom CTA Banner ───────────────────────────
  Widget _buildBottomCtaBanner(
    BitsThemeData theme,
    SiteI18n i18n,
    SiteAccentPalette pal,
  ) {
    final isDark = pal.isDark;
    return ElectricBorder(
      style: ElectricBorderStyle.comet,
      color: pal.secondary,
      secondaryColor: pal.primary,
      borderRadius: BorderRadius.circular(24),
      backgroundColor: pal.heroBase,
      strokeWidth: 1.5,
      glowBlur: isDark ? 14 : 8,
      padding: const EdgeInsets.all(1.5),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22.5),
        child: Container(
          decoration: BoxDecoration(color: pal.heroBase),
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(-0.8, -0.6),
                        radius: 1.4,
                        colors: [
                          pal.primary.withValues(alpha: isDark ? 0.18 : 0.12),
                          pal.heroBase.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: SparklesCore(
                    particleDensity: 26,
                    particleColor: pal.sparkleColor,
                    backgroundColor: Colors.transparent,
                    enableHoverRepulse: false,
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
                        GradientText(
                          i18n.pick(
                            'Ship unforgettable Flutter interfaces today.',
                            '现在就把 Fake Bits 接入你的 Flutter 项目。',
                          ),
                          textAlign: TextAlign.start,
                          colors: pal.headlineGradient,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.7,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          i18n.pick(
                            'Zero third-party dependencies. Native performance across iOS, Android, macOS, Windows, Linux & Web/WASM.',
                            '零第三方依赖，全平台原生流畅运行（iOS / Android / macOS / Windows / Linux / Web & WASM）。',
                          ),
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.6,
                            color: theme.mutedForeground,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            MovingBorderButton(
                              label: i18n.pick('Open Docs', '开始阅读文档'),
                              glowColor: pal.primary,
                              secondaryGlowColor: pal.secondary,
                              backgroundColor: isDark
                                  ? const Color(0xFF0F141C)
                                  : theme.foreground,
                              foregroundColor:
                                  isDark ? Colors.white : theme.background,
                              borderRadius: 10,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 11,
                              ),
                              onPressed: () => widget.onOpenDoc('split_text'),
                            ),
                            _HeroGlassButton(
                              label: i18n.pick('60 Icons', '动效图标库'),
                              palette: pal,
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
    required this.accentColor,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          style: TextStyle(
            fontFamily: 'Menlo',
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
            color: accentColor,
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

class _HeroFeatureChip extends StatefulWidget {
  const _HeroFeatureChip({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.palette,
    required this.onTap,
  });

  final BitsIconData icon;
  final String title;
  final String subtitle;
  final SiteAccentPalette palette;
  final VoidCallback onTap;

  @override
  State<_HeroFeatureChip> createState() => _HeroFeatureChipState();
}

class _HeroFeatureChipState extends State<_HeroFeatureChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final pal = widget.palette;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: _hovered
                ? pal.primary.withValues(alpha: pal.isDark ? 0.14 : 0.10)
                : pal.badgeSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _hovered
                  ? pal.primary.withValues(alpha: 0.65)
                  : theme.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              BitsIcon(
                widget.icon,
                size: 20,
                primaryColor: theme.foreground,
                secondaryColor: pal.primary,
                trigger: BitsIconTrigger.hover,
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.title,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: theme.foreground,
                    ),
                  ),
                  Text(
                    widget.subtitle,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: theme.mutedForeground,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroGlassButton extends StatefulWidget {
  const _HeroGlassButton({
    required this.label,
    required this.palette,
    required this.onTap,
    this.leading,
  });

  final String label;
  final SiteAccentPalette palette;
  final VoidCallback onTap;
  final Widget? leading;

  @override
  State<_HeroGlassButton> createState() => _HeroGlassButtonState();
}

class _HeroGlassButtonState extends State<_HeroGlassButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final pal = widget.palette;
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
                ? pal.primary.withValues(alpha: pal.isDark ? 0.16 : 0.10)
                : pal.badgeSurface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _hovered
                  ? pal.primary.withValues(alpha: 0.72)
                  : theme.border,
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
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: theme.foreground,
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
    required this.accentColor,
  });

  final double value;
  final String suffix;
  final String label;
  final BitsIconData icon;
  final Color accentColor;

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
              secondaryColor: accentColor,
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
    required this.palette,
    required this.onOpenDoc,
  });

  final String label;
  final BitsIconData icon;
  final List<DemoSpec> items;
  final SiteAccentPalette palette;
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
      spotlightColor: palette.primary,
      spotlightOpacity: palette.isDark ? 0.18 : 0.10,
      onTap: items.isNotEmpty ? () => onOpenDoc(items.first.id) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BitsIcon(
                icon,
                size: 20,
                secondaryColor: palette.primary,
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
                    color: palette.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    '+${items.length - preview.length}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: palette.primary,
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
    final pal = SiteAccentPalette.of(theme);

    final tabs = [
      (i18n.stageTabAi, 'ai_prompt_composer', BitsIcons.bot),
      (i18n.stageTabCanvas, 'infinite_canvas', BitsIcons.grid),
      (i18n.stageTabWorkflow, 'workflow_editor', BitsIcons.workflow),
      (i18n.pick('GPU Shaders', '实时着色器'), 'aurora', BitsIcons.flame),
    ];

    return ElectricBorder(
      style: ElectricBorderStyle.comet,
      color: pal.primary,
      secondaryColor: pal.secondary,
      borderRadius: BorderRadius.circular(20),
      backgroundColor: theme.surface,
      strokeWidth: 1.5,
      glowBlur: pal.isDark ? 12 : 6,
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
                                accentColor: pal.primary,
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
                    _ => _buildShaderStage(pal),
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

  Widget _buildShaderStage(SiteAccentPalette pal) {
    final shaderSpecs = [
      ('Aurora', 'aurora'),
      ('Silk', 'silk'),
      ('Orb', 'orb'),
      ('Liquid Chrome', 'liquid_chrome'),
    ];

    final bg = switch (_shaderIndex) {
      0 => AuroraBackground(
          colorStops: pal.auroraStops,
          amplitude: 1.25,
          height: 0.72,
        ),
      1 => SilkBackground(
          color: pal.primary,
          speed: 3.6,
        ),
      2 => const OrbBackground(),
      _ => LiquidChromeBackground(
          baseColor: pal.primary,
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
                                ? pal.primary
                                : const Color(0x1AFFFFFF),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            shaderSpecs[i].$1,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _shaderIndex == i
                                  ? Colors.white
                                  : Colors.white70,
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
    required this.accentColor,
    required this.onTap,
  });

  final String label;
  final BitsIconData icon;
  final bool active;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  State<_StageTabChip> createState() => _StageTabChipState();
}

class _StageTabChipState extends State<_StageTabChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = BitsTheme.of(context);
    final activeBg =
        widget.accentColor.withValues(alpha: t.isDark ? 0.16 : 0.10);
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
                  ? widget.accentColor.withValues(alpha: 0.55)
                  : widget.accentColor.withValues(alpha: 0.0),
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
                secondaryColor: widget.accentColor,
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
