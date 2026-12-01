import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// A single collapsible section inside [BitsAccordion].
@immutable
class BitsAccordionItem {
  const BitsAccordionItem({
    required this.title,
    required this.content,
    this.subtitle,
    this.leading,
    this.initiallyExpanded = false,
    this.enabled = true,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget content;
  final bool initiallyExpanded;
  final bool enabled;
}

/// Smooth expandable/collapsible accordion supporting single or multi-open modes.
class BitsAccordion extends StatefulWidget {
  const BitsAccordion({
    super.key,
    required this.items,
    this.allowMultiple = false,
    this.separated = false,
    this.spacing = 10,
    this.duration = const Duration(milliseconds: 240),
    this.onExpansionChanged,
    this.borderRadius,
  });

  final List<BitsAccordionItem> items;
  final bool allowMultiple;
  final bool separated;
  final double spacing;
  final Duration duration;
  final void Function(int index, bool isExpanded)? onExpansionChanged;
  final BorderRadius? borderRadius;

  @override
  State<BitsAccordion> createState() => _BitsAccordionState();
}

class _BitsAccordionState extends State<BitsAccordion> {
  late Set<int> _expandedIndices;

  @override
  void initState() {
    super.initState();
    _expandedIndices = <int>{};
    for (var i = 0; i < widget.items.length; i++) {
      if (widget.items[i].initiallyExpanded) {
        _expandedIndices.add(i);
        if (!widget.allowMultiple) break;
      }
    }
  }

  @override
  void didUpdateWidget(covariant BitsAccordion oldWidget) {
    super.didUpdateWidget(oldWidget);
    _expandedIndices.removeWhere((i) => i >= widget.items.length);
    if (!widget.allowMultiple && _expandedIndices.length > 1) {
      final first = _expandedIndices.first;
      _expandedIndices = {first};
    }
  }

  void _toggle(int index) {
    if (!widget.items[index].enabled) return;
    final wasExpanded = _expandedIndices.contains(index);
    setState(() {
      if (wasExpanded) {
        _expandedIndices.remove(index);
      } else {
        if (!widget.allowMultiple) {
          _expandedIndices.clear();
        }
        _expandedIndices.add(index);
      }
    });
    widget.onExpansionChanged?.call(index, !wasExpanded);
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final radius = widget.borderRadius ?? theme.borderRadiusMd;

    if (widget.separated) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: List<Widget>.generate(widget.items.length, (index) {
          final isExpanded = _expandedIndices.contains(index);
          return Padding(
            padding: EdgeInsets.only(
              bottom: index == widget.items.length - 1 ? 0 : widget.spacing,
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.surface,
                  borderRadius: radius,
                  border: Border.all(
                    color: isExpanded ? theme.borderStrong : theme.border,
                  ),
                ),
                child: _AccordionSection(
                  item: widget.items[index],
                  isExpanded: isExpanded,
                  duration: widget.duration,
                  onToggle: () => _toggle(index),
                ),
              ),
            ),
          );
        }),
      );
    }

    return ClipRRect(
      borderRadius: radius,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.surface,
          borderRadius: radius,
          border: Border.all(color: theme.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: List<Widget>.generate(widget.items.length, (index) {
            final isLast = index == widget.items.length - 1;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _AccordionSection(
                  item: widget.items[index],
                  isExpanded: _expandedIndices.contains(index),
                  duration: widget.duration,
                  onToggle: () => _toggle(index),
                ),
                if (!isLast)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: theme.border,
                  ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class _AccordionSection extends StatefulWidget {
  const _AccordionSection({
    required this.item,
    required this.isExpanded,
    required this.duration,
    required this.onToggle,
  });

  final BitsAccordionItem item;
  final bool isExpanded;
  final Duration duration;
  final VoidCallback onToggle;

  @override
  State<_AccordionSection> createState() => _AccordionSectionState();
}

class _AccordionSectionState extends State<_AccordionSection>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _sizeCurve;
  late final CurvedAnimation _fadeCurve;
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: widget.isExpanded ? 1.0 : 0.0,
    );
    _sizeCurve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _fadeCurve = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.15, 1.0, curve: Curves.easeOut),
      reverseCurve: const Interval(0.0, 0.7, curve: Curves.easeIn),
    );
  }

  @override
  void didUpdateWidget(covariant _AccordionSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }
    if (oldWidget.isExpanded != widget.isExpanded) {
      final disableAnimations =
          MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (disableAnimations) {
        _controller.value = widget.isExpanded ? 1.0 : 0.0;
      } else if (widget.isExpanded) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _sizeCurve.dispose();
    _fadeCurve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final enabled = widget.item.enabled;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MouseRegion(
          cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: enabled ? widget.onToggle : null,
            child: AnimatedContainer(
              duration: disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 140),
              color: Colors.transparent,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  if (widget.item.leading != null) ...[
                    widget.item.leading!,
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.item.title,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: enabled
                                ? (_hovered ? theme.primary : theme.foreground)
                                : theme.mutedForeground.withValues(alpha: 0.5),
                          ),
                        ),
                        if (widget.item.subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            widget.item.subtitle!,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: theme.mutedForeground,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  AnimatedBuilder(
                    animation: _sizeCurve,
                    builder: (context, child) {
                      return Transform.rotate(
                        angle: _sizeCurve.value * 3.1415926535,
                        child: child,
                      );
                    },
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: widget.isExpanded
                          ? theme.primary
                          : theme.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        ClipRect(
          child: SizeTransition(
            sizeFactor: _sizeCurve,
            alignment: Alignment.topCenter,
            child: FadeTransition(
              opacity: _fadeCurve,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: DefaultTextStyle(
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.55,
                    color: theme.mutedForeground,
                  ),
                  child: widget.item.content,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
