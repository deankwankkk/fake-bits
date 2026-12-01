import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';
import 'ai_visual_effects.dart';

/// Kind of context source attached inside [AiContextPillBar].
enum AiContextItemType {
  file,
  document,
  table,
  code,
  url,
  image,
}

/// Descriptor for an attached context source inside [AiContextPillBar].
@immutable
class AiContextItem {
  const AiContextItem({
    required this.id,
    required this.label,
    this.type = AiContextItemType.file,
    this.tokens,
    this.removable = true,
    this.icon,
  });

  final String id;
  final String label;
  final AiContextItemType type;

  /// Optional estimated token count for this context item (e.g. `3200`).
  final int? tokens;
  final bool removable;
  final IconData? icon;
}

/// Attached context strip (files / docs / tables / code / urls / images) with
/// Cursor-inspired luminous semantic chips and a miniature gradient token
/// budget progress pill (`12.4K / 128K`).
class AiContextPillBar extends StatelessWidget {
  const AiContextPillBar({
    super.key,
    required this.items,
    this.onRemove,
    this.onItemTap,
    this.onAdd,
    this.addLabel = 'Add context',
    this.usedTokens,
    this.maxTokens = 128000,
    this.showTokenMeter = true,
    this.emptyLabel = 'No context attached',
  });

  final List<AiContextItem> items;
  final ValueChanged<AiContextItem>? onRemove;
  final ValueChanged<AiContextItem>? onItemTap;
  final VoidCallback? onAdd;
  final String addLabel;

  /// Explicit token total; when `null`, computed as the sum of [items] tokens.
  final int? usedTokens;
  final int maxTokens;
  final bool showTokenMeter;
  final String emptyLabel;

  int get _resolvedUsedTokens {
    if (usedTokens != null) return usedTokens!;
    var total = 0;
    for (final item in items) {
      total += item.tokens ?? 0;
    }
    return total;
  }

