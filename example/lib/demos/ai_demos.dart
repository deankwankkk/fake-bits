import 'package:flutter/material.dart';
import 'package:fake_bits/fake_bits.dart';

import 'demo_entry.dart';

const _sampleModels = [
  AiModelOption(
    id: 'gemini-4-pro',
    name: 'Gemini 4 Pro',
    provider: 'Google',
    contextWindow: '2M',
    capabilities: ['Reasoning', 'Vision', 'Tools'],
    badge: 'Default',
  ),
  AiModelOption(
    id: 'claude-4-sonnet',
    name: 'Claude 4 Sonnet',
    provider: 'Anthropic',
    contextWindow: '200K',
    capabilities: ['Code', 'Vision'],
  ),
  AiModelOption(
    id: 'gpt-5-codex',
    name: 'GPT-5 Codex',
    provider: 'OpenAI',
    contextWindow: '256K',
    capabilities: ['Reasoning', 'Fast'],
  ),
];

List<DemoSpec> buildAiDemos() => [
      DemoSpec(
        id: 'ai_prompt_composer',
        title: 'AI Prompt Composer',
        subtitle: '全息流光边框 AI 对话输入框，集成脉冲神经光球、顶部扫描光束、模型选择、能力胶囊与流式停止环',
        badge: 'AI Core',
        category: DemoCategory.ai,
        stageHeight: 420,
        controls: const [
          DemoControl.toggle(
            key: 'isStreaming',
            label: 'Streaming Mode',
            defaultValue: false,
          ),
        ],
        liveBuilder: (_, params, _) => _PromptComposerDemo(
          externalStreaming: params['isStreaming'] as bool,
        ),
        code: '''AiPromptComposer(
  placeholder: 'Ask anything, or type / for commands...',
  modelLabel: 'Gemini 4 Pro',
  isStreaming: isStreaming,
  onSend: (text) => sendMessage(text),
  onStop: () => cancelStream(),
)''',
        props: const [
          DemoPropDoc('isStreaming', 'bool', 'false', '切换发送按钮为流光脉冲停止生成环'),
          DemoPropDoc('modelLabel', 'String?', 'null', '左下角模型切换胶囊文本'),
          DemoPropDoc('onSend', 'ValueChanged<String>?', 'null', '按下 Enter 或点击发送触发'),
          DemoPropDoc('onStop', 'VoidCallback?', 'null', '流式输出期间点击停止触发'),
        ],
      ),
      DemoSpec(
        id: 'ai_chat_bubble',
        title: 'AI Chat Bubble',
        subtitle: '神经棱镜对话气泡，内置全息 AI 头像球、顶部渐变光丝、Perplexity 风格编号引用徽章与悬浮操作栏',
        badge: 'AI Chat',
        category: DemoCategory.ai,
        stageHeight: 460,
        builder: (_, _) => const _ChatBubbleDemo(),
        code: '''AiChatBubble(
  role: AiMessageRole.assistant,
  senderName: 'Fake Bits AI',
  modelTag: 'Gemini 4 Pro',
  content: 'Compiled all 9 GLSL fragment shaders cleanly.',
  citations: const [AiCitation(title: 'aurora.frag', index: 1)],
)''',
      ),
      DemoSpec(
        id: 'ai_streaming_text',
        title: 'AI Streaming Text',
        subtitle: '逐 Token 渐显流式文本，配备等离子渐变脉冲光标、尾字发光显影与实时流式遥测进度条',
        badge: 'Streaming',
        category: DemoCategory.ai,
        stageHeight: 380,
        controls: const [
          DemoControl.slider(
            key: 'tokenInterval',
            label: 'Token Interval',
            defaultValue: 42,
            min: 15,
            max: 120,
            divisions: 21,
            unit: 'ms',
            decimals: 0,
          ),
          DemoControl.toggle(
            key: 'showCursor',
            label: 'Plasma Cursor',
            defaultValue: true,
          ),
        ],
        liveBuilder: (_, params, seed) => SizedBox(
          width: 580,
          child: AiStreamingText(
            key: ValueKey('stream_${seed}_${params['tokenInterval']}'),
            text:
                'Fake Bits renders smooth token-by-token streaming responses directly on the GPU canvas with a luminous neural plasma cursor, respecting reduced motion preferences automatically.',
            tokenInterval: Duration(
              milliseconds: (params['tokenInterval'] as double).round(),
            ),
            showCursor: params['showCursor'] as bool,
            showControls: true,
          ),
        ),
        code: '''AiStreamingText(
  text: 'Streaming response token by token...',
  showCursor: true,
  showControls: true,
)''',
      ),
      DemoSpec(
        id: 'ai_thinking_block',
        title: 'AI Thinking Block',
        subtitle: '深度推理思考链面板，思考态呈现全息光球、顶部扫描光束、流光文字与脉冲梯度推理时间轴',
        badge: 'Reasoning',
        category: DemoCategory.ai,
        stageHeight: 420,
        controls: const [
          DemoControl.toggle(
            key: 'isThinking',
            label: 'Active Thinking',
            defaultValue: true,
          ),
        ],
        liveBuilder: (_, params, _) => _ThinkingBlockDemo(
          externalThinking: params['isThinking'] as bool,
        ),
        code: '''AiThinkingBlock(
  isThinking: true,
  durationLabel: '3.4s',
  initiallyExpanded: true,
  steps: const [
    'Inspect workspace dependencies and shader registry',
    'Verify zero dart:io imports for Flutter Web compatibility',
    'Compile Impeller Metal & WebGL fragment pipelines',
  ],
)''',
      ),
      DemoSpec(
        id: 'ai_tool_call_card',
        title: 'AI Tool Call Card',
        subtitle: 'MCP / Function Calling 执行卡片，具备双弧神经加载环、顶部扫描光束与纯 Dart JSON 语法高亮',
        badge: 'MCP / Tools',
        category: DemoCategory.ai,
        stageHeight: 460,
        controls: const [
          DemoControl.select(
            key: 'status',
            label: 'Execution Status',
            defaultValue: 'success',
            options: ['running', 'success', 'error'],
          ),
        ],
        liveBuilder: (_, params, _) {
          final status = switch (params['status'] as String) {
            'running' => AiToolCallStatus.running,
            'error' => AiToolCallStatus.error,
            _ => AiToolCallStatus.success,
          };
          return SizedBox(
            width: 560,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AiToolCallCard(
                  toolName: 'search_knowledge_base',
                  serverName: 'rooter-mcp',
                  status: status,
                  latencyLabel: status == AiToolCallStatus.running
                      ? 'running'
                      : (status == AiToolCallStatus.error ? '408ms' : '142ms'),
                  initiallyExpanded: true,
                  arguments:
                      '{\n  "query": "Impeller GLSL shader uniforms",\n  "limit": 5\n}',
                  output: status == AiToolCallStatus.error
                      ? '{\n  "error": "Timeout waiting for vector index",\n  "retryable": true\n}'
                      : '{\n  "hits": 5,\n  "topMatch": "shaders/aurora.frag"\n}',
                ),
                const SizedBox(height: 12),
                const AiToolCallCard(
                  toolName: 'run_workflow_pipeline',
                  serverName: 'local-runner',
                  status: AiToolCallStatus.running,
                  latencyLabel: 'running',
                  arguments: '{\n  "workflowId": "wf_release_web"\n}',
                ),
              ],
            ),
          );
        },
        code: '''AiToolCallCard(
  toolName: 'search_knowledge_base',
  serverName: 'rooter-mcp',
  status: AiToolCallStatus.success,
  latencyLabel: '142ms',
)''',
      ),
      DemoSpec(
        id: 'ai_code_block',
        title: 'AI Code Block',
        subtitle: '神经棱镜 AI 代码块，配备顶部渐变光丝、语言徽章、行数统计、语法着色与一键复制反馈',
        badge: 'Code UI',
        category: DemoCategory.ai,
        stageHeight: 390,
        builder: (_, _) => const SizedBox(
          width: 600,
          child: AiCodeBlock(
            filename: 'main.dart',
            language: 'dart',
            code: '''import 'package:fake_bits/fake_bits.dart';

class StudioApp extends StatelessWidget {
  const StudioApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Zero third-party dependencies, 120Hz GPU shaders
    return BitsTheme(
      data: BitsThemeData.fromPreset(
        BitsColorPreset.vercel,
        brightness: Brightness.light,
      ),
      child: const WorkspaceShell(),
    );
  }
}''',
          ),
        ),
        code: '''AiCodeBlock(filename: 'main.dart', language: 'dart', code: source)''',
      ),
      DemoSpec(
        id: 'ai_model_selector',
        title: 'AI Model Selector',
        subtitle: '带全息脉冲光球、毛玻璃下拉面板、语义能力徽章与对数上下文容量条的 AI 模型选择器',
        badge: 'Model Picker',
        category: DemoCategory.ai,
        stageHeight: 360,
        builder: (_, _) => const _ModelSelectorDemo(),
        code: '''AiModelSelector(
  models: models,
  selectedId: selectedId,
  onChanged: (m) => setState(() => selectedId = m.id),
)''',
      ),
      DemoSpec(
        id: 'ai_voice_waveform',
        title: 'AI Voice Waveform',
        subtitle: '实时语音与 AI 播报声波可视化器，融合可点击全息麦克风球、双层霓虹频谱柱与谐波丝带',
        badge: 'Voice UI',
        category: DemoCategory.ai,
        stageHeight: 360,
        controls: const [
          DemoControl.select(
            key: 'voiceState',
            label: 'Voice State',
            defaultValue: 'listening',
            options: ['listening', 'speaking', 'idle'],
          ),
        ],
        liveBuilder: (_, params, _) {
          final voiceState = switch (params['voiceState'] as String) {
            'speaking' => AiVoiceState.speaking,
            'idle' => AiVoiceState.idle,
            _ => AiVoiceState.listening,
          };
          return _VoiceWaveformDemo(externalState: voiceState);
        },
        code: '''AiVoiceWaveform(
  state: AiVoiceState.listening,
  onToggleMic: (_) {},
)''',
      ),
      DemoSpec(
        id: 'ai_suggestion_chips',
        title: 'AI Suggestion Chips',
        subtitle: '光标追踪径向流光提示词卡片与追问建议胶囊，支持交错入场、语义徽章与滑出箭头',
        badge: 'Prompt Starters',
        category: DemoCategory.ai,
        stageHeight: 390,
        controls: const [
          DemoControl.select(
            key: 'layout',
            label: 'Layout Mode',
            defaultValue: 'cards',
            options: ['cards', 'chips'],
          ),
        ],
        liveBuilder: (context, params, seed) => SizedBox(
          width: 580,
          child: AiSuggestionChips(
            key: ValueKey('sug_${seed}_${params['layout']}'),
            layout: params['layout'] == 'chips'
                ? AiSuggestionLayout.chips
                : AiSuggestionLayout.cards,
            onSelected: (item) => BitsToast.show(
              context,
              title: 'Selected prompt',
              description: item.effectivePrompt,
            ),
            items: const [
              AiSuggestionItem(
                title: 'Build Infinite Canvas',
                subtitle: 'Pan, zoom, marquee select & minimap',
                icon: Icons.grid_view_rounded,
                tag: 'Canvas',
              ),
              AiSuggestionItem(
                title: 'Design Workflow Graph',
                subtitle: 'Connect nodes with cubic Bezier wires',
                icon: Icons.account_tree_outlined,
                tag: 'Flow',
              ),
              AiSuggestionItem(
                title: 'Write GLSL Shader',
                subtitle: 'Port WebGL fragment math to Impeller',
                icon: Icons.auto_awesome_outlined,
                tag: 'GPU',
              ),
              AiSuggestionItem(
                title: 'Audit Accessibility',
                subtitle: 'Keyboard nav & reduced motion check',
                icon: Icons.verified_outlined,
                tag: 'A11y',
              ),
            ],
          ),
        ),
        code: '''AiSuggestionChips(
  layout: AiSuggestionLayout.cards,
  items: items,
  onSelected: (item) {},
)''',
      ),
      DemoSpec(
        id: 'ai_context_pill_bar',
        title: 'AI Context Pill Bar',
        subtitle: '语义分色 @ 上下文附件芯片栏与发光渐变 Token 配额进度条（支持实时增删）',
        badge: 'Context Budget',
        category: DemoCategory.ai,
        stageHeight: 340,
        builder: (_, _) => const _ContextPillBarDemo(),
        code: '''AiContextPillBar(items: items, maxTokens: 128000, onRemove: (i) {})''',
      ),
    ];

