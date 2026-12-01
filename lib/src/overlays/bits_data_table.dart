import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';
import 'bits_pagination.dart';

/// Column definition for [BitsDataTable].
@immutable
class BitsTableColumn<T> {
  const BitsTableColumn({
    required this.id,
    required this.label,
    required this.cellBuilder,
    this.sortComparator,
    this.flex = 1,
    this.width,
    this.alignment = Alignment.centerLeft,
    this.numeric = false,
  });

  final String id;
  final String label;
  final Widget Function(BuildContext context, T item) cellBuilder;
  final int Function(T a, T b)? sortComparator;
  final int flex;
  final double? width;
  final Alignment alignment;
  final bool numeric;

  bool get isSortable => sortComparator != null;
}

/// Clean desktop-density data table with sortable columns, row hover highlights,
/// optional row selection checkboxes, and customizable empty state.
class BitsDataTable<T> extends StatefulWidget {
  const BitsDataTable({
    super.key,
    required this.columns,
    required this.rows,
    this.selectable = false,
    this.selectedRows,
    this.onSelectionChanged,
    this.onRowTap,
    this.initialSortColumnId,
    this.initialSortAscending = true,
    this.emptyState,
    this.emptyTitle = 'No data available',
    this.emptyDescription = 'There are no records to display right now.',
    this.headerHeight = 42,
    this.rowHeight = 48,
    this.striped = false,
    this.enableRowHover,
    this.rowHoverColor,
    this.borderRadius,
    this.searchable = false,
    this.searchHint = 'Filter rows...',
    this.searchFilter,
    this.pageSize,
  });

  final List<BitsTableColumn<T>> columns;
  final List<T> rows;
  final bool selectable;
  final Set<T>? selectedRows;
  final ValueChanged<Set<T>>? onSelectionChanged;
  final ValueChanged<T>? onRowTap;
  final String? initialSortColumnId;
  final bool initialSortAscending;
  final Widget? emptyState;
  final String emptyTitle;
  final String emptyDescription;
  final double headerHeight;
  final double rowHeight;
  final bool striped;
  final bool? enableRowHover;
  final Color? rowHoverColor;
  final BorderRadius? borderRadius;
  final bool searchable;
  final String searchHint;
  final bool Function(T item, String query)? searchFilter;
  final int? pageSize;

  @override
  State<BitsDataTable<T>> createState() => _BitsDataTableState<T>();
}

class _BitsDataTableState<T> extends State<BitsDataTable<T>> {
  String? _sortColumnId;
  late bool _sortAscending;
  late Set<T> _internalSelection;
  int? _hoveredRowIndex;
  String? _hoveredHeaderId;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int _currentPage = 1;

  Set<T> get _effectiveSelection => widget.selectedRows ?? _internalSelection;

