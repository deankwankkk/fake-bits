import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';
import 'workflow_timeline.dart';

/// Semantic category of a [WorkflowNode] in an execution graph.
enum WorkflowNodeType {
  /// Event, schedule, or webhook entry point.
  trigger,

  /// Large language model or generative reasoning step.
  llm,

  /// External API call, code runner, or tool invocation.
  tool,

  /// Conditional branch or routing gate.
  condition,

  /// Terminal response, sink, or artifact output.
  output;

  /// Human-readable short badge label.
  String get label => switch (this) {
        WorkflowNodeType.trigger => 'Trigger',
        WorkflowNodeType.llm => 'LLM',
        WorkflowNodeType.tool => 'Tool',
        WorkflowNodeType.condition => 'Condition',
        WorkflowNodeType.output => 'Output',
      };

  /// Material icon matching this node type.
  IconData get icon => switch (this) {
        WorkflowNodeType.trigger => Icons.bolt_rounded,
        WorkflowNodeType.llm => Icons.auto_awesome_rounded,
        WorkflowNodeType.tool => Icons.terminal_rounded,
        WorkflowNodeType.condition => Icons.call_split_rounded,
        WorkflowNodeType.output => Icons.output_rounded,
      };

  /// Theme-harmonized accent color adapted to all 5 [BitsThemeData] presets
  /// in both Dark and Light modes.
  Color accentColor(BitsThemeData theme) {
    return switch (this) {
      WorkflowNodeType.trigger => theme.warning,
      WorkflowNodeType.llm => switch (theme.preset) {
          BitsColorPreset.industrial => theme.primary,
          BitsColorPreset.swissPaper => theme.accent,
          _ => Color.lerp(
              theme.accent,
              const Color(0xFF9B7BFF),
              theme.isDark ? 0.45 : 0.35,
            )!,
        },
      WorkflowNodeType.tool => theme.info,
      WorkflowNodeType.condition =>
        Color.lerp(theme.warning, theme.destructive, 0.38)!,
      WorkflowNodeType.output => theme.success,
    };
  }
}

/// Live execution state of a [WorkflowNode] or [WorkflowStepRecord].
enum WorkflowNodeStatus {
  /// Not yet executed or reset.
  idle,

  /// Actively processing.
  running,

  /// Completed without errors.
  success,

  /// Failed during execution.
  error,
}

/// Visual style for directional arrowheads rendered before target ports.
enum WorkflowArrowStyle {
  /// Sleek open architectural chevron (`>`), crisp and non-cluttered.
  chevron,

  /// Slender tapered stealth dart aligned to exact Bezier tangent.
  stealth,

  /// No arrowhead (clean minimal wire).
  none,
}

/// Flow animation rendered along active [WorkflowEdge] connections.
enum WorkflowEdgeAnimation {
  /// Subtle marching dashes paired with a sleek luminous gradient comet streak.
  cometDash,

  /// Pure slender glowing energy light-packet gliding along the hairline curve.
  pulseBeam,

  /// Crisp architectural marching dash flow (React Flow / Linear style).
  marchingDash,
}

/// Immutable node model rendered inside [BitsWorkflowEditor].
@immutable
class WorkflowNode {
  const WorkflowNode({
    required this.id,
    required this.title,
    this.subtitle,
    this.type = WorkflowNodeType.tool,
    this.position = Offset.zero,
    this.status = WorkflowNodeStatus.idle,
    this.meta,
    this.width = 210,
    this.inputCount,
    this.outputCount,
    this.inputLabels = const <String>[],
    this.outputLabels = const <String>[],
    this.topPortCount = 0,
    this.bottomPortCount = 0,
  });

  final String id;
  final String title;
  final String? subtitle;
  final WorkflowNodeType type;
  final Offset position;
  final WorkflowNodeStatus status;
  final String? meta;
  final double width;

  /// Explicit number of input ports on the left edge. When `null`, uses a
  /// semantic default per [WorkflowNodeType] (`0` for `trigger`, `1` otherwise).
  final int? inputCount;

  /// Explicit number of output ports on the right edge. When `null`, uses a
  /// semantic default per [WorkflowNodeType] (`0` for `output`, `2` for
  /// `condition`, `1` otherwise).
  final int? outputCount;

  /// Optional short port labels rendered beside left input ports.
  final List<String> inputLabels;

  /// Optional short port labels rendered beside right output ports.
  final List<String> outputLabels;

  /// Optional auxiliary sockets along the top edge (default `0`).
  final int topPortCount;

  /// Optional auxiliary sockets along the bottom edge (e.g. LLM model/memory).
  final int bottomPortCount;

  /// Effective input port count on the left edge.
  int get effectiveInputCount =>
      (inputCount ?? (type == WorkflowNodeType.trigger ? 0 : 1)).clamp(0, 6);

  /// Effective output port count on the right edge.
  int get effectiveOutputCount => (outputCount ??
          switch (type) {
            WorkflowNodeType.output => 0,
            WorkflowNodeType.condition => 2,
            _ => 1,
          })
      .clamp(0, 6);

  /// Resolved label for an output port at [index], if any.
  String? outputLabelAt(int index) {
    if (index < outputLabels.length && outputLabels[index].isNotEmpty) {
      return outputLabels[index];
    }
    if (type == WorkflowNodeType.condition &&
        effectiveOutputCount == 2 &&
        outputLabels.isEmpty) {
      return index == 0 ? 'True' : 'False';
    }
    return null;
  }

  /// Resolved label for an input port at [index], if any.
  String? inputLabelAt(int index) {
    if (index < inputLabels.length && inputLabels[index].isNotEmpty) {
      return inputLabels[index];
    }
    return null;
  }

  WorkflowNode copyWith({
    String? id,
    String? title,
    String? subtitle,
    bool clearSubtitle = false,
    WorkflowNodeType? type,
    Offset? position,
    WorkflowNodeStatus? status,
    String? meta,
    bool clearMeta = false,
    double? width,
    int? inputCount,
    int? outputCount,
    List<String>? inputLabels,
    List<String>? outputLabels,
    int? topPortCount,
    int? bottomPortCount,
  }) {
    return WorkflowNode(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: clearSubtitle ? null : (subtitle ?? this.subtitle),
      type: type ?? this.type,
      position: position ?? this.position,
      status: status ?? this.status,
      meta: clearMeta ? null : (meta ?? this.meta),
      width: width ?? this.width,
      inputCount: inputCount ?? this.inputCount,
      outputCount: outputCount ?? this.outputCount,
      inputLabels: inputLabels ?? this.inputLabels,
      outputLabels: outputLabels ?? this.outputLabels,
      topPortCount: topPortCount ?? this.topPortCount,
      bottomPortCount: bottomPortCount ?? this.bottomPortCount,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WorkflowNode &&
        other.id == id &&
        other.title == title &&
        other.subtitle == subtitle &&
        other.type == type &&
        other.position == position &&
        other.status == status &&
        other.meta == meta &&
        other.width == width &&
        other.inputCount == inputCount &&
        other.outputCount == outputCount &&
        other.topPortCount == topPortCount &&
        other.bottomPortCount == bottomPortCount &&
        _listEquals(other.inputLabels, inputLabels) &&
        _listEquals(other.outputLabels, outputLabels);
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        subtitle,
        type,
        position,
        status,
        meta,
        width,
        inputCount,
        outputCount,
        topPortCount,
        bottomPortCount,
        Object.hashAll(inputLabels),
        Object.hashAll(outputLabels),
      );
}

/// Directed edge connecting a source node's output port to a target node's
/// input port inside [BitsWorkflowEditor].
@immutable
class WorkflowEdge {
  const WorkflowEdge({
    required this.id,
    required this.sourceId,
    required this.targetId,
    this.sourcePort = 0,
    this.targetPort = 0,
    this.label,
    this.active = false,
  });

  final String id;
  final String sourceId;
  final String targetId;

  /// Zero-based output port index on the source node.
  final int sourcePort;

  /// Zero-based input port index on the target node.
  final int targetPort;

  final String? label;
  final bool active;

  WorkflowEdge copyWith({
    String? id,
    String? sourceId,
    String? targetId,
    int? sourcePort,
    int? targetPort,
    String? label,
    bool clearLabel = false,
    bool? active,
  }) {
    return WorkflowEdge(
      id: id ?? this.id,
      sourceId: sourceId ?? this.sourceId,
      targetId: targetId ?? this.targetId,
      sourcePort: sourcePort ?? this.sourcePort,
      targetPort: targetPort ?? this.targetPort,
      label: clearLabel ? null : (label ?? this.label),
      active: active ?? this.active,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WorkflowEdge &&
        other.id == id &&
        other.sourceId == sourceId &&
        other.targetId == targetId &&
        other.sourcePort == sourcePort &&
        other.targetPort == targetPort &&
        other.label == label &&
        other.active == active;
  }

  @override
  int get hashCode =>
      Object.hash(id, sourceId, targetId, sourcePort, targetPort, label, active);
}

/// Production-grade interactive node-graph workflow editor with pan/zoom
/// canvas, draggable typed nodes, drag-to-connect Bezier ports, animated
/// active edge pulses, topological auto-layout, and built-in step execution.
class BitsWorkflowEditor extends StatefulWidget {
  const BitsWorkflowEditor({
    super.key,
    this.nodes = const <WorkflowNode>[],
    this.edges = const <WorkflowEdge>[],
    this.selectedNodeId,
    this.onNodeSelected,
    this.onNodeMoved,
    this.onEdgeCreated,
    this.onEdgeDeleted,
    this.onNodesChanged,
    this.onEdgesChanged,
    this.onNodeAdded,
    this.onNodeDeleted,
    this.onRun,
    this.onExecutionTraceChanged,
    this.showToolbar = true,
    this.showGrid = true,
    this.interactive = true,
    this.allowDeleteSelectedNode = true,
    this.autoFitOnInit = true,
    this.minZoom = 0.35,
    this.maxZoom = 2.2,
    this.initialZoom = 1.0,
    this.arrowStyle = WorkflowArrowStyle.chevron,
    this.edgeAnimation = WorkflowEdgeAnimation.cometDash,
    this.height,
    this.borderRadius,
  });

  final List<WorkflowNode> nodes;
  final List<WorkflowEdge> edges;
  final String? selectedNodeId;
  final ValueChanged<WorkflowNode?>? onNodeSelected;
  final void Function(String nodeId, Offset newPosition)? onNodeMoved;
  final ValueChanged<WorkflowEdge>? onEdgeCreated;
  final ValueChanged<WorkflowEdge>? onEdgeDeleted;
  final ValueChanged<List<WorkflowNode>>? onNodesChanged;
  final ValueChanged<List<WorkflowEdge>>? onEdgesChanged;
  final ValueChanged<WorkflowNode>? onNodeAdded;
  final ValueChanged<String>? onNodeDeleted;
  final VoidCallback? onRun;
  final ValueChanged<List<WorkflowStepRecord>>? onExecutionTraceChanged;
  final bool showToolbar;
  final bool showGrid;
  final bool interactive;
  final bool allowDeleteSelectedNode;
  final bool autoFitOnInit;
  final double minZoom;
  final double maxZoom;
  final double initialZoom;
  final WorkflowArrowStyle arrowStyle;
  final WorkflowEdgeAnimation edgeAnimation;
  final double? height;
  final BorderRadius? borderRadius;