class _PromptComposerDemo extends StatefulWidget {
  const _PromptComposerDemo({this.externalStreaming = false});
  final bool externalStreaming;

  @override
  State<_PromptComposerDemo> createState() => _PromptComposerDemoState();
}

class _PromptComposerDemoState extends State<_PromptComposerDemo> {
  late bool _streaming = widget.externalStreaming;
  String _modelId = 'gemini-4-pro';
  final List<AiComposerAttachment> _files = [
    const AiComposerAttachment(id: '1', name: 'architecture.md', meta: '14 KB'),
    const AiComposerAttachment(
        id: '2', name: 'aurora.frag', meta: '3.2 KB', icon: Icons.code_rounded),
  ];

  @override
  void didUpdateWidget(covariant _PromptComposerDemo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.externalStreaming != widget.externalStreaming) {
      _streaming = widget.externalStreaming;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 600,
      child: AiPromptComposer(
        isStreaming: _streaming,
        attachments: _files,
        onRemoveAttachment: (a) =>
            setState(() => _files.removeWhere((f) => f.id == a.id)),
        modelSelector: AiModelSelector(
          models: _sampleModels,
          selectedId: _modelId,
          compact: true,
          onChanged: (m) => setState(() => _modelId = m.id),
        ),
        onSend: (text) {
          setState(() => _streaming = true);
          BitsToast.show(context, title: 'Prompt Sent', description: text);
        },
        onStop: () => setState(() => _streaming = false),
      ),
    );
  }
}

