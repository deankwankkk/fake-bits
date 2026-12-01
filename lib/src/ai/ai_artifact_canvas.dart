import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';
import 'ai_visual_effects.dart';

/// Active viewport layout mode for [AiArtifactCanvas].
enum AiArtifactViewMode {
  preview,
  code,
  split,
}

/// Immutable snapshot of a generated artifact iteration for [AiArtifactCanvas].
@immutable
class AiArtifactVersion {
  const AiArtifactVersion({
    required this.versionLabel,
    required this.summary,
    required this.code,
    required this.previewBuilder,
    this.timestamp = 'Just now',
  });

  final String versionLabel;
  final String summary;
  final String code;
  final WidgetBuilder previewBuilder;
  final String timestamp;
}

/// Claude Artifacts / v0-inspired live interactive split-pane workbench with
/// version history pills, responsive preview framing, syntax-highlighted code,
/// and draggable split-pane handle.
///
/// Features:
/// - **Top Neural Workbench Toolbar**: glowing artifact emblem, title,
///   interactive Version Pill Switcher (`v1 · v2 · v3`), segmented view mode
///   selector (`Preview` / `Code` / `Split`), viewport switcher
///   (`Desktop` / `Compact`), and 1-click Copy confirmation (`Copied ✓`).
/// - **Dual-Workbench Body**:
///   - `preview`: renders [AiArtifactVersion.previewBuilder] on a dotted neural
///     canvas stage with smooth Desktop ↔ Compact device framing.
///   - `code`: renders dark/light calibrated syntax-highlighted numbered code
///     with smooth horizontal & vertical scroll.
///   - `split`: interactive draggable neural split handle (`0.30`–`0.70` ratio,
///     double-tap to reset), automatically falling back to a clean vertical
///     stack below `520px` width to guarantee zero layout overflow.
/// - **Bottom Version Telemetry Footer**: diff summary note, line count, and
///   timestamp.
class AiArtifactCanvas extends StatefulWidget {
  const AiArtifactCanvas({
    super.key,
    required this.title,
    this.language = 'dart',
    required this.versions,
    this.initialVersionIndex,
    this.initialMode = AiArtifactViewMode.split,
    this.height = 440,
    this.onCopy,
    this.onDownload,
  });

  final String title;
  final String language;
  final List<AiArtifactVersion> versions;
  final int? initialVersionIndex;
  final AiArtifactViewMode initialMode;
  final double height;
  final VoidCallback? onCopy;
  final VoidCallback? onDownload;

  @override
  State<AiArtifactCanvas> createState() => _AiArtifactCanvasState();
}