  @override
  State<BitsWorkflowEditor> createState() => BitsWorkflowEditorState();
}

/// Controller-accessible state for [BitsWorkflowEditor].
class BitsWorkflowEditorState extends State<BitsWorkflowEditor>
    with TickerProviderStateMixin {
  static const double _compactNodeHeight = 82.0;
  static const double _detailedNodeHeight = 100.0;
  static const double _headerHeight = 32.0;
  static const double _portRadius = 4.5;
  static const double _snapDistancePx = 28.0;

  final GlobalKey _canvasKey = GlobalKey();

  late List<WorkflowNode> _nodes;
  late List<WorkflowEdge> _edges;
  String? _selectedNodeId;
  String? _selectedEdgeId;
  String? _hoveredEdgeId;
  String? _hoveredNodeId;

  // Camera state (world -> screen: world * _zoom + _pan).
  Offset _pan = Offset.zero;
  double _zoom = 1.0;
  bool _isPanning = false;
  Size _viewportSize = Size.zero;
  bool _didInitialFit = false;

  // Node dragging state.
  String? _draggingNodeId;
  Offset? _dragStartWorld;
  Offset? _dragNodeOrigin;

  // Interactive port-to-port connection state.
  String? _connectingFromNodeId;
  int _connectingFromPortIndex = 0;
  Offset? _connectionCursorWorld;
  String? _hoveredTargetNodeId;
  int _hoveredTargetPortIndex = 0;

  // Toolbar Add-Node menu state.
  bool _addMenuOpen = false;
  int _createdNodeCounter = 0;
  int _createdEdgeCounter = 0;

  // Built-in demo runner state.
  bool _isRunningDemo = false;
  int _demoRunToken = 0;
  final List<Timer> _activeTimers = <Timer>[];

  // Animations.
  late final AnimationController _flowController;
  late final AnimationController _pulseController;
  late final AnimationController _cameraController;
  Offset _cameraStartPan = Offset.zero;
  Offset _cameraEndPan = Offset.zero;
  double _cameraStartZoom = 1.0;
  double _cameraEndZoom = 1.0;

  @override
  void initState() {
    super.initState();
    _nodes = List<WorkflowNode>.from(widget.nodes);
    _edges = List<WorkflowEdge>.from(widget.edges);
    _selectedNodeId = widget.selectedNodeId;
    _zoom = widget.initialZoom.clamp(widget.minZoom, widget.maxZoom);

    _flowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    );
    _cameraController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    )..addListener(_onCameraTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimationLoops();
  }

  @override
  void didUpdateWidget(covariant BitsWorkflowEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_listEquals(oldWidget.nodes, widget.nodes)) {
      _nodes = List<WorkflowNode>.from(widget.nodes);
    }
    if (!_listEquals(oldWidget.edges, widget.edges)) {
      _edges = List<WorkflowEdge>.from(widget.edges);
    }
    if (oldWidget.selectedNodeId != widget.selectedNodeId) {
      _selectedNodeId = widget.selectedNodeId;
    }
    _syncAnimationLoops();
  }

  @override
  void dispose() {
    _cancelDemoTimers();
    _flowController.dispose();
    _pulseController.dispose();
    _cameraController
      ..removeListener(_onCameraTick)
      ..dispose();
    super.dispose();
  }

  bool get _animationsDisabled =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _syncAnimationLoops() {
    final disabled = _animationsDisabled;
    final hasActiveEdges =
        _edges.any((e) => e.active) || _connectingFromNodeId != null;
    final hasRunningNodes =
        _nodes.any((n) => n.status == WorkflowNodeStatus.running);

    if (disabled || !hasActiveEdges) {
      if (_flowController.isAnimating) _flowController.stop();
    } else if (!_flowController.isAnimating) {
      _flowController.repeat();
    }

    if (disabled || !hasRunningNodes) {
      if (_pulseController.isAnimating) _pulseController.stop();
    } else if (!_pulseController.isAnimating) {
      _pulseController.repeat();
    }
  }

  void _onCameraTick() {
    final t = Curves.easeOutCubic.transform(_cameraController.value);
    setState(() {
      _pan = Offset.lerp(_cameraStartPan, _cameraEndPan, t)!;
      _zoom = _cameraStartZoom + (_cameraEndZoom - _cameraStartZoom) * t;
    });
  }

  void _animateCameraTo(Offset targetPan, double targetZoom) {
    final clampedZoom = targetZoom.clamp(widget.minZoom, widget.maxZoom);
    if (_animationsDisabled) {
      setState(() {
        _pan = targetPan;
        _zoom = clampedZoom;
      });
      return;
    }
    _cameraStartPan = _pan;
    _cameraStartZoom = _zoom;
    _cameraEndPan = targetPan;
    _cameraEndZoom = clampedZoom;
    _cameraController
      ..reset()
      ..forward();
  }

  double _nodeHeight(WorkflowNode node) {
    final hasDetails = (node.subtitle != null && node.subtitle!.isNotEmpty) ||
        (node.meta != null && node.meta!.isNotEmpty);
    final base = hasDetails ? _detailedNodeHeight : _compactNodeHeight;
    final maxSidePorts =
        math.max(node.effectiveInputCount, node.effectiveOutputCount);
    if (maxSidePorts <= 1) return base;
    return math.max(base, _headerHeight + maxSidePorts * 28.0 + 14.0);
  }

  /// Vertical Y coordinate (local to node top) for port [index] of [count].
  static double portLocalY(double nodeHeight, int index, int count) {
    if (count <= 1) {
      // Visually center on the content body beneath the header strip.
      return _headerHeight + (nodeHeight - _headerHeight) * 0.5;
    }
    final clamped = index.clamp(0, count - 1);
    final bodyTop = _headerHeight + 6.0;
    final bodyHeight = math.max(24.0, nodeHeight - bodyTop - 6.0);
    return bodyTop + bodyHeight * ((clamped + 1) / (count + 1));
  }

  Offset _inputPortWorld(WorkflowNode node, [int portIndex = 0]) {
    final h = _nodeHeight(node);
    final count = math.max(1, node.effectiveInputCount);
    return Offset(
      node.position.dx,
      node.position.dy + portLocalY(h, portIndex, count),
    );
  }

  Offset _outputPortWorld(WorkflowNode node, [int portIndex = 0]) {
    final h = _nodeHeight(node);
    final count = math.max(1, node.effectiveOutputCount);
    return Offset(
      node.position.dx + node.width,
      node.position.dy + portLocalY(h, portIndex, count),
    );
  }

  Offset _worldToScreen(Offset world) => world * _zoom + _pan;

  Offset _screenToWorld(Offset screen) => (screen - _pan) / _zoom;

