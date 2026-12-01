import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

/// Desktop-grade pagination bar with:
/// - Clickable ellipsis (`...` -> `«` / `»` on hover) that jumps ±5 pages
/// - Optional Quick Page Jumper input (`showQuickJumper`)
/// - Optional Page Size selector (`pageSizeOptions`)
/// - First/Last and Previous/Next navigation buttons
class BitsPagination extends StatefulWidget {
  const BitsPagination({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.onPageChanged,
    this.siblingCount = 1,
    this.boundaryCount = 1,
    this.showFirstLast = false,
    this.showQuickJumper = false,
    this.pageSize,
    this.pageSizeOptions,
    this.onPageSizeChanged,
    this.compact = false,
  }) : assert(totalPages >= 1, 'totalPages must be at least 1.');

  /// 1-based active page index.
  final int currentPage;
  final int totalPages;
  final ValueChanged<int> onPageChanged;
  final int siblingCount;
  final int boundaryCount;
  final bool showFirstLast;
  final bool showQuickJumper;
  final int? pageSize;
  final List<int>? pageSizeOptions;
  final ValueChanged<int>? onPageSizeChanged;
  final bool compact;

  @override
  State<BitsPagination> createState() => _BitsPaginationState();
}

class _BitsPaginationState extends State<BitsPagination> {
  final TextEditingController _jumpController = TextEditingController();

  @override
  void dispose() {
    _jumpController.dispose();
    super.dispose();
  }

  List<int?> _buildPageItems(int activePage) {
    final totalNumbers = widget.siblingCount * 2 + 3 + widget.boundaryCount * 2;
    if (widget.totalPages <= totalNumbers) {
      return List<int?>.generate(widget.totalPages, (i) => i + 1);
    }

    final items = <int?>[];
    final leftSibling =
        math.max(activePage - widget.siblingCount, widget.boundaryCount + 1);
    final rightSibling = math.min(
      activePage + widget.siblingCount,
      widget.totalPages - widget.boundaryCount,
    );

    final showLeftEllipsis = leftSibling > widget.boundaryCount + 2;
    final showRightEllipsis =
        rightSibling < widget.totalPages - widget.boundaryCount - 1;

    for (var i = 1; i <= widget.boundaryCount; i++) {
      items.add(i);
    }

    if (showLeftEllipsis) {
      items.add(-1); // Left fast-backward ellipsis
    } else {
      for (var i = widget.boundaryCount + 1; i < leftSibling; i++) {
        items.add(i);
      }
    }

    for (var i = leftSibling; i <= rightSibling; i++) {
      items.add(i);
    }

    if (showRightEllipsis) {
      items.add(-2); // Right fast-forward ellipsis
    } else {
      for (var i = rightSibling + 1;
          i <= widget.totalPages - widget.boundaryCount;
          i++) {
        items.add(i);
      }
    }

    for (var i = widget.totalPages - widget.boundaryCount + 1;
        i <= widget.totalPages;
        i++) {
      items.add(i);
    }

    return items;
  }