class _AiArtifactCanvasState extends State<AiArtifactCanvas> {
  late int _versionIndex;
  late AiArtifactViewMode _mode;
  bool _compactViewport = false;
  double _splitRatio = 0.50;
  bool _draggingSplit = false;
  bool _hoveringSplit = false;
  bool _copied = false;
  bool _downloaded = false;
  Timer? _copyTimer;
  Timer? _downloadTimer;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _versionIndex = _resolveInitialIndex(
      widget.initialVersionIndex,
      widget.versions.length,
    );
  }

  @override
  void didUpdateWidget(covariant AiArtifactCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialMode != widget.initialMode) {
      _mode = widget.initialMode;
    }
    if (widget.versions.isEmpty) {
      _versionIndex = 0;
    } else if (_versionIndex >= widget.versions.length) {
      _versionIndex = widget.versions.length - 1;
    }
  }

  @override
  void dispose() {
    _copyTimer?.cancel();
    _downloadTimer?.cancel();
    super.dispose();
  }

  int _resolveInitialIndex(int? requested, int count) {
    if (count <= 0) return 0;
    if (requested == null) return count - 1;
    return requested.clamp(0, count - 1);
  }

  AiArtifactVersion? get _activeVersion =>
      widget.versions.isEmpty ? null : widget.versions[_versionIndex];

  Future<void> _handleCopy() async {
    final active = _activeVersion;
    if (active == null) return;
    await Clipboard.setData(ClipboardData(text: active.code));
    widget.onCopy?.call();
    if (!mounted) return;
    setState(() => _copied = true);
    _copyTimer?.cancel();
    _copyTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  void _handleDownload() {
    widget.onDownload?.call();
    setState(() => _downloaded = true);
    _downloadTimer?.cancel();
    _downloadTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _downloaded = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final isDark = theme.isDark;
    final active = _activeVersion;

    final shellBg = isDark
        ? Color.lerp(theme.background, ai.surfaceTint, 0.58)!
        : Color.lerp(theme.surface, ai.surfaceTint, 0.24)!;
    final borderColor = Color.lerp(
      theme.border,
      ai.cyan,
      isDark ? 0.22 : 0.16,
    )!;
    final radius = BorderRadius.circular(math.max(theme.radiusLg, 14.0));

    return Container(
      decoration: BoxDecoration(
        color: shellBg,
        borderRadius: radius,
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : ai.cyan).withValues(
              alpha: isDark ? 0.30 : 0.08,
            ),
            blurRadius: isDark ? 22 : 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          (math.max(theme.radiusLg, 14.0) - 1).clamp(0.0, 999.0),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1.5px top neural gradient hairline
            Container(
              height: 1.5,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [ai.cyan, ai.violet, ai.emerald],
                ),
              ),
            ),

            // 1. Top Neural Workbench Toolbar
            _WorkbenchToolbar(
              title: widget.title,
              language: widget.language,
              versions: widget.versions,
              selectedVersionIndex: _versionIndex,
              mode: _mode,
              compactViewport: _compactViewport,
              copied: _copied,
              downloaded: _downloaded,
              showDownload: widget.onDownload != null,
              theme: theme,
              ai: ai,
              onSelectVersion: (idx) => setState(() => _versionIndex = idx),
              onSelectMode: (m) => setState(() => _mode = m),
              onToggleViewport: (compact) =>
                  setState(() => _compactViewport = compact),
              onCopy: _handleCopy,
              onDownload: _handleDownload,
            ),

            // 2. Dual-Workbench Body
            SizedBox(
              height: widget.height,
              child: active == null
                  ? Center(
                      child: Text(
                        'No artifact versions available.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: theme.mutedForeground,
                        ),
                      ),
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final maxW = constraints.maxWidth.isFinite
                            ? constraints.maxWidth
                            : 640.0;
                        return _buildBody(
                          context: context,
                          version: active,
                          maxWidth: maxW,
                          theme: theme,
                          ai: ai,
                        );
                      },
                    ),
            ),

            // 3. Bottom Version Telemetry Footer
            if (active != null)
              _VersionTelemetryFooter(
                version: active,
                language: widget.language,
                mode: _mode,
                splitRatio: _splitRatio,
                theme: theme,
                ai: ai,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody({
    required BuildContext context,
    required AiArtifactVersion version,
    required double maxWidth,
    required BitsThemeData theme,
    required AiNeuralColors ai,
  }) {
    switch (_mode) {
      case AiArtifactViewMode.preview:
        return _PreviewStagePane(
          version: version,
          compactViewport: _compactViewport,
          theme: theme,
          ai: ai,
        );
      case AiArtifactViewMode.code:
        return _CodeStagePane(
          code: version.code,
          language: widget.language,
          theme: theme,
          ai: ai,
        );
      case AiArtifactViewMode.split:
        // Responsive fallback below 520px to guarantee zero RenderFlex overflow
        if (maxWidth < 520) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 5,
                child: _PreviewStagePane(
                  version: version,
                  compactViewport: _compactViewport,
                  theme: theme,
                  ai: ai,
                ),
              ),
              Container(
                height: 22,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: theme.surfaceElevated,
                  border: Border.symmetric(
                    horizontal: BorderSide(color: theme.border),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.code_rounded,
                      size: 12,
                      color: ai.cyan,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        'SOURCE · ${widget.language.toUpperCase()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: theme.mutedForeground,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 5,
                child: _CodeStagePane(
                  code: version.code,
                  language: widget.language,
                  theme: theme,
                  ai: ai,
                ),
              ),
            ],
          );
        }

        const handleWidth = 14.0;
        final usableWidth = math.max(100.0, maxWidth - handleWidth);
        final leftWidth = (usableWidth * _splitRatio).clamp(
          usableWidth * 0.30,
          usableWidth * 0.70,
        );
        final rightWidth = math.max(80.0, usableWidth - leftWidth);

        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: leftWidth,
              child: _PreviewStagePane(
                version: version,
                compactViewport: _compactViewport,
                theme: theme,
                ai: ai,
              ),
            ),
            // Draggable Neural Split Handle
            MouseRegion(
              cursor: SystemMouseCursors.resizeColumn,
              onEnter: (_) => setState(() => _hoveringSplit = true),
              onExit: (_) => setState(() => _hoveringSplit = false),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (_) =>
                    setState(() => _draggingSplit = true),
                onHorizontalDragUpdate: (details) {
                  setState(() {
                    _splitRatio = (_splitRatio + details.delta.dx / usableWidth)
                        .clamp(0.30, 0.70);
                  });
                },
                onHorizontalDragEnd: (_) =>
                    setState(() => _draggingSplit = false),
                onHorizontalDragCancel: () =>
                    setState(() => _draggingSplit = false),
                onDoubleTap: () => setState(() => _splitRatio = 0.50),
                child: _NeuralSplitHandle(
                  width: handleWidth,
                  active: _draggingSplit || _hoveringSplit,
                  theme: theme,
                  ai: ai,
                ),
              ),
            ),
            SizedBox(
              width: rightWidth,
              child: _CodeStagePane(
                code: version.code,
                language: widget.language,
                theme: theme,
                ai: ai,
              ),
            ),
          ],
        );
    }
  }
}

