import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Immutable task entry displayed inside [BitsChecklistWidget].
@immutable
class BitsChecklistItem {
  const BitsChecklistItem({
    required this.id,
    required this.title,
    this.completed = false,
  });

  final String id;
  final String title;
  final bool completed;

  BitsChecklistItem copyWith({
    String? id,
    String? title,
    bool? completed,
  }) {
    return BitsChecklistItem(
      id: id ?? this.id,
      title: title ?? this.title,
      completed: completed ?? this.completed,
    );
  }
}

/// Compact interactive task checklist micro-widget with a completion progress
/// bar, smooth animated strikethrough toggle, item removal, and an inline
/// quick-add input.
class BitsChecklistWidget extends StatefulWidget {
  const BitsChecklistWidget({
    super.key,
    this.title = 'Today',
    this.initialItems,
    this.placeholder = 'Add a task...',
    this.showQuickAdd = true,
    this.onChanged,
    this.width,
  });

  final String title;
  final List<BitsChecklistItem>? initialItems;
  final String placeholder;
  final bool showQuickAdd;
  final ValueChanged<List<BitsChecklistItem>>? onChanged;
  final double? width;

  @override
  State<BitsChecklistWidget> createState() => _BitsChecklistWidgetState();
}

class _BitsChecklistWidgetState extends State<BitsChecklistWidget> {
  static const List<BitsChecklistItem> _defaultItems = [
    BitsChecklistItem(
      id: '1',
      title: 'Finalize typography scale tokens',
      completed: true,
    ),
    BitsChecklistItem(
      id: '2',
      title: 'Audit light & dark contrast ratios',
      completed: true,
    ),
    BitsChecklistItem(
      id: '3',
      title: 'Review motion reduced-state paths',
      completed: false,
    ),
    BitsChecklistItem(
      id: '4',
      title: 'Ship release notes draft',
      completed: false,
    ),
  ];

  late List<BitsChecklistItem> _items;
  late final TextEditingController _inputController;
  late final FocusNode _inputFocus;
  int _nextId = 100;

  @override
  void initState() {
    super.initState();
    _items = List<BitsChecklistItem>.from(
      widget.initialItems ?? _defaultItems,
    );
    _inputController = TextEditingController();
    _inputFocus = FocusNode();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  void _toggleItem(String id) {
    setState(() {
      _items = [
        for (final item in _items)
          if (item.id == id)
            item.copyWith(completed: !item.completed)
          else
            item,
      ];
    });
    widget.onChanged?.call(List.unmodifiable(_items));
  }

  void _removeItem(String id) {
    setState(() {
      _items = _items.where((e) => e.id != id).toList();
    });
    widget.onChanged?.call(List.unmodifiable(_items));
  }

  void _addItem() {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _items = [
        ..._items,
        BitsChecklistItem(
          id: 'item_${_nextId++}',
          title: text,
          completed: false,
        ),
      ];
      _inputController.clear();
    });
    widget.onChanged?.call(List.unmodifiable(_items));
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final completedCount = _items.where((i) => i.completed).length;
    final totalCount = _items.length;
    final progress = totalCount == 0 ? 0.0 : completedCount / totalCount;
    final allDone = totalCount > 0 && completedCount == totalCount;
    final barColor = allDone ? theme.success : theme.primary;
    final animDuration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 240);

    return LayoutBuilder(
      builder: (context, constraints) {
        final resolvedWidth = widget.width ??
            (constraints.maxWidth.isFinite ? null : 280.0);
        return Container(
          width: resolvedWidth,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: theme.borderRadiusLg,
            border: Border.all(color: theme.border, width: 1),
          ),
          child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.1,
                    color: theme.foreground,
                  ),
                ),
              ),
              Text(
                '$completedCount / $totalCount',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: allDone ? theme.success : theme.mutedForeground,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Completion progress hairline bar.
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: SizedBox(
              height: 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: theme.surfaceElevated),
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: progress),
                    duration: animDuration,
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) {
                      return FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: value.clamp(0.0, 1.0),
                        child: ColoredBox(color: barColor),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                'All clear. Add a task below.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: theme.mutedForeground,
                ),
              ),
            )
          else
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final item in _items)
                  _ChecklistRow(
                    key: ValueKey(item.id),
                    item: item,
                    theme: theme,
                    duration: animDuration,
                    onToggle: () => _toggleItem(item.id),
                    onRemove: () => _removeItem(item.id),
                  ),
              ],
            ),
          if (widget.showQuickAdd) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(
                color: theme.surfaceElevated,
                borderRadius: theme.borderRadiusSm,
                border: Border.all(color: theme.border, width: 1),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.add_rounded,
                    size: 15,
                    color: theme.mutedForeground,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      focusNode: _inputFocus,
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.foreground,
                      ),
                      cursorColor: theme.foreground,
                      cursorWidth: 1.5,
                      decoration: InputDecoration(
                        hintText: widget.placeholder,
                        hintStyle: TextStyle(
                          fontSize: 12,
                          color: theme.mutedForeground,
                        ),
                        isDense: true,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      onSubmitted: (_) => _addItem(),
                    ),
                  ),
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _addItem,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 4,
                        ),
                        child: Text(
                          'Add',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: theme.foreground,
                          ),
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
      },
    );
  }
}