  @override
  void initState() {
    super.initState();
    _sortColumnId = widget.initialSortColumnId;
    _sortAscending = widget.initialSortAscending;
    _internalSelection = <T>{};
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant BitsDataTable<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedRows == null) {
      final rowSet = widget.rows.toSet();
      _internalSelection.removeWhere((item) => !rowSet.contains(item));
    }
  }

  void _toggleSort(BitsTableColumn<T> column) {
    if (!column.isSortable) return;
    setState(() {
      if (_sortColumnId == column.id) {
        if (_sortAscending) {
          _sortAscending = false;
        } else {
          _sortColumnId = null;
          _sortAscending = true;
        }
      } else {
        _sortColumnId = column.id;
        _sortAscending = true;
      }
    });
  }

  void _toggleSelectAll() {
    final next = Set<T>.from(_effectiveSelection);
    final allSelected =
        widget.rows.isNotEmpty && next.length == widget.rows.length;
    if (allSelected) {
      next.clear();
    } else {
      next.addAll(widget.rows);
    }
    _updateSelection(next);
  }

  void _toggleRowSelection(T row) {
    final next = Set<T>.from(_effectiveSelection);
    if (!next.remove(row)) {
      next.add(row);
    }
    _updateSelection(next);
  }

  void _updateSelection(Set<T> next) {
    if (widget.selectedRows == null) {
      setState(() => _internalSelection = next);
    }
    widget.onSelectionChanged?.call(next);
  }

  List<T> _computeFilteredSortedRows() {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = (widget.searchable && q.isNotEmpty)
        ? widget.rows.where((item) {
            if (widget.searchFilter != null) {
              return widget.searchFilter!(item, q);
            }
            return item.toString().toLowerCase().contains(q);
          }).toList()
        : List<T>.from(widget.rows);

    if (_sortColumnId == null) return filtered;
    BitsTableColumn<T>? sortCol;
    for (final col in widget.columns) {
      if (col.id == _sortColumnId && col.sortComparator != null) {
        sortCol = col;
        break;
      }
    }
    if (sortCol == null) return filtered;
    final comparator = sortCol.sortComparator!;
    filtered.sort((a, b) {
      final cmp = comparator(a, b);
      return _sortAscending ? cmp : -cmp;
    });
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final radius = widget.borderRadius ?? theme.borderRadiusMd;
    final allFilteredRows = _computeFilteredSortedRows();
    final totalPages = (widget.pageSize != null && widget.pageSize! > 0)
        ? math.max(1, (allFilteredRows.length / widget.pageSize!).ceil())
        : 1;
    final safePage = _currentPage.clamp(1, totalPages);
    final visibleRows = (widget.pageSize != null && widget.pageSize! > 0)
        ? allFilteredRows
            .skip((safePage - 1) * widget.pageSize!)
            .take(widget.pageSize!)
            .toList()
        : allFilteredRows;

    final selection = _effectiveSelection;
    final selectedCount = allFilteredRows.where(selection.contains).length;
    final allSelected =
        allFilteredRows.isNotEmpty && selectedCount == allFilteredRows.length;
    final someSelected = selectedCount > 0 && !allSelected;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.searchable || (widget.selectable && selectedCount > 0)) ...[
          Row(
            children: [
              if (widget.searchable)
                SizedBox(
                  width: 260,
                  height: 36,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: theme.surface,
                      borderRadius: theme.borderRadiusSm,
                      border: Border.all(color: theme.border),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.search_rounded,
                            size: 15, color: theme.mutedForeground),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            onChanged: (v) => setState(() {
                              _searchQuery = v;
                              _currentPage = 1;
                            }),
                            style: TextStyle(
                              fontSize: 13,
                              color: theme.foreground,
                            ),
                            decoration: InputDecoration(
                              isCollapsed: true,
                              border: InputBorder.none,
                              hintText: widget.searchHint,
                              hintStyle: TextStyle(
                                fontSize: 13,
                                color:
                                    theme.mutedForeground.withValues(alpha: 0.7),
                              ),
                            ),
                          ),
                        ),
                        if (_searchQuery.isNotEmpty)
                          MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: GestureDetector(
                              onTap: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                  _currentPage = 1;
                                });
                              },
                              child: Icon(Icons.close_rounded,
                                  size: 14, color: theme.mutedForeground),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              const Spacer(),
              if (widget.selectable && selectedCount > 0)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$selectedCount selected',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: theme.foreground,
                      ),
                    ),
                    const SizedBox(width: 10),
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: () => _updateSelection(<T>{}),
                        child: Text(
                          'Clear',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: theme.primary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 10),
        ],
        ClipRRect(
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
              children: [
                _buildHeader(
                  theme: theme,
                  allSelected: allSelected,
                  someSelected: someSelected,
                  hasRows: visibleRows.isNotEmpty,
                ),
                Divider(height: 1, thickness: 1, color: theme.border),
                if (visibleRows.isEmpty)
                  widget.emptyState ?? _buildDefaultEmptyState(theme)
                else
                  for (var i = 0; i < visibleRows.length; i++) ...[
                    _buildRow(
                      context: context,
                      theme: theme,
                      item: visibleRows[i],
                      index: i,
                      isSelected: selection.contains(visibleRows[i]),
                    ),
                    if (i < visibleRows.length - 1)
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: theme.border.withValues(alpha: 0.7),
                      ),
                  ],
              ],
            ),
          ),
        ),
        if (widget.pageSize != null && totalPages > 1) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                'Showing ${visibleRows.length} of ${allFilteredRows.length}',
                style: TextStyle(fontSize: 12, color: theme.mutedForeground),
              ),
              const Spacer(),
              BitsPagination(
                currentPage: safePage,
                totalPages: totalPages,
                compact: true,
                onPageChanged: (p) => setState(() => _currentPage = p),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildHeader({
    required BitsThemeData theme,
    required bool allSelected,
    required bool someSelected,
    required bool hasRows,
  }) {
    return Container(
      height: widget.headerHeight,
      color: theme.secondary.withValues(alpha: theme.isDark ? 0.65 : 0.75),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          if (widget.selectable)
            SizedBox(
              width: 36,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _TableCheckbox(
                  checked: allSelected,
                  indeterminate: someSelected,
                  enabled: hasRows,
                  onTap: _toggleSelectAll,
                ),
              ),
            ),
          for (final col in widget.columns)
            _wrapCell(
              column: col,
              child: MouseRegion(
                cursor: col.isSortable
                    ? SystemMouseCursors.click
                    : SystemMouseCursors.basic,
                onEnter: (_) {
                  if (col.isSortable) {
                    setState(() => _hoveredHeaderId = col.id);
                  }
                },
                onExit: (_) {
                  if (_hoveredHeaderId == col.id) {
                    setState(() => _hoveredHeaderId = null);
                  }
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: col.isSortable ? () => _toggleSort(col) : null,
                  child: Align(
                    alignment: col.numeric
                        ? Alignment.centerRight
                        : col.alignment,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            col.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.2,
                              color: _sortColumnId == col.id ||
                                      _hoveredHeaderId == col.id
                                  ? theme.foreground
                                  : theme.mutedForeground,
                            ),
                          ),
                        ),
                        if (col.isSortable) ...[
                          const SizedBox(width: 4),
                          Icon(
                            _sortColumnId == col.id
                                ? (_sortAscending
                                    ? Icons.arrow_upward_rounded
                                    : Icons.arrow_downward_rounded)
                                : Icons.unfold_more_rounded,
                            size: 14,
                            color: _sortColumnId == col.id
                                ? theme.primary
                                : theme.mutedForeground.withValues(alpha: 0.65),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRow({
    required BuildContext context,
    required BitsThemeData theme,
    required T item,
    required int index,
    required bool isSelected,
  }) {
    final isHovered = _hoveredRowIndex == index;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final hoverEnabled = widget.enableRowHover ??
        (widget.rowHoverColor != null ||
            widget.onRowTap != null ||
            widget.selectable);
    final hoverBg =
        widget.rowHoverColor ?? theme.surfaceHover.withValues(alpha: 0.72);
    final restingBg = (widget.striped && index.isOdd)
        ? theme.secondary.withValues(alpha: 0.28)
        : hoverBg.withValues(alpha: 0.0);

    final rowBg = isSelected
        ? theme.primary.withValues(alpha: theme.isDark ? 0.14 : 0.08)
        : (isHovered && hoverEnabled)
            ? hoverBg
            : restingBg;

    return MouseRegion(
      cursor: widget.onRowTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hoveredRowIndex = index),
      onExit: (_) {
        if (_hoveredRowIndex == index) {
          setState(() => _hoveredRowIndex = null);
        }
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onRowTap != null ? () => widget.onRowTap!(item) : null,
        child: AnimatedContainer(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 110),
          constraints: BoxConstraints(minHeight: widget.rowHeight),
          color: rowBg,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            children: [
              if (widget.selectable)
                SizedBox(
                  width: 36,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _TableCheckbox(
                      checked: isSelected,
                      indeterminate: false,
                      enabled: true,
                      onTap: () => _toggleRowSelection(item),
                    ),
                  ),
                ),
              for (final col in widget.columns)
                _wrapCell(
                  column: col,
                  child: Align(
                    alignment: col.numeric
                        ? Alignment.centerRight
                        : col.alignment,
                    child: DefaultTextStyle(
                      style: TextStyle(
                        fontSize: 13.5,
                        color: theme.foreground,
                      ),
                      child: col.cellBuilder(context, item),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _wrapCell({
    required BitsTableColumn<T> column,
    required Widget child,
  }) {
    final padded = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: child,
    );
    if (column.width != null) {
      return SizedBox(width: column.width, child: padded);
    }
    return Expanded(flex: column.flex, child: padded);
  }

  Widget _buildDefaultEmptyState(BitsThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: theme.secondary,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.border),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.inbox_outlined,
              size: 20,
              color: theme.mutedForeground,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            widget.emptyTitle,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: theme.foreground,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.emptyDescription,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: theme.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }
}

class _TableCheckbox extends StatefulWidget {
  const _TableCheckbox({
    required this.checked,
    required this.indeterminate,
    required this.enabled,
    required this.onTap,
  });

  final bool checked;
  final bool indeterminate;
  final bool enabled;
  final VoidCallback onTap;

  @override
  State<_TableCheckbox> createState() => _TableCheckboxState();
}

class _TableCheckboxState extends State<_TableCheckbox> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final isActive = widget.checked || widget.indeterminate;

    return MouseRegion(
      cursor:
          widget.enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.enabled ? widget.onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 130),
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: isActive
                ? theme.primary
                : _hovered && widget.enabled
                    ? theme.surfaceHover
                    : theme.surfaceHover.withValues(alpha: 0.0),
            borderRadius: BorderRadius.circular(5),
            border: Border.all(
              color: isActive
                  ? theme.primary
                  : _hovered && widget.enabled
                      ? theme.borderStrong
                      : theme.borderStrong.withValues(alpha: 0.75),
              width: 1.4,
            ),
          ),
          alignment: Alignment.center,
          child: widget.checked
              ? Icon(
                  Icons.check_rounded,
                  size: 13,
                  color: theme.primaryForeground,
                )
              : widget.indeterminate
                  ? Icon(
                      Icons.remove_rounded,
                      size: 13,
                      color: theme.primaryForeground,
                    )
                  : null,
        ),
      ),
    );
  }
}
