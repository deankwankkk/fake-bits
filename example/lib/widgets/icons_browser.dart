import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fake_bits/fake_bits.dart';

import '../l10n/site_i18n.dart';

/// Lordicon-inspired interactive bilingual Animated Icon Library & Live
/// Customizer Workspace for **Fake Bits**.
///
/// Features:
/// - 60 hand-crafted dual-tone animated vector icons across 7 categories
/// - Live global style switcher (Wired Outline / Lineal / Flat / Gradient / System)
/// - Stroke weight toggle (Light / Regular / Bold)
/// - Dual-tone Primary & Secondary color pickers + Speed & Size controls
/// - Persistent right-hand Inspector with checkerboard stage, Play/Pause,
///   interactive frame-by-frame timeline scrubber, and 1-click Dart code copy.
class FakeBitsIconsBrowserView extends StatefulWidget {
  const FakeBitsIconsBrowserView({
    super.key,
    this.onOpenDocs,
  });

  final VoidCallback? onOpenDocs;

  @override
  State<FakeBitsIconsBrowserView> createState() =>
      _FakeBitsIconsBrowserViewState();
}

class _FakeBitsIconsBrowserViewState extends State<FakeBitsIconsBrowserView> {
  final TextEditingController _searchCtrl = TextEditingController();
  final BitsIconController _inspectorCtrl = BitsIconController();

  BitsIconData _selected = BitsIcons.bell;
  BitsIconCategory? _category;
  String _query = '';

  BitsIconStyle _style = BitsIconStyle.wiredOutline;
  BitsIconStroke _stroke = BitsIconStroke.regular;
  BitsIconTrigger _trigger = BitsIconTrigger.hover;
  double _previewSize = 40.0;
  double _speed = 1.0;

  // Null means follow theme.foreground cleanly in both light & dark mode.
  Color? _primaryOverride;
  Color _secondaryColor = BitsIcon.defaultSecondaryColor;

  int _replayAllSeed = 0;
  bool _copiedCode = false;

  static const List<Color?> _primarySwatches = [
    null, // Adaptive theme foreground
    Color(0xFF121331), // Lordicon signature deep navy
    Color(0xFF18181B),
    Color(0xFF334155),
    Color(0xFF1D4ED8),
    Color(0xFF6D28D9),
    Color(0xFF0F766E),
    Color(0xFFF8FAFC),
  ];

