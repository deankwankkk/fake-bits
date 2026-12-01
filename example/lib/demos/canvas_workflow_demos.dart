import 'package:flutter/material.dart';
import 'package:fake_bits/fake_bits.dart';

import 'demo_entry.dart';

List<DemoSpec> buildCanvasAndWorkflowDemos() => [
      DemoSpec(
        id: 'infinite_canvas',
        title: 'Infinite Canvas',
        subtitle: '完整无限画布：中键/拖拽平移、光标中心滚轮缩放、吸附网格、框选多选、可编辑便签、画板与缩略小地图',
        badge: 'Canvas · Minimap',
        category: DemoCategory.canvas,
        fullBleed: true,
        stageHeight: 580,
        builder: (_, _) => const _InfiniteCanvasDemo(),
        code: '''BitsInfiniteCanvas(
  items: items,
  gridStyle: CanvasGridStyle.dots,
  snapToGrid: true,
  showToolbar: true,
  showMinimap: true,
  onItemsMoved: (updates) => applyPositions(updates),
)''',
        props: const [
          DemoPropDoc('items', 'List<CanvasItem>', 'required', '世界坐标中的画布元素列表'),
          DemoPropDoc('gridStyle', 'CanvasGridStyle', 'dots', '无限网格样式（dots / lines / none）'),
          DemoPropDoc('snapToGrid', 'bool', 'false', '拖拽结束或移动时吸附到网格'),
          DemoPropDoc('showMinimap', 'bool', 'true', '右下角实时缩略图与视口点击定位'),
        ],
      ),
      DemoSpec(
        id: 'canvas_sticky_note',
        title: 'Sticky Note & Frame',
        subtitle: '无限画布专用可编辑便签卡片（5 种低饱和色盘）与命名画板框',
        badge: 'Canvas Primitives',
        category: DemoCategory.canvas,
        stageHeight: 380,
        builder: (_, _) => const Wrap(
          spacing: 20,
          runSpacing: 20,
          alignment: WrapAlignment.center,
          children: [
            SizedBox(
              width: 240,
              height: 200,
              child: CanvasStickyNote(
                title: 'Sprint Idea',
                initialTone: StickyNoteTone.warmSand,
                initialText: 'Double-click or type directly to edit notes on the infinite board.',
              ),
            ),
            SizedBox(
              width: 280,
              height: 200,
              child: CanvasFrame(
                title: 'Hero Artboard',
                subtitle: '1440 × 900',
                dashedBorder: true,
                child: Center(
                  child: Text('Grouped Canvas Section', style: TextStyle(fontSize: 13)),
                ),
              ),
            ),
          ],
        ),
        code: '''CanvasStickyNote(title: 'Idea', initialTone: StickyNoteTone.warmSand)''',
      ),
      DemoSpec(
        id: 'workflow_editor',
        title: 'Workflow Node Editor',
        subtitle: '语义化多端口节点编排器：Trigger 零左端口、Condition 双分支右端口、Output 双汇入零右端口；精密开角箭头与弧长流光动效',
        badge: 'Node Graph · Multi-Port',
        category: DemoCategory.workflow,
        fullBleed: true,
        stageHeight: 580,
        controls: const [
          DemoControl.select(
            key: 'arrowStyle',
            label: 'Arrow Style',
            defaultValue: 'Chevron',
            options: ['Chevron', 'Stealth', 'None'],
          ),
          DemoControl.select(
            key: 'edgeAnimation',
            label: 'Edge Motion',
            defaultValue: 'Comet Dash',
            options: ['Comet Dash', 'Pulse Beam', 'Marching Dash'],
          ),
        ],
        liveBuilder: (_, p, _) {
          final arrow = switch (p['arrowStyle'] as String? ?? 'Chevron') {
            'Stealth' => WorkflowArrowStyle.stealth,
            'None' => WorkflowArrowStyle.none,
            _ => WorkflowArrowStyle.chevron,
          };
          final motion = switch (p['edgeAnimation'] as String? ?? 'Comet Dash') {
            'Pulse Beam' => WorkflowEdgeAnimation.pulseBeam,
            'Marching Dash' => WorkflowEdgeAnimation.marchingDash,
            _ => WorkflowEdgeAnimation.cometDash,
          };
          return _WorkflowEditorDemo(arrowStyle: arrow, edgeAnimation: motion);
        },
        codeBuilder: (p) {
          final arrowEnum = switch (p['arrowStyle'] as String? ?? 'Chevron') {
            'Stealth' => 'stealth',
            'None' => 'none',
            _ => 'chevron',
          };
          final motionEnum = switch (p['edgeAnimation'] as String? ?? 'Comet Dash') {
            'Pulse Beam' => 'pulseBeam',
            'Marching Dash' => 'marchingDash',
            _ => 'cometDash',
          };
          return '''BitsWorkflowEditor(
  nodes: nodes,
  edges: edges,
  arrowStyle: WorkflowArrowStyle.$arrowEnum,
  edgeAnimation: WorkflowEdgeAnimation.$motionEnum,
  showToolbar: true,
  onEdgeCreated: (edge) => addEdge(edge),
  onNodeMoved: (id, pos) => updatePos(id, pos),
)''';
        },
        props: const [
          DemoPropDoc('nodes', 'List<WorkflowNode>', 'const []', '支持语义化端口（Trigger 0 入、Condition 2 出、Output 0 出，并可自定义 inputCount / outputCount / bottomPortCount）'),
          DemoPropDoc('edges', 'List<WorkflowEdge>', 'const []', '支持 sourcePort / targetPort 精准端口连线与弧长均速流光动效'),
          DemoPropDoc('arrowStyle', 'WorkflowArrowStyle', 'chevron', '箭头样式（chevron 开角箭头 / stealth 纤细燕尾 / none 无箭头）'),
          DemoPropDoc('edgeAnimation', 'WorkflowEdgeAnimation', 'cometDash', '激活边动效（cometDash 虚线+流光 / pulseBeam 纯光束 / marchingDash 流动虚线）'),
        ],
      ),
      DemoSpec(
        id: 'workflow_timeline',
        title: 'Workflow Execution Timeline',
        subtitle: '垂直执行追踪时间轴：步骤状态轨道、耗时比例条与可展开等宽输出日志',
        badge: 'Execution Trace',
        category: DemoCategory.workflow,
        stageHeight: 460,
        builder: (_, _) => const SizedBox(
          width: 580,
          child: WorkflowTimeline(
            title: 'Agent Pipeline #402',
            steps: [
              WorkflowStepRecord(
                id: 's1',
                title: 'Webhook Trigger',
                type: WorkflowNodeType.trigger,
                status: WorkflowNodeStatus.success,
                durationMs: 24,
                summary: 'Received POST /hooks/deploy',
                output: '{"branch": "main", "commit": "8f3a1c2"}',
              ),
              WorkflowStepRecord(
                id: 's2',
                title: 'LLM Release Planner',
                type: WorkflowNodeType.llm,
                status: WorkflowNodeStatus.success,
                durationMs: 1240,
                summary: 'Generated changelog & risk checklist',
                output: 'All 9 shaders verified. Zero breaking API changes.',
              ),
              WorkflowStepRecord(
                id: 's3',
                title: 'Build Web & WASM Bundle',
                type: WorkflowNodeType.tool,
                status: WorkflowNodeStatus.running,
                durationMs: 860,
                summary: 'Compiling release assets...',
              ),
              WorkflowStepRecord(
                id: 's4',
                title: 'Publish to Edge CDN',
                type: WorkflowNodeType.output,
                status: WorkflowNodeStatus.idle,
                summary: 'Waiting for build artifact',
              ),
            ],
          ),
        ),
        code: '''WorkflowTimeline(title: 'Agent Pipeline', steps: steps)''',
      ),
    ];

