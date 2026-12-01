import 'package:flutter/material.dart';
import 'package:fake_bits/fake_bits.dart';

import '../demos/demo_entry.dart';
import '../l10n/site_i18n.dart';

/// Spacious, architectural editorial landing page for **Fake Bits**.
///
/// Designed around generous negative space, restrained monochrome typography,
/// a single grand interactive centerpiece stage with minimalist tab switching,
/// 3 calm architectural feature pillars, and a clean typographic category index.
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

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final i18n = SiteI18n.of(context);
    final liveCount = widget.demos.where((d) => d.controls.isNotEmpty).length;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 76),

              // ── 1. Monumental Editorial Hero ──────────────────────────────
              Center(
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: theme.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: theme.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: theme.success,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            i18n.releaseBadge(widget.demos.length),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: theme.mutedForeground,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      i18n.heroTitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: i18n.isZh ? 50 : 58,
                        fontWeight: FontWeight.w700,
                        letterSpacing: i18n.isZh ? -1.2 : -2.2,
                        height: i18n.isZh ? 1.18 : 1.06,
                        color: theme.foreground,
                      ),
                    ),
                    const SizedBox(height: 20),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 580),
                      child: Text(
                        i18n.heroSubtitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15.5,
                          height: 1.65,
                          color: theme.mutedForeground,
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      alignment: WrapAlignment.center,
                      children: [
                        BitsButton(
                          label: i18n.ctaBrowse,
                          trailingIcon: Icons.arrow_forward_rounded,
                          size: BitsButtonSize.lg,
                          onPressed: () => widget.onOpenDoc('split_text'),
                        ),
                        BitsButton(
                          label: i18n.ctaIndex,
                          leadingIcon: Icons.apps_rounded,
                          size: BitsButtonSize.lg,
                          variant: BitsButtonVariant.outline,
                          onPressed: widget.onOpenCatalog,
                        ),
                        BitsButton(
                          label: i18n.ctaIcons,
                          leadingIcon: Icons.auto_awesome_rounded,
                          size: BitsButtonSize.lg,
                          variant: BitsButtonVariant.outline,
                          onPressed: widget.onOpenIcons,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 64),

              // ── 2. Architectural Metric Strip ─────────────────────────────
              _MetricStrip(
                items: [
                  ('${widget.demos.length}', i18n.statComponents),
                  ('$liveCount', i18n.statPlaygrounds),
                  ('9', i18n.statShaders),
                  ('0', i18n.statDeps),
                ],
              ),

              const SizedBox(height: 56),

              // ── 3. Single Grand Interactive Centerpiece Stage ─────────────
              _GrandInteractiveStage(
                activeIndex: _stageIndex,
                onSelect: (i) => setState(() => _stageIndex = i),
                onOpenDoc: widget.onOpenDoc,
              ),

              const SizedBox(height: 92),

              // ── 4. Three Serene Architectural Pillars ─────────────────────
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      i18n.pillarsHeading,
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.9,
                        height: 1.15,
                        color: theme.foreground,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      i18n.pillarsSubheading,
                      style: TextStyle(
                        fontSize: 14.5,
                        height: 1.6,
                        color: theme.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 760;
                  final cards = [
                    _PillarCard(
                      index: '01',
                      title: i18n.pillar1Title,
                      description: i18n.pillar1Desc,
                      onTap: () => widget.onOpenDoc('lanyard_card'),
                    ),
                    _PillarCard(
                      index: '02',
                      title: i18n.pillar2Title,
                      description: i18n.pillar2Desc,
                      onTap: () => widget.onOpenDoc('aurora'),
                    ),
                    _PillarCard(
                      index: '03',
                      title: i18n.pillar3Title,
                      description: i18n.pillar3Desc,
                      onTap: () => widget.onOpenDoc('infinite_canvas'),
                    ),
                  ];
                  if (!wide) {
                    return Column(
                      children: [
                        for (final c in cards) ...[
                          c,
                          const SizedBox(height: 14),
                        ],
                      ],
                    );
                  }
                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: cards[0]),
                        const SizedBox(width: 16),
                        Expanded(child: cards[1]),
                        const SizedBox(width: 16),
                        Expanded(child: cards[2]),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 92),

              // ── 5. Editorial Typographic Category Directory ───────────────
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          i18n.directoryEyebrow,
                          style: TextStyle(
                            fontFamily: 'Menlo',
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.2,
                            color: theme.mutedForeground,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          i18n.directoryTitle,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.7,
                            color: theme.foreground,
                          ),
                        ),
                      ],
                    ),
                  ),
                  BitsButton(
                    label: i18n.directoryViewAll,
                    trailingIcon: Icons.north_east_rounded,
                    size: BitsButtonSize.sm,
                    variant: BitsButtonVariant.ghost,
                    onPressed: widget.onOpenCatalog,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _CategoryDirectoryGrid(
                demos: widget.demos,
                onOpenDoc: widget.onOpenDoc,
              ),

              const SizedBox(height: 88),

              // ── 6. Minimal Architectural Footer ───────────────────────────
              const BitsDivider(),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Row(
                  children: [
                    const FakeBitsLogo(size: 22),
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
                    const SizedBox(width: 6),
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
    );
  }
}