  Offset? _globalToLocalCanvas(Offset globalPosition) {
    final renderObject = _canvasKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox) return null;
    return renderObject.globalToLocal(globalPosition);
  }

  /// Fits all nodes comfortably inside the current viewport.
  void fitView({bool animate = true}) {
    if (_viewportSize == Size.zero) return;
    if (_nodes.isEmpty) {
      final targetPan = Offset(
        _viewportSize.width * 0.5,
        _viewportSize.height * 0.5,
      );
      if (animate) {
        _animateCameraTo(targetPan, 1.0);
      } else {
        setState(() {
          _pan = targetPan;
          _zoom = 1.0;
        });
      }
      return;
    }

    double minX = double.infinity;
    double minY = double.infinity;
    double maxX = double.negativeInfinity;
    double maxY = double.negativeInfinity;

    for (final node in _nodes) {
      final h = _nodeHeight(node);
      minX = math.min(minX, node.position.dx);
      minY = math.min(minY, node.position.dy);
      maxX = math.max(maxX, node.position.dx + node.width);
      maxY = math.max(maxY, node.position.dy + h);
    }

    const horizontalPad = 56.0;
    final topPad = widget.showToolbar ? 88.0 : 48.0;
    const bottomPad = 48.0;

    final availW = math.max(80.0, _viewportSize.width - horizontalPad * 2);
    final availH =
        math.max(80.0, _viewportSize.height - topPad - bottomPad);
    final graphW = math.max(1.0, maxX - minX);
    final graphH = math.max(1.0, maxY - minY);

    final targetZoom =
        math.min(availW / graphW, availH / graphH).clamp(widget.minZoom, 1.15);
    final graphCenter = Offset((minX + maxX) * 0.5, (minY + maxY) * 0.5);
    final viewCenter = Offset(
      _viewportSize.width * 0.5,
      topPad + availH * 0.5,
    );
    final targetPan = viewCenter - graphCenter * targetZoom;

    if (animate) {
      _animateCameraTo(targetPan, targetZoom);
    } else {
      setState(() {
        _pan = targetPan;
        _zoom = targetZoom;
      });
    }
  }

  /// Zooms in or out around the viewport center.
  void setZoom(double nextZoom, {Offset? focalScreenPoint}) {
    final clamped = nextZoom.clamp(widget.minZoom, widget.maxZoom);
    final focal = focalScreenPoint ??
        Offset(_viewportSize.width * 0.5, _viewportSize.height * 0.5);
    final worldBefore = _screenToWorld(focal);
    final nextPan = focal - worldBefore * clamped;
    _animateCameraTo(nextPan, clamped);
  }

  /// Arranges all nodes cleanly from left to right using topological layering
  /// with barycenter crossing minimization.
  void autoLayout() {
    if (_nodes.isEmpty) return;

    final nodeMap = <String, WorkflowNode>{
      for (final node in _nodes) node.id: node,
    };
    final outgoing = <String, List<String>>{
      for (final node in _nodes) node.id: <String>[],
    };
    final incoming = <String, List<String>>{
      for (final node in _nodes) node.id: <String>[],
    };
    final inDegree = <String, int>{
      for (final node in _nodes) node.id: 0,
    };

    for (final edge in _edges) {
      if (edge.sourceId == edge.targetId) continue;
      if (!nodeMap.containsKey(edge.sourceId) ||
          !nodeMap.containsKey(edge.targetId)) {
        continue;
      }
      outgoing[edge.sourceId]!.add(edge.targetId);
      incoming[edge.targetId]!.add(edge.sourceId);
      inDegree[edge.targetId] = (inDegree[edge.targetId] ?? 0) + 1;
    }

    // Kahn topological ordering with longest-path layer assignment.
    final queue = <String>[
      for (final node in _nodes)
        if ((inDegree[node.id] ?? 0) == 0) node.id,
    ];
    final layer = <String, int>{for (final id in queue) id: 0};
    final visited = <String>{};

    int cursor = 0;
    while (cursor < queue.length) {
      final current = queue[cursor++];
      visited.add(current);
      final currentLayer = layer[current] ?? 0;

      for (final target in outgoing[current]!) {
        final proposed = currentLayer + 1;
        if (proposed > (layer[target] ?? 0)) {
          layer[target] = proposed;
        }
        final remaining = (inDegree[target] ?? 1) - 1;
        inDegree[target] = remaining;
        if (remaining == 0) {
          queue.add(target);
        }
      }
    }

    // Handle cycles or disconnected remainders deterministically.
    for (final node in _nodes) {
      if (!visited.contains(node.id)) {
        int maxParentLayer = -1;
        for (final parent in incoming[node.id]!) {
          final parentLayer = layer[parent];
          if (parentLayer != null && parentLayer > maxParentLayer) {
            maxParentLayer = parentLayer;
          }
        }
        layer[node.id] = maxParentLayer + 1;
      }
    }

    final columns = <int, List<WorkflowNode>>{};
    for (final node in _nodes) {
      final col = layer[node.id] ?? 0;
      columns.putIfAbsent(col, () => <WorkflowNode>[]).add(node);
    }

    final sortedCols = columns.keys.toList()..sort();
    final rowIndex = <String, double>{};

    // Order each column by parent barycenter to reduce edge crossings.
    for (final col in sortedCols) {
      final colNodes = columns[col]!;
      colNodes.sort((a, b) {
        final baryA = _barycenter(a, incoming[a.id]!, rowIndex);
        final baryB = _barycenter(b, incoming[b.id]!, rowIndex);
        if (baryA != baryB) return baryA.compareTo(baryB);
        return a.position.dy.compareTo(b.position.dy);
      });
      for (int i = 0; i < colNodes.length; i++) {
        rowIndex[colNodes[i].id] = i.toDouble();
      }
    }

    const double colGap = 96.0;
    const double rowGap = 42.0;

    // Compute per-column widths and heights to vertically center every layer.
    final colHeights = <int, double>{};
    final colWidths = <int, double>{};
    double tallestCol = 0;

    for (final col in sortedCols) {
      final colNodes = columns[col]!;
      double h = 0;
      double maxW = 210;
      for (int i = 0; i < colNodes.length; i++) {
        h += _nodeHeight(colNodes[i]);
        if (i > 0) h += rowGap;
        maxW = math.max(maxW, colNodes[i].width);
      }
      colHeights[col] = h;
      colWidths[col] = maxW;
      tallestCol = math.max(tallestCol, h);
    }

    final updatedPositions = <String, Offset>{};
    double x = 48.0;
    for (final col in sortedCols) {
      final colNodes = columns[col]!;
      double y = 64.0 + (tallestCol - colHeights[col]!) * 0.5;
      for (final node in colNodes) {
        updatedPositions[node.id] = Offset(x, y);
        y += _nodeHeight(node) + rowGap;
      }
      x += colWidths[col]! + colGap;
    }

    setState(() {
      _nodes = _nodes
          .map(
            (n) => n.copyWith(position: updatedPositions[n.id] ?? n.position),
          )
          .toList();
      _addMenuOpen = false;
    });

    widget.onNodesChanged?.call(List<WorkflowNode>.unmodifiable(_nodes));
    fitView();
  }

  double _barycenter(
    WorkflowNode node,
    List<String> parents,
    Map<String, double> rowIndex,
  ) {
    double sum = 0;
    int count = 0;
    for (final parent in parents) {
      final idx = rowIndex[parent];
      if (idx != null) {
        sum += idx;
        count++;
      }
    }
    if (count == 0) return node.position.dy * 0.001;
    return sum / count;
  }

  /// Adds a new typed node near the viewport center.
  void addNode(WorkflowNodeType type) {
    _createdNodeCounter++;
    final id = 'node_${type.name}_$_createdNodeCounter';

    final title = switch (type) {
      WorkflowNodeType.trigger => 'Webhook Trigger',
      WorkflowNodeType.llm => 'LLM Reasoning',
      WorkflowNodeType.tool => 'API Tool Call',
      WorkflowNodeType.condition => 'Route Condition',
      WorkflowNodeType.output => 'Emit Response',
    };
    final subtitle = switch (type) {
      WorkflowNodeType.trigger => 'POST /v1/events',
      WorkflowNodeType.llm => 'Structured synthesis',
      WorkflowNodeType.tool => 'Fetch context data',
      WorkflowNodeType.condition => 'Confidence >= 0.85',
      WorkflowNodeType.output => 'Deliver JSON payload',
    };
    final meta = switch (type) {
      WorkflowNodeType.trigger => 'HTTP',
      WorkflowNodeType.llm => 'gpt-4o',
      WorkflowNodeType.tool => 'REST',
      WorkflowNodeType.condition => 'IF/ELSE',
      WorkflowNodeType.output => '200 OK',
    };

    final centerWorld = _viewportSize == Size.zero
        ? const Offset(220, 180)
        : _screenToWorld(
            Offset(_viewportSize.width * 0.5, _viewportSize.height * 0.5),
          );
    final stagger = ((_createdNodeCounter - 1) % 5) * 26.0;
    final position = Offset(
      centerWorld.dx - 105 + stagger,
      centerWorld.dy - 48 + stagger,
    );

    final newNode = WorkflowNode(
      id: id,
      title: title,
      subtitle: subtitle,
      type: type,
      position: position,
      meta: meta,
    );

    setState(() {
      _nodes = <WorkflowNode>[..._nodes, newNode];
      _selectedNodeId = newNode.id;
      _selectedEdgeId = null;
      _addMenuOpen = false;
    });

    widget.onNodeAdded?.call(newNode);
    widget.onNodeSelected?.call(newNode);
    widget.onNodesChanged?.call(List<WorkflowNode>.unmodifiable(_nodes));
  }

  void _deleteNode(String nodeId) {
    final removedEdges = _edges
        .where((e) => e.sourceId == nodeId || e.targetId == nodeId)
        .toList();
    setState(() {
      _nodes = _nodes.where((n) => n.id != nodeId).toList();
      _edges = _edges
          .where((e) => e.sourceId != nodeId && e.targetId != nodeId)
          .toList();
      if (_selectedNodeId == nodeId) _selectedNodeId = null;
      if (removedEdges.any((e) => e.id == _selectedEdgeId)) {
        _selectedEdgeId = null;
      }
    });
    for (final edge in removedEdges) {
      widget.onEdgeDeleted?.call(edge);
    }
    widget.onNodeDeleted?.call(nodeId);
    widget.onNodeSelected?.call(null);
    widget.onNodesChanged?.call(List<WorkflowNode>.unmodifiable(_nodes));
    widget.onEdgesChanged?.call(List<WorkflowEdge>.unmodifiable(_edges));
    _syncAnimationLoops();
  }

  void _deleteEdge(WorkflowEdge edge) {
    setState(() {
      _edges = _edges.where((e) => e.id != edge.id).toList();
      if (_selectedEdgeId == edge.id) _selectedEdgeId = null;
      if (_hoveredEdgeId == edge.id) _hoveredEdgeId = null;
    });
    widget.onEdgeDeleted?.call(edge);
    widget.onEdgesChanged?.call(List<WorkflowEdge>.unmodifiable(_edges));
    _syncAnimationLoops();
  }

  /// Triggers either [BitsWorkflowEditor.onRun] or the built-in animated
  /// topological step-by-step execution demo.
  void runFlow() {
    if (widget.onRun != null) {
      widget.onRun!();
      return;
    }
    if (_isRunningDemo) {
      stopDemoRun();
      return;
    }
    _startDemoExecution();
  }

  /// Stops an active built-in demo execution.
  void stopDemoRun() {
    _demoRunToken++;
    _cancelDemoTimers();
    if (!mounted) return;
    setState(() {
      _isRunningDemo = false;
      _nodes = _nodes
          .map(
            (n) => n.status == WorkflowNodeStatus.running
                ? n.copyWith(status: WorkflowNodeStatus.idle)
                : n,
          )
          .toList();
      _edges = _edges.map((e) => e.copyWith(active: false)).toList();
    });
    widget.onNodesChanged?.call(List<WorkflowNode>.unmodifiable(_nodes));
    widget.onEdgesChanged?.call(List<WorkflowEdge>.unmodifiable(_edges));
    _syncAnimationLoops();
  }

  void _cancelDemoTimers() {
    for (final timer in _activeTimers) {
      timer.cancel();
    }
    _activeTimers.clear();
  }

  void _scheduleDemo(int token, Duration delay, VoidCallback callback) {
    late final Timer timer;
    timer = Timer(delay, () {
      _activeTimers.remove(timer);
      if (!mounted || token != _demoRunToken) return;
      callback();
    });
    _activeTimers.add(timer);
  }

  void _startDemoExecution() {
    if (_nodes.isEmpty) return;

    _cancelDemoTimers();
    final token = ++_demoRunToken;

    // Build topological execution order.
    final nodeIds = _nodes.map((n) => n.id).toSet();
    final inDegree = <String, int>{for (final n in _nodes) n.id: 0};
    final outgoing = <String, List<String>>{
      for (final n in _nodes) n.id: <String>[],
    };
    for (final edge in _edges) {
      if (edge.sourceId != edge.targetId &&
          nodeIds.contains(edge.sourceId) &&
          nodeIds.contains(edge.targetId)) {
        outgoing[edge.sourceId]!.add(edge.targetId);
        inDegree[edge.targetId] = (inDegree[edge.targetId] ?? 0) + 1;
      }
    }

    final orderedIds = <String>[];
    final queue = <String>[
      for (final n in _nodes)
        if ((inDegree[n.id] ?? 0) == 0) n.id,
    ];
    int idx = 0;
    while (idx < queue.length) {
      final id = queue[idx++];
      orderedIds.add(id);
      for (final next in outgoing[id]!) {
        final rem = (inDegree[next] ?? 1) - 1;
        inDegree[next] = rem;
        if (rem == 0) queue.add(next);
      }
    }
    for (final n in _nodes) {
      if (!orderedIds.contains(n.id)) orderedIds.add(n.id);
    }

    final traceRecords = <WorkflowStepRecord>[
      for (final id in orderedIds)
        () {
          final node = _nodes.firstWhere((n) => n.id == id);
          return WorkflowStepRecord(
            id: node.id,
            title: node.title,
            type: node.type,
            status: WorkflowNodeStatus.idle,
            summary: node.subtitle ?? node.meta,
          );
        }(),
    ];

    setState(() {
      _isRunningDemo = true;
      _addMenuOpen = false;
      _nodes =
          _nodes.map((n) => n.copyWith(status: WorkflowNodeStatus.idle)).toList();
      _edges = _edges.map((e) => e.copyWith(active: false)).toList();
    });
    widget.onNodesChanged?.call(List<WorkflowNode>.unmodifiable(_nodes));
    widget.onEdgesChanged?.call(List<WorkflowEdge>.unmodifiable(_edges));
    widget.onExecutionTraceChanged
        ?.call(List<WorkflowStepRecord>.unmodifiable(traceRecords));
    _syncAnimationLoops();

    const stepDurationMs = 700;
    for (int step = 0; step < orderedIds.length; step++) {
      final currentId = orderedIds[step];
      final startDelay = Duration(milliseconds: step * stepDurationMs + 80);
      final doneDelay =
          Duration(milliseconds: (step + 1) * stepDurationMs - 40);

      _scheduleDemo(token, startDelay, () {
        setState(() {
          _nodes = _nodes
              .map(
                (n) => n.id == currentId
                    ? n.copyWith(status: WorkflowNodeStatus.running)
                    : n,
              )
              .toList();
          _edges = _edges
              .map(
                (e) => e.copyWith(
                  active: e.targetId == currentId || e.active,
                ),
              )
              .toList();
        });
        traceRecords[step] = traceRecords[step].copyWith(
          status: WorkflowNodeStatus.running,
        );
        widget.onNodesChanged?.call(List<WorkflowNode>.unmodifiable(_nodes));
        widget.onEdgesChanged?.call(List<WorkflowEdge>.unmodifiable(_edges));
        widget.onExecutionTraceChanged
            ?.call(List<WorkflowStepRecord>.unmodifiable(traceRecords));
        _syncAnimationLoops();
      });

      _scheduleDemo(token, doneDelay, () {
        final simulatedMs = 140 + ((step * 173 + 95) % 420);
        final node = _nodes.firstWhere(
          (n) => n.id == currentId,
          orElse: () => WorkflowNode(id: currentId, title: currentId),
        );
        setState(() {
          _nodes = _nodes
              .map(
                (n) => n.id == currentId
                    ? n.copyWith(status: WorkflowNodeStatus.success)
                    : n,
              )
              .toList();
          _edges = _edges
              .map(
                (e) => e.copyWith(
                  active: e.sourceId == currentId ? true : e.active,
                ),
              )
              .toList();
        });
        traceRecords[step] = traceRecords[step].copyWith(
          status: WorkflowNodeStatus.success,
          durationMs: simulatedMs,
          output: _buildDemoStepOutput(node, simulatedMs),
        );
        widget.onNodesChanged?.call(List<WorkflowNode>.unmodifiable(_nodes));
        widget.onEdgesChanged?.call(List<WorkflowEdge>.unmodifiable(_edges));
        widget.onExecutionTraceChanged
            ?.call(List<WorkflowStepRecord>.unmodifiable(traceRecords));
        _syncAnimationLoops();
      });
    }

    final finishDelay =
        Duration(milliseconds: orderedIds.length * stepDurationMs + 320);
    _scheduleDemo(token, finishDelay, () {
      setState(() {
        _isRunningDemo = false;
      });
      _syncAnimationLoops();
    });
  }

  String _buildDemoStepOutput(WorkflowNode node, int durationMs) {
    return switch (node.type) {
      WorkflowNodeType.trigger =>
        '{\n  "event": "workflow.dispatched",\n  "node": "${node.id}",\n  "latency_ms": $durationMs\n}',
      WorkflowNodeType.llm =>
        '{\n  "model": "${node.meta ?? 'gpt-4o'}",\n  "tokens": { "prompt": 412, "completion": 168 },\n  "confidence": 0.96,\n  "latency_ms": $durationMs\n}',
      WorkflowNodeType.tool =>
        '{\n  "status": 200,\n  "tool": "${node.title}",\n  "records_matched": 6,\n  "latency_ms": $durationMs\n}',
      WorkflowNodeType.condition =>
        '{\n  "branch": "matched",\n  "expression": "${node.subtitle ?? 'score >= 0.85'}",\n  "result": true\n}',
      WorkflowNodeType.output =>
        '{\n  "delivered": true,\n  "channel": "${node.meta ?? 'webhook'}",\n  "duration_ms": $durationMs\n}',
    };
  }

  // ---- Pointer & Gesture Handling ----

  void _handlePointerSignal(PointerSignalEvent event) {
    if (!widget.interactive) return;
    if (event is PointerScrollEvent) {
      final dy = event.scrollDelta.dy;
      if (dy == 0) return;
      final factor = math.exp(-dy * 0.0018).clamp(0.82, 1.22);
      final nextZoom = (_zoom * factor).clamp(widget.minZoom, widget.maxZoom);
      final worldBefore = _screenToWorld(event.localPosition);
      final nextPan = event.localPosition - worldBefore * nextZoom;
      setState(() {
        _zoom = nextZoom;
        _pan = nextPan;
      });
    } else if (event is PointerScaleEvent) {
      final nextZoom =
          (_zoom * event.scale).clamp(widget.minZoom, widget.maxZoom);
      final worldBefore = _screenToWorld(event.localPosition);
      final nextPan = event.localPosition - worldBefore * nextZoom;
      setState(() {
        _zoom = nextZoom;
        _pan = nextPan;
      });
    }
  }

  void _handleCanvasHover(PointerHoverEvent event) {
    if (_draggingNodeId != null || _connectingFromNodeId != null) return;
    final worldPoint = _screenToWorld(event.localPosition);
    final hitEdge = _hitTestEdge(worldPoint);
    if (hitEdge?.id != _hoveredEdgeId) {
      setState(() {
        _hoveredEdgeId = hitEdge?.id;
      });
    }
  }

  void _handleCanvasTapUp(TapUpDetails details) {
    final worldPoint = _screenToWorld(details.localPosition);
    final hitEdge = _hitTestEdge(worldPoint);

    setState(() {
      _addMenuOpen = false;
      if (hitEdge != null) {
        _selectedEdgeId = hitEdge.id;
        _selectedNodeId = null;
      } else {
        _selectedEdgeId = null;
        _selectedNodeId = null;
      }
    });
    widget.onNodeSelected?.call(null);
  }

  void _handleCanvasPanStart(DragStartDetails details) {
    if (!widget.interactive) return;
    setState(() {
      _isPanning = true;
      _addMenuOpen = false;
    });
  }

  void _handleCanvasPanUpdate(DragUpdateDetails details) {
    if (!widget.interactive) return;
    setState(() {
      _pan += details.delta;
    });
  }

  void _handleCanvasPanEnd(DragEndDetails details) {
    if (!_isPanning) return;
    setState(() {
      _isPanning = false;
    });
  }

  void _handleNodeTap(WorkflowNode node) {
    setState(() {
      _selectedNodeId = node.id;
      _selectedEdgeId = null;
      _addMenuOpen = false;
    });
    widget.onNodeSelected?.call(node);
  }

  void _handleNodeDragStart(WorkflowNode node, DragStartDetails details) {
    if (!widget.interactive) return;
    final local = _globalToLocalCanvas(details.globalPosition);
    if (local == null) return;
    setState(() {
      _draggingNodeId = node.id;
      _dragStartWorld = _screenToWorld(local);
      _dragNodeOrigin = node.position;
      _selectedNodeId = node.id;
      _selectedEdgeId = null;
      _addMenuOpen = false;
    });
    widget.onNodeSelected?.call(node);
  }

  void _handleNodeDragUpdate(WorkflowNode node, DragUpdateDetails details) {
    if (!widget.interactive || _draggingNodeId != node.id) return;
    final local = _globalToLocalCanvas(details.globalPosition);
    if (local == null || _dragStartWorld == null || _dragNodeOrigin == null) {
      return;
    }
    final currentWorld = _screenToWorld(local);
    final nextPos = _dragNodeOrigin! + (currentWorld - _dragStartWorld!);

    setState(() {
      _nodes = _nodes
          .map((n) => n.id == node.id ? n.copyWith(position: nextPos) : n)
          .toList();
    });
    widget.onNodeMoved?.call(node.id, nextPos);
  }

  void _handleNodeDragEnd(WorkflowNode node) {
    if (_draggingNodeId != node.id) return;
    setState(() {
      _draggingNodeId = null;
      _dragStartWorld = null;
      _dragNodeOrigin = null;
    });
    widget.onNodesChanged?.call(List<WorkflowNode>.unmodifiable(_nodes));
  }

  // ---- Interactive Output-to-Input Port Connection ----

  void _handlePortDragStart(
    WorkflowNode source,
    int sourcePortIndex,
    DragStartDetails details,
  ) {
    if (!widget.interactive) return;
    setState(() {
      _connectingFromNodeId = source.id;
      _connectingFromPortIndex = sourcePortIndex;
      _connectionCursorWorld = _outputPortWorld(source, sourcePortIndex);
      _hoveredTargetNodeId = null;
      _hoveredTargetPortIndex = 0;
      _selectedEdgeId = null;
      _addMenuOpen = false;
    });
    _syncAnimationLoops();
  }

  void _handlePortDragUpdate(WorkflowNode source, DragUpdateDetails details) {
    if (!widget.interactive || _connectingFromNodeId != source.id) return;
    final local = _globalToLocalCanvas(details.globalPosition);
    if (local == null) return;

    final cursorWorld = _screenToWorld(local);
    final snapWorldRadius = math.max(24.0, _snapDistancePx / _zoom);

    String? bestTarget;
    int bestTargetPort = 0;
    double bestDist = snapWorldRadius;

    for (final candidate in _nodes) {
      if (candidate.id == source.id) continue;
      final inCount = candidate.effectiveInputCount;
      if (inCount <= 0) continue;

      for (int pIdx = 0; pIdx < inCount; pIdx++) {
        final duplicate = _edges.any(
          (e) =>
              e.sourceId == source.id &&
              e.sourcePort == _connectingFromPortIndex &&
              e.targetId == candidate.id &&
              e.targetPort == pIdx,
        );
        if (duplicate) continue;

        final inputPos = _inputPortWorld(candidate, pIdx);
        final dist = (inputPos - cursorWorld).distance;
        if (dist < bestDist) {
          bestDist = dist;
          bestTarget = candidate.id;
          bestTargetPort = pIdx;
        }
      }
    }

    setState(() {
      _hoveredTargetNodeId = bestTarget;
      _hoveredTargetPortIndex = bestTargetPort;
      _connectionCursorWorld = bestTarget != null
          ? _inputPortWorld(
              _nodes.firstWhere((n) => n.id == bestTarget),
              bestTargetPort,
            )
          : cursorWorld;
    });
  }

  void _handlePortDragEnd() {
    final sourceId = _connectingFromNodeId;
    final sourcePort = _connectingFromPortIndex;
    final targetId = _hoveredTargetNodeId;
    final targetPort = _hoveredTargetPortIndex;

    WorkflowEdge? created;
    if (sourceId != null && targetId != null && sourceId != targetId) {
      final exists = _edges.any(
        (e) =>
            e.sourceId == sourceId &&
            e.sourcePort == sourcePort &&
            e.targetId == targetId &&
            e.targetPort == targetPort,
      );
      if (!exists) {
        _createdEdgeCounter++;
        created = WorkflowEdge(
          id: 'edge_${sourceId}_${targetId}_$_createdEdgeCounter',
          sourceId: sourceId,
          targetId: targetId,
          sourcePort: sourcePort,
          targetPort: targetPort,
        );
      }
    }

    setState(() {
      if (created != null) {
        _edges = <WorkflowEdge>[..._edges, created];
        _selectedEdgeId = created.id;
      }
      _connectingFromNodeId = null;
      _connectingFromPortIndex = 0;
      _connectionCursorWorld = null;
      _hoveredTargetNodeId = null;
      _hoveredTargetPortIndex = 0;
    });

    if (created != null) {
      widget.onEdgeCreated?.call(created);
      widget.onEdgesChanged?.call(List<WorkflowEdge>.unmodifiable(_edges));
    }
    _syncAnimationLoops();
  }

  WorkflowEdge? _hitTestEdge(Offset worldPoint) {
    final nodeMap = <String, WorkflowNode>{
      for (final n in _nodes) n.id: n,
    };
    final tolerance = math.max(10.0, 12.0 / _zoom);

    WorkflowEdge? closest;
    double bestDist = tolerance;

    for (final edge in _edges) {
      final source = nodeMap[edge.sourceId];
      final target = nodeMap[edge.targetId];
      if (source == null || target == null) continue;

      final bezier = _EdgeBezier.between(
        _outputPortWorld(source, edge.sourcePort),
        _inputPortWorld(target, edge.targetPort),
      );
      final dist = bezier.distanceToPoint(worldPoint);
      if (dist < bestDist) {
        bestDist = dist;
        closest = edge;
      }
    }
    return closest;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final radius = widget.borderRadius ?? theme.borderRadiusLg;

    Widget canvas = LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : 840.0;
        final height = widget.height ??
            (constraints.hasBoundedHeight ? constraints.maxHeight : 520.0);
        final nextSize = Size(width, height);

        if (_viewportSize != nextSize) {
          _viewportSize = nextSize;
          if (!_didInitialFit && widget.autoFitOnInit && _nodes.isNotEmpty) {
            _didInitialFit = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) fitView(animate: false);
            });
          }
        }

        final nodeMap = <String, WorkflowNode>{
          for (final n in _nodes) n.id: n,
        };

        return SizedBox(
          width: width,
          height: height,
          child: ClipRRect(
            borderRadius: radius,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.background,
                borderRadius: radius,
                border: Border.all(color: theme.border, width: 1),
              ),
              child: Listener(
                onPointerSignal: _handlePointerSignal,
                child: Stack(
                  key: _canvasKey,
                  clipBehavior: Clip.hardEdge,
                  children: <Widget>[
                    // 1. Background Grid + Pan/Edge Interaction Surface
                    Positioned.fill(
                      child: MouseRegion(
                        cursor: _isPanning
                            ? SystemMouseCursors.grabbing
                            : (_hoveredEdgeId != null
                                ? SystemMouseCursors.click
                                : SystemMouseCursors.grab),
                        onHover: _handleCanvasHover,
                        onExit: (_) {
                          if (_hoveredEdgeId != null) {
                            setState(() => _hoveredEdgeId = null);
                          }
                        },
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapUp: _handleCanvasTapUp,
                          onPanStart: _handleCanvasPanStart,
                          onPanUpdate: _handleCanvasPanUpdate,
                          onPanEnd: _handleCanvasPanEnd,
                          child: CustomPaint(
                            painter: _GridBackgroundPainter(
                              pan: _pan,
                              zoom: _zoom,
                              showGrid: widget.showGrid,
                              dotColor: theme.borderStrong.withValues(
                                alpha: theme.isDark ? 0.42 : 0.55,
                              ),
                              accentDotColor: theme.borderStrong.withValues(
                                alpha: theme.isDark ? 0.65 : 0.78,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                  // 2. Curved Cubic Bezier Edges + Flowing Pulses + Preview Wire
                  Positioned.fill(
                    child: IgnorePointer(
                      child: AnimatedBuilder(
                        animation: _flowController,
                        builder: (context, _) {
                          final previewFrom = _connectingFromNodeId != null
                              ? nodeMap[_connectingFromNodeId!]
                              : null;
                          return CustomPaint(
                            painter: _WorkflowEdgesPainter(
                              nodes: nodeMap,
                              edges: _edges,
                              pan: _pan,
                              zoom: _zoom,
                              flowPhase: _flowController.value,
                              animatePulses: !_animationsDisabled,
                              selectedEdgeId: _selectedEdgeId,
                              hoveredEdgeId: _hoveredEdgeId,
                              previewStartWorld: previewFrom != null
                                  ? _outputPortWorld(
                                      previewFrom,
                                      _connectingFromPortIndex,
                                    )
                                  : null,
                              previewEndWorld: _connectionCursorWorld,
                              previewSnapped: _hoveredTargetNodeId != null,
                              outputPortOf: _outputPortWorld,
                              inputPortOf: _inputPortWorld,
                              arrowStyle: widget.arrowStyle,
                              edgeAnimation: widget.edgeAnimation,
                              theme: theme,
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  // 3. Edge Midpoint Labels & Delete Chip (on selected/hovered edge)
                  ..._buildEdgeOverlays(nodeMap, theme),

                  // 4. Draggable Node Cards (positioned in screen space for crisp text)
                  ..._nodes.map((node) => _buildPositionedNode(node, theme)),

                  // 5. Optional Floating Toolbar
                  if (widget.showToolbar)
                    Positioned(
                      top: 12,
                      left: 12,
                      right: 12,
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: _WorkflowToolbar(
                          theme: theme,
                          zoom: _zoom,
                          isRunning: _isRunningDemo,
                          addMenuOpen: _addMenuOpen,
                          onRun: runFlow,
                          onToggleAddMenu: () =>
                              setState(() => _addMenuOpen = !_addMenuOpen),
                          onAddNode: addNode,
                          onAutoLayout: autoLayout,
                          onFitView: fitView,
                          onZoomIn: () => setZoom(_zoom * 1.18),
                          onZoomOut: () => setZoom(_zoom / 1.18),
                          onResetZoom: () => setZoom(1.0),
                        ),
                      ),
                    ),

                  // 6. Subtle Empty State Hint
                  if (_nodes.isEmpty)
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: theme.surface.withValues(alpha: 0.92),
                          borderRadius: theme.borderRadiusMd,
                          border: Border.all(color: theme.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.account_tree_outlined,
                              size: 18,
                              color: theme.mutedForeground,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Use "+ Node" to start building your workflow',
                              style: TextStyle(
                                fontSize: 13,
                                color: theme.mutedForeground,
                              ),
                            ),
                          ],
                        ),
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

    return canvas;
  }

  List<Widget> _buildEdgeOverlays(
    Map<String, WorkflowNode> nodeMap,
    BitsThemeData theme,
  ) {
    final overlays = <Widget>[];
    for (final edge in _edges) {
      final source = nodeMap[edge.sourceId];
      final target = nodeMap[edge.targetId];
      if (source == null || target == null) continue;

      final bezier = _EdgeBezier.between(
        _outputPortWorld(source, edge.sourcePort),
        _inputPortWorld(target, edge.targetPort),
      );
      final midScreen = _worldToScreen(bezier.pointAt(0.5));
      final isSelected = _selectedEdgeId == edge.id;
      final isHovered = _hoveredEdgeId == edge.id;
      final hasLabel = edge.label != null && edge.label!.isNotEmpty;

      if (!hasLabel && !isSelected) continue;

      overlays.add(
        Positioned(
          left: midScreen.dx - 70,
          top: midScreen.dy - 14,
          width: 140,
          height: 28,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (hasLabel)
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedEdgeId = edge.id;
                        _selectedNodeId = null;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: theme.surfaceElevated,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: (isSelected || isHovered || edge.active)
                              ? theme.accent.withValues(alpha: 0.7)
                              : theme.borderStrong,
                        ),
                      ),
                      child: Text(
                        edge.label!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: theme.foreground,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
                if (isSelected && widget.interactive) ...<Widget>[
                  if (hasLabel) const SizedBox(width: 4),
                  Tooltip(
                    message: 'Delete connection',
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: () => _deleteEdge(edge),
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: theme.destructive,
                            shape: BoxShape.circle,
                            boxShadow: theme.floatingShadow,
                          ),
                          child: Icon(
                            Icons.close_rounded,
                            size: 13,
                            color: theme.destructiveForeground,
                          ),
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
    return overlays;
  }

  Widget _buildPositionedNode(WorkflowNode node, BitsThemeData theme) {
    final height = _nodeHeight(node);
    const double portPad = 14.0;
    final topLeftScreen = _worldToScreen(
      Offset(node.position.dx - portPad, node.position.dy),
    );
    final isSelected = _selectedNodeId == node.id;
    final isHovered = _hoveredNodeId == node.id;
    final isDragging = _draggingNodeId == node.id;
    final isConnectingTarget = _hoveredTargetNodeId == node.id;
    final isConnectingSource = _connectingFromNodeId == node.id;

    final connectedInputs = <int>{
      for (final e in _edges)
        if (e.targetId == node.id) e.targetPort,
    };
    final connectedOutputs = <int>{
      for (final e in _edges)
        if (e.sourceId == node.id) e.sourcePort,
    };

    return Positioned(
      left: topLeftScreen.dx,
      top: topLeftScreen.dy,
      child: Transform.scale(
        scale: _zoom,
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: node.width + portPad * 2,
          height: height,
          child: AnimatedBuilder(
            animation: _pulseController,
            builder: (context, _) {
              return _WorkflowNodeCard(
                node: node,
                height: height,
                portPad: portPad,
                theme: theme,
                selected: isSelected,
                hovered: isHovered,
                dragging: isDragging,
                isConnectingTarget: isConnectingTarget,
                snappedInputPortIndex:
                    isConnectingTarget ? _hoveredTargetPortIndex : null,
                isConnectingSource: isConnectingSource,
                connectingOutputPortIndex:
                    isConnectingSource ? _connectingFromPortIndex : null,
                canReceiveConnection: _connectingFromNodeId != null &&
                    _connectingFromNodeId != node.id &&
                    node.effectiveInputCount > 0,
                connectedInputPorts: connectedInputs,
                connectedOutputPorts: connectedOutputs,
                pulseValue: _animationsDisabled ? 0.5 : _pulseController.value,
                showDeleteAction: widget.interactive &&
                    widget.allowDeleteSelectedNode &&
                    isSelected,
                onHoverChanged: (hovering) {
                  setState(() {
                    _hoveredNodeId = hovering
                        ? node.id
                        : (_hoveredNodeId == node.id ? null : _hoveredNodeId);
                  });
                },
                onTap: () => _handleNodeTap(node),
                onDragStart: (d) => _handleNodeDragStart(node, d),
                onDragUpdate: (d) => _handleNodeDragUpdate(node, d),
                onDragEnd: () => _handleNodeDragEnd(node),
                onDelete: () => _deleteNode(node.id),
                onOutputPortDragStart: (portIdx, d) =>
                    _handlePortDragStart(node, portIdx, d),
                onOutputPortDragUpdate: (d) => _handlePortDragUpdate(node, d),
                onOutputPortDragEnd: _handlePortDragEnd,
              );
            },
          ),
        ),
      ),
    );
  }
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

// ============================================================================
// Cubic Bezier Helper
// ============================================================================

class _EdgeBezier {
  const _EdgeBezier(this.p0, this.p1, this.p2, this.p3);

  factory _EdgeBezier.between(Offset start, Offset end) {
    final dx = end.dx - start.dx;
    final dy = (end.dy - start.dy).abs();
    final double handleOffset = dx >= 0
        ? math.max(38.0, math.min(130.0, dx * 0.48 + dy * 0.08))
        : math.max(82.0, dx.abs() * 0.42 + 40.0);
    return _EdgeBezier(
      start,
      Offset(start.dx + handleOffset, start.dy),
      Offset(end.dx - handleOffset, end.dy),
      end,
    );
  }

  final Offset p0;
  final Offset p1;
  final Offset p2;
  final Offset p3;

  Offset pointAt(double t) {
    final u = 1.0 - t;
    final tt = t * t;
    final uu = u * u;
    final uuu = uu * u;
    final ttt = tt * t;
    return Offset(
      uuu * p0.dx + 3 * uu * t * p1.dx + 3 * u * tt * p2.dx + ttt * p3.dx,
      uuu * p0.dy + 3 * uu * t * p1.dy + 3 * u * tt * p2.dy + ttt * p3.dy,
    );
  }

  Offset tangentAt(double t) {
    final u = 1.0 - t;
    return Offset(
      3 * u * u * (p1.dx - p0.dx) +
          6 * u * t * (p2.dx - p1.dx) +
          3 * t * t * (p3.dx - p2.dx),
      3 * u * u * (p1.dy - p0.dy) +
          6 * u * t * (p2.dy - p1.dy) +
          3 * t * t * (p3.dy - p2.dy),
    );
  }

  double distanceToPoint(Offset point, {int samples = 24}) {
    double minDist = double.infinity;
    Offset prev = p0;
    for (int i = 1; i <= samples; i++) {
      final curr = pointAt(i / samples);
      final dist = _distanceToSegment(point, prev, curr);
      if (dist < minDist) minDist = dist;
      prev = curr;
    }
    return minDist;
  }

  static double _distanceToSegment(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final lenSq = ab.dx * ab.dx + ab.dy * ab.dy;
    if (lenSq == 0) return (p - a).distance;
    final t = (((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / lenSq)
        .clamp(0.0, 1.0);
    final proj = Offset(a.dx + ab.dx * t, a.dy + ab.dy * t);
    return (p - proj).distance;
  }
}

// ============================================================================
// Infinite Dot Grid Background Painter
// ============================================================================

class _GridBackgroundPainter extends CustomPainter {
  const _GridBackgroundPainter({
    required this.pan,
    required this.zoom,
    required this.showGrid,
    required this.dotColor,
    required this.accentDotColor,
  });

  final Offset pan;
  final double zoom;
  final bool showGrid;
  final Color dotColor;
  final Color accentDotColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (!showGrid) return;

    double step = 24.0 * zoom;
    while (step < 14.0) {
      step *= 2.0;
    }

    final startX = pan.dx % step;
    final startY = pan.dy % step;
    final dotRadius = (1.15 * zoom.clamp(0.75, 1.35));

    final paint = Paint()
      ..color = dotColor
      ..style = PaintingStyle.fill;
    final majorPaint = Paint()
      ..color = accentDotColor
      ..style = PaintingStyle.fill;

    int colIndex = ((startX - pan.dx) / step).round();
    for (double x = startX; x <= size.width; x += step) {
      int rowIndex = ((startY - pan.dy) / step).round();
      for (double y = startY; y <= size.height; y += step) {
        final isMajor = colIndex % 4 == 0 && rowIndex % 4 == 0;
        canvas.drawCircle(
          Offset(x, y),
          isMajor ? dotRadius * 1.35 : dotRadius,
          isMajor ? majorPaint : paint,
        );
        rowIndex++;
      }
      colIndex++;
    }
  }

  @override
  bool shouldRepaint(covariant _GridBackgroundPainter oldDelegate) {
    return oldDelegate.pan != pan ||
        oldDelegate.zoom != zoom ||
        oldDelegate.showGrid != showGrid ||
        oldDelegate.dotColor != dotColor ||
        oldDelegate.accentDotColor != accentDotColor;
  }
}

// ============================================================================
// Cubic Bezier Edge + Animated Flow Pulse Painter
// ============================================================================

class _WorkflowEdgesPainter extends CustomPainter {
  const _WorkflowEdgesPainter({
    required this.nodes,
    required this.edges,
    required this.pan,
    required this.zoom,
    required this.flowPhase,
    required this.animatePulses,
    required this.selectedEdgeId,
    required this.hoveredEdgeId,
    required this.previewStartWorld,
    required this.previewEndWorld,
    required this.previewSnapped,
    required this.outputPortOf,
    required this.inputPortOf,
    required this.arrowStyle,
    required this.edgeAnimation,
    required this.theme,
  });

  final Map<String, WorkflowNode> nodes;
  final List<WorkflowEdge> edges;
  final Offset pan;
  final double zoom;
  final double flowPhase;
  final bool animatePulses;
  final String? selectedEdgeId;
  final String? hoveredEdgeId;
  final Offset? previewStartWorld;
  final Offset? previewEndWorld;
  final bool previewSnapped;
  final Offset Function(WorkflowNode, [int]) outputPortOf;
  final Offset Function(WorkflowNode, [int]) inputPortOf;
  final WorkflowArrowStyle arrowStyle;
  final WorkflowEdgeAnimation edgeAnimation;
  final BitsThemeData theme;

  Offset _toScreen(Offset world) => world * zoom + pan;

  Color get _activeEdgeColor {
    if (theme.preset == BitsColorPreset.industrial) return theme.primary;
    return theme.accent;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final zScale = zoom.clamp(0.75, 1.3);

    for (final edge in edges) {
      final source = nodes[edge.sourceId];
      final target = nodes[edge.targetId];
      if (source == null || target == null) continue;

      final startWorld = outputPortOf(source, edge.sourcePort);
      final endWorld = inputPortOf(target, edge.targetPort);

      final isSelected = edge.id == selectedEdgeId;
      final isHovered = edge.id == hoveredEdgeId;
      final isActive = edge.active;

      final bezier = _EdgeBezier.between(startWorld, endWorld);
      final s0 = _toScreen(bezier.p0);
      final s1 = _toScreen(bezier.p1);
      final s2 = _toScreen(bezier.p2);
      final s3 = _toScreen(bezier.p3);

      final path = Path()
        ..moveTo(s0.dx, s0.dy)
        ..cubicTo(s1.dx, s1.dy, s2.dx, s2.dy, s3.dx, s3.dy);

      final metrics = path.computeMetrics().toList();
      if (metrics.isEmpty) continue;
      final metric = metrics.first;
      final totalLen = metric.length;
      if (totalLen <= 1.0) continue;

      final Color strokeColor;
      if (isSelected) {
        strokeColor = theme.primary;
      } else if (isActive) {
        strokeColor = _activeEdgeColor;
      } else if (isHovered) {
        strokeColor = theme.foreground.withValues(alpha: 0.72);
      } else {
        strokeColor = theme.borderStrong.withValues(alpha: theme.isDark ? 0.85 : 0.9);
      }

      // Trim path cleanly right before the target port rim so neither wire nor
      // arrow ever collides with the port circle.
      final portTrim = (BitsWorkflowEditorState._portRadius + 3.0) * zoom;
      final wireEndDist = math.max(0.0, totalLen - portTrim);
      final trimmedPath = metric.extractPath(
        math.min(wireEndDist, BitsWorkflowEditorState._portRadius * zoom),
        wireEndDist,
      );

      // 1. Crisp, thin base Bezier rail (no muddy thick halo).
      final baseAlpha = isActive
          ? (edgeAnimation == WorkflowEdgeAnimation.marchingDash ? 0.25 : 0.38)
          : 1.0;
      final wirePaint = Paint()
        ..color = strokeColor.withValues(alpha: baseAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (isSelected ? 2.0 : 1.5) * zScale
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(trimmedPath, wirePaint);

      // 2. Refined arc-length flow motion on active edges.
      if (isActive) {
        _drawFlowMotion(canvas, metric, totalLen, wireEndDist, strokeColor, zScale);
      }

      // 3. Precision arc-length aligned arrowhead cleanly separated from port.
      if (arrowStyle != WorkflowArrowStyle.none) {
        _drawArrowhead(
          canvas,
          metric: metric,
          tipDistance: wireEndDist,
          color: strokeColor,
          zScale: zScale,
        );
      }
    }

    // Live drag-to-connect preview wire.
    if (previewStartWorld != null && previewEndWorld != null) {
      _drawPreviewWire(canvas, previewStartWorld!, previewEndWorld!);
    }
  }

  void _drawArrowhead(
    Canvas canvas, {
    required PathMetric metric,
    required double tipDistance,
    required Color color,
    required double zScale,
  }) {
    if (tipDistance <= 4.0) return;
    final tangent = metric.getTangentForOffset(tipDistance);
    if (tangent == null) return;

    final tip = tangent.position;
    final dir = tangent.vector;
    final angle = math.atan2(dir.dy, dir.dx);

    if (arrowStyle == WorkflowArrowStyle.chevron) {
      // Razor-sharp open architectural chevron (`>`), zero visual bulk.
      final wingLen = 6.2 * zScale;
      const spread = 0.56; // ~32 deg half-angle
      final leftWing = tip -
          Offset(
            math.cos(angle - spread) * wingLen,
            math.sin(angle - spread) * wingLen,
          );
      final rightWing = tip -
          Offset(
            math.cos(angle + spread) * wingLen,
            math.sin(angle + spread) * wingLen,
          );

      final chevron = Path()
        ..moveTo(leftWing.dx, leftWing.dy)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(rightWing.dx, rightWing.dy);

      canvas.drawPath(
        chevron,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.65 * zScale
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      return;
    }

    // Slender stealth dart (`WorkflowArrowStyle.stealth`).
    final len = 7.4 * zScale;
    final halfW = 3.2 * zScale;
    final notch = 1.8 * zScale;

    final back = Offset(-math.cos(angle), -math.sin(angle));
    final perp = Offset(-math.sin(angle), math.cos(angle));
    final left = tip + back * len + perp * halfW;
    final right = tip + back * len - perp * halfW;
    final centerNotch = tip + back * (len - notch);

    final dart = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(left.dx, left.dy)
      ..lineTo(centerNotch.dx, centerNotch.dy)
      ..lineTo(right.dx, right.dy)
      ..close();

    canvas.drawPath(
      dart,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );
  }

  void _drawFlowMotion(
    Canvas canvas,
    PathMetric metric,
    double totalLen,
    double usableEnd,
    Color color,
    double zScale,
  ) {
    final startOffset = BitsWorkflowEditorState._portRadius * zoom;
    final span = math.max(1.0, usableEnd - startOffset);
    final phase = animatePulses ? flowPhase : 0.45;

    // A. Smooth constant-speed marching dashes (for `cometDash` and `marchingDash`).
    if (edgeAnimation == WorkflowEdgeAnimation.cometDash ||
        edgeAnimation == WorkflowEdgeAnimation.marchingDash) {
      final dashLen = 6.0 * zScale;
      final gapLen = 8.0 * zScale;
      final period = dashLen + gapLen;
      final shift = (phase * period * 4.0) % period;

      final dashPaint = Paint()
        ..color = color.withValues(
          alpha: edgeAnimation == WorkflowEdgeAnimation.marchingDash ? 0.92 : 0.65,
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.65 * zScale
        ..strokeCap = StrokeCap.round;

      for (double d = startOffset + shift - period; d < usableEnd; d += period) {
        final segStart = math.max(startOffset, d);
        final segEnd = math.min(usableEnd, d + dashLen);
        if (segEnd - segStart > 0.6) {
          canvas.drawPath(metric.extractPath(segStart, segEnd), dashPaint);
        }
      }
    }

    // B. Sleek tapered luminous energy streak along exact curve (NO polka dots!).
    if (edgeAnimation == WorkflowEdgeAnimation.cometDash ||
        edgeAnimation == WorkflowEdgeAnimation.pulseBeam) {
      final streakLen =
          (edgeAnimation == WorkflowEdgeAnimation.pulseBeam ? 44.0 : 30.0) *
              zScale;
      final headDist = startOffset + phase * (span + streakLen * 0.7);
      final tailDist = headDist - streakLen;
      final clampedStart = tailDist.clamp(startOffset, usableEnd);
      final clampedEnd = headDist.clamp(startOffset, usableEnd);

      if (clampedEnd - clampedStart > 2.0) {
        final startTangent = metric.getTangentForOffset(clampedStart);
        final endTangent = metric.getTangentForOffset(clampedEnd);
        if (startTangent != null && endTangent != null) {
          final streakPath = metric.extractPath(clampedStart, clampedEnd);
          final grad = LinearGradient(
            colors: [
              color.withValues(alpha: 0.0),
              color.withValues(alpha: 0.78),
              Color.lerp(color, Colors.white, theme.isDark ? 0.65 : 0.45)!,
            ],
            stops: const [0.0, 0.65, 1.0],
          ).createShader(
            Rect.fromPoints(startTangent.position, endTangent.position),
          );

          // Delicate micro-bloom around the light streak only.
          canvas.drawPath(
            streakPath,
            Paint()
              ..shader = grad
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4.2 * zScale
              ..strokeCap = StrokeCap.round
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
          );

          // Razor-sharp core energy filament.
          canvas.drawPath(
            streakPath,
            Paint()
              ..shader = grad
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.0 * zScale
              ..strokeCap = StrokeCap.round,
          );

          // Subtle pinpoint hot tip only while inside the usable span.
          if (headDist >= startOffset + 2 && headDist <= usableEnd - 1) {
            final edgeFade =
                (math.min(headDist - startOffset, usableEnd - headDist) / 14.0)
                    .clamp(0.0, 1.0);
            canvas.drawCircle(
              endTangent.position,
              1.9 * zScale,
              Paint()
                ..color = Color.lerp(color, Colors.white, 0.75)!
                    .withValues(alpha: 0.95 * edgeFade),
            );
          }
        }
      }
    }
  }

  void _drawPreviewWire(Canvas canvas, Offset startWorld, Offset endWorld) {
    final bezier = _EdgeBezier.between(startWorld, endWorld);
    final s0 = _toScreen(bezier.p0);
    final s1 = _toScreen(bezier.p1);
    final s2 = _toScreen(bezier.p2);
    final s3 = _toScreen(bezier.p3);
    final path = Path()
      ..moveTo(s0.dx, s0.dy)
      ..cubicTo(s1.dx, s1.dy, s2.dx, s2.dy, s3.dx, s3.dy);
    final color = previewSnapped ? theme.success : _activeEdgeColor;
    final zScale = zoom.clamp(0.8, 1.3);

    final metrics = path.computeMetrics().toList();
    if (metrics.isNotEmpty) {
      final metric = metrics.first;
      final dashPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8 * zScale
        ..strokeCap = StrokeCap.round;
      final period = 10.0 * zScale;
      for (double d = 0; d < metric.length; d += period) {
        canvas.drawPath(
          metric.extractPath(d, math.min(metric.length, d + 5.0 * zScale)),
          dashPaint,
        );
      }
    }

    final endScreen = _toScreen(endWorld);
    canvas.drawCircle(
      endScreen,
      6.5 * zScale,
      Paint()..color = color.withValues(alpha: 0.22),
    );
    canvas.drawCircle(
      endScreen,
      3.2 * zScale,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _WorkflowEdgesPainter oldDelegate) {
    return oldDelegate.nodes != nodes ||
        oldDelegate.edges != edges ||
        oldDelegate.pan != pan ||
        oldDelegate.zoom != zoom ||
        oldDelegate.flowPhase != flowPhase ||
        oldDelegate.selectedEdgeId != selectedEdgeId ||
        oldDelegate.hoveredEdgeId != hoveredEdgeId ||
        oldDelegate.previewStartWorld != previewStartWorld ||
        oldDelegate.previewEndWorld != previewEndWorld ||
        oldDelegate.previewSnapped != previewSnapped ||
        oldDelegate.arrowStyle != arrowStyle ||
        oldDelegate.edgeAnimation != edgeAnimation ||
        oldDelegate.theme != theme;
  }
}

// ============================================================================
// Draggable Node Card with Input & Output Ports
// ============================================================================

class _WorkflowNodeCard extends StatelessWidget {
  const _WorkflowNodeCard({
    required this.node,
    required this.height,
    required this.portPad,
    required this.theme,
    required this.selected,
    required this.hovered,
    required this.dragging,
    required this.isConnectingTarget,
    required this.snappedInputPortIndex,
    required this.isConnectingSource,
    required this.connectingOutputPortIndex,
    required this.canReceiveConnection,
    required this.connectedInputPorts,
    required this.connectedOutputPorts,
    required this.pulseValue,
    required this.showDeleteAction,
    required this.onHoverChanged,
    required this.onTap,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
    required this.onDelete,
    required this.onOutputPortDragStart,
    required this.onOutputPortDragUpdate,
    required this.onOutputPortDragEnd,
  });

  final WorkflowNode node;
  final double height;
  final double portPad;
  final BitsThemeData theme;
  final bool selected;
  final bool hovered;
  final bool dragging;
  final bool isConnectingTarget;
  final int? snappedInputPortIndex;
  final bool isConnectingSource;
  final int? connectingOutputPortIndex;
  final bool canReceiveConnection;
  final Set<int> connectedInputPorts;
  final Set<int> connectedOutputPorts;
  final double pulseValue;
  final bool showDeleteAction;
  final ValueChanged<bool> onHoverChanged;
  final VoidCallback onTap;
  final GestureDragStartCallback onDragStart;
  final GestureDragUpdateCallback onDragUpdate;
  final VoidCallback onDragEnd;
  final VoidCallback onDelete;
  final void Function(int portIndex, DragStartDetails details)
      onOutputPortDragStart;
  final GestureDragUpdateCallback onOutputPortDragUpdate;
  final VoidCallback onOutputPortDragEnd;

  Color _statusBorderColor(Color typeAccent) {
    if (isConnectingTarget) return theme.success;
    if (selected) return theme.primary;
    return switch (node.status) {
      WorkflowNodeStatus.running => typeAccent,
      WorkflowNodeStatus.success => theme.success.withValues(alpha: 0.72),
      WorkflowNodeStatus.error => theme.destructive.withValues(alpha: 0.85),
      WorkflowNodeStatus.idle =>
        hovered ? theme.borderStrong : theme.border,
    };
  }

  @override
  Widget build(BuildContext context) {
    final typeAccent = node.type.accentColor(theme);
    final borderColor = _statusBorderColor(typeAccent);
    final cardRadius = theme.borderRadiusMd;
    final isRunning = node.status == WorkflowNodeStatus.running;
    final pulseWave = 0.5 + 0.5 * math.sin(pulseValue * math.pi * 2);

    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        // Node card body (inset by portPad on left and right).
        Positioned(
          left: portPad,
          right: portPad,
          top: 0,
          bottom: 0,
          child: MouseRegion(
            cursor: dragging
                ? SystemMouseCursors.grabbing
                : SystemMouseCursors.grab,
            onEnter: (_) => onHoverChanged(true),
            onExit: (_) => onHoverChanged(false),
            child: GestureDetector(
              onTap: onTap,
              onPanStart: onDragStart,
              onPanUpdate: onDragUpdate,
              onPanEnd: (_) => onDragEnd(),
              onPanCancel: onDragEnd,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                curve: Curves.easeOut,
                decoration: BoxDecoration(
                  color: theme.surface,
                  borderRadius: cardRadius,
                  border: Border.all(
                    color: borderColor,
                    width: (selected || isConnectingTarget || isRunning)
                        ? 1.5
                        : 1.0,
                  ),
                  boxShadow: <BoxShadow>[
                    ...theme.floatingShadow,
                    if (isRunning)
                      BoxShadow(
                        color: typeAccent.withValues(
                          alpha: 0.16 + 0.18 * pulseWave,
                        ),
                        blurRadius: 14 + 6 * pulseWave,
                        spreadRadius: 1.5,
                      )
                    else if (selected)
                      BoxShadow(
                        color: theme.primary.withValues(
                          alpha: theme.isDark ? 0.24 : 0.16,
                        ),
                        blurRadius: 12,
                        spreadRadius: 1,
                      )
                    else if (isConnectingTarget)
                      BoxShadow(
                        color: theme.success.withValues(alpha: 0.28),
                        blurRadius: 14,
                        spreadRadius: 1.5,
                      ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(
                    math.max(0, theme.radiusMd - 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      // Crisp Header Strip
                      Container(
                        height: 32,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: typeAccent.withValues(
                            alpha: theme.isDark ? 0.12 : 0.08,
                          ),
                          border: Border(
                            bottom: BorderSide(color: theme.border, width: 1),
                          ),
                        ),
                        child: Row(
                          children: <Widget>[
                            // Typed Accent Dot + Icon
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: typeAccent,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              node.type.icon,
                              size: 13.5,
                              color: typeAccent,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                node.type.label.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.6,
                                  color: typeAccent,
                                ),
                              ),
                            ),
                            const Spacer(),
                            if (showDeleteAction) ...<Widget>[
                              Tooltip(
                                message: 'Delete node',
                                child: MouseRegion(
                                  cursor: SystemMouseCursors.click,
                                  child: GestureDetector(
                                    onTap: onDelete,
                                    child: Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: Icon(
                                        Icons.delete_outline_rounded,
                                        size: 14,
                                        color: theme.mutedForeground,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: Center(
                                child: _NodeStatusIndicator(
                                  status: node.status,
                                  theme: theme,
                                  accent: typeAccent,
                                  spinValue: pulseValue,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Card Content Body
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 7,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              Text(
                                node.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: theme.foreground,
                                  height: 1.2,
                                ),
                              ),
                              if ((node.subtitle != null &&
                                      node.subtitle!.isNotEmpty) ||
                                  (node.meta != null &&
                                      node.meta!.isNotEmpty)) ...<Widget>[
                                const SizedBox(height: 5),
                                Row(
                                  children: <Widget>[
                                    if (node.subtitle != null &&
                                        node.subtitle!.isNotEmpty)
                                      Expanded(
                                        child: Text(
                                          node.subtitle!,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: theme.mutedForeground,
                                            height: 1.2,
                                          ),
                                        ),
                                      )
                                    else
                                      const Spacer(),
                                    if (node.meta != null &&
                                        node.meta!.isNotEmpty) ...<Widget>[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: theme.surfaceElevated,
                                          borderRadius:
                                              BorderRadius.circular(4),
                                          border: Border.all(
                                            color: theme.border,
                                            width: 0.8,
                                          ),
                                        ),
                                        child: Text(
                                          node.meta!,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w600,
                                            fontFamily: 'monospace',
                                            color: theme.mutedForeground,
                                            height: 1.1,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),

        // Semantic Left Input Ports (0 on trigger nodes, 1..N on others)
        for (int i = 0; i < node.effectiveInputCount; i++) ...<Widget>[
          Positioned(
            left: portPad - 12,
            top: BitsWorkflowEditorState.portLocalY(
                  height,
                  i,
                  node.effectiveInputCount,
                ) -
                12,
            width: 24,
            height: 24,
            child: Center(
              child: _PortHandle(
                theme: theme,
                accent: (snappedInputPortIndex == i) ? theme.success : typeAccent,
                connected: connectedInputPorts.contains(i),
                highlighted:
                    (snappedInputPortIndex == i) || canReceiveConnection || hovered,
                snapped: snappedInputPortIndex == i,
              ),
            ),
          ),
          if (node.inputLabelAt(i) != null)
            Positioned(
              left: portPad + 9,
              top: BitsWorkflowEditorState.portLocalY(
                    height,
                    i,
                    node.effectiveInputCount,
                  ) -
                  7,
              child: IgnorePointer(
                child: Text(
                  node.inputLabelAt(i)!,
                  style: TextStyle(
                    fontFamily: 'Menlo',
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: theme.mutedForeground,
                  ),
                ),
              ),
            ),
        ],

        // Semantic Right Output Ports (0 on output nodes, 2 on condition, 1..N on others)
        for (int i = 0; i < node.effectiveOutputCount; i++) ...<Widget>[
          if (node.outputLabelAt(i) != null)
            Positioned(
              right: portPad + 10,
              top: BitsWorkflowEditorState.portLocalY(
                    height,
                    i,
                    node.effectiveOutputCount,
                  ) -
                  7,
              child: IgnorePointer(
                child: Text(
                  node.outputLabelAt(i)!,
                  style: TextStyle(
                    fontFamily: 'Menlo',
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: i == 0 ? theme.success : theme.mutedForeground,
                  ),
                ),
              ),
            ),
          Positioned(
            right: portPad - 12,
            top: BitsWorkflowEditorState.portLocalY(
                  height,
                  i,
                  node.effectiveOutputCount,
                ) -
                12,
            width: 24,
            height: 24,
            child: Tooltip(
              message: node.outputLabelAt(i) != null
                  ? '${node.outputLabelAt(i)} · Drag to connect'
                  : 'Drag to connect',
              waitDuration: const Duration(milliseconds: 500),
              child: MouseRegion(
                cursor: SystemMouseCursors.precise,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanStart: (d) => onOutputPortDragStart(i, d),
                  onPanUpdate: onOutputPortDragUpdate,
                  onPanEnd: (_) => onOutputPortDragEnd(),
                  onPanCancel: onOutputPortDragEnd,
                  child: Center(
                    child: _PortHandle(
                      theme: theme,
                      accent: typeAccent,
                      connected: connectedOutputPorts.contains(i),
                      highlighted: (connectingOutputPortIndex == i) ||
                          hovered ||
                          selected,
                      snapped: connectingOutputPortIndex == i,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],

        // Optional Top Auxiliary Ports
        for (int i = 0; i < node.topPortCount; i++)
          Positioned(
            left: portPad +
                node.width * ((i + 1) / (node.topPortCount + 1)) -
                6,
            top: -5,
            width: 12,
            height: 12,
            child: Center(
              child: _PortHandle(
                theme: theme,
                accent: typeAccent,
                connected: false,
                highlighted: hovered || selected,
                snapped: false,
              ),
            ),
          ),

        // Optional Bottom Auxiliary Ports (e.g., Model / Memory / Tools sockets)
        for (int i = 0; i < node.bottomPortCount; i++)
          Positioned(
            left: portPad +
                node.width * ((i + 1) / (node.bottomPortCount + 1)) -
                6,
            bottom: -5,
            width: 12,
            height: 12,
            child: Center(
              child: _PortHandle(
                theme: theme,
                accent: typeAccent,
                connected: false,
                highlighted: hovered || selected,
                snapped: false,
              ),
            ),
          ),
      ],
    );
  }
}

class _PortHandle extends StatelessWidget {
  const _PortHandle({
    required this.theme,
    required this.accent,
    required this.connected,
    required this.highlighted,
    required this.snapped,
  });

  final BitsThemeData theme;
  final Color accent;
  final bool connected;
  final bool highlighted;
  final bool snapped;

  @override
  Widget build(BuildContext context) {
    final size = snapped ? 11.5 : (highlighted ? 10.0 : 8.5);
    final ringColor = snapped
        ? accent
        : (connected || highlighted
            ? accent.withValues(alpha: 0.85)
            : theme.borderStrong);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: snapped ? accent : theme.surface,
        shape: BoxShape.circle,
        border: Border.all(
          color: ringColor,
          width: snapped ? 2.0 : 1.5,
        ),
        boxShadow: snapped
            ? <BoxShadow>[
                BoxShadow(
                  color: accent.withValues(alpha: 0.38),
                  blurRadius: 6,
                  spreadRadius: 0.5,
                ),
              ]
            : null,
      ),
      child: (!snapped && connected)
          ? Container(
              width: 3.4,
              height: 3.4,
              decoration: BoxDecoration(
                color: accent,
                shape: BoxShape.circle,
              ),
            )
          : null,
    );
  }
}

class _NodeStatusIndicator extends StatelessWidget {
  const _NodeStatusIndicator({
    required this.status,
    required this.theme,
    required this.accent,
    required this.spinValue,
  });

  final WorkflowNodeStatus status;
  final BitsThemeData theme;
  final Color accent;
  final double spinValue;

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      WorkflowNodeStatus.idle => Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: theme.borderStrong, width: 1.4),
          ),
        ),
      WorkflowNodeStatus.running => SizedBox(
          width: 15,
          height: 15,
          child: CustomPaint(
            painter: _SpinnerArcPainter(
              progress: spinValue,
              color: accent,
              trackColor: accent.withValues(alpha: 0.22),
              strokeWidth: 2.0,
            ),
          ),
        ),
      WorkflowNodeStatus.success => Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: theme.success.withValues(alpha: 0.18),
            shape: BoxShape.circle,
            border: Border.all(color: theme.success, width: 1.2),
          ),
          child: Icon(
            Icons.check_rounded,
            size: 11,
            color: theme.success,
          ),
        ),
      WorkflowNodeStatus.error => Container(
          width: 15,
          height: 15,
          decoration: BoxDecoration(
            color: theme.destructive.withValues(alpha: 0.18),
            shape: BoxShape.circle,
            border: Border.all(color: theme.destructive, width: 1.2),
          ),
          child: Center(
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: theme.destructive,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
    };
  }
}

class _SpinnerArcPainter extends CustomPainter {
  const _SpinnerArcPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final radius = (math.min(size.width, size.height) - strokeWidth) * 0.5;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    canvas.drawArc(
      rect,
      progress * math.pi * 2 - math.pi * 0.5,
      math.pi * 1.15,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SpinnerArcPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor;
  }
}

// ============================================================================
// Floating Toolbar + Inline Add-Node Picker
// ============================================================================

class _WorkflowToolbar extends StatelessWidget {
  const _WorkflowToolbar({
    required this.theme,
    required this.zoom,
    required this.isRunning,
    required this.addMenuOpen,
    required this.onRun,
    required this.onToggleAddMenu,
    required this.onAddNode,
    required this.onAutoLayout,
    required this.onFitView,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onResetZoom,
  });

  final BitsThemeData theme;
  final double zoom;
  final bool isRunning;
  final bool addMenuOpen;
  final VoidCallback onRun;
  final VoidCallback onToggleAddMenu;
  final ValueChanged<WorkflowNodeType> onAddNode;
  final VoidCallback onAutoLayout;
  final VoidCallback onFitView;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onResetZoom;

  @override
  Widget build(BuildContext context) {
    final zoomPct = '${(zoom * 100).round()}%';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          decoration: BoxDecoration(
            color: theme.surface.withValues(alpha: 0.94),
            borderRadius: theme.borderRadiusMd,
            border: Border.all(color: theme.border),
            boxShadow: theme.floatingShadow,
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                // Run / Stop Flow
                _ToolbarButton(
                  theme: theme,
                  icon: isRunning
                      ? Icons.stop_rounded
                      : Icons.play_arrow_rounded,
                  label: isRunning ? 'Stop' : 'Run Flow',
                  primary: true,
                  destructive: isRunning,
                  onTap: onRun,
                ),
                _toolbarDivider(),

                // Add Node Dropdown Trigger
                _ToolbarButton(
                  theme: theme,
                  icon: Icons.add_rounded,
                  label: 'Add Node',
                  active: addMenuOpen,
                  onTap: onToggleAddMenu,
                ),
                const SizedBox(width: 4),

                // Auto Layout
                _ToolbarButton(
                  theme: theme,
                  icon: Icons.auto_fix_high_rounded,
                  label: 'Auto Layout',
                  onTap: onAutoLayout,
                ),
                const SizedBox(width: 4),

                // Fit View
                _ToolbarButton(
                  theme: theme,
                  icon: Icons.fit_screen_rounded,
                  label: 'Fit View',
                  onTap: onFitView,
                ),
                _toolbarDivider(),

                // Zoom Controls
                _ToolbarIconOnly(
                  theme: theme,
                  icon: Icons.remove_rounded,
                  tooltip: 'Zoom out',
                  onTap: onZoomOut,
                ),
                Tooltip(
                  message: 'Reset zoom to 100%',
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: onResetZoom,
                      child: Container(
                        width: 46,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Text(
                          zoomPct,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                            color: theme.foreground,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                _ToolbarIconOnly(
                  theme: theme,
                  icon: Icons.add_rounded,
                  tooltip: 'Zoom in',
                  onTap: onZoomIn,
                ),
              ],
            ),
          ),
        ),

        // Inline Add Node Type Picker
        if (addMenuOpen)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: theme.surfaceElevated,
                borderRadius: theme.borderRadiusMd,
                border: Border.all(color: theme.borderStrong),
                boxShadow: theme.floatingShadow,
              ),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: WorkflowNodeType.values.map((type) {
                  final accent = type.accentColor(theme);
                  return MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: () => onAddNode(type),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: theme.surface,
                          borderRadius: theme.borderRadiusSm,
                          border: Border.all(color: theme.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(type.icon, size: 14, color: accent),
                            const SizedBox(width: 6),
                            Text(
                              type.label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: theme.foreground,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
      ],
    );
  }

  Widget _toolbarDivider() {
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
    required this.theme,
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
    this.destructive = false,
    this.active = false,
  });

  final BitsThemeData theme;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;
  final bool destructive;
  final bool active;

  @override
  State<_ToolbarButton> createState() => _ToolbarButtonState();
}

class _ToolbarButtonState extends State<_ToolbarButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final Color bg;
    final Color fg;

    if (widget.destructive) {
      bg = theme.destructive;
      fg = theme.destructiveForeground;
    } else if (widget.primary) {
      bg = _hovered
          ? theme.primary.withValues(alpha: 0.88)
          : theme.primary;
      fg = theme.primaryForeground;
    } else if (widget.active) {
      bg = theme.surfaceHover;
      fg = theme.foreground;
    } else {
      bg = _hovered
          ? theme.surfaceHover
          : theme.surfaceHover.withValues(alpha: 0.0);
      fg = theme.foreground;
    }

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: theme.borderRadiusSm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(widget.icon, size: 15, color: fg),
              const SizedBox(width: 5),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight:
                      widget.primary ? FontWeight.w600 : FontWeight.w500,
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

class _ToolbarIconOnly extends StatefulWidget {
  const _ToolbarIconOnly({
    required this.theme,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final BitsThemeData theme;
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  State<_ToolbarIconOnly> createState() => _ToolbarIconOnlyState();
}

class _ToolbarIconOnlyState extends State<_ToolbarIconOnly> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 110),
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: _hovered
                  ? theme.surfaceHover
                  : theme.surfaceHover.withValues(alpha: 0.0),
              borderRadius: theme.borderRadiusSm,
            ),
            child: Icon(
              widget.icon,
              size: 15,
              color: theme.foreground,
            ),
          ),
        ),
      ),
    );
  }
}