  static const List<Color> _secondarySwatches = [
    Color(0xFF08A88A), // Lordicon signature emerald
    Color(0xFF06B6D4),
    Color(0xFF3B82F6),
    Color(0xFF8B5CF6),
    Color(0xFFF59E0B),
    Color(0xFFF43F5E),
    Color(0xFF10B981),
    Color(0xFFEC4899),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _inspectorCtrl.play();
    });
  }

  @override
  void dispose() {
    _inspectorCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  List<BitsIconData> get _filteredIcons {
    return BitsIcons.all.where((icon) {
      if (_category != null && icon.category != _category) return false;
      if (_query.isNotEmpty && !icon.matchesQuery(_query)) return false;
      return true;
    }).toList(growable: false);
  }

  void _selectIcon(BitsIconData icon) {
    setState(() {
      _selected = icon;
      _copiedCode = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _inspectorCtrl.play(fromStart: true);
    });
  }

  void _resetCustomizer() {
    setState(() {
      _style = BitsIconStyle.wiredOutline;
      _stroke = BitsIconStroke.regular;
      _trigger = BitsIconTrigger.hover;
      _previewSize = 40.0;
      _speed = 1.0;
      _primaryOverride = null;
      _secondaryColor = BitsIcon.defaultSecondaryColor;
      _replayAllSeed++;
    });
    _inspectorCtrl.play(fromStart: true);
  }

  String _camelId(String slug) {
    final parts = slug.split('_');
    if (parts.length == 1) return slug;
    return parts.first +
        parts.skip(1).map((p) => p[0].toUpperCase() + p.substring(1)).join();
  }

  String _colorHexLiteral(Color c) {
    final hex =
        c.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase();
    return 'Color(0x$hex)';
  }

  String _generatedCode() {
    final buf = StringBuffer()
      ..writeln('BitsIcon(')
      ..writeln('  BitsIcons.${_camelId(_selected.id)},')
      ..writeln('  size: ${_previewSize.round()},');
    if (_style != BitsIconStyle.wiredOutline) {
      buf.writeln('  style: BitsIconStyle.${_style.name},');
    }
    if (_stroke != BitsIconStroke.regular && _style.supportsStrokeWeight) {
      buf.writeln('  stroke: BitsIconStroke.${_stroke.name},');
    }
    if (_trigger != BitsIconTrigger.hover) {
      buf.writeln('  trigger: BitsIconTrigger.${_trigger.name},');
    }
    if (_primaryOverride != null) {
      buf.writeln('  primaryColor: const ${_colorHexLiteral(_primaryOverride!)},');
    }
    if (_style.supportsSecondaryColor &&
        _secondaryColor != BitsIcon.defaultSecondaryColor) {
      buf.writeln('  secondaryColor: const ${_colorHexLiteral(_secondaryColor)},');
    }
    if ((_speed - 1.0).abs() > 0.05) {
      buf.writeln('  speed: ${_speed.toStringAsFixed(1)},');
    }
    buf.write(')');
    return buf.toString();
  }

  Future<void> _copyCode() async {
    await Clipboard.setData(ClipboardData(text: _generatedCode()));
    if (!mounted) return;
    setState(() => _copiedCode = true);
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copiedCode = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final i18n = SiteI18n.of(context);
    final screenW = MediaQuery.sizeOf(context).width;
    final splitLayout = screenW >= 1020;
    final icons = _filteredIcons;

    if (!splitLayout) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 48),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(theme, i18n),
            const SizedBox(height: 18),
            _buildFilterBar(theme, i18n),
            const SizedBox(height: 16),
            _buildCategoryRow(theme, i18n),
            const SizedBox(height: 20),
            Container(
              decoration: BoxDecoration(
                color: theme.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: theme.border),
              ),
              child: _buildInspectorContent(theme, i18n, embedded: true),
            ),
            const SizedBox(height: 22),
            _buildIconGrid(theme, i18n, icons, shrinkWrap: true),
          ],
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(32, 28, 28, 64),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(theme, i18n),
                const SizedBox(height: 20),
                _buildFilterBar(theme, i18n),
                const SizedBox(height: 14),
                _buildCategoryRow(theme, i18n),
                const SizedBox(height: 18),
                _buildResultsMeta(theme, i18n, icons.length),
                const SizedBox(height: 14),
                _buildIconGrid(theme, i18n, icons, shrinkWrap: true),
              ],
            ),
          ),
        ),
        Container(
          width: 348,
          decoration: BoxDecoration(
            color: theme.surface,
            border: Border(left: BorderSide(color: theme.border)),
          ),
          child: _buildInspectorContent(theme, i18n, embedded: false),
        ),
      ],
    );
  }

  Widget _buildHeader(BitsThemeData theme, SiteI18n i18n) {
    return Wrap(
      spacing: 16,
      runSpacing: 12,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _secondaryColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: _secondaryColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      i18n.pick(
                        'LORDICON-INSPIRED · 60 ANIMATED ICONS',
                        '对标 LORDICON · 60 个双色动效图标',
                      ),
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: _secondaryColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                i18n.iconsPageTitle,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.9,
                  height: 1.15,
                  color: theme.foreground,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                i18n.iconsPageSubtitle(BitsIcons.all.length),
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.55,
                  color: theme.mutedForeground,
                ),
              ),
            ],
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            BitsButton(
              label: i18n.pick('Replay All', '全部播放'),
              leadingIcon: Icons.replay_rounded,
              size: BitsButtonSize.sm,
              variant: BitsButtonVariant.outline,
              onPressed: () {
                setState(() => _replayAllSeed++);
                _inspectorCtrl.play(fromStart: true);
              },
            ),
            if (widget.onOpenDocs != null) ...[
              const SizedBox(width: 8),
              BitsButton(
                label: i18n.pick('API Docs', '组件文档'),
                trailingIcon: Icons.arrow_forward_rounded,
                size: BitsButtonSize.sm,
                variant: BitsButtonVariant.secondary,
                onPressed: widget.onOpenDocs,
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildFilterBar(BitsThemeData theme, SiteI18n i18n) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        // Search Input
        SizedBox(
          width: 300,
          height: 38,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11),
            decoration: BoxDecoration(
              color: theme.surface,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: theme.border),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.search_rounded,
                  size: 16,
                  color: theme.mutedForeground,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v),
                    style: TextStyle(fontSize: 13, color: theme.foreground),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: i18n.iconsSearchHint(BitsIcons.all.length),
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: theme.mutedForeground,
                      ),
                    ),
                  ),
                ),
                if (_query.isNotEmpty)
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: () {
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                      child: Icon(
                        Icons.close_rounded,
                        size: 15,
                        color: theme.mutedForeground,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        // Style Selector Pills (Lordicon Wired / System families)
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final s in BitsIconStyle.values)
              _FlatPill(
                label: i18n.isZh ? s.labelZh : s.labelEn,
                active: _style == s,
                accentColor: _secondaryColor,
                onTap: () => setState(() => _style = s),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildCategoryRow(BitsThemeData theme, SiteI18n i18n) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _CategoryChip(
            label: i18n.pick(
              'All (${BitsIcons.all.length})',
              '全部 (${BitsIcons.all.length})',
            ),
            active: _category == null,
            onTap: () => setState(() => _category = null),
          ),
          for (final cat in BitsIconCategory.values) ...[
            const SizedBox(width: 6),
            _CategoryChip(
              label:
                  '${i18n.isZh ? cat.labelZh : cat.labelEn} (${BitsIcons.byCategory(cat).length})',
              active: _category == cat,
              onTap: () => setState(() => _category = cat),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildResultsMeta(
    BitsThemeData theme,
    SiteI18n i18n,
    int resultCount,
  ) {
    return Row(
      children: [
        Text(
          _query.trim().isEmpty
              ? i18n.pick(
                  'Showing $resultCount animated icons · Hover or click any tile to trigger',
                  '当前展示 $resultCount 个动效图标 · 悬停或点击任意图标即可预览动画',
                )
              : i18n.pick(
                  'Results for “${_query.trim()}” ($resultCount)',
                  '搜索 “${_query.trim()}” 的结果 ($resultCount)',
                ),
          style: TextStyle(
            fontSize: 12.5,
            color: theme.mutedForeground,
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: theme.surfaceElevated,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: theme.border),
          ),
          child: Text(
            '${i18n.pick('Trigger', '触发')}: ${i18n.isZh ? _trigger.labelZh : _trigger.labelEn}',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: theme.foreground,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildIconGrid(
    BitsThemeData theme,
    SiteI18n i18n,
    List<BitsIconData> icons, {
    required bool shrinkWrap,
  }) {
    if (icons.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
        decoration: BoxDecoration(
          color: theme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: theme.border),
        ),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BitsIcon(
              BitsIcons.search,
              size: 40,
              style: _style,
              primaryColor: _primaryOverride,
              secondaryColor: _secondaryColor,
              trigger: BitsIconTrigger.loop,
            ),
            const SizedBox(height: 12),
            Text(
              i18n.pick('No matching icons found', '未找到匹配的图标'),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: theme.foreground,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              i18n.pick(
                'Try clearing the search query or switching category.',
                '请尝试清空搜索词或切换其他分类。',
              ),
              style: TextStyle(fontSize: 12.5, color: theme.mutedForeground),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final cols = w >= 860
            ? 6
            : w >= 680
                ? 5
                : w >= 500
                    ? 4
                    : w >= 340
                        ? 3
                        : 2;
        return GridView.builder(
          shrinkWrap: shrinkWrap,
          physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
          itemCount: icons.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.0,
          ),
          itemBuilder: (context, index) {
            final icon = icons[index];
            final selected = icon.id == _selected.id;
            return _IconGridTile(
              key: ValueKey('${icon.id}_$_replayAllSeed'),
              icon: icon,
              selected: selected,
              isZh: i18n.isZh,
              style: _style,
              stroke: _stroke,
              trigger: _replayAllSeed > 0 && _trigger == BitsIconTrigger.hover
                  ? BitsIconTrigger.hover
                  : _trigger,
              iconSize: _previewSize.clamp(24.0, 52.0),
              speed: _speed,
              primaryColor: _primaryOverride,
              secondaryColor: _secondaryColor,
              autoPlayOnce: _replayAllSeed > 0,
              onSelect: () => _selectIcon(icon),
            );
          },
        );
      },
    );
  }

  Widget _buildInspectorContent(
    BitsThemeData theme,
    SiteI18n i18n, {
    required bool embedded,
  }) {
    final durationSec =
        (_selected.defaultDuration.inMilliseconds / _speed / 1000.0)
            .toStringAsFixed(1);

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: embedded ? MainAxisSize.min : MainAxisSize.max,
      children: [
        // Inspector Title Header
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 14, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            i18n.isZh ? _selected.nameZh : _selected.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: theme.foreground,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: _secondaryColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'FREE',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                              color: _secondaryColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'bits-${_style.name}-${_selected.id}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontFamily: 'monospace',
                        color: theme.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
              BitsIconButton(
                icon: Icons.restart_alt_rounded,
                size: BitsButtonSize.sm,
                variant: BitsButtonVariant.outline,
                tooltip: i18n.resetBtn,
                onPressed: _resetCustomizer,
              ),
            ],
          ),
        ),
        Divider(height: 1, color: theme.border),

        // Checkerboard Stage + Interactive Timeline Scrubber
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 152,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.border),
                  ),
                  child: CustomPaint(
                    painter: _CheckerboardPainter(
                      lightColor: theme.background,
                      darkColor: theme.surfaceElevated,
                    ),
                    child: Center(
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          onTap: () => _inspectorCtrl.play(fromStart: true),
                          child: BitsIcon(
                            _selected,
                            size: (_previewSize * 2.0).clamp(56.0, 108.0),
                            style: _style,
                            stroke: _stroke,
                            primaryColor: _primaryOverride,
                            secondaryColor: _secondaryColor,
                            trigger: BitsIconTrigger.manual,
                            speed: _speed,
                            controller: _inspectorCtrl,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // Play/Pause + Scrubber Bar + Duration (Lordicon signature!)
              ListenableBuilder(
                listenable: _inspectorCtrl,
                builder: (context, _) {
                  return Row(
                    children: [
                      MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          onTap: () {
                            if (_inspectorCtrl.isPlaying) {
                              _inspectorCtrl.pause();
                            } else {
                              _inspectorCtrl.play(fromStart: true);
                            }
                          },
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: theme.surfaceElevated,
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(color: theme.border),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              _inspectorCtrl.isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              size: 16,
                              color: theme.foreground,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 3,
                            activeTrackColor: _secondaryColor,
                            inactiveTrackColor: theme.border,
                            thumbColor: _secondaryColor,
                            overlayShape: SliderComponentShape.noOverlay,
                            thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 5.5,
                            ),
                          ),
                          child: Slider(
                            value: _inspectorCtrl.progress.clamp(0.0, 1.0),
                            onChanged: (v) => _inspectorCtrl.scrubTo(v),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${durationSec}s',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontFamily: 'monospace',
                          color: theme.mutedForeground,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        Divider(height: 1, color: theme.border),

        // Editor Controls
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Trigger Mode
              _SectionLabel(i18n.pick('TRIGGER', '触发方式')),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final trig in const [
                    BitsIconTrigger.hover,
                    BitsIconTrigger.click,
                    BitsIconTrigger.loop,
                    BitsIconTrigger.loopOnHover,
                    BitsIconTrigger.boomerang,
                  ])
                    _FlatPill(
                      label: i18n.isZh ? trig.labelZh : trig.labelEn,
                      active: _trigger == trig,
                      accentColor: _secondaryColor,
                      onTap: () => setState(() => _trigger = trig),
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // Stroke Weight (Light / Regular / Bold)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _SectionLabel(i18n.pick('STROKE', '描边粗细')),
                  if (!_style.supportsStrokeWeight)
                    Text(
                      i18n.pick('Flat fill mode', '扁平填充模式'),
                      style: TextStyle(
                        fontSize: 10.5,
                        color: theme.mutedForeground,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Opacity(
                opacity: _style.supportsStrokeWeight ? 1.0 : 0.45,
                child: Row(
                  children: [
                    for (final s in BitsIconStroke.values) ...[
                      if (s != BitsIconStroke.values.first)
                        const SizedBox(width: 6),
                      Expanded(
                        child: _FlatPill(
                          label: i18n.isZh ? s.labelZh : s.labelEn,
                          active: _stroke == s,
                          accentColor: _secondaryColor,
                          centered: true,
                          onTap: _style.supportsStrokeWeight
                              ? () => setState(() => _stroke = s)
                              : null,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Colors (Primary & Secondary)
              _SectionLabel(i18n.pick('PRIMARY COLOR', '主描边色')),
              const SizedBox(height: 8),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  for (final c in _primarySwatches)
                    _ColorDot(
                      color: c ?? theme.foreground,
                      isAdaptive: c == null,
                      selected: _primaryOverride == c,
                      borderColor: theme.border,
                      ringColor: _secondaryColor,
                      onTap: () => setState(() => _primaryOverride = c),
                    ),
                ],
              ),
              if (_style.supportsSecondaryColor) ...[
                const SizedBox(height: 14),
                _SectionLabel(i18n.pick('SECONDARY ACCENT', '双色高亮辅色')),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    for (final c in _secondarySwatches)
                      _ColorDot(
                        color: c,
                        isAdaptive: false,
                        selected: _secondaryColor == c,
                        borderColor: theme.border,
                        ringColor: theme.foreground,
                        onTap: () => setState(() => _secondaryColor = c),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 16),

              // Size & Speed Sliders
              _CompactSliderRow(
                label: i18n.pick('SIZE', '图标尺寸'),
                valueText: '${_previewSize.round()} px',
                value: _previewSize,
                min: 20,
                max: 64,
                accentColor: _secondaryColor,
                onChanged: (v) => setState(() => _previewSize = v),
              ),
              const SizedBox(height: 10),
              _CompactSliderRow(
                label: i18n.pick('SPEED', '播放倍速'),
                valueText: '${_speed.toStringAsFixed(1)}x',
                value: _speed,
                min: 0.4,
                max: 2.2,
                accentColor: _secondaryColor,
                onChanged: (v) => setState(() => _speed = v),
              ),
              const SizedBox(height: 18),

              // Flutter Code Export Box
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _SectionLabel(i18n.pick('FLUTTER CODE', 'FLUTTER 用法代码')),
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: _copyCode,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _copiedCode
                                ? Icons.check_rounded
                                : Icons.copy_rounded,
                            size: 13,
                            color: _copiedCode
                                ? _secondaryColor
                                : theme.mutedForeground,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _copiedCode
                                ? i18n.pick('Copied', '已复制')
                                : i18n.pick('Copy Dart', '复制代码'),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: _copiedCode
                                  ? _secondaryColor
                                  : theme.foreground,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: theme.border),
                ),
                child: SelectableText(
                  _generatedCode(),
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.45,
                    fontFamily: 'monospace',
                    color: theme.foreground,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    if (embedded) return body;
    return SingleChildScrollView(child: body);
  }
}

class _IconGridTile extends StatefulWidget {
  const _IconGridTile({
    super.key,
    required this.icon,
    required this.selected,
    required this.isZh,
    required this.style,
    required this.stroke,
    required this.trigger,
    required this.iconSize,
    required this.speed,
    required this.primaryColor,
    required this.secondaryColor,
    required this.autoPlayOnce,
    required this.onSelect,
  });

  final BitsIconData icon;
  final bool selected;
  final bool isZh;
  final BitsIconStyle style;
  final BitsIconStroke stroke;
  final BitsIconTrigger trigger;
  final double iconSize;
  final double speed;
  final Color? primaryColor;
  final Color secondaryColor;
  final bool autoPlayOnce;
  final VoidCallback onSelect;

  @override
  State<_IconGridTile> createState() => _IconGridTileState();
}

class _IconGridTileState extends State<_IconGridTile> {
  final BitsIconController _ctrl = BitsIconController();
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoPlayOnce) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _ctrl.play(fromStart: true);
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final borderColor = widget.selected
        ? widget.secondaryColor
        : _hovered
            ? theme.foreground.withValues(alpha: 0.28)
            : theme.border;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) {
        setState(() => _hovered = true);
        if (widget.trigger == BitsIconTrigger.hover ||
            widget.trigger == BitsIconTrigger.loopOnHover) {
          _ctrl.play(fromStart: true);
        }
      },
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          _ctrl.play(fromStart: true);
          widget.onSelect();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            color: widget.selected
                ? widget.secondaryColor.withValues(alpha: 0.06)
                : theme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: borderColor,
              width: widget.selected ? 1.5 : 1.0,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: Center(
                  child: BitsIcon(
                    widget.icon,
                    size: widget.iconSize,
                    style: widget.style,
                    stroke: widget.stroke,
                    trigger: widget.trigger,
                    speed: widget.speed,
                    primaryColor: widget.primaryColor,
                    secondaryColor: widget.secondaryColor,
                    controller: _ctrl,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.isZh ? widget.icon.nameZh : widget.icon.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight:
                      widget.selected ? FontWeight.w600 : FontWeight.w500,
                  color: widget.selected
                      ? theme.foreground
                      : theme.mutedForeground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FlatPill extends StatefulWidget {
  const _FlatPill({
    required this.label,
    required this.active,
    required this.accentColor,
    required this.onTap,
    this.centered = false,
  });

  final String label;
  final bool active;
  final Color accentColor;
  final VoidCallback? onTap;
  final bool centered;

  @override
  State<_FlatPill> createState() => _FlatPillState();
}

class _FlatPillState extends State<_FlatPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          alignment: widget.centered ? Alignment.center : null,
          decoration: BoxDecoration(
            color: widget.active
                ? widget.accentColor.withValues(alpha: 0.12)
                : theme.background,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: widget.active
                  ? widget.accentColor
                  : _hovered
                      ? theme.foreground.withValues(alpha: 0.25)
                      : theme.border,
            ),
          ),
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: widget.active ? FontWeight.w600 : FontWeight.w500,
              color: widget.active ? theme.foreground : theme.mutedForeground,
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatefulWidget {
  const _CategoryChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  State<_CategoryChip> createState() => _CategoryChipState();
}

class _CategoryChipState extends State<_CategoryChip> {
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
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: widget.active ? theme.foreground : theme.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: widget.active
                  ? theme.foreground
                  : _hovered
                      ? theme.foreground.withValues(alpha: 0.3)
                      : theme.border,
            ),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: widget.active ? FontWeight.w600 : FontWeight.w500,
              color: widget.active ? theme.background : theme.mutedForeground,
            ),
          ),
        ),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.color,
    required this.isAdaptive,
    required this.selected,
    required this.borderColor,
    required this.ringColor,
    required this.onTap,
  });

  final Color color;
  final bool isAdaptive;
  final bool selected;
  final Color borderColor;
  final Color ringColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 24,
          height: 24,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? ringColor : borderColor,
              width: selected ? 1.8 : 1.0,
            ),
          ),
          child: Container(
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
            child: isAdaptive
                ? Center(
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: color.computeLuminance() > 0.5
                              ? const Color(0xFF09090B)
                              : const Color(0xFFFFFFFF),
                          width: 1.2,
                        ),
                      ),
                    ),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    return Text(
      text,
      style: TextStyle(
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.7,
        color: theme.mutedForeground,
      ),
    );
  }
}

class _CompactSliderRow extends StatelessWidget {
  const _CompactSliderRow({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.accentColor,
    required this.onChanged,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final Color accentColor;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _SectionLabel(label),
            Text(
              valueText,
              style: TextStyle(
                fontSize: 11.5,
                fontFamily: 'monospace',
                color: theme.foreground,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 2.5,
            activeTrackColor: accentColor,
            inactiveTrackColor: theme.border,
            thumbColor: accentColor,
            overlayShape: SliderComponentShape.noOverlay,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
          ),
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class _CheckerboardPainter extends CustomPainter {
  const _CheckerboardPainter({
    required this.lightColor,
    required this.darkColor,
  });

  final Color lightColor;
  final Color darkColor;

  @override
  void paint(Canvas canvas, Size size) {
    const cell = 10.0;
    final pLight = Paint()..color = lightColor;
    final pDark = Paint()..color = darkColor;
    canvas.drawRect(Offset.zero & size, pLight);
    for (double y = 0; y < size.height; y += cell) {
      final row = (y / cell).floor();
      for (double x = 0; x < size.width; x += cell) {
        final col = (x / cell).floor();
        if ((row + col).isOdd) {
          canvas.drawRect(Rect.fromLTWH(x, y, cell, cell), pDark);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CheckerboardPainter oldDelegate) =>
      oldDelegate.lightColor != lightColor ||
      oldDelegate.darkColor != darkColor;
}