class _InfiniteCanvasDemo extends StatefulWidget {
  const _InfiniteCanvasDemo();
  @override
  State<_InfiniteCanvasDemo> createState() => _InfiniteCanvasDemoState();
}

class _InfiniteCanvasDemoState extends State<_InfiniteCanvasDemo> {
  final BitsInfiniteCanvasController _controller = BitsInfiniteCanvasController();
  late List<CanvasItem> _items;
  int _noteSeq = 3;

  @override
  void initState() {
    super.initState();
    _items = [
      CanvasItem(
        id: 'frame-1',
        position: const Offset(40, 40),
        size: const Size(520, 320),
        locked: true,
        child: const CanvasFrame(
          title: 'Product Architecture',
          subtitle: 'Drag items or marquee-select empty space',
          dashedBorder: true,
        ),
      ),
      const CanvasItem(
        id: 'note-1',
        position: Offset(72, 108),
        size: Size(216, 178),
        child: CanvasStickyNote(
          title: 'Design System',
          initialTone: StickyNoteTone.warmSand,
          initialText: '5 curated themes + zero hover shadows across every control.',
        ),
      ),
      const CanvasItem(
        id: 'note-2',
        position: Offset(316, 108),
        size: Size(216, 178),
        child: CanvasStickyNote(
          title: 'AI & Workflows',
          initialTone: StickyNoteTone.sage,
          initialText: 'Try wheel zoom, drag items, or click the minimap in the bottom right!',
        ),
      ),
      const CanvasItem(
        id: 'widget-1',
        position: Offset(600, 68),
        size: Size(264, 204),
        child: BitsSparklineCard(
          label: 'Canvas FPS',
          value: '120 Hz',
          delta: '+100%',
          subtitle: 'Impeller WebGL',
        ),
      ),
    ];
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _addNote() {
    setState(() {
      final idx = _noteSeq++;
      final tones = StickyNoteTone.values;
      _items.add(
        CanvasItem(
          id: 'note-$idx',
          position: Offset(120 + (idx * 34) % 240, 220 + (idx * 26) % 140),
          size: const Size(210, 168),
          child: CanvasStickyNote(
            title: 'Note #$idx',
            initialTone: tones[idx % tones.length],
            initialText: 'New interactive canvas note.',
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return BitsInfiniteCanvas(
      controller: _controller,
      items: _items,
      snapToGrid: true,
      extraToolbarActions: [
        BitsButton(
          label: 'Add Note',
          leadingIcon: Icons.add_rounded,
          size: BitsButtonSize.sm,
          variant: BitsButtonVariant.outline,
          onPressed: _addNote,
        ),
      ],
      onItemsMoved: (moves) {
        setState(() {
          _items = [
            for (final item in _items)
              if (moves.containsKey(item.id))
                item.copyWith(position: moves[item.id])
              else
                item,
          ];
        });
      },
    );
  }
}

class _WorkflowEditorDemo extends StatefulWidget {
  const _WorkflowEditorDemo({
    required this.arrowStyle,
    required this.edgeAnimation,
  });

  final WorkflowArrowStyle arrowStyle;
  final WorkflowEdgeAnimation edgeAnimation;

  @override
  State<_WorkflowEditorDemo> createState() => _WorkflowEditorDemoState();
}

class _WorkflowEditorDemoState extends State<_WorkflowEditorDemo> {
  List<WorkflowNode> _nodes = const [
    WorkflowNode(
      id: 'n1',
      title: 'User Prompt',
      subtitle: 'Inbound chat trigger',
      type: WorkflowNodeType.trigger,
      position: Offset(40, 150),
      meta: 'POST /chat',
    ),
    WorkflowNode(
      id: 'n2',
      title: 'Intent Router',
      subtitle: 'Classify query type',
      type: WorkflowNodeType.condition,
      position: Offset(310, 142),
      meta: 'score > 0.8',
    ),
    WorkflowNode(
      id: 'n3',
      title: 'MCP Knowledge Search',
      subtitle: 'Fetch workspace docs',
      type: WorkflowNodeType.tool,
      position: Offset(600, 56),
      meta: 'rooter-mcp',
    ),
    WorkflowNode(
      id: 'n4',
      title: 'Gemini 4 Synthesis',
      subtitle: 'Stream final answer',
      type: WorkflowNodeType.llm,
      position: Offset(600, 236),
      meta: '2M ctx',
      bottomPortCount: 2,
    ),
    WorkflowNode(
      id: 'n5',
      title: 'Response Stream',
      subtitle: 'Deliver to client UI',
      type: WorkflowNodeType.output,
      position: Offset(890, 146),
      inputCount: 2,
      meta: 'SSE',
    ),
  ];

  List<WorkflowEdge> _edges = const [
    WorkflowEdge(id: 'e1', sourceId: 'n1', targetId: 'n2', active: true),
    WorkflowEdge(
      id: 'e2',
      sourceId: 'n2',
      sourcePort: 0,
      targetId: 'n3',
      label: 'needs docs',
      active: true,
    ),
    WorkflowEdge(
      id: 'e3',
      sourceId: 'n2',
      sourcePort: 1,
      targetId: 'n4',
      label: 'direct',
    ),
    WorkflowEdge(
      id: 'e4',
      sourceId: 'n3',
      targetId: 'n5',
      targetPort: 0,
      active: true,
    ),
    WorkflowEdge(
      id: 'e5',
      sourceId: 'n4',
      targetId: 'n5',
      targetPort: 1,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return BitsWorkflowEditor(
      nodes: _nodes,
      edges: _edges,
      arrowStyle: widget.arrowStyle,
      edgeAnimation: widget.edgeAnimation,
      onNodesChanged: (next) => setState(() => _nodes = next),
      onEdgesChanged: (next) => setState(() => _edges = next),
    );
  }
}