class _ChatBubbleDemo extends StatefulWidget {
  const _ChatBubbleDemo();
  @override
  State<_ChatBubbleDemo> createState() => _ChatBubbleDemoState();
}

class _ChatBubbleDemoState extends State<_ChatBubbleDemo> {
  AiMessageFeedback _feedback = AiMessageFeedback.none;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 600,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AiChatBubble(
            role: AiMessageRole.user,
            senderName: 'You',
            timestamp: '22:36',
            content: 'Can Fake Bits compile all GLSL shaders cleanly to Flutter Web?',
          ),
          const SizedBox(height: 16),
          AiChatBubble(
            role: AiMessageRole.assistant,
            senderName: 'Fake Bits AI',
            modelTag: 'Gemini 4 Pro',
            timestamp: '22:36',
            content:
                'Yes — all 9 fragment shaders compile cleanly via Impeller to Metal, Vulkan, and WebGL/WASM with zero dart:io dependencies.',
            citations: const [
              AiCitation(title: 'aurora.frag', index: 1),
              AiCitation(title: 'holo_foil.frag', index: 2),
            ],
            feedback: _feedback,
            onFeedbackChanged: (f) => setState(() => _feedback = f),
            onRegenerate: () =>
                BitsToast.show(context, title: 'Regenerating response...'),
          ),
        ],
      ),
    );
  }
}