  void _submitJump() {
    final parsed = int.tryParse(_jumpController.text.trim());
    if (parsed != null) {
      final target = parsed.clamp(1, widget.totalPages);
      if (target != widget.currentPage) {
        widget.onPageChanged(target);
      }
    }
    _jumpController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final safeCurrent = widget.currentPage.clamp(1, widget.totalPages);
    final pages = _buildPageItems(safeCurrent);
    final buttonSize = widget.compact ? 30.0 : 34.0;
    final gap = widget.compact ? 4.0 : 6.0;

    return Wrap(
      spacing: gap,
      runSpacing: gap,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (widget.showFirstLast)
          _PageNavButton(
            icon: Icons.first_page_rounded,
            size: buttonSize,
            enabled: safeCurrent > 1,
            onTap: () => widget.onPageChanged(1),
          ),
        _PageNavButton(
          icon: Icons.chevron_left_rounded,
          size: buttonSize,
          enabled: safeCurrent > 1,
          onTap: () => widget.onPageChanged(safeCurrent - 1),
        ),
        for (final page in pages)
          if (page == -1 || page == -2)
            _EllipsisJumpButton(
              isForward: page == -2,
              size: buttonSize,
              onTap: () {
                final delta = page == -2 ? 5 : -5;
                widget.onPageChanged(
                  (safeCurrent + delta).clamp(1, widget.totalPages),
                );
              },
            )
          else if (page != null)
            _PageNumberButton(
              page: page,
              isActive: page == safeCurrent,
              size: buttonSize,
              onTap: () {
                if (page != safeCurrent) {
                  widget.onPageChanged(page);
                }
              },
            ),
        _PageNavButton(
          icon: Icons.chevron_right_rounded,
          size: buttonSize,
          enabled: safeCurrent < widget.totalPages,
          onTap: () => widget.onPageChanged(safeCurrent + 1),
        ),
        if (widget.showFirstLast)
          _PageNavButton(
            icon: Icons.last_page_rounded,
            size: buttonSize,
            enabled: safeCurrent < widget.totalPages,
            onTap: () => widget.onPageChanged(widget.totalPages),
          ),
        if (widget.pageSizeOptions != null &&
            widget.pageSizeOptions!.isNotEmpty &&
            widget.onPageSizeChanged != null) ...[
          const SizedBox(width: 8),
          _PageSizeToggle(
            currentSize: widget.pageSize ?? widget.pageSizeOptions!.first,
            options: widget.pageSizeOptions!,
            height: buttonSize,
            onChanged: widget.onPageSizeChanged!,
          ),
        ],
        if (widget.showQuickJumper) ...[
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Go to',
                style: TextStyle(fontSize: 12, color: theme.mutedForeground),
              ),
              const SizedBox(width: 6),
              Container(
                width: 48,
                height: buttonSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: theme.surface,
                  borderRadius: BorderRadius.circular(theme.radiusSm),
                  border: Border.all(color: theme.border),
                ),
                child: TextField(
                  controller: _jumpController,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onSubmitted: (_) => _submitJump(),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: theme.foreground,
                  ),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    hintText: '$safeCurrent',
                    hintStyle: TextStyle(
                      fontSize: 12.5,
                      color: theme.mutedForeground.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _EllipsisJumpButton extends StatefulWidget {
  const _EllipsisJumpButton({
    required this.isForward,
    required this.size,
    required this.onTap,
  });

  final bool isForward;
  final double size;
  final VoidCallback onTap;

  @override
  State<_EllipsisJumpButton> createState() => _EllipsisJumpButtonState();
}

class _EllipsisJumpButtonState extends State<_EllipsisJumpButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    return Tooltip(
      message: widget.isForward ? 'Next 5 pages' : 'Previous 5 pages',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: Center(
              child: _hovered
                  ? Icon(
                      widget.isForward
                          ? Icons.keyboard_double_arrow_right_rounded
                          : Icons.keyboard_double_arrow_left_rounded,
                      size: 16,
                      color: theme.primary,
                    )
                  : Text(
                      '•••',
                      style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 1,
                        color: theme.mutedForeground,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PageSizeToggle extends StatefulWidget {
  const _PageSizeToggle({
    required this.currentSize,
    required this.options,
    required this.height,
    required this.onChanged,
  });

  final int currentSize;
  final List<int> options;
  final double height;
  final ValueChanged<int> onChanged;

  @override
  State<_PageSizeToggle> createState() => _PageSizeToggleState();
}

class _PageSizeToggleState extends State<_PageSizeToggle> {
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
        onTap: () {
          final idx = widget.options.indexOf(widget.currentSize);
          final next = widget.options[(idx + 1) % widget.options.length];
          widget.onChanged(next);
        },
        child: Container(
          height: widget.height,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(theme.radiusSm),
            border: Border.all(
              color: _hovered ? theme.borderStrong : theme.border,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            '${widget.currentSize} / page',
            style: TextStyle(
              fontSize: 12,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: _hovered ? theme.foreground : theme.mutedForeground,
            ),
          ),
        ),
      ),
    );
  }
}

class _PageNumberButton extends StatefulWidget {
  const _PageNumberButton({
    required this.page,
    required this.isActive,
    required this.size,
    required this.onTap,
  });

  final int page;
  final bool isActive;
  final double size;
  final VoidCallback onTap;

  @override
  State<_PageNumberButton> createState() => _PageNumberButtonState();
}

class _PageNumberButtonState extends State<_PageNumberButton> {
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
        child: AnimatedContainer(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          constraints: BoxConstraints(
            minWidth: widget.size,
            minHeight: widget.size,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: widget.isActive
                ? theme.primary
                : theme.primary.withValues(alpha: 0.0),
            borderRadius: BorderRadius.circular(theme.radiusSm),
            border: Border.all(
              color: widget.isActive
                  ? theme.primary
                  : _hovered
                      ? theme.borderStrong
                      : theme.border,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            '${widget.page}',
            style: TextStyle(
              fontSize: 13,
              fontFeatures: const [FontFeature.tabularFigures()],
              fontWeight: widget.isActive ? FontWeight.w600 : FontWeight.w500,
              color: widget.isActive
                  ? theme.primaryForeground
                  : _hovered
                      ? theme.foreground
                      : theme.mutedForeground,
            ),
          ),
        ),
      ),
    );
  }
}

class _PageNavButton extends StatefulWidget {
  const _PageNavButton({
    required this.icon,
    required this.size,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final double size;
  final bool enabled;
  final VoidCallback onTap;

  @override
  State<_PageNavButton> createState() => _PageNavButtonState();
}

class _PageNavButtonState extends State<_PageNavButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return MouseRegion(
      cursor:
          widget.enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.enabled ? widget.onTap : null,
        child: AnimatedContainer(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 140),
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(theme.radiusSm),
            border: Border.all(
              color: _hovered && widget.enabled
                  ? theme.borderStrong
                  : theme.border,
            ),
          ),
          alignment: Alignment.center,
          child: Icon(
            widget.icon,
            size: 18,
            color: !widget.enabled
                ? theme.mutedForeground.withValues(alpha: 0.35)
                : _hovered
                    ? theme.foreground
                    : theme.mutedForeground,
          ),
        ),
      ),
    );
  }
}