  static String formatTokens(int count) {
    if (count >= 1000000) {
      final m = count / 1000000.0;
      return '${m.toStringAsFixed(m >= 10 ? 0 : 1)}M';
    }
    if (count >= 1000) {
      final k = count / 1000.0;
      return '${k.toStringAsFixed(k >= 100 ? 0 : 1)}K';
    }
    return '$count';
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final used = _resolvedUsedTokens;
    final ratio = maxTokens <= 0 ? 0.0 : (used / maxTokens).clamp(0.0, 1.0);

    final isDanger = ratio >= 0.92;
    final isWarning = !isDanger && ratio >= 0.75;
    final meterAccent = isDanger
        ? theme.destructive
        : isWarning
            ? theme.warning
            : ai.cyan;
    final meterGradient = isDanger
        ? LinearGradient(colors: [theme.destructive, const Color(0xFFFB7185)])
        : isWarning
            ? LinearGradient(colors: [theme.warning, const Color(0xFFF97316)])
            : LinearGradient(colors: [ai.cyan, ai.violet, ai.emerald]);

    final containerBg = Color.lerp(
      theme.surface,
      ai.surfaceTint,
      theme.isDark ? 0.45 : 0.30,
    )!;
    final containerBorder = Color.lerp(
      theme.border,
      ai.cyan,
      theme.isDark ? 0.16 : 0.12,
    )!;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: containerBg,
        borderRadius: theme.borderRadiusMd,
        border: Border.all(color: containerBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: items.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          emptyLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: theme.mutedForeground,
                            fontSize: 12,
                          ),
                        ),
                      )
                    : Wrap(
                        spacing: 6.5,
                        runSpacing: 6.5,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          for (final item in items)
                            _ContextPill(
                              item: item,
                              onTap: onItemTap != null
                                  ? () => onItemTap!(item)
                                  : null,
                              onRemove: item.removable && onRemove != null
                                  ? () => onRemove!(item)
                                  : null,
                            ),
                          if (onAdd != null)
                            _AddContextPill(label: addLabel, onTap: onAdd!),
                        ],
                      ),
              ),
              if (items.isEmpty && onAdd != null) ...[
                const SizedBox(width: 8),
                _AddContextPill(label: addLabel, onTap: onAdd!),
              ],
            ],
          ),
          if (showTokenMeter) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: theme.surfaceElevated.withValues(
                  alpha: theme.isDark ? 0.72 : 0.85,
                ),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: Color.lerp(
                    theme.border,
                    meterAccent,
                    theme.isDark ? 0.28 : 0.22,
                  )!,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: meterAccent,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: meterAccent.withValues(alpha: 0.55),
                          blurRadius: 5,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    flex: 0,
                    child: Text(
                      'Context',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: theme.mutedForeground,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        height: 5.5,
                        color: theme.border.withValues(
                          alpha: theme.isDark ? 0.55 : 0.65,
                        ),
                        alignment: Alignment.centerLeft,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final fillW =
                                (constraints.maxWidth * ratio).clamp(0.0, constraints.maxWidth);
                            return AnimatedContainer(
                              duration: disableAnimations
                                  ? Duration.zero
                                  : const Duration(milliseconds: 260),
                              curve: Curves.easeOutCubic,
                              width: fillW,
                              height: 5.5,
                              decoration: BoxDecoration(
                                gradient: meterGradient,
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: fillW > 2
                                    ? [
                                        BoxShadow(
                                          color: meterAccent.withValues(
                                            alpha: theme.isDark ? 0.45 : 0.25,
                                          ),
                                          blurRadius: 6,
                                        ),
                                      ]
                                    : null,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Flexible(
                    flex: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: meterAccent.withValues(
                          alpha: theme.isDark ? 0.14 : 0.10,
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${formatTokens(used)} / ${formatTokens(maxTokens)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isDanger || isWarning
                              ? meterAccent
                              : (theme.isDark
                                  ? Color.lerp(ai.cyan, Colors.white, 0.35)!
                                  : theme.foreground),
                          fontSize: 10.5,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ContextPill extends StatefulWidget {
  const _ContextPill({
    required this.item,
    this.onTap,
    this.onRemove,
  });

  final AiContextItem item;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  @override
  State<_ContextPill> createState() => _ContextPillState();
}

class _ContextPillState extends State<_ContextPill> {
  bool _hovered = false;
  bool _closeHovered = false;

  IconData _defaultIcon(AiContextItemType type) => switch (type) {
        AiContextItemType.file => Icons.insert_drive_file_outlined,
        AiContextItemType.document => Icons.description_outlined,
        AiContextItemType.table => Icons.table_chart_outlined,
        AiContextItemType.code => Icons.code_rounded,
        AiContextItemType.url => Icons.link_rounded,
        AiContextItemType.image => Icons.image_outlined,
      };

  Color _accentFor(
    AiContextItemType type,
    AiNeuralColors ai,
    bool isDark,
  ) =>
      switch (type) {
        AiContextItemType.file => ai.cyan,
        AiContextItemType.document => Color.lerp(ai.cyan, ai.violet, 0.35)!,
        AiContextItemType.url => ai.violet,
        AiContextItemType.image => ai.emerald,
        AiContextItemType.code =>
          isDark ? const Color(0xFFF59E0B) : const Color(0xFFD97706),
        AiContextItemType.table => Color.lerp(ai.emerald, ai.cyan, 0.4)!,
      };

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final accent = _accentFor(widget.item.type, ai, theme.isDark);
    final iconColor = theme.isDark
        ? Color.lerp(accent, Colors.white, 0.22)!
        : Color.lerp(accent, Colors.black, 0.24)!;

    final chipBg = Color.lerp(
      theme.surfaceElevated,
      accent,
      _hovered
          ? (theme.isDark ? 0.16 : 0.10)
          : (theme.isDark ? 0.08 : 0.05),
    )!;
    final chipBorder = accent.withValues(
      alpha: _hovered
          ? (theme.isDark ? 0.58 : 0.48)
          : (theme.isDark ? 0.28 : 0.24),
    );

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 145),
          padding: const EdgeInsets.fromLTRB(5.5, 4, 6.5, 4),
          decoration: BoxDecoration(
            color: chipBg,
            borderRadius: theme.borderRadiusSm,
            border: Border.all(color: chipBorder),
            boxShadow: _hovered
                ? [
                    BoxShadow(
                      color: accent.withValues(
                        alpha: theme.isDark ? 0.24 : 0.12,
                      ),
                      blurRadius: 10,
                      spreadRadius: -1,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Crisp semantic micro-icon badge
              Container(
                width: 19,
                height: 19,
                decoration: BoxDecoration(
                  color: accent.withValues(
                    alpha: theme.isDark ? 0.22 : 0.14,
                  ),
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(
                    color: accent.withValues(
                      alpha: theme.isDark ? 0.38 : 0.28,
                    ),
                    width: 0.8,
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  widget.item.icon ?? _defaultIcon(widget.item.type),
                  size: 12,
                  color: iconColor,
                ),
              ),
              const SizedBox(width: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: Text(
                  widget.item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.foreground,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
              if (widget.item.tokens != null) ...[
                const SizedBox(width: 5.5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4.5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(
                      alpha: theme.isDark ? 0.14 : 0.09,
                    ),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    AiContextPillBar.formatTokens(widget.item.tokens!),
                    style: TextStyle(
                      color: iconColor.withValues(alpha: 0.9),
                      fontSize: 10,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
              if (widget.onRemove != null) ...[
                const SizedBox(width: 4),
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  onEnter: (_) => setState(() => _closeHovered = true),
                  onExit: (_) => setState(() => _closeHovered = false),
                  child: GestureDetector(
                    onTap: widget.onRemove,
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedContainer(
                      duration: disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 120),
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        color: _closeHovered
                            ? accent.withValues(
                                alpha: theme.isDark ? 0.26 : 0.18,
                              )
                            : accent.withValues(alpha: 0.0),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 12,
                        color: _closeHovered
                            ? theme.foreground
                            : theme.mutedForeground,
                      ),
                    ),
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

class _AddContextPill extends StatefulWidget {
  const _AddContextPill({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  State<_AddContextPill> createState() => _AddContextPillState();
}

class _AddContextPillState extends State<_AddContextPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 8.5, vertical: 5),
          decoration: BoxDecoration(
            color: _hovered
                ? ai.cyan.withValues(alpha: theme.isDark ? 0.12 : 0.08)
                : ai.cyan.withValues(alpha: 0.0),
            borderRadius: theme.borderRadiusSm,
            border: Border.all(
              color: _hovered
                  ? ai.cyan.withValues(alpha: theme.isDark ? 0.52 : 0.42)
                  : theme.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.add_rounded,
                size: 13.5,
                color: _hovered ? ai.cyan : theme.mutedForeground,
              ),
              const SizedBox(width: 4),
              Text(
                widget.label,
                style: TextStyle(
                  color: _hovered ? theme.foreground : theme.mutedForeground,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