class _ThinkingBlockDemo extends StatefulWidget {
  const _ThinkingBlockDemo({this.externalThinking = true});
  final bool externalThinking;

  @override
  State<_ThinkingBlockDemo> createState() => _ThinkingBlockDemoState();
}

class _ThinkingBlockDemoState extends State<_ThinkingBlockDemo> {
  late bool _thinking = widget.externalThinking;

  @override
  void didUpdateWidget(covariant _ThinkingBlockDemo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.externalThinking != widget.externalThinking) {
      _thinking = widget.externalThinking;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 560,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AiThinkingBlock(
            isThinking: _thinking,
            durationLabel: '3.4s',
            initiallyExpanded: true,
            steps: const [
              'Scan pubspec.yaml for native plugin dependencies — none found.',
              'Validate fragment shader uniform offsets across 9 .frag files.',
              'Build release bundle with tree-shaken icon fonts and WASM dry-run.',
            ],
          ),
          const SizedBox(height: 14),
          BitsButton(
            label: _thinking ? 'Mark Thinking Complete' : 'Simulate Active Thinking',
            size: BitsButtonSize.sm,
            variant: BitsButtonVariant.outline,
            onPressed: () => setState(() => _thinking = !_thinking),
          ),
        ],
      ),
    );
  }
}