class _MetricStrip extends StatelessWidget {
  const _MetricStrip({required this.items});
  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        border: Border.symmetric(
          horizontal: BorderSide(color: theme.border),
        ),
      ),
      child: Row(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    items[i].$1,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1.0,
                      color: theme.foreground,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    items[i].$2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
            if (i < items.length - 1)
              Container(width: 1, height: 34, color: theme.border),
          ],
        ],
      ),
    );
  }
}

class _GrandInteractiveStage extends StatelessWidget {
  const _GrandInteractiveStage({
    required this.activeIndex,
    required this.onSelect,
    required this.onOpenDoc,
  });

  final int activeIndex;
  final ValueChanged<int> onSelect;
  final ValueChanged<String> onOpenDoc;

  static const _docIds = [
    'ai_prompt_composer',
    'infinite_canvas',
    'workflow_editor',
    'holo_card',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final i18n = SiteI18n.of(context);
    final tabs = [
      ('01', i18n.stageTabAi),
      ('02', i18n.stageTabCanvas),
      ('03', i18n.stageTabWorkflow),
      ('04', i18n.stageTabMotion),
    ];

    final isDarkStage = activeIndex == 3;

    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(theme.radiusLg),
        border: Border.all(color: theme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top minimalist showcase tab bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (int i = 0; i < tabs.length; i++) ...[
                          _StageTabPill(
                            indexLabel: tabs[i].$1,
                            label: tabs[i].$2,
                            active: activeIndex == i,
                            onTap: () => onSelect(i),
                          ),
                          if (i < tabs.length - 1) const SizedBox(width: 6),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                BitsButton(
                  label: i18n.stageOpenDocs,
                  trailingIcon: Icons.north_east_rounded,
                  size: BitsButtonSize.sm,
                  variant: BitsButtonVariant.ghost,
                  onPressed: () => onOpenDoc(_docIds[activeIndex]),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: theme.border),
          // Spacious focal canvas
          AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            height: 440,
            decoration: BoxDecoration(
              color: isDarkStage ? const Color(0xFF09090B) : theme.background,
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular((theme.radiusLg - 1).clamp(0, 32)),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular((theme.radiusLg - 1).clamp(0, 32)),
              ),
              child: switch (activeIndex) {
                0 => _buildAiStage(context, theme, i18n),
                1 => _buildCanvasStage(),
                2 => _buildWorkflowStage(),
                _ => _buildMotionStage(theme),
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAiStage(BuildContext context, BitsThemeData theme, SiteI18n i18n) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AiThinkingBlock(
                durationLabel: '1.8s',
                steps: i18n.isZh
                    ? const [
                        '已校验 9 个 GLSL 着色器与 WASM 兼容性',
                        '已挂载 58 组实时 Customize 调参引擎',
                      ]
                    : const [
                        'Verified 9 GLSL shaders for Web / WASM',
                        'Mounted 58 live Customize parameter playgrounds',
                      ],
              ),
              const SizedBox(height: 14),
              AiPromptComposer(
                placeholder: i18n.isZh
                    ? '向 Fake Bits AI 提问，或输入 / 唤醒指令...'
                    : 'Ask Fake Bits AI, or type / for commands...',
                modelLabel: 'Gemini 4 Pro',
              ),
              const SizedBox(height: 14),
              AiSuggestionChips(
                items: i18n.isZh
                    ? const [
                        AiSuggestionItem(title: '生成 3D 悬浮卡片'),
                        AiSuggestionItem(title: '创建无限画布工作台'),
                        AiSuggestionItem(title: '预览曲线流光背景'),
                      ]
                    : const [
                        AiSuggestionItem(title: 'Build a 3D tilt card'),
                        AiSuggestionItem(title: 'Launch infinite canvas'),
                        AiSuggestionItem(title: 'Preview curved beams'),
                      ],
                onSelected: (item) {
                  if (item.title.contains('3D')) {
                    onOpenDoc('aceternity_card_3d');
                  } else if (item.title.contains('画布') ||
                      item.title.contains('canvas')) {
                    onOpenDoc('infinite_canvas');
                  } else {
                    onOpenDoc('aceternity_background_beams');
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCanvasStage() {
    return BitsInfiniteCanvas(
      showMinimap: true,
      snapToGrid: true,
      items: const [
        CanvasItem(
          id: 'home-frame',
          position: Offset(48, 36),
          size: Size(480, 290),
          locked: true,
          child: CanvasFrame(
            title: 'Fake Bits Spatial Board',
            subtitle: 'Drag cards · Wheel zoom · Click minimap',
            dashedBorder: true,
          ),
        ),
        CanvasItem(
          id: 'home-note-1',
          position: Offset(78, 102),
          size: Size(196, 168),
          child: CanvasStickyNote(
            title: 'Zero Dependencies',
            initialTone: StickyNoteTone.warmSand,
            initialText: 'Pure Flutter Canvas, physics springs, and 9 GLSL fragment shaders.',
          ),
        ),
        CanvasItem(
          id: 'home-note-2',
          position: Offset(302, 102),
          size: Size(196, 168),
          child: CanvasStickyNote(
            title: '1:1 Precision',
            initialTone: StickyNoteTone.sage,
            initialText: 'Every animation & live parameter modeled faithfully.',
          ),
        ),
        CanvasItem(
          id: 'home-kpi',
          position: Offset(570, 74),
          size: Size(246, 198),
          child: BitsSparklineCard(
            label: 'Render Rate',
            value: '120 Hz',
            delta: '+100%',
            subtitle: 'Impeller GPU',
          ),
        ),
      ],
    );
  }

  Widget _buildWorkflowStage() {
    return const BitsWorkflowEditor(
      showToolbar: true,
      arrowStyle: WorkflowArrowStyle.chevron,
      edgeAnimation: WorkflowEdgeAnimation.cometDash,
      nodes: [
        WorkflowNode(
          id: 'hw1',
          title: 'Webhook Trigger',
          type: WorkflowNodeType.trigger,
          position: Offset(54, 145),
          meta: 'POST /events',
          width: 184,
          outputCount: 2,
          outputLabels: ['LLM', 'Audit'],
        ),
        WorkflowNode(
          id: 'hw2',
          title: 'Reasoning Agent',
          type: WorkflowNodeType.llm,
          position: Offset(320, 68),
          status: WorkflowNodeStatus.running,
          meta: 'Gemini 4 Pro',
          width: 192,
        ),
        WorkflowNode(
          id: 'hw3',
          title: 'Design Token Check',
          type: WorkflowNodeType.tool,
          position: Offset(320, 218),
          status: WorkflowNodeStatus.success,
          meta: 'Zero warnings',
          width: 192,
        ),
        WorkflowNode(
          id: 'hw4',
          title: 'Deploy Edge CDN',
          type: WorkflowNodeType.output,
          position: Offset(594, 145),
          status: WorkflowNodeStatus.success,
          meta: 'WASM Ready',
          inputCount: 2,
          width: 184,
        ),
      ],
      edges: [
        WorkflowEdge(
          id: 'he1',
          sourceId: 'hw1',
          sourcePort: 0,
          targetId: 'hw2',
          active: true,
        ),
        WorkflowEdge(
          id: 'he2',
          sourceId: 'hw1',
          sourcePort: 1,
          targetId: 'hw3',
        ),
        WorkflowEdge(
          id: 'he3',
          sourceId: 'hw2',
          targetId: 'hw4',
          targetPort: 0,
          active: true,
        ),
        WorkflowEdge(
          id: 'he4',
          sourceId: 'hw3',
          targetId: 'hw4',
          targetPort: 1,
        ),
      ],
    );
  }

  Widget _buildMotionStage(BitsThemeData theme) {
    return BitsTheme(
      data: BitsThemeData.fromPreset(
        theme.preset,
        brightness: Brightness.dark,
        locale: theme.locale,
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const HoloCard(
                  width: 240,
                  height: 290,
                  shadowColor: Color(0x44000000),
                  child: ColoredBox(
                    color: Color(0xFF121215),
                    child: Padding(
                      padding: EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'FAKE BITS · 01',
                            style: TextStyle(
                              fontFamily: 'Menlo',
                              fontSize: 10,
                              letterSpacing: 1.4,
                              color: Colors.white54,
                            ),
                          ),
                          Spacer(),
                          Text(
                            'Holo Prism',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Real-time GLSL diffraction foil',
                            style: TextStyle(fontSize: 12, color: Colors.white60),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 40),
                const SloshGauge(
                  value: 68,
                  liquidColor: Color(0xFF38BDF8),
                ),
                const SizedBox(width: 40),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MovingBorderButton(
                      label: 'Orbit Border CTA',
                      onPressed: () {},
                    ),
                    const SizedBox(height: 20),
                    const SplitFlapText(
                      text: 'FAKE BITS',
                      length: 9,
                      fontSize: 24,
                      tileWidth: 32,
                      tileHeight: 46,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StageTabPill extends StatefulWidget {
  const _StageTabPill({
    required this.indexLabel,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String indexLabel;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  State<_StageTabPill> createState() => _StageTabPillState();
}

class _StageTabPillState extends State<_StageTabPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = BitsTheme.of(context);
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
            color: widget.active
                ? t.foreground.withValues(alpha: t.isDark ? 0.12 : 0.07)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(t.radiusSm),
            border: Border.all(
              color: widget.active ? t.borderStrong : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.indexLabel,
                style: TextStyle(
                  fontFamily: 'Menlo',
                  fontSize: 10.5,
                  color: widget.active
                      ? t.foreground
                      : t.mutedForeground.withValues(alpha: 0.65),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: widget.active ? FontWeight.w600 : FontWeight.w500,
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

class _PillarCard extends StatefulWidget {
  const _PillarCard({
    required this.index,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final String index;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  State<_PillarCard> createState() => _PillarCardState();
}

class _PillarCardState extends State<_PillarCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(26),
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: BorderRadius.circular(theme.radiusLg),
            border: Border.all(
              color: _hovered ? theme.borderStrong : theme.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    widget.index,
                    style: TextStyle(
                      fontFamily: 'Menlo',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: theme.mutedForeground,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.arrow_outward_rounded,
                    size: 15,
                    color: _hovered ? theme.foreground : theme.mutedForeground,
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text(
                widget.title,
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.3,
                  color: theme.foreground,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.description,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.6,
                  color: theme.mutedForeground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryDirectoryGrid extends StatelessWidget {
  const _CategoryDirectoryGrid({
    required this.demos,
    required this.onOpenDoc,
  });

  final List<DemoSpec> demos;
  final ValueChanged<String> onOpenDoc;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final i18n = SiteI18n.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 820
            ? 3
            : (constraints.maxWidth >= 520 ? 2 : 1);
        const gap = 12.0;
        final itemW = (constraints.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (int i = 0; i < DemoCategory.values.length; i++)
              SizedBox(
                width: itemW,
                child: _DirectoryTile(
                  indexLabel: (i + 1).toString().padLeft(2, '0'),
                  label: i18n.categoryLabel(DemoCategory.values[i]),
                  count: demos
                      .where((e) => e.category == DemoCategory.values[i])
                      .length,
                  onTap: () {
                    final first = demos.firstWhere(
                      (e) => e.category == DemoCategory.values[i],
                    );
                    onOpenDoc(first.id);
                  },
                  theme: theme,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _DirectoryTile extends StatefulWidget {
  const _DirectoryTile({
    required this.indexLabel,
    required this.label,
    required this.count,
    required this.onTap,
    required this.theme,
  });

  final String indexLabel;
  final String label;
  final int count;
  final VoidCallback onTap;
  final BitsThemeData theme;

  @override
  State<_DirectoryTile> createState() => _DirectoryTileState();
}

class _DirectoryTileState extends State<_DirectoryTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.theme;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: t.surface,
            borderRadius: BorderRadius.circular(t.radiusMd),
            border: Border.all(color: _hovered ? t.borderStrong : t.border),
          ),
          child: Row(
            children: [
              Text(
                widget.indexLabel,
                style: TextStyle(
                  fontFamily: 'Menlo',
                  fontSize: 11,
                  color: t.mutedForeground.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: _hovered ? t.foreground : t.foreground.withValues(alpha: 0.88),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${widget.count}',
                style: TextStyle(
                  fontFamily: 'Menlo',
                  fontSize: 11.5,
                  color: t.mutedForeground,
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: _hovered ? t.foreground : t.mutedForeground,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
