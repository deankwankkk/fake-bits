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
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final Map<String, GlobalKey> _itemKeys = <String, GlobalKey>{};

  String _query = '';
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_handleSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_handleSearchChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _handleSearchChanged() {
    final nextQuery = _searchController.text;
    if (nextQuery != _query) {
      setState(() {
        _query = nextQuery;
        _selectedIndex = 0;
      });
    }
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

  List<_PaletteSection> _groupItems(List<BitsCommandItem> items) {
    final groups = <String, List<BitsCommandItem>>{};
    for (final item in items) {
      final key = item.group ?? 'Commands';
      groups.putIfAbsent(key, () => <BitsCommandItem>[]).add(item);
    }
    return groups.entries
        .map((e) => _PaletteSection(title: e.key, items: e.value))
        .toList();
  }

  void _moveSelection(int delta, List<BitsCommandItem> flatItems) {
    if (flatItems.isEmpty) return;
    final next = (_selectedIndex + delta) % flatItems.length;
    final wrapped = next < 0 ? flatItems.length - 1 : next;
    setState(() => _selectedIndex = wrapped);
    _scrollSelectedIntoView(flatItems[wrapped]);
  }

  void _scrollSelectedIntoView(BitsCommandItem item) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final key = _itemKeys[item.id];
      final ctx = key?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _triggerItem(BitsCommandItem item) {
    if (widget.onItemSelected != null) {
      widget.onItemSelected!(item);
    } else {
      item.onSelect();
    }
  }

  KeyEventResult _handleKeyEvent(
    KeyEvent event,
    List<BitsCommandItem> flatItems,
  ) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      _moveSelection(1, flatItems);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      _moveSelection(-1, flatItems);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter) {
      if (flatItems.isNotEmpty) {
        final safe = _selectedIndex.clamp(0, flatItems.length - 1);
        _triggerItem(flatItems[safe]);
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
    final filtered = _filterItems();
    final sections = _groupItems(filtered);

    // Build flattened order matching visual group ordering.
    final visualOrder = <BitsCommandItem>[
      for (final s in sections) ...s.items,
    ];
    final safeSelectedIndex = visualOrder.isEmpty
        ? -1
        : _selectedIndex.clamp(0, visualOrder.length - 1);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: widget.maxWidth,
        maxHeight: widget.maxHeight,
      ),
      child: Focus(
        onKeyEvent: (_, event) => _handleKeyEvent(event, visualOrder),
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
                  child: visualOrder.isEmpty
                      ? _buildEmptyState(theme)
                      : _buildResultsList(
                          theme: theme,
                          sections: sections,
                          visualOrder: visualOrder,
                          selectedIndex: safeSelectedIndex,
                        ),
                ),
                Divider(height: 1, thickness: 1, color: theme.border),
                _buildFooterHints(theme, visualOrder.length),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar(BitsThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          Icon(
            Icons.search_rounded,
            size: 19,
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
              ),
              cursorColor: theme.primary,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: widget.placeholder,
                hintStyle: TextStyle(
                  fontSize: 14.5,
                  color: theme.mutedForeground.withValues(alpha: 0.8),
                ),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (_query.isNotEmpty) ...[
            const SizedBox(width: 8),
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () {
                  _searchController.clear();
                  _searchFocusNode.requestFocus();
                },
                child: Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: theme.mutedForeground,
                ),
              ),
            ),
          ],
          if (widget.onDismiss != null) ...[
            const SizedBox(width: 10),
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

  Widget _buildResultsList({
    required BitsThemeData theme,
    required List<_PaletteSection> sections,
    required List<BitsCommandItem> visualOrder,
    required int selectedIndex,
  }) {
    var runningIndex = 0;

    return ListView(
      controller: _scrollController,
      shrinkWrap: true,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      children: [
        for (var s = 0; s < sections.length; s++) ...[
          Padding(
            padding: EdgeInsets.fromLTRB(10, s == 0 ? 4 : 12, 10, 6),
            child: Text(
              sections[s].title.toUpperCase(),
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.75,
                color: theme.mutedForeground.withValues(alpha: 0.85),
              ),
            ),
          ),
          for (final item in sections[s].items)
            Builder(
              builder: (context) {
                final flatIndex = runningIndex++;
                final isSelected = flatIndex == selectedIndex;
                final itemKey =
                    _itemKeys.putIfAbsent(item.id, () => GlobalKey());

                return MouseRegion(
                  key: itemKey,
                  cursor: SystemMouseCursors.click,
                  onEnter: (_) {
                    if (_selectedIndex != flatIndex) {
                      setState(() => _selectedIndex = flatIndex);
                    }
                  },
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _triggerItem(item),
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 1),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 9,
                      ),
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
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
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
                    ),
                  ),
                );
              },
            ),
        ],
      ],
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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

class _PaletteSection {
  const _PaletteSection({required this.title, required this.items});

  final String title;
  final List<BitsCommandItem> items;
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
