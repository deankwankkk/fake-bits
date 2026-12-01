import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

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

/// Attached context strip (files / docs / tables / code) with removable chips
/// and a sleek token-usage progress meter (`12.4K / 128K`).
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
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final used = _resolvedUsedTokens;
    final ratio = maxTokens <= 0 ? 0.0 : (used / maxTokens).clamp(0.0, 1.0);

    final meterColor = ratio >= 0.92
        ? theme.destructive
        : ratio >= 0.75
            ? theme.warning
            : theme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: theme.borderRadiusMd,
        border: Border.all(color: theme.border),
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
                          style: TextStyle(
                            color: theme.mutedForeground,
                            fontSize: 12,
                          ),
                        ),
                      )
                    : Wrap(
                        spacing: 6,
                        runSpacing: 6,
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
            Row(
              children: [
                Icon(
                  Icons.data_usage_rounded,
                  size: 13,
                  color: theme.mutedForeground,
                ),
                const SizedBox(width: 6),
                Text(
                  'Context window',
                  style: TextStyle(
                    color: theme.mutedForeground,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      height: 5,
                      color: theme.surfaceElevated,
                      alignment: Alignment.centerLeft,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          return AnimatedContainer(
                            duration: disableAnimations
                                ? Duration.zero
                                : const Duration(milliseconds: 240),
                            curve: Curves.easeOutCubic,
                            width: constraints.maxWidth * ratio,
                            height: 5,
                            decoration: BoxDecoration(
                              color: meterColor,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${formatTokens(used)} / ${formatTokens(maxTokens)}',
                  style: TextStyle(
                    color: ratio >= 0.75 ? meterColor : theme.foreground,
                    fontSize: 11,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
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

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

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
              : const Duration(milliseconds: 135),
          padding: const EdgeInsets.fromLTRB(8, 4.5, 6, 4.5),
          decoration: BoxDecoration(
            color: _hovered ? theme.surfaceHover : theme.surfaceElevated,
            borderRadius: theme.borderRadiusSm,
            border: Border.all(
              color: _hovered ? theme.borderStrong : theme.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.item.icon ?? _defaultIcon(widget.item.type),
                size: 13.5,
                color: theme.primary,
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
                  ),
                ),
              ),
              if (widget.item.tokens != null) ...[
                const SizedBox(width: 5),
                Text(
                  AiContextPillBar.formatTokens(widget.item.tokens!),
                  style: TextStyle(
                    color: theme.mutedForeground,
                    fontSize: 10.5,
                    fontFamily: 'monospace',
                    fontFeatures: const [FontFeature.tabularFigures()],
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
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: _closeHovered
                            ? theme.foreground.withValues(alpha: 0.12)
                            : Colors.transparent,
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
              : const Duration(milliseconds: 135),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
          decoration: BoxDecoration(
            color: _hovered
                ? theme.surfaceHover
                : theme.surfaceHover.withValues(alpha: 0.0),
            borderRadius: theme.borderRadiusSm,
            border: Border.all(
              color: _hovered ? theme.borderStrong : theme.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.add_rounded,
                size: 13.5,
                color: _hovered ? theme.foreground : theme.mutedForeground,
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
