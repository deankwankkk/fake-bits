import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

/// Descriptor for an element placed on a [BitsInfiniteCanvas].
@immutable
class CanvasItem {
  const CanvasItem({
    required this.id,
    required this.position,
    required this.size,
    required this.child,
    this.locked = false,
    this.minimapColor,
  });

  /// Unique identifier for selection, tracking, and drag updates.
  final String id;

  /// Top-left position in world coordinates.
  final Offset position;

  /// Dimensions in world coordinates.
  final Size size;

  /// Widget rendered inside the item's world-space bounds.
  final Widget child;

  /// Prevents dragging when `true`.
  final bool locked;

  /// Optional custom fill tint for this item's footprint in the mini-map.
  final Color? minimapColor;

  /// Axis-aligned bounding box in world coordinates.
  Rect get bounds => position & size;

  CanvasItem copyWith({
    String? id,
    Offset? position,
    Size? size,
    Widget? child,
    bool? locked,
    Color? minimapColor,
  }) {
    return CanvasItem(
      id: id ?? this.id,
      position: position ?? this.position,
      size: size ?? this.size,
      child: child ?? this.child,
      locked: locked ?? this.locked,
      minimapColor: minimapColor ?? this.minimapColor,
    );
  }
}

/// Background grid presentation for [BitsInfiniteCanvas].
enum CanvasGridStyle { dots, lines, none }

/// Active pointer interaction tool for [BitsInfiniteCanvas].
enum CanvasToolMode { select, pan }

/// Controller managing viewport transform, selection, and tool mode for
/// [BitsInfiniteCanvas].
class BitsInfiniteCanvasController extends ChangeNotifier {
  BitsInfiniteCanvasController({
    Offset initialOffset = Offset.zero,
    double initialScale = 1.0,
    Set<String>? initialSelectedIds,
    CanvasToolMode initialToolMode = CanvasToolMode.select,
  })  : _offset = initialOffset,
        _scale = initialScale.clamp(minScale, maxScale),
        _selectedIds = <String>{...?initialSelectedIds},
        _toolMode = initialToolMode;

  /// Minimum supported zoom factor (20%).
  static const double minScale = 0.2;

  /// Maximum supported zoom factor (300%).
  static const double maxScale = 3.0;

  Offset _offset;
  double _scale;
  final Set<String> _selectedIds;
  CanvasToolMode _toolMode;
  Size _viewportSize = Size.zero;

  /// Screen-space translation of the world origin `(0, 0)`.
  Offset get offset => _offset;

  /// Current zoom scale clamped within `[minScale, maxScale]`.
  double get scale => _scale;

  /// Unmodifiable set of currently selected [CanvasItem.id] values.
  Set<String> get selectedIds => Set<String>.unmodifiable(_selectedIds);

  /// Active interaction tool (`select` or `pan`).
  CanvasToolMode get toolMode => _toolMode;

  /// Converts a viewport-local screen point into world coordinates.
  Offset screenToWorld(Offset screenPoint) => (screenPoint - _offset) / _scale;

  /// Converts a world coordinate into a viewport-local screen point.
  Offset worldToScreen(Offset worldPoint) => worldPoint * _scale + _offset;

  /// Converts a viewport-local screen rectangle into world coordinates.
  Rect screenRectToWorld(Rect screenRect) {
    final topLeft = screenToWorld(screenRect.topLeft);
    final bottomRight = screenToWorld(screenRect.bottomRight);
    return Rect.fromPoints(topLeft, bottomRight);
  }

  /// Whether [id] is currently selected.
  bool isSelected(String id) => _selectedIds.contains(id);

  void _attachViewportSize(Size size) {
    _viewportSize = size;
  }

  /// Zooms in by [factor] around [focalPoint] (or viewport center if omitted).
  void zoomIn({Offset? focalPoint, double factor = 1.25}) {
    zoomTo(_scale * factor, focalPoint: focalPoint);
  }

  /// Zooms out by [factor] around [focalPoint] (or viewport center if omitted).
  void zoomOut({Offset? focalPoint, double factor = 1.25}) {
    zoomTo(_scale / factor, focalPoint: focalPoint);
  }

  /// Zooms to [targetScale] (clamped to `[minScale, maxScale]`), preserving
  /// the world point under [focalPoint] (or viewport center when available).
  void zoomTo(double targetScale, {Offset? focalPoint}) {
    final clamped = targetScale.clamp(minScale, maxScale);
    if ((clamped - _scale).abs() < 1e-6) return;

    final anchor = focalPoint ??
        (_viewportSize.isEmpty
            ? Offset.zero
            : Offset(_viewportSize.width * 0.5, _viewportSize.height * 0.5));

    final worldAnchor = screenToWorld(anchor);
    _scale = clamped;
    _offset = anchor - worldAnchor * _scale;
    notifyListeners();
  }

  /// Resets the viewport to origin `(0, 0)` at `100%` zoom.
  void resetView() {
    if (_offset == Offset.zero && _scale == 1.0) return;
    _offset = Offset.zero;
    _scale = 1.0;
    notifyListeners();
  }

  /// Adjusts scale and offset to frame all [items] inside [viewportSize].
  void fitToItems(
    Size viewportSize,
    List<CanvasItem> items, {
    EdgeInsets padding = const EdgeInsets.all(72),
    double maxFitScale = 1.25,
  }) {
    if (viewportSize.isEmpty) return;
    if (items.isEmpty) {
      _scale = 1.0;
      _offset = Offset(viewportSize.width * 0.5, viewportSize.height * 0.5);
      notifyListeners();
      return;
    }

    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = double.negativeInfinity;
    var maxY = double.negativeInfinity;

    for (final item in items) {
      if (item.position.dx < minX) minX = item.position.dx;
      if (item.position.dy < minY) minY = item.position.dy;
      final right = item.position.dx + item.size.width;
      final bottom = item.position.dy + item.size.height;
      if (right > maxX) maxX = right;
      if (bottom > maxY) maxY = bottom;
    }

    final contentWidth = math.max(1.0, maxX - minX);
    final contentHeight = math.max(1.0, maxY - minY);
    final availableWidth =
        math.max(1.0, viewportSize.width - padding.horizontal);
    final availableHeight =
        math.max(1.0, viewportSize.height - padding.vertical);

    final upperScale = maxFitScale.clamp(minScale, maxScale);
    final fitScale = math
        .min(availableWidth / contentWidth, availableHeight / contentHeight)
        .clamp(minScale, upperScale);

    final contentCenter = Offset((minX + maxX) * 0.5, (minY + maxY) * 0.5);
    final viewportCenter = Offset(
      padding.left + availableWidth * 0.5,
      padding.top + availableHeight * 0.5,
    );

    _scale = fitScale;
    _offset = viewportCenter - contentCenter * _scale;
    notifyListeners();
  }