class _WorkbenchToolbar extends StatelessWidget {
  const _WorkbenchToolbar({
    required this.title,
    required this.language,
    required this.versions,
    required this.selectedVersionIndex,
    required this.mode,
    required this.compactViewport,
    required this.copied,
    required this.downloaded,
    required this.showDownload,
    required this.theme,
    required this.ai,
    required this.onSelectVersion,
    required this.onSelectMode,
    required this.onToggleViewport,
    required this.onCopy,
    required this.onDownload,
  });

  final String title;
  final String language;
  final List<AiArtifactVersion> versions;
  final int selectedVersionIndex;
  final AiArtifactViewMode mode;
  final bool compactViewport;
  final bool copied;
  final bool downloaded;
  final bool showDownload;
  final BitsThemeData theme;
  final AiNeuralColors ai;
  final ValueChanged<int> onSelectVersion;
  final ValueChanged<AiArtifactViewMode> onSelectMode;
  final ValueChanged<bool> onToggleViewport;
  final VoidCallback onCopy;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final isDark = theme.isDark;
    final headerBg = isDark
        ? Color.lerp(theme.surfaceElevated, ai.surfaceTint, 0.45)!
        : Color.lerp(theme.surfaceElevated, ai.surfaceTint, 0.30)!;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: headerBg,
        border: Border(
          bottom: BorderSide(color: theme.border.withValues(alpha: 0.9)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Top row: Glowing Artifact Icon + Title + Copy/Download actions
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      ai.cyan.withValues(alpha: isDark ? 0.28 : 0.18),
                      ai.violet.withValues(alpha: isDark ? 0.24 : 0.16),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: ai.cyan.withValues(alpha: isDark ? 0.48 : 0.36),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: ai.cyan.withValues(alpha: isDark ? 0.24 : 0.12),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Icon(
                  Icons.auto_awesome_mosaic_rounded,
                  size: 14,
                  color: isDark
                      ? Color.lerp(ai.cyan, Colors.white, 0.28)!
                      : Color.lerp(ai.cyan, theme.foreground, 0.28)!,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: theme.foreground,
                          letterSpacing: -0.1,
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: ai.cyan.withValues(alpha: isDark ? 0.16 : 0.10),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: ai.cyan.withValues(alpha: 0.28),
                        ),
                      ),
                      child: Text(
                        language.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? Color.lerp(ai.cyan, Colors.white, 0.28)!
                              : Color.lerp(ai.cyan, theme.foreground, 0.30)!,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _ToolbarActionPill(
                icon: copied ? Icons.check_rounded : Icons.copy_rounded,
                label: copied ? 'Copied ✓' : 'Copy',
                accent: copied ? ai.emerald : ai.cyan,
                active: copied,
                theme: theme,
                onTap: onCopy,
              ),
              if (showDownload) ...[
                const SizedBox(width: 6),
                _ToolbarActionPill(
                  icon: downloaded
                      ? Icons.check_rounded
                      : Icons.download_rounded,
                  label: downloaded ? 'Saved' : '',
                  accent: downloaded ? ai.emerald : theme.mutedForeground,
                  active: downloaded,
                  theme: theme,
                  onTap: onDownload,
                ),
              ],
            ],
          ),
          const SizedBox(height: 9),