class _ModelSelectorDemo extends StatefulWidget {
  const _ModelSelectorDemo();
  @override
  State<_ModelSelectorDemo> createState() => _ModelSelectorDemoState();
}

class _ModelSelectorDemoState extends State<_ModelSelectorDemo> {
  String _selected = 'gemini-4-pro';

  @override
  Widget build(BuildContext context) {
    return AiModelSelector(
      models: _sampleModels,
      selectedId: _selected,
      onChanged: (m) => setState(() => _selected = m.id),
    );
  }
}

class _VoiceWaveformDemo extends StatefulWidget {
  const _VoiceWaveformDemo({this.externalState = AiVoiceState.listening});
  final AiVoiceState externalState;

  @override
  State<_VoiceWaveformDemo> createState() => _VoiceWaveformDemoState();
}

class _VoiceWaveformDemoState extends State<_VoiceWaveformDemo> {
  late AiVoiceState _state = widget.externalState;

  @override
  void didUpdateWidget(covariant _VoiceWaveformDemo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.externalState != widget.externalState) {
      _state = widget.externalState;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AiVoiceWaveform(
          state: _state,
          onToggleMic: (_) => setState(() {
            _state = switch (_state) {
              AiVoiceState.idle => AiVoiceState.listening,
              AiVoiceState.listening => AiVoiceState.speaking,
              AiVoiceState.speaking => AiVoiceState.idle,
            };
          }),
        ),
        const SizedBox(height: 14),
        Text(
          '点击全息光球循环切换：Listening → Speaking → Idle',
          style: TextStyle(
              fontSize: 12.5, color: BitsTheme.of(context).mutedForeground),
        ),
      ],
    );
  }
}

class _ContextPillBarDemo extends StatefulWidget {
  const _ContextPillBarDemo();
  @override
  State<_ContextPillBarDemo> createState() => _ContextPillBarDemoState();
}

class _ContextPillBarDemoState extends State<_ContextPillBarDemo> {
  final List<AiContextItem> _items = [
    const AiContextItem(id: '1', label: 'bits_theme.dart', type: AiContextItemType.code, tokens: 4200),
    const AiContextItem(id: '2', label: 'Design Spec v3', type: AiContextItemType.document, tokens: 6800),
    const AiContextItem(id: '3', label: 'metrics_2026', type: AiContextItemType.table, tokens: 3100),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 580,
      child: AiContextPillBar(
        items: _items,
        maxTokens: 64000,
        onRemove: (item) => setState(() => _items.removeWhere((e) => e.id == item.id)),
        onAdd: () => setState(() {
          final n = _items.length + 1;
          _items.add(AiContextItem(
            id: 'extra_$n',
            label: 'context_$n.md',
            type: AiContextItemType.document,
            tokens: 2400,
          ));
        }),
      ),
    );
  }
}