  /// Pans the viewport by a screen-space [delta].
  void panBy(Offset delta) {
    if (delta == Offset.zero) return;
    _offset += delta;
    notifyListeners();
  }

  /// Directly sets the screen-space viewport [offset].
  void setOffset(Offset value) {
    if (_offset == value) return;
    _offset = value;
    notifyListeners();
  }

  /// Centers the viewport on [worldPoint] given [viewportSize].
  void centerOnWorldPoint(Offset worldPoint, Size viewportSize) {
    final center = Offset(viewportSize.width * 0.5, viewportSize.height * 0.5);
    final nextOffset = center - worldPoint * _scale;
    if (nextOffset == _offset) return;
    _offset = nextOffset;
    notifyListeners();
  }

  /// Switches the active tool mode (`select` or `pan`).
  void setToolMode(CanvasToolMode mode) {
    if (_toolMode == mode) return;
    _toolMode = mode;
    notifyListeners();
  }

  /// Toggles between [CanvasToolMode.select] and [CanvasToolMode.pan].
  void toggleToolMode() {
    setToolMode(
      _toolMode == CanvasToolMode.select
          ? CanvasToolMode.pan
          : CanvasToolMode.select,
    );
  }

  /// Selects [id], optionally preserving existing selection when [additive].
  void select(String id, {bool additive = false}) {
    if (!additive && _selectedIds.length == 1 && _selectedIds.contains(id)) {
      return;
    }
    if (!additive) {
      _selectedIds.clear();
    }
    final changed = _selectedIds.add(id) || !additive;
    if (changed) notifyListeners();
  }

  /// Toggles [id] in the active selection set.
  void toggleSelection(String id) {
    if (!_selectedIds.remove(id)) {
      _selectedIds.add(id);
    }
    notifyListeners();
  }

  /// Replaces the entire selection set with [ids].
  void setSelection(Set<String> ids) {
    if (_selectedIds.length == ids.length && _selectedIds.containsAll(ids)) {
      return;
    }
    _selectedIds
      ..clear()
      ..addAll(ids);
    notifyListeners();
  }

  /// Clears all selected items.
  void clearSelection() {
    if (_selectedIds.isEmpty) return;
    _selectedIds.clear();
    notifyListeners();
  }
}

/// Interactive infinite 2D canvas with cursor-centered wheel/pinch zoom,
/// adaptive grid rendering, item dragging, Shift+click multi-select, marquee
/// selection, floating toolbar, and mini-map.
class BitsInfiniteCanvas extends StatefulWidget {
  const BitsInfiniteCanvas({
    super.key,
    required this.items,
    this.controller,
    this.onItemChanged,
    this.onItemsMoved,
    this.onSelectionChanged,
    this.gridStyle = CanvasGridStyle.dots,
    this.gridSpacing = 24.0,
    this.snapToGrid = false,
    this.snapGridSize = 16.0,
    this.showToolbar = true,
    this.showMinimap = true,
    this.extraToolbarActions,
    this.backgroundColor,
    this.gridColor,
    this.emptyState,
  });

  /// Items placed on the infinite canvas.
  final List<CanvasItem> items;

  /// Optional external controller. If omitted, an internal one is managed.
  final BitsInfiniteCanvasController? controller;

  /// Fired whenever a single item's position changes during dragging.
  final ValueChanged<CanvasItem>? onItemChanged;

  /// Fired with all updated item positions during single or group drags.
  final ValueChanged<Map<String, Offset>>? onItemsMoved;

  /// Fired when the selection set changes via click, Shift+click, or marquee.
  final ValueChanged<Set<String>>? onSelectionChanged;

  /// Background grid style (`dots`, `lines`, or `none`).
  final CanvasGridStyle gridStyle;

  /// Base world-space spacing between grid dots or lines.
  final double gridSpacing;

  /// Snaps dragged items to multiples of [snapGridSize] when `true`.
  final bool snapToGrid;

  /// World-space grid interval used when [snapToGrid] is enabled.
  final double snapGridSize;

  /// Shows the floating bottom toolbar when `true`.
  final bool showToolbar;

  /// Shows the floating bottom-right mini-map when `true`.
  final bool showMinimap;

  /// Optional extra action widgets appended to the floating toolbar.
  final List<Widget>? extraToolbarActions;

  /// Optional canvas background color override (defaults to `theme.background`).
  final Color? backgroundColor;

  /// Optional grid ink color override.
  final Color? gridColor;

  /// Optional widget centered on screen when [items] is empty.
  final Widget? emptyState;

  @override
  State<BitsInfiniteCanvas> createState() => _BitsInfiniteCanvasState();
}

class _BitsInfiniteCanvasState extends State<BitsInfiniteCanvas> {
  BitsInfiniteCanvasController? _internalController;
  BitsInfiniteCanvasController get _controller =>
      widget.controller ?? _internalController!;

  // Fallback local overrides when the caller doesn't pass onItemChanged.
  final Map<String, Offset> _localPositions = <String, Offset>{};

  // Middle-mouse / pan-mode / trackpad state.
  bool _isMiddlePanning = false;
  bool _isBackgroundPanning = false;
  double? _pinchStartScale;

  // Marquee selection state (in viewport-local screen coordinates).
  Offset? _marqueeStart;
  Offset? _marqueeCurrent;
  Set<String> _marqueeBaseSelection = <String>{};

