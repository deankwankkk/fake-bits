import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

/// A single actionable command shown in [BitsCommandPalette].
@immutable
class BitsCommandItem {
  const BitsCommandItem({
    required this.id,
    required this.title,
    required this.onSelect,
    this.subtitle,
    this.group,
    this.icon,
    this.shortcut,
    this.keywords = const <String>[],
  });

  final String id;
  final String title;
  final String? subtitle;
  final String? group;
  final IconData? icon;
  final String? shortcut;
  final List<String> keywords;
  final VoidCallback onSelect;
}

/// Presents a Cmd+K style searchable command palette modal with backdrop blur,
/// keyboard navigation, and Escape dismissal.
Future<BitsCommandItem?> showBitsCommandPalette({
  required BuildContext context,
  required List<BitsCommandItem> items,
  String placeholder = 'Type a command or search...',
  Widget? emptyState,
  double maxWidth = 580,
  double maxHeight = 440,
  double blurSigma = 10,
  bool barrierDismissible = true,
  bool useRootNavigator = true,
}) {
  final capturedTheme = BitsTheme.of(context);
  final disableAnimations =
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  return showGeneralDialog<BitsCommandItem>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: 'Dismiss command palette',
    barrierColor: Colors.transparent,
    useRootNavigator: useRootNavigator,
    transitionDuration:
        disableAnimations ? Duration.zero : const Duration(milliseconds: 200),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return BitsTheme(
        data: capturedTheme,
        child: SafeArea(
          child: Align(
            alignment: const Alignment(0, -0.35),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: RepaintBoundary(
                child: Material(
                  type: MaterialType.transparency,
                  child: BitsCommandPalette(
                    items: items,
                    placeholder: placeholder,
                    emptyState: emptyState,
                    maxWidth: maxWidth,
                    maxHeight: maxHeight,
                    onDismiss: () => Navigator.of(dialogContext).maybePop(),
                    onItemSelected: (item) {
                      Navigator.of(dialogContext).pop(item);
                      item.onSelect();
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      final tint = capturedTheme.isDark
          ? const Color(0xFF04000A).withValues(alpha: 0.68)
          : const Color(0xFF0F0A1E).withValues(alpha: 0.34);

      return Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: barrierDismissible
                    ? () => Navigator.of(dialogContext).maybePop()
                    : null,
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: blurSigma * curved.value,
                    sigmaY: blurSigma * curved.value,
                  ),
                  child: ColoredBox(
                    color: tint.withValues(alpha: tint.a * curved.value),
                  ),
                ),
              ),
            ),
          ),
          FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, -0.025),
                  end: Offset.zero,
                ).animate(curved),
                child: child,
              ),
            ),
          ),
        ],
      );
    },
  );
}

/// Searchable Cmd+K command palette with grouped results, arrow-key navigation,
/// Enter selection, and shortcut badges.
///
/// Uses virtualized [ListView.builder] with precomputed row offsets and
/// [ValueNotifier]-scoped row highlighting so trackpad/wheel scrolling stays
/// silky-smooth at 120fps without layout jumps or stationary-pointer flicker.
class BitsCommandPalette extends StatefulWidget {
  const BitsCommandPalette({
    super.key,
    required this.items,
    this.placeholder = 'Type a command or search...',
    this.emptyState,
    this.maxWidth = 580,
    this.maxHeight = 440,
    this.autofocus = true,
    this.onItemSelected,
    this.onDismiss,
  });

  final List<BitsCommandItem> items;
  final String placeholder;
  final Widget? emptyState;
  final double maxWidth;
  final double maxHeight;
  final bool autofocus;

  /// Optional override invoked when an item is selected. If null, the item's
  /// own [BitsCommandItem.onSelect] callback is called directly.
  final ValueChanged<BitsCommandItem>? onItemSelected;
  final VoidCallback? onDismiss;

  @override
  State<BitsCommandPalette> createState() => _BitsCommandPaletteState();
}

class _BitsCommandPaletteState extends State<BitsCommandPalette> {
  static const double _searchBarHeight = 48.0;
  static const double _footerHeight = 36.0;
  static const double _listVerticalPadding = 8.0;
  static const double _firstHeaderHeight = 26.0;
  static const double _sectionHeaderHeight = 34.0;
  static const double _itemWithSubtitleHeight = 58.0;
  static const double _itemCompactHeight = 46.0;

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<int> _selectedIndex = ValueNotifier<int>(0);