class _ChecklistRow extends StatefulWidget {
  const _ChecklistRow({
    super.key,
    required this.item,
    required this.theme,
    required this.duration,
    required this.onToggle,
    required this.onRemove,
  });

  final BitsChecklistItem item;
  final BitsThemeData theme;
  final Duration duration;
  final VoidCallback onToggle;
  final VoidCallback onRemove;

  @override
  State<_ChecklistRow> createState() => _ChecklistRowState();
}

class _ChecklistRowState extends State<_ChecklistRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final done = widget.item.completed;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onToggle,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
          decoration: BoxDecoration(
            color: _hovered ? theme.surfaceHover : Colors.transparent,
            borderRadius: theme.borderRadiusSm,
          ),
          child: Row(
            children: [
              // Crisp check box.
              AnimatedContainer(
                duration: widget.duration,
                curve: Curves.easeOutCubic,
                width: 16,
                height: 16,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: done
                      ? theme.primary
                      : theme.primary.withValues(alpha: 0.0),
                  borderRadius: BorderRadius.circular(
                    theme.radiusSm.clamp(3.0, 5.0),
                  ),
                  border: Border.all(
                    color: done
                        ? theme.primary
                        : (_hovered ? theme.borderStrong : theme.border),
                    width: 1.25,
                  ),
                ),
                child: AnimatedOpacity(
                  duration: widget.duration,
                  opacity: done ? 1.0 : 0.0,
                  child: Icon(
                    Icons.check_rounded,
                    size: 11,
                    color: theme.primaryForeground,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Animated left-to-right strikethrough text.
              Expanded(
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: done ? 1.0 : 0.0),
                  duration: widget.duration,
                  curve: Curves.easeOutCubic,
                  builder: (context, strikeProgress, _) {
                    final textColor = Color.lerp(
                      theme.foreground,
                      theme.mutedForeground,
                      strikeProgress,
                    )!;

                    return CustomPaint(
                      foregroundPainter: _AnimatedStrikePainter(
                        progress: strikeProgress,
                        color: theme.mutedForeground.withValues(alpha: 0.75),
                      ),
                      child: Text(
                        widget.item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w400,
                          color: textColor,
                          height: 1.3,
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (_hovered) ...[
                const SizedBox(width: 6),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onRemove,
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Icon(
                      Icons.close_rounded,
                      size: 13,
                      color: theme.mutedForeground,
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

class _AnimatedStrikePainter extends CustomPainter {
  const _AnimatedStrikePainter({
    required this.progress,
    required this.color,
  });

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.005) return;
    final y = size.height * 0.54;
    canvas.drawLine(
      Offset(0, y),
      Offset(size.width * progress.clamp(0.0, 1.0), y),
      Paint()
        ..color = color
        ..strokeWidth = 1.15
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_AnimatedStrikePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