  // Active item drag state (supports multi-item dragging).
  String? _draggingAnchorId;
  Offset _dragAccumulatedWorldDelta = Offset.zero;
  Map<String, Offset> _dragStartPositions = <String, Offset>{};

  // Hover state for subtle visual affordance.
  String? _hoveredItemId;

  Size _viewportSize = Size.zero;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _internalController = BitsInfiniteCanvasController();
    }
    _controller.addListener(_handleControllerChanged);
  }

  @override
  void didUpdateWidget(covariant BitsInfiniteCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _internalController)
          ?.removeListener(_handleControllerChanged);
      if (widget.controller == null && _internalController == null) {
        _internalController = BitsInfiniteCanvasController();
      } else if (widget.controller != null && _internalController != null) {
        _internalController!.dispose();
        _internalController = null;
      }
      _controller.addListener(_handleControllerChanged);
    }

    // Clear fallback overrides if external callbacks are now provided.
    if (widget.onItemChanged != null || widget.onItemsMoved != null) {
      _localPositions.clear();
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_handleControllerChanged);
    _internalController?.dispose();
    super.dispose();
  }

  void _handleControllerChanged() {
    if (mounted) setState(() {});
  }

  List<CanvasItem> get _resolvedItems {
    if (_localPositions.isEmpty) return widget.items;
    return [
      for (final item in widget.items)
        _localPositions.containsKey(item.id)
            ? item.copyWith(position: _localPositions[item.id])
            : item,
    ];
  }

  bool get _isShiftPressed => HardwareKeyboard.instance.isShiftPressed;

  Rect? get _marqueeRect {
    if (_marqueeStart == null || _marqueeCurrent == null) return null;
    return Rect.fromPoints(_marqueeStart!, _marqueeCurrent!);
  }

  void _notifySelectionChanged() {
    widget.onSelectionChanged?.call(_controller.selectedIds);
  }

  // ---------------------------------------------------------------------------
  // Pointer signals: cursor-centered wheel zoom & trackpad pan/pinch
  // ---------------------------------------------------------------------------

  void _handlePointerSignal(PointerSignalEvent event) {
    if (event is PointerScrollEvent) {
      GestureBinding.instance.pointerSignalResolver.register(event, (signal) {
        final scroll = signal as PointerScrollEvent;
        final dx = scroll.scrollDelta.dx;
        final dy = scroll.scrollDelta.dy;

        // Horizontal-only scroll pans horizontally; Shift+scroll pans.
        if (_isShiftPressed) {
          _controller.panBy(Offset(-dy, -dx));
          return;
        }
        if (dy.abs() < 0.01 && dx.abs() > 0.01) {
          _controller.panBy(Offset(-dx, 0));
          return;
        }

        // Cursor-centered exponential wheel zoom.
        final factor = math.exp(-dy * 0.0018).clamp(0.75, 1.35);
        _controller.zoomTo(
          _controller.scale * factor,
          focalPoint: scroll.localPosition,
        );
      });
    } else if (event is PointerScaleEvent) {
      GestureBinding.instance.pointerSignalResolver.register(event, (signal) {
        final scaleEvent = signal as PointerScaleEvent;
        _controller.zoomTo(
          _controller.scale * scaleEvent.scale,
          focalPoint: scaleEvent.localPosition,
        );
      });
    }
  }

  void _handlePointerPanZoomStart(PointerPanZoomStartEvent event) {
    _pinchStartScale = _controller.scale;
  }

  void _handlePointerPanZoomUpdate(PointerPanZoomUpdateEvent event) {
    if ((event.scale - 1.0).abs() > 0.001 && _pinchStartScale != null) {
      _controller.zoomTo(
        _pinchStartScale! * event.scale,
        focalPoint: event.localPosition,
      );
    }
    if (event.panDelta != Offset.zero) {
      _controller.panBy(event.panDelta);
    }
  }

  void _handlePointerPanZoomEnd(PointerPanZoomEndEvent event) {
    _pinchStartScale = null;
  }

  // ---------------------------------------------------------------------------
  // Middle-mouse panning anywhere on canvas
  // ---------------------------------------------------------------------------

  void _handleOuterPointerDown(PointerDownEvent event) {
    if ((event.buttons & kMiddleMouseButton) != 0) {
      setState(() => _isMiddlePanning = true);
    }
  }

  void _handleOuterPointerMove(PointerMoveEvent event) {
    if (_isMiddlePanning) {
      if ((event.buttons & kMiddleMouseButton) == 0) {
        setState(() => _isMiddlePanning = false);
      } else {
        _controller.panBy(event.delta);
      }
    }
  }

  void _handleOuterPointerUpOrCancel(PointerEvent event) {
    if (_isMiddlePanning) {
      setState(() => _isMiddlePanning = false);
    }
  }

  // ---------------------------------------------------------------------------
  // Background pan & marquee box selection
  // ---------------------------------------------------------------------------

  void _handleBackgroundTapDown(TapDownDetails details) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_controller.toolMode == CanvasToolMode.select && !_isShiftPressed) {
      if (_controller.selectedIds.isNotEmpty) {
        _controller.clearSelection();
        _notifySelectionChanged();
      }
    }
  }

  void _handleBackgroundPanStart(DragStartDetails details) {
    if (_isMiddlePanning) return;
    FocusManager.instance.primaryFocus?.unfocus();

    if (_controller.toolMode == CanvasToolMode.pan) {
      setState(() => _isBackgroundPanning = true);
      return;
    }

    // Select mode: begin marquee box selection.
    final additive = _isShiftPressed;
    _marqueeBaseSelection =
        additive ? Set<String>.from(_controller.selectedIds) : <String>{};
    if (!additive && _controller.selectedIds.isNotEmpty) {
      _controller.clearSelection();
      _notifySelectionChanged();
    }
    setState(() {
      _marqueeStart = details.localPosition;
      _marqueeCurrent = details.localPosition;
    });
  }

  void _handleBackgroundPanUpdate(DragUpdateDetails details) {
    if (_isMiddlePanning) return;

    if (_controller.toolMode == CanvasToolMode.pan || _isBackgroundPanning) {
      _controller.panBy(details.delta);
      return;
    }

    if (_marqueeStart == null) return;
    setState(() {
      _marqueeCurrent = details.localPosition;
    });

    final screenRect = _marqueeRect;
    if (screenRect == null) return;
    final worldRect = _controller.screenRectToWorld(screenRect);

    final hitIds = Set<String>.from(_marqueeBaseSelection);
    for (final item in _resolvedItems) {
      if (!item.locked && item.bounds.overlaps(worldRect)) {
        hitIds.add(item.id);
      }
    }
    _controller.setSelection(hitIds);
    _notifySelectionChanged();
  }

  void _handleBackgroundPanEnd() {
    if (_isBackgroundPanning) {
      setState(() => _isBackgroundPanning = false);
    }
    if (_marqueeStart != null || _marqueeCurrent != null) {
      setState(() {
        _marqueeStart = null;
        _marqueeCurrent = null;
        _marqueeBaseSelection = <String>{};
      });
    }
  }

  // ---------------------------------------------------------------------------
  // Item selection & dragging (single or multi-select group)
  // ---------------------------------------------------------------------------

  void _handleItemTapDown(CanvasItem item) {
    if (_controller.toolMode != CanvasToolMode.select) return;

    if (_isShiftPressed) {
      _controller.toggleSelection(item.id);
      _notifySelectionChanged();
    } else if (!_controller.isSelected(item.id)) {
      _controller.select(item.id);
      _notifySelectionChanged();
    }
  }

  void _handleItemDragStart(CanvasItem item, DragStartDetails details) {
    if (_isMiddlePanning || _controller.toolMode != CanvasToolMode.select) {
      return;
    }

    if (!_controller.isSelected(item.id)) {
      _controller.select(item.id, additive: _isShiftPressed);
      _notifySelectionChanged();
    }

    if (item.locked) return;

    final items = _resolvedItems;
    final startMap = <String, Offset>{};
    for (final candidate in items) {
      if (!candidate.locked && _controller.isSelected(candidate.id)) {
        startMap[candidate.id] = candidate.position;
      }
    }
    startMap.putIfAbsent(item.id, () => item.position);

    setState(() {
      _draggingAnchorId = item.id;
      _dragAccumulatedWorldDelta = Offset.zero;
      _dragStartPositions = startMap;
    });
  }

  void _handleItemDragUpdate(CanvasItem item, DragUpdateDetails details) {
    if (_draggingAnchorId != item.id || _dragStartPositions.isEmpty) return;

    // Because the item's GestureDetector sits inside Transform.scale(scale),
    // DragUpdateDetails.delta is already transformed into world coordinates.
    _dragAccumulatedWorldDelta += details.delta;

    final updatedPositions = <String, Offset>{};
    final itemsById = <String, CanvasItem>{
      for (final current in _resolvedItems) current.id: current,
    };

    for (final entry in _dragStartPositions.entries) {
      final raw = entry.value + _dragAccumulatedWorldDelta;
      final snapped = _snapOffset(raw);
      updatedPositions[entry.key] = snapped;
    }

    final hasExternalHandler =
        widget.onItemChanged != null || widget.onItemsMoved != null;

    if (!hasExternalHandler) {
      setState(() {
        _localPositions.addAll(updatedPositions);
      });
      return;
    }

    if (widget.onItemsMoved != null) {
      widget.onItemsMoved!(Map<String, Offset>.unmodifiable(updatedPositions));
    }

    if (widget.onItemChanged != null) {
      for (final entry in updatedPositions.entries) {
        final original = itemsById[entry.key];
        if (original != null && original.position != entry.value) {
          widget.onItemChanged!(original.copyWith(position: entry.value));
        }
      }
    }
  }

  void _handleItemDragEnd() {
    if (_draggingAnchorId == null) return;
    setState(() {
      _draggingAnchorId = null;
      _dragAccumulatedWorldDelta = Offset.zero;
      _dragStartPositions = <String, Offset>{};
    });
  }

  Offset _snapOffset(Offset raw) {
    if (!widget.snapToGrid || widget.snapGridSize <= 0) return raw;
    final step = widget.snapGridSize;
    return Offset(
      (raw.dx / step).roundToDouble() * step,
      (raw.dy / step).roundToDouble() * step,
    );
  }

  MouseCursor get _canvasCursor {
    if (_isMiddlePanning || _isBackgroundPanning) {
      return SystemMouseCursors.grabbing;
    }
    if (_controller.toolMode == CanvasToolMode.pan) {
      return SystemMouseCursors.grab;
    }
    return SystemMouseCursors.basic;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final items = _resolvedItems;
    final canvasBg = widget.backgroundColor ?? theme.background;
    final isPanMode = _controller.toolMode == CanvasToolMode.pan;

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportSize = Size(
          constraints.maxWidth.isFinite ? constraints.maxWidth : 0,
          constraints.maxHeight.isFinite ? constraints.maxHeight : 0,
        );
        _viewportSize = viewportSize;
        _controller._attachViewportSize(viewportSize);

        return ClipRect(
          child: ColoredBox(
            color: canvasBg,
            child: MouseRegion(
              cursor: _canvasCursor,
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerSignal: _handlePointerSignal,
                onPointerPanZoomStart: _handlePointerPanZoomStart,
                onPointerPanZoomUpdate: _handlePointerPanZoomUpdate,
                onPointerPanZoomEnd: _handlePointerPanZoomEnd,
                onPointerDown: _handleOuterPointerDown,
                onPointerMove: _handleOuterPointerMove,
                onPointerUp: _handleOuterPointerUpOrCancel,
                onPointerCancel: _handleOuterPointerUpOrCancel,
                child: Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    // 1. Zoom-adaptive infinite grid background.
                    Positioned.fill(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: _InfiniteGridPainter(
                            offset: _controller.offset,
                            scale: _controller.scale,
                            style: widget.gridStyle,
                            spacing: widget.gridSpacing,
                            theme: theme,
                            gridColorOverride: widget.gridColor,
                          ),
                        ),
                      ),
                    ),

                    // 2. Background gesture surface (pan or marquee selection).
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTapDown: _handleBackgroundTapDown,
                        onPanStart: _handleBackgroundPanStart,
                        onPanUpdate: _handleBackgroundPanUpdate,
                        onPanEnd: (_) => _handleBackgroundPanEnd(),
                        onPanCancel: _handleBackgroundPanEnd,
                      ),
                    ),

                    // 3. Optional empty state overlay.
                    if (items.isEmpty && widget.emptyState != null)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: Center(child: widget.emptyState),
                        ),
                      ),

                    // 4. World-space CanvasItems positioned in screen space
                    //    with top-left scaling so hit-testing works at any
                    //    negative or positive world coordinate.
                    for (final item in items)
                      _buildPositionedItem(
                        item: item,
                        isPanMode: isPanMode,
                      ),

                    // 5. Crisp screen-space selection borders, corner handles,
                    //    group bounds, and marquee selection rectangle.
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _CanvasSelectionOverlayPainter(
                            items: items,
                            selectedIds: _controller.selectedIds,
                            hoveredId: isPanMode ? null : _hoveredItemId,
                            offset: _controller.offset,
                            scale: _controller.scale,
                            marqueeRect: _marqueeRect,
                            theme: theme,
                          ),
                        ),
                      ),
                    ),

                    // 6. Floating Bottom Toolbar.
                    if (widget.showToolbar)
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 18,
                        child: Align(
                          alignment: (widget.showMinimap &&
                                  viewportSize.width >= 520 &&
                                  viewportSize.width < 720)
                              ? Alignment.bottomLeft
                              : Alignment.bottomCenter,
                          child: _CanvasFloatingToolbar(
                            controller: _controller,
                            theme: theme,
                            reducedMotion: reducedMotion,
                            onFitView: () =>
                                _controller.fitToItems(_viewportSize, items),
                            extraActions: widget.extraToolbarActions,
                          ),
                        ),
                      ),

                    // 7. Floating Bottom-Right Mini-Map.
                    if (widget.showMinimap && viewportSize.width >= 520)
                      Positioned(
                        right: 16,
                        bottom: 18,
                        child: _CanvasMinimap(
                          items: items,
                          controller: _controller,
                          viewportSize: viewportSize,
                          theme: theme,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPositionedItem({
    required CanvasItem item,
    required bool isPanMode,
  }) {
    final screenPos = _controller.worldToScreen(item.position);
    final isDraggingThis = _draggingAnchorId == item.id;
    final cursor = item.locked
        ? SystemMouseCursors.basic
        : (isDraggingThis
            ? SystemMouseCursors.grabbing
            : SystemMouseCursors.grab);

    return Positioned(
      key: ValueKey<String>('canvas_item_${item.id}'),
      left: screenPos.dx,
      top: screenPos.dy,
      child: IgnorePointer(
        ignoring: isPanMode,
        child: Transform.scale(
          scale: _controller.scale,
          alignment: Alignment.topLeft,
          child: MouseRegion(
            cursor: cursor,
            onEnter: (_) {
              if (_hoveredItemId != item.id) {
                setState(() => _hoveredItemId = item.id);
              }
            },
            onExit: (_) {
              if (_hoveredItemId == item.id) {
                setState(() => _hoveredItemId = null);
              }
            },
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTapDown: (_) => _handleItemTapDown(item),
              onPanStart: (details) => _handleItemDragStart(item, details),
              onPanUpdate: (details) => _handleItemDragUpdate(item, details),
              onPanEnd: (_) => _handleItemDragEnd(),
              onPanCancel: _handleItemDragEnd,
              child: SizedBox(
                width: item.size.width,
                height: item.size.height,
                child: item.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// Zoom-Adaptive Infinite Grid Painter
// =============================================================================

class _InfiniteGridPainter extends CustomPainter {
  const _InfiniteGridPainter({
    required this.offset,
    required this.scale,
    required this.style,
    required this.spacing,
    required this.theme,
    this.gridColorOverride,
  });

  final Offset offset;
  final double scale;
  final CanvasGridStyle style;
  final double spacing;
  final BitsThemeData theme;
  final Color? gridColorOverride;

  @override
  void paint(Canvas canvas, Size size) {
    if (style == CanvasGridStyle.none || spacing <= 0 || size.isEmpty) return;

    // Pick an adaptive power-of-two multiplier so screen spacing stays legible.
    var worldStep = spacing;
    var screenStep = worldStep * scale;
    while (screenStep < 14.0) {
      worldStep *= 2.0;
      screenStep = worldStep * scale;
    }
    while (screenStep > 72.0) {
      worldStep *= 0.5;
      screenStep = worldStep * scale;
    }

    final baseColor = gridColorOverride ?? theme.borderStrong;

    final firstCol = ((-offset.dx) / screenStep).floor() - 1;
    final lastCol = ((size.width - offset.dx) / screenStep).ceil() + 1;
    final firstRow = ((-offset.dy) / screenStep).floor() - 1;
    final lastRow = ((size.height - offset.dy) / screenStep).ceil() + 1;

    // Subtle fade as spacing compresses toward threshold.
    final densityAlpha = ((screenStep - 10.0) / 14.0).clamp(0.35, 1.0);

    if (style == CanvasGridStyle.dots) {
      final minorPaint = Paint()
        ..color = baseColor.withValues(
          alpha: (theme.isDark ? 0.42 : 0.55) * densityAlpha,
        )
        ..style = PaintingStyle.fill;

      final majorPaint = Paint()
        ..color = baseColor.withValues(
          alpha: (theme.isDark ? 0.72 : 0.82) * densityAlpha,
        )
        ..style = PaintingStyle.fill;

      final minorRadius = (0.95 + (scale - 0.5).clamp(0.0, 1.0) * 0.35);
      final majorRadius = minorRadius + 0.45;

      for (var row = firstRow; row <= lastRow; row++) {
        final y = offset.dy + row * screenStep;
        if (y < -4 || y > size.height + 4) continue;
        final isMajorRow = row % 4 == 0;

        for (var col = firstCol; col <= lastCol; col++) {
          final x = offset.dx + col * screenStep;
          if (x < -4 || x > size.width + 4) continue;
          final isMajor = isMajorRow && col % 4 == 0;
          canvas.drawCircle(
            Offset(x, y),
            isMajor ? majorRadius : minorRadius,
            isMajor ? majorPaint : minorPaint,
          );
        }
      }
    } else if (style == CanvasGridStyle.lines) {
      final minorPaint = Paint()
        ..color = baseColor.withValues(
          alpha: (theme.isDark ? 0.22 : 0.32) * densityAlpha,
        )
        ..strokeWidth = 1.0;

      final majorPaint = Paint()
        ..color = baseColor.withValues(
          alpha: (theme.isDark ? 0.44 : 0.54) * densityAlpha,
        )
        ..strokeWidth = 1.0;

      for (var col = firstCol; col <= lastCol; col++) {
        final x = (offset.dx + col * screenStep).roundToDouble() + 0.5;
        if (x < -1 || x > size.width + 1) continue;
        final paint = col % 4 == 0 ? majorPaint : minorPaint;
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      }

      for (var row = firstRow; row <= lastRow; row++) {
        final y = (offset.dy + row * screenStep).roundToDouble() + 0.5;
        if (y < -1 || y > size.height + 1) continue;
        final paint = row % 4 == 0 ? majorPaint : minorPaint;
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      }
    }

    // Subtle origin crosshair at world (0, 0) when visible.
    if (offset.dx >= -24 &&
        offset.dx <= size.width + 24 &&
        offset.dy >= -24 &&
        offset.dy <= size.height + 24) {
      final originPaint = Paint()
        ..color = theme.primary.withValues(alpha: theme.isDark ? 0.35 : 0.28)
        ..strokeWidth = 1.0;
      const arm = 8.0;
      canvas.drawLine(
        Offset(offset.dx - arm, offset.dy),
        Offset(offset.dx + arm, offset.dy),
        originPaint,
      );
      canvas.drawLine(
        Offset(offset.dx, offset.dy - arm),
        Offset(offset.dx, offset.dy + arm),
        originPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _InfiniteGridPainter oldDelegate) {
    return oldDelegate.offset != offset ||
        oldDelegate.scale != scale ||
        oldDelegate.style != style ||
        oldDelegate.spacing != spacing ||
        oldDelegate.theme != theme ||
        oldDelegate.gridColorOverride != gridColorOverride;
  }
}

// =============================================================================
// Screen-Space Selection Overlay & Marquee Painter
// =============================================================================

class _CanvasSelectionOverlayPainter extends CustomPainter {
  const _CanvasSelectionOverlayPainter({
    required this.items,
    required this.selectedIds,
    required this.hoveredId,
    required this.offset,
    required this.scale,
    required this.marqueeRect,
    required this.theme,
  });

  final List<CanvasItem> items;
  final Set<String> selectedIds;
  final String? hoveredId;
  final Offset offset;
  final double scale;
  final Rect? marqueeRect;
  final BitsThemeData theme;

  Rect _toScreenRect(CanvasItem item) {
    final topLeft = item.position * scale + offset;
    return Rect.fromLTWH(
      topLeft.dx,
      topLeft.dy,
      item.size.width * scale,
      item.size.height * scale,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Subtle hover outline on unselected item.
    if (hoveredId != null && !selectedIds.contains(hoveredId)) {
      for (final item in items) {
        if (item.id == hoveredId) {
          final rect = _toScreenRect(item);
          final hoverPaint = Paint()
            ..color = theme.primary.withValues(alpha: 0.42)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0;
          canvas.drawRect(rect.inflate(0.5), hoverPaint);
          break;
        }
      }
    }

    // 2. Selected items: crisp selection border + 4 corner handles.
    final selectedItems = <CanvasItem>[
      for (final item in items)
        if (selectedIds.contains(item.id)) item,
    ];

    Rect? groupBounds;

    final borderPaint = Paint()
      ..color = theme.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final lockedBorderPaint = Paint()
      ..color = theme.mutedForeground.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25;

    final handleFill = Paint()
      ..color = theme.surface
      ..style = PaintingStyle.fill;

    final handleStroke = Paint()
      ..color = theme.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    const handleRadius = 3.5;

    for (final item in selectedItems) {
      final rect = _toScreenRect(item);
      groupBounds =
          groupBounds == null ? rect : groupBounds.expandToInclude(rect);

      canvas.drawRect(
        rect.inflate(0.75),
        item.locked ? lockedBorderPaint : borderPaint,
      );

      if (!item.locked && selectedItems.length == 1) {
        _drawCornerHandles(
          canvas,
          rect,
          handleRadius,
          handleFill,
          handleStroke,
        );
      }
    }

    // 3. Multi-selection group bounding frame with corner handles.
    if (selectedItems.length > 1 && groupBounds != null) {
      final groupRect = groupBounds.inflate(4.0);
      final groupPaint = Paint()
        ..color = theme.primary.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
      canvas.drawRect(groupRect, groupPaint);
      _drawCornerHandles(
        canvas,
        groupRect,
        handleRadius,
        handleFill,
        handleStroke,
      );
    }

    // 4. Active marquee box selection rectangle.
    if (marqueeRect != null &&
        (marqueeRect!.width > 1 || marqueeRect!.height > 1)) {
      final marqueeFill = Paint()
        ..color = theme.primary.withValues(alpha: theme.isDark ? 0.14 : 0.10)
        ..style = PaintingStyle.fill;
      final marqueeStroke = Paint()
        ..color = theme.primary.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;

      final rrect = RRect.fromRectAndRadius(marqueeRect!, const Radius.circular(2));
      canvas.drawRRect(rrect, marqueeFill);
      canvas.drawRRect(rrect, marqueeStroke);
    }
  }

  void _drawCornerHandles(
    Canvas canvas,
    Rect rect,
    double radius,
    Paint fill,
    Paint stroke,
  ) {
    final corners = <Offset>[
      rect.topLeft,
      rect.topRight,
      rect.bottomLeft,
      rect.bottomRight,
    ];
    for (final corner in corners) {
      final handleRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: corner,
          width: radius * 2,
          height: radius * 2,
        ),
        const Radius.circular(1.5),
      );
      canvas.drawRRect(handleRect, fill);
      canvas.drawRRect(handleRect, stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _CanvasSelectionOverlayPainter oldDelegate) {
    return oldDelegate.items != items ||
        oldDelegate.selectedIds != selectedIds ||
        oldDelegate.hoveredId != hoveredId ||
        oldDelegate.offset != offset ||
        oldDelegate.scale != scale ||
        oldDelegate.marqueeRect != marqueeRect ||
        oldDelegate.theme != theme;
  }
}

// =============================================================================
// Floating Bottom Toolbar
// =============================================================================

class _CanvasFloatingToolbar extends StatelessWidget {
  const _CanvasFloatingToolbar({
    required this.controller,
    required this.theme,
    required this.reducedMotion,
    required this.onFitView,
    this.extraActions,
  });

  final BitsInfiniteCanvasController controller;
  final BitsThemeData theme;
  final bool reducedMotion;
  final VoidCallback onFitView;
  final List<Widget>? extraActions;

  @override
  Widget build(BuildContext context) {
    final zoomPercent = (controller.scale * 100).round();
    final isSelect = controller.toolMode == CanvasToolMode.select;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      decoration: BoxDecoration(
        color: theme.surface.withValues(alpha: theme.isDark ? 0.94 : 0.97),
        borderRadius: theme.borderRadiusMd,
        border: Border.all(color: theme.border),
        boxShadow: theme.floatingShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ToolbarButton(
            icon: Icons.near_me_outlined,
            tooltip: 'Select tool',
            selected: isSelect,
            theme: theme,
            reducedMotion: reducedMotion,
            onTap: () => controller.setToolMode(CanvasToolMode.select),
          ),
          const SizedBox(width: 2),
          _ToolbarButton(
            icon: Icons.pan_tool_outlined,
            tooltip: 'Pan tool',
            selected: !isSelect,
            theme: theme,
            reducedMotion: reducedMotion,
            onTap: () => controller.setToolMode(CanvasToolMode.pan),
          ),
          _ToolbarDivider(theme: theme),
          _ToolbarButton(
            icon: Icons.remove_rounded,
            tooltip: 'Zoom out',
            enabled: controller.scale > BitsInfiniteCanvasController.minScale + 1e-4,
            theme: theme,
            reducedMotion: reducedMotion,
            onTap: () => controller.zoomOut(),
          ),
          _ToolbarReadoutButton(
            label: '$zoomPercent%',
            tooltip: 'Reset zoom to 100%',
            theme: theme,
            onTap: controller.resetView,
          ),
          _ToolbarButton(
            icon: Icons.add_rounded,
            tooltip: 'Zoom in',
            enabled: controller.scale < BitsInfiniteCanvasController.maxScale - 1e-4,
            theme: theme,
            reducedMotion: reducedMotion,
            onTap: () => controller.zoomIn(),
          ),
          _ToolbarDivider(theme: theme),
          _ToolbarButton(
            icon: Icons.fit_screen_rounded,
            tooltip: 'Fit view to items',
            theme: theme,
            reducedMotion: reducedMotion,
            onTap: onFitView,
          ),
          if (extraActions != null && extraActions!.isNotEmpty) ...[
            _ToolbarDivider(theme: theme),
            for (var i = 0; i < extraActions!.length; i++) ...[
              if (i > 0) const SizedBox(width: 2),
              extraActions![i],
            ],
          ],
        ],
      ),
    );
  }
}

class _ToolbarDivider extends StatelessWidget {
  const _ToolbarDivider({required this.theme});

  final BitsThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 18,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      color: theme.border,
    );
  }
}

class _ToolbarButton extends StatefulWidget {
  const _ToolbarButton({
    required this.icon,
    required this.tooltip,
    required this.theme,
    required this.reducedMotion,
    required this.onTap,
    this.selected = false,
    this.enabled = true,
  });

  final IconData icon;
  final String tooltip;
  final BitsThemeData theme;
  final bool reducedMotion;
  final VoidCallback onTap;
  final bool selected;
  final bool enabled;

  @override
  State<_ToolbarButton> createState() => _ToolbarButtonState();
}

class _ToolbarButtonState extends State<_ToolbarButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final bg = widget.selected
        ? theme.primary
        : (_hovered && widget.enabled
            ? theme.surfaceHover
            : theme.surfaceHover.withValues(alpha: 0.0));
    final fg = widget.selected
        ? theme.primaryForeground
        : (widget.enabled
            ? theme.foreground
            : theme.mutedForeground.withValues(alpha: 0.45));

    return Tooltip(
      message: widget.tooltip,
      waitDuration: const Duration(milliseconds: 450),
      child: MouseRegion(
        cursor: widget.enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.enabled ? widget.onTap : null,
          child: AnimatedContainer(
            duration: widget.reducedMotion
                ? Duration.zero
                : const Duration(milliseconds: 120),
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(math.max(4, theme.radiusSm - 1)),
            ),
            child: Icon(widget.icon, size: 16, color: fg),
          ),
        ),
      ),
    );
  }
}

class _ToolbarReadoutButton extends StatefulWidget {
  const _ToolbarReadoutButton({
    required this.label,
    required this.tooltip,
    required this.theme,
    required this.onTap,
  });

  final String label;
  final String tooltip;
  final BitsThemeData theme;
  final VoidCallback onTap;

  @override
  State<_ToolbarReadoutButton> createState() => _ToolbarReadoutButtonState();
}

class _ToolbarReadoutButtonState extends State<_ToolbarReadoutButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    return Tooltip(
      message: widget.tooltip,
      waitDuration: const Duration(milliseconds: 450),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Container(
            constraints: const BoxConstraints(minWidth: 46),
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _hovered ? theme.surfaceHover : Colors.transparent,
              borderRadius:
                  BorderRadius.circular(math.max(4, theme.radiusSm - 1)),
            ),
            child: Text(
              widget.label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: theme.foreground,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// Floating Bottom-Right Mini-Map (Click & Drag to Pan)
// =============================================================================

class _CanvasMinimap extends StatelessWidget {
  const _CanvasMinimap({
    required this.items,
    required this.controller,
    required this.viewportSize,
    required this.theme,
  });

  static const Size _mapSize = Size(168, 112);
  static const double _mapPadding = 10.0;

  final List<CanvasItem> items;
  final BitsInfiniteCanvasController controller;
  final Size viewportSize;
  final BitsThemeData theme;

  _MinimapTransform _computeTransform() {
    final viewportWorld = Rect.fromPoints(
      controller.screenToWorld(Offset.zero),
      controller.screenToWorld(Offset(viewportSize.width, viewportSize.height)),
    );

    var worldBounds = viewportWorld;
    for (final item in items) {
      worldBounds = worldBounds.expandToInclude(item.bounds);
    }

    // Add breathing margin around the combined world bounds.
    final padX = math.max(120.0, worldBounds.width * 0.14);
    final padY = math.max(90.0, worldBounds.height * 0.14);
    worldBounds = Rect.fromLTRB(
      worldBounds.left - padX,
      worldBounds.top - padY,
      worldBounds.right + padX,
      worldBounds.bottom + padY,
    );

    final innerW = _mapSize.width - _mapPadding * 2;
    final innerH = _mapSize.height - _mapPadding * 2;
    final mapScale = math.min(
      innerW / math.max(1.0, worldBounds.width),
      innerH / math.max(1.0, worldBounds.height),
    );

    final drawnW = worldBounds.width * mapScale;
    final drawnH = worldBounds.height * mapScale;
    final mapOrigin = Offset(
      _mapPadding + (innerW - drawnW) * 0.5,
      _mapPadding + (innerH - drawnH) * 0.5,
    );

    return _MinimapTransform(
      worldBounds: worldBounds,
      viewportWorld: viewportWorld,
      mapScale: mapScale,
      mapOrigin: mapOrigin,
    );
  }

  void _panToLocalPoint(Offset localPoint) {
    final t = _computeTransform();
    final worldPoint = t.mapToWorld(localPoint);
    controller.centerOnWorldPoint(worldPoint, viewportSize);
  }

  @override
  Widget build(BuildContext context) {
    final transform = _computeTransform();

    return Container(
      width: _mapSize.width,
      height: _mapSize.height,
      decoration: BoxDecoration(
        color: theme.surface.withValues(alpha: theme.isDark ? 0.92 : 0.96),
        borderRadius: theme.borderRadiusMd,
        border: Border.all(color: theme.border),
        boxShadow: theme.floatingShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(math.max(0, theme.radiusMd - 1)),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) => _panToLocalPoint(details.localPosition),
            onPanStart: (details) => _panToLocalPoint(details.localPosition),
            onPanUpdate: (details) => _panToLocalPoint(details.localPosition),
            child: CustomPaint(
              size: _mapSize,
              painter: _CanvasMinimapPainter(
                items: items,
                selectedIds: controller.selectedIds,
                transform: transform,
                theme: theme,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MinimapTransform {
  const _MinimapTransform({
    required this.worldBounds,
    required this.viewportWorld,
    required this.mapScale,
    required this.mapOrigin,
  });

  final Rect worldBounds;
  final Rect viewportWorld;
  final double mapScale;
  final Offset mapOrigin;

  Rect worldRectToMap(Rect worldRect) {
    return Rect.fromLTWH(
      mapOrigin.dx + (worldRect.left - worldBounds.left) * mapScale,
      mapOrigin.dy + (worldRect.top - worldBounds.top) * mapScale,
      math.max(2.0, worldRect.width * mapScale),
      math.max(2.0, worldRect.height * mapScale),
    );
  }

  Offset mapToWorld(Offset mapPoint) {
    return Offset(
      worldBounds.left + (mapPoint.dx - mapOrigin.dx) / mapScale,
      worldBounds.top + (mapPoint.dy - mapOrigin.dy) / mapScale,
    );
  }
}

class _CanvasMinimapPainter extends CustomPainter {
  const _CanvasMinimapPainter({
    required this.items,
    required this.selectedIds,
    required this.transform,
    required this.theme,
  });

  final List<CanvasItem> items;
  final Set<String> selectedIds;
  final _MinimapTransform transform;
  final BitsThemeData theme;

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Item footprints.
    for (final item in items) {
      final isSelected = selectedIds.contains(item.id);
      final mapRect = transform.worldRectToMap(item.bounds);
      final rrect = RRect.fromRectAndRadius(mapRect, const Radius.circular(1.5));

      final fillColor = isSelected
          ? theme.primary.withValues(alpha: 0.45)
          : (item.minimapColor ??
              (theme.isDark
                  ? theme.borderStrong.withValues(alpha: 0.72)
                  : theme.borderStrong.withValues(alpha: 0.85)));

      final strokeColor = isSelected
          ? theme.primary
          : theme.mutedForeground.withValues(alpha: 0.45);

      canvas.drawRRect(rrect, Paint()..color = fillColor);
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = strokeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.75,
      );
    }

    // 2. Current viewport rectangle.
    final vpRect = transform.worldRectToMap(transform.viewportWorld);
    final vpRRect = RRect.fromRectAndRadius(vpRect, const Radius.circular(2));

    canvas.drawRRect(
      vpRRect,
      Paint()..color = theme.primary.withValues(alpha: theme.isDark ? 0.14 : 0.10),
    );
    canvas.drawRRect(
      vpRRect,
      Paint()
        ..color = theme.primary.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25,
    );
  }

  @override
  bool shouldRepaint(covariant _CanvasMinimapPainter oldDelegate) {
    return oldDelegate.items != items ||
        oldDelegate.selectedIds != selectedIds ||
        oldDelegate.transform.worldBounds != transform.worldBounds ||
        oldDelegate.transform.viewportWorld != transform.viewportWorld ||
        oldDelegate.theme != theme;
  }
}