  String _query = '';
  List<_PaletteRow> _rows = const [];
  List<BitsCommandItem> _visualOrder = const [];
  List<double> _itemTopOffsets = const [];
  List<double> _itemHeights = const [];
  double _totalContentHeight = 0;

  /// Tracks the last pointer position so stationary cursors during scrolling
  /// never hijack selection highlight or cause scroll jitter.
  Offset? _lastPointerGlobalPos;
  bool _isUserScrolling = false;

  @override
  void initState() {
    super.initState();
    _rebuildCachedRows();
    _searchController.addListener(_handleSearchChanged);
  }

  @override
  void didUpdateWidget(covariant BitsCommandPalette oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.items, widget.items)) {
      _rebuildCachedRows();
      if (_visualOrder.isEmpty) {
        _selectedIndex.value = -1;
      } else {
        _selectedIndex.value =
            _selectedIndex.value.clamp(0, _visualOrder.length - 1);
      }
    }
  }

  @override
  void dispose() {
    _searchController.removeListener(_handleSearchChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    _scrollController.dispose();
    _selectedIndex.dispose();
    super.dispose();
  }

  void _handleSearchChanged() {
    final nextQuery = _searchController.text;
    if (nextQuery != _query) {
      setState(() {
        _query = nextQuery;
        _rebuildCachedRows();
      });
      _selectedIndex.value = _visualOrder.isEmpty ? -1 : 0;
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
    }
  }

  void _rebuildCachedRows() {
    final filtered = _filterItems();
    final groups = <String, List<BitsCommandItem>>{};
    for (final item in filtered) {
      final key = item.group ?? 'Commands';
      groups.putIfAbsent(key, () => <BitsCommandItem>[]).add(item);
    }

    final rows = <_PaletteRow>[];
    final visualOrder = <BitsCommandItem>[];
    final offsets = <double>[];
    final heights = <double>[];

    double y = _listVerticalPadding;
    var sectionIdx = 0;
    for (final entry in groups.entries) {
      final headerH =
          sectionIdx == 0 ? _firstHeaderHeight : _sectionHeaderHeight;
      rows.add(_PaletteRow.header(
        title: entry.key,
        isFirst: sectionIdx == 0,
        height: headerH,
      ));
      y += headerH;

      for (final item in entry.value) {
        final flatIndex = visualOrder.length;
        final rowH = item.subtitle != null
            ? _itemWithSubtitleHeight
            : _itemCompactHeight;
        visualOrder.add(item);
        offsets.add(y);
        heights.add(rowH);
        rows.add(_PaletteRow.item(
          item: item,
          flatIndex: flatIndex,
          height: rowH,
        ));
        y += rowH;
      }
      sectionIdx++;
    }

    _rows = rows;
    _visualOrder = visualOrder;
    _itemTopOffsets = offsets;
    _itemHeights = heights;
    _totalContentHeight = y + _listVerticalPadding;
  }

  List<BitsCommandItem> _filterItems() {
    final trimmed = _query.trim().toLowerCase();
    if (trimmed.isEmpty) return widget.items;

    final tokens = trimmed.split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
    return widget.items.where((item) {
      final haystack = <String>[
        item.title,
        if (item.subtitle != null) item.subtitle!,
        if (item.group != null) item.group!,
        ...item.keywords,
      ].join(' ').toLowerCase();
      return tokens.every(haystack.contains);
    }).toList();
  }

  void _moveSelection(int delta) {
    if (_visualOrder.isEmpty) return;
    final current = _selectedIndex.value < 0 ? 0 : _selectedIndex.value;
    final next = (current + delta) % _visualOrder.length;
    final wrapped = next < 0 ? _visualOrder.length - 1 : next;
    _selectedIndex.value = wrapped;
    _scrollSelectedIntoView(wrapped);
  }

  void _scrollSelectedIntoView(int flatIndex) {
    if (!_scrollController.hasClients ||
        flatIndex < 0 ||
        flatIndex >= _itemTopOffsets.length) {
      return;
    }

    final pos = _scrollController.position;
    final itemTop = _itemTopOffsets[flatIndex];
    final itemBottom = itemTop + _itemHeights[flatIndex];
    final viewportTop = pos.pixels;
    final viewportBottom = viewportTop + pos.viewportDimension;

    double? target;
    if (itemTop < viewportTop + 8) {
      target = (itemTop - 8).clamp(0.0, pos.maxScrollExtent);
    } else if (itemBottom > viewportBottom - 8) {
      target =
          (itemBottom - pos.viewportDimension + 8).clamp(0.0, pos.maxScrollExtent);
    }

    if (target != null && (target - pos.pixels).abs() > 0.5) {
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _handlePointerHover(int flatIndex, PointerHoverEvent event) {
    if (_isUserScrolling) return;
    final pos = event.position;
    final prev = _lastPointerGlobalPos;
    _lastPointerGlobalPos = pos;
    if (prev != null && (pos - prev).distanceSquared < 2.25) {
      return;
    }
    if (_selectedIndex.value != flatIndex) {
      _selectedIndex.value = flatIndex;
    }
  }

  void _triggerItem(BitsCommandItem item) {
    if (widget.onItemSelected != null) {
      widget.onItemSelected!(item);
    } else {
      item.onSelect();
    }
  }

  KeyEventResult _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      _moveSelection(1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      _moveSelection(-1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter) {
      if (_visualOrder.isNotEmpty) {
        final safe = _selectedIndex.value.clamp(0, _visualOrder.length - 1);
        _triggerItem(_visualOrder[safe]);
      }
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      widget.onDismiss?.call();
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final maxListHeight = math.max(
      120.0,
      widget.maxHeight - _searchBarHeight - _footerHeight - 2,
    );
    final listHeight = _visualOrder.isEmpty
        ? null
        : math.min(_totalContentHeight, maxListHeight);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: widget.maxWidth,
        maxHeight: widget.maxHeight,
      ),
      child: Focus(
        onKeyEvent: (_, event) => _handleKeyEvent(event),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.surfaceElevated,
            borderRadius: theme.borderRadiusLg,
            border: Border.all(
              color: theme.borderStrong.withValues(alpha: 0.9),
            ),
            boxShadow: theme.floatingShadow,
          ),
          child: ClipRRect(
            borderRadius: theme.borderRadiusLg,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSearchBar(theme),
                Divider(height: 1, thickness: 1, color: theme.border),
                Flexible(
                  child: _visualOrder.isEmpty
                      ? _buildEmptyState(theme)
                      : SizedBox(
                          height: listHeight,
                          child: RepaintBoundary(
                            child: _buildResultsList(theme),
                          ),
                        ),
                ),
                Divider(height: 1, thickness: 1, color: theme.border),
                _buildFooterHints(theme, _visualOrder.length),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar(BitsThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Icon(
            Icons.search_rounded,
            size: 18,
            color: theme.mutedForeground,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocusNode,
              autofocus: widget.autofocus,
              style: TextStyle(
                fontSize: 14.5,
                color: theme.foreground,
                height: 1.3,
              ),
              cursorColor: theme.primary,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: widget.placeholder,
                hintStyle: TextStyle(
                  fontSize: 14.5,
                  color: theme.mutedForeground,
                ),
              ),
            ),
          ),
          if (_query.isNotEmpty) ...[
            const SizedBox(width: 6),
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () => _searchController.clear(),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: theme.mutedForeground,
                  ),
                ),
              ),
            ),
          ],
          if (widget.onDismiss != null) ...[
            const SizedBox(width: 8),
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: widget.onDismiss,
                child: _KeyCap(label: 'ESC', theme: theme),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildResultsList(BitsThemeData theme) {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification is ScrollStartNotification) {
          _isUserScrolling = true;
        } else if (notification is ScrollEndNotification) {
          _isUserScrolling = false;
        }
        return false;
      },
      child: Scrollbar(
        controller: _scrollController,
        radius: const Radius.circular(99),
        thickness: 5,
        child: ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.symmetric(
            vertical: _listVerticalPadding,
            horizontal: 8,
          ),
          itemCount: _rows.length,
          itemBuilder: (context, index) {
            final row = _rows[index];
            if (row.isHeader) {
              return SizedBox(
                height: row.height,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    10,
                    row.isFirst ? 4 : 12,
                    10,
                    4,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      row.headerTitle!.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.75,
                        color: theme.mutedForeground.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                ),
              );
            }

            final item = row.item!;
            final flatIndex = row.flatIndex!;
            return SizedBox(
              height: row.height,
              child: _CommandPaletteRow(
                item: item,
                flatIndex: flatIndex,
                selectedIndexListenable: _selectedIndex,
                theme: theme,
                onHover: (event) => _handlePointerHover(flatIndex, event),
                onTap: () => _triggerItem(item),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState(BitsThemeData theme) {
    if (widget.emptyState != null) return widget.emptyState!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 38),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 28,
            color: theme.mutedForeground.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 10),
          Text(
            'No matching commands',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: theme.foreground,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Try searching with a different keyword.',
            style: TextStyle(
              fontSize: 12.5,
              color: theme.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooterHints(BitsThemeData theme, int count) {
    return Container(
      height: _footerHeight,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      color: theme.secondary.withValues(alpha: theme.isDark ? 0.55 : 0.6),
      child: Row(
        children: [
          _KeyCap(label: '↑↓', theme: theme),
          const SizedBox(width: 5),
          Text(
            'Navigate',
            style: TextStyle(fontSize: 11.5, color: theme.mutedForeground),
          ),
          const SizedBox(width: 14),
          _KeyCap(label: '↵', theme: theme),
          const SizedBox(width: 5),
          Text(
            'Select',
            style: TextStyle(fontSize: 11.5, color: theme.mutedForeground),
          ),
          const Spacer(),
          Text(
            '$count ${count == 1 ? 'result' : 'results'}',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: theme.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }
}

class _CommandPaletteRow extends StatelessWidget {
  const _CommandPaletteRow({
    required this.item,
    required this.flatIndex,
    required this.selectedIndexListenable,
    required this.theme,
    required this.onHover,
    required this.onTap,
  });

  final BitsCommandItem item;
  final int flatIndex;
  final ValueNotifier<int> selectedIndexListenable;
  final BitsThemeData theme;
  final PointerHoverEventListener onHover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onHover: onHover,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ValueListenableBuilder<int>(
          valueListenable: selectedIndexListenable,
          builder: (context, selectedIdx, _) {
            final isSelected = selectedIdx == flatIndex;
            return Container(
              margin: const EdgeInsets.symmetric(vertical: 1.5),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: isSelected
                    ? theme.primary.withValues(
                        alpha: theme.isDark ? 0.18 : 0.12,
                      )
                    : theme.primary.withValues(alpha: 0.0),
                borderRadius: BorderRadius.circular(theme.radiusSm),
                border: Border.all(
                  color: isSelected
                      ? theme.primary.withValues(alpha: 0.45)
                      : theme.primary.withValues(alpha: 0.0),
                ),
              ),
              child: Row(
                children: [
                  if (item.icon != null) ...[
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? theme.primary.withValues(alpha: 0.22)
                            : theme.secondary,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: isSelected
                              ? theme.primary.withValues(alpha: 0.4)
                              : theme.border,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        item.icon,
                        size: 15,
                        color: isSelected
                            ? theme.primary
                            : theme.mutedForeground,
                      ),
                    ),
                    const SizedBox(width: 11),
                  ],
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight:
                                isSelected ? FontWeight.w600 : FontWeight.w500,
                            color: theme.foreground,
                          ),
                        ),
                        if (item.subtitle != null) ...[
                          const SizedBox(height: 1.5),
                          Text(
                            item.subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.mutedForeground,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (item.shortcut != null) ...[
                    const SizedBox(width: 10),
                    _KeyCap(label: item.shortcut!, theme: theme),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PaletteRow {
  const _PaletteRow._({
    required this.height,
    this.headerTitle,
    this.isFirst = false,
    this.item,
    this.flatIndex,
  });

  const _PaletteRow.header({
    required String title,
    required bool isFirst,
    required double height,
  }) : this._(
          height: height,
          headerTitle: title,
          isFirst: isFirst,
        );

  const _PaletteRow.item({
    required BitsCommandItem item,
    required int flatIndex,
    required double height,
  }) : this._(
          height: height,
          item: item,
          flatIndex: flatIndex,
        );

  final double height;
  final String? headerTitle;
  final bool isFirst;
  final BitsCommandItem? item;
  final int? flatIndex;

  bool get isHeader => headerTitle != null;
}

class _KeyCap extends StatelessWidget {
  const _KeyCap({required this.label, required this.theme});

  final String label;
  final BitsThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: theme.borderStrong.withValues(alpha: 0.7)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: theme.mutedForeground,
        ),
      ),
    );
  }
}