          // Control ribbon: Version Switcher + View Mode Segmented Pill + Viewport Toggle
          Wrap(
            spacing: 8,
            runSpacing: 7,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // Interactive Version Pill Switcher (v1 · v2 · v3)
              if (versions.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    color: theme.surface.withValues(alpha: isDark ? 0.65 : 0.90),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: theme.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (int i = 0; i < versions.length; i++)
                        _SegmentedMiniTab(
                          label: versions[i].versionLabel,
                          selected: i == selectedVersionIndex,
                          accent: ai.violet,
                          theme: theme,
                          onTap: () => onSelectVersion(i),
                        ),
                    ],
                  ),
                ),

              // View Mode Segmented Pill (Preview / Code / Split)
              Container(
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  color: theme.surface.withValues(alpha: isDark ? 0.65 : 0.90),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: theme.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _SegmentedMiniTab(
                      icon: Icons.visibility_outlined,
                      label: 'Preview',
                      selected: mode == AiArtifactViewMode.preview,
                      accent: ai.cyan,
                      theme: theme,
                      onTap: () => onSelectMode(AiArtifactViewMode.preview),
                    ),
                    _SegmentedMiniTab(
                      icon: Icons.code_rounded,
                      label: 'Code',
                      selected: mode == AiArtifactViewMode.code,
                      accent: ai.cyan,
                      theme: theme,
                      onTap: () => onSelectMode(AiArtifactViewMode.code),
                    ),
                    _SegmentedMiniTab(
                      icon: Icons.vertical_split_rounded,
                      label: 'Split',
                      selected: mode == AiArtifactViewMode.split,
                      accent: ai.cyan,
                      theme: theme,
                      onTap: () => onSelectMode(AiArtifactViewMode.split),
                    ),
                  ],
                ),
              ),

              // Viewport Toggle (Desktop / Compact)
              if (mode != AiArtifactViewMode.code)
                Container(
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    color: theme.surface.withValues(alpha: isDark ? 0.65 : 0.90),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: theme.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _SegmentedMiniTab(
                        icon: Icons.desktop_mac_outlined,
                        label: 'Desktop',
                        selected: !compactViewport,
                        accent: ai.emerald,
                        theme: theme,
                        onTap: () => onToggleViewport(false),
                      ),
                      _SegmentedMiniTab(
                        icon: Icons.smartphone_rounded,
                        label: 'Compact',
                        selected: compactViewport,
                        accent: ai.emerald,
                        theme: theme,
                        onTap: () => onToggleViewport(true),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SegmentedMiniTab extends StatefulWidget {
  const _SegmentedMiniTab({
    this.icon,
    required this.label,
    required this.selected,
    required this.accent,
    required this.theme,
    required this.onTap,
  });

  final IconData? icon;
  final String label;
  final bool selected;
  final Color accent;
  final BitsThemeData theme;
  final VoidCallback onTap;

  @override
  State<_SegmentedMiniTab> createState() => _SegmentedMiniTabState();
}

class _SegmentedMiniTabState extends State<_SegmentedMiniTab> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = widget.theme.isDark;
    final bg = widget.selected
        ? widget.accent.withValues(alpha: isDark ? 0.24 : 0.14)
        : (_hovered
            ? widget.theme.surfaceHover.withValues(alpha: 0.7)
            : widget.theme.surface.withValues(alpha: 0.0));
    final fg = widget.selected
        ? (isDark
            ? Color.lerp(widget.accent, Colors.white, 0.34)!
            : Color.lerp(widget.accent, widget.theme.foreground, 0.28)!)
        : widget.theme.mutedForeground;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: 12, color: fg),
                const SizedBox(width: 4),
              ],
              Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight:
                      widget.selected ? FontWeight.w700 : FontWeight.w500,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolbarActionPill extends StatefulWidget {
  const _ToolbarActionPill({
    required this.icon,
    required this.label,
    required this.accent,
    required this.active,
    required this.theme,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final bool active;
  final BitsThemeData theme;
  final VoidCallback onTap;

  @override
  State<_ToolbarActionPill> createState() => _ToolbarActionPillState();
}

class _ToolbarActionPillState extends State<_ToolbarActionPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = widget.theme.isDark;
    final bg = widget.active
        ? widget.accent.withValues(alpha: isDark ? 0.22 : 0.14)
        : (_hovered
            ? widget.theme.surfaceHover
            : widget.theme.surface.withValues(alpha: isDark ? 0.72 : 0.92));
    final border = widget.active
        ? widget.accent.withValues(alpha: isDark ? 0.62 : 0.45)
        : (_hovered ? widget.theme.borderStrong : widget.theme.border);
    final fg = widget.active
        ? (isDark
            ? Color.lerp(widget.accent, Colors.white, 0.30)!
            : Color.lerp(widget.accent, widget.theme.foreground, 0.25)!)
        : widget.theme.foreground;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: EdgeInsets.symmetric(
            horizontal: widget.label.isEmpty ? 7 : 9,
            vertical: 5,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 13, color: fg),
              if (widget.label.isNotEmpty) ...[
                const SizedBox(width: 4.5),
                Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Dotted neural canvas stage hosting the live rendered artifact preview.
class _PreviewStagePane extends StatelessWidget {
  const _PreviewStagePane({
    required this.version,
    required this.compactViewport,
    required this.theme,
    required this.ai,
  });

  final AiArtifactVersion version;
  final bool compactViewport;
  final BitsThemeData theme;
  final AiNeuralColors ai;

  @override
  Widget build(BuildContext context) {
    final isDark = theme.isDark;
    final stageBg = isDark
        ? Color.lerp(theme.background, ai.surfaceTint, 0.42)!
        : Color.lerp(theme.background, ai.surfaceTint, 0.45)!;

    return ClipRect(
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _DottedStagePainter(
                background: stageBg,
                dotColor:
                    theme.borderStrong.withValues(alpha: isDark ? 0.28 : 0.42),
                glowColor: ai.cyan.withValues(alpha: isDark ? 0.08 : 0.06),
              ),
            ),
          ),
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final maxW = constraints.maxWidth.isFinite
                    ? constraints.maxWidth
                    : 480.0;
                final targetW = compactViewport
                    ? math.min(320.0, math.max(180.0, maxW - 24.0))
                    : math.max(180.0, maxW - 24.0);

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: Center(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      width: targetW,
                      decoration: BoxDecoration(
                        color: theme.surface,
                        borderRadius: BorderRadius.circular(
                          compactViewport ? 20 : theme.radiusMd,
                        ),
                        border: Border.all(
                          color: compactViewport
                              ? Color.lerp(theme.borderStrong, ai.emerald, 0.35)!
                              : theme.border,
                          width: compactViewport ? 1.5 : 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: isDark ? 0.32 : 0.07,
                            ),
                            blurRadius: compactViewport ? 20 : 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          (compactViewport ? 18.5 : theme.radiusMd - 1)
                              .clamp(0.0, 999.0),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Subtle preview frame bezel bar
                            Container(
                              height: 24,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: theme.surfaceElevated,
                                border: Border(
                                  bottom: BorderSide(color: theme.border),
                                ),
                              ),
                              child: Row(
                                children: [
                                  _trafficDot(theme.destructive.withValues(alpha: 0.7)),
                                  const SizedBox(width: 4.5),
                                  _trafficDot(theme.warning.withValues(alpha: 0.7)),
                                  const SizedBox(width: 4.5),
                                  _trafficDot(theme.success.withValues(alpha: 0.7)),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      compactViewport
                                          ? 'Compact · 320px'
                                          : 'Live Preview · ${version.versionLabel}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontFamily: 'monospace',
                                        color: theme.mutedForeground,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: KeyedSubtree(
                                key: ValueKey(version.versionLabel),
                                child: version.previewBuilder(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _trafficDot(Color color) => Container(
        width: 6.5,
        height: 6.5,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      );
}

class _DottedStagePainter extends CustomPainter {
  const _DottedStagePainter({
    required this.background,
    required this.dotColor,
    required this.glowColor,
  });

  final Color background;
  final Color dotColor;
  final Color glowColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = background);

    // Subtle neural spotlight in top center
    final center = Offset(size.width * 0.5, 0);
    final r = math.max(size.width, size.height) * 0.85;
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [glowColor, glowColor.withValues(alpha: 0.0)],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );

    final dotPaint = Paint()..color = dotColor;
    const step = 18.0;
    for (double x = step * 0.5; x < size.width; x += step) {
      for (double y = step * 0.5; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 0.9, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DottedStagePainter oldDelegate) =>
      oldDelegate.background != background ||
      oldDelegate.dotColor != dotColor ||
      oldDelegate.glowColor != glowColor;
}

/// Interactive center drag handle between Preview and Code panes.
class _NeuralSplitHandle extends StatelessWidget {
  const _NeuralSplitHandle({
    required this.width,
    required this.active,
    required this.theme,
    required this.ai,
  });

  final double width;
  final bool active;
  final BitsThemeData theme;
  final AiNeuralColors ai;

  @override
  Widget build(BuildContext context) {
    final isDark = theme.isDark;
    final trackBg = active
        ? ai.cyan.withValues(alpha: isDark ? 0.14 : 0.09)
        : theme.surfaceElevated.withValues(alpha: 0.55);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      width: width,
      decoration: BoxDecoration(
        color: trackBg,
        border: Border.symmetric(
          vertical: BorderSide(
            color: active
                ? ai.cyan.withValues(alpha: 0.55)
                : theme.border.withValues(alpha: 0.9),
          ),
        ),
      ),
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          width: 4,
          height: active ? 44 : 30,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: active
                  ? [ai.cyan, ai.violet]
                  : [
                      theme.borderStrong,
                      theme.borderStrong,
                    ],
            ),
            boxShadow: [
              BoxShadow(
                color: ai.cyan.withValues(alpha: active ? 0.45 : 0.0),
                blurRadius: active ? 8 : 0,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Syntax-highlighted numbered code pane with smooth horizontal and vertical
/// scrolling.
class _CodeStagePane extends StatelessWidget {
  const _CodeStagePane({
    required this.code,
    required this.language,
    required this.theme,
    required this.ai,
  });

  final String code;
  final String language;
  final BitsThemeData theme;
  final AiNeuralColors ai;

  @override
  Widget build(BuildContext context) {
    final isDark = theme.isDark;
    final lines = code.split('\n');
    final gutterW = (lines.length.toString().length * 8.5) + 24.0;
    final codeBg = isDark
        ? Color.lerp(theme.background, ai.surfaceTint, 0.35)!
        : Color.lerp(theme.surface, ai.surfaceTint, 0.16)!;

    return Container(
      color: codeBg,
      child: Scrollbar(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int i = 0; i < lines.length; i++)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: gutterW,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: Text(
                            '${i + 1}',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.55,
                              fontFamily: 'monospace',
                              color: theme.mutedForeground
                                  .withValues(alpha: 0.55),
                            ),
                          ),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 18.6,
                        color: theme.border.withValues(alpha: 0.55),
                      ),
                      const SizedBox(width: 12),
                      Padding(
                        padding: const EdgeInsets.only(right: 18),
                        child: SelectableText.rich(
                          _highlightLine(lines[i], theme, ai),
                          style: const TextStyle(
                            fontSize: 12.2,
                            height: 1.55,
                            fontFamily: 'monospace',
                          ),
                        ),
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

  TextSpan _highlightLine(String line, BitsThemeData theme, AiNeuralColors ai) {
    final isDark = theme.isDark;
    final baseStyle = TextStyle(color: theme.foreground);
    final commentColor = theme.mutedForeground.withValues(alpha: 0.78);
    final keywordColor = isDark
        ? Color.lerp(ai.violet, Colors.white, 0.22)!
        : Color.lerp(ai.violet, const Color(0xFF3B0764), 0.30)!;
    final stringColor = isDark
        ? Color.lerp(ai.emerald, Colors.white, 0.20)!
        : Color.lerp(ai.emerald, const Color(0xFF064E3B), 0.35)!;
    final typeColor = isDark
        ? Color.lerp(ai.cyan, Colors.white, 0.20)!
        : Color.lerp(ai.cyan, const Color(0xFF0C4A6E), 0.36)!;
    final numberColor = isDark
        ? const Color(0xFFFBBF24)
        : const Color(0xFFB45309);

    final trimmed = line.trimLeft();
    if (trimmed.startsWith('//') || trimmed.startsWith('#')) {
      return TextSpan(
        text: line,
        style: TextStyle(color: commentColor, fontStyle: FontStyle.italic),
      );
    }

    final tokenPattern = RegExp(
      r"""(//.*$)|('(?:\\.|[^'\\])*'|"(?:\\.|[^"\\])*")|\b(import|export|class|enum|final|const|var|void|return|if|else|for|while|switch|case|default|extends|implements|with|override|async|await|required|super|this|true|false|null|new|static|late|function|let|interface|type)\b|\b([A-Z][A-Za-z0-9_]*)\b|\b(\d+(?:\.\d+)?)\b""",
    );

    final spans = <TextSpan>[];
    int cursor = 0;
    for (final match in tokenPattern.allMatches(line)) {
      if (match.start > cursor) {
        spans.add(
          TextSpan(text: line.substring(cursor, match.start), style: baseStyle),
        );
      }
      final text = match.group(0)!;
      if (match.group(1) != null) {
        spans.add(
          TextSpan(
            text: text,
            style: TextStyle(color: commentColor, fontStyle: FontStyle.italic),
          ),
        );
      } else if (match.group(2) != null) {
        spans.add(TextSpan(text: text, style: TextStyle(color: stringColor)));
      } else if (match.group(3) != null) {
        spans.add(
          TextSpan(
            text: text,
            style: TextStyle(
              color: keywordColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      } else if (match.group(4) != null) {
        spans.add(TextSpan(text: text, style: TextStyle(color: typeColor)));
      } else if (match.group(5) != null) {
        spans.add(TextSpan(text: text, style: TextStyle(color: numberColor)));
      } else {
        spans.add(TextSpan(text: text, style: baseStyle));
      }
      cursor = match.end;
    }

    if (cursor < line.length) {
      spans.add(TextSpan(text: line.substring(cursor), style: baseStyle));
    }
    return TextSpan(children: spans, style: baseStyle);
  }
}

class _VersionTelemetryFooter extends StatelessWidget {
  const _VersionTelemetryFooter({
    required this.version,
    required this.language,
    required this.mode,
    required this.splitRatio,
    required this.theme,
    required this.ai,
  });

  final AiArtifactVersion version;
  final String language;
  final AiArtifactViewMode mode;
  final double splitRatio;
  final BitsThemeData theme;
  final AiNeuralColors ai;

  @override
  Widget build(BuildContext context) {
    final isDark = theme.isDark;
    final lineCount = version.code.isEmpty ? 0 : version.code.split('\n').length;
    final lineLabel = lineCount == 1 ? '1 line' : '$lineCount lines';
    final leftPct = (splitRatio * 100).round();
    final rightPct = 100 - leftPct;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark
            ? Color.lerp(theme.surfaceElevated, ai.surfaceTint, 0.38)!
            : Color.lerp(theme.surfaceElevated, ai.surfaceTint, 0.24)!,
        border: Border(
          top: BorderSide(color: theme.border.withValues(alpha: 0.9)),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: ai.violet.withValues(alpha: isDark ? 0.22 : 0.13),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              version.versionLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontFamily: 'monospace',
                fontWeight: FontWeight.w700,
                color: isDark
                    ? Color.lerp(ai.violet, Colors.white, 0.32)!
                    : Color.lerp(ai.violet, theme.foreground, 0.28)!,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              version.summary,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                color: theme.foreground.withValues(alpha: 0.90),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            flex: 0,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (mode == AiArtifactViewMode.split) ...[
                    Text(
                      '$leftPct/$rightPct',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontFamily: 'monospace',
                        color: theme.mutedForeground,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    lineLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontFamily: 'monospace',
                      color: theme.mutedForeground,
                    ),
                  ),
                  if (version.timestamp.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Text(
                      '· ${version.timestamp}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: theme.mutedForeground,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
