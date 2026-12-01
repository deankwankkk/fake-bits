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
        subtitle: '多行自适应 AI 对话输入框，支持模型选择、联网/推理开关、附件芯片、Enter 发送与流式停止',
        badge: 'AI Core',
        category: DemoCategory.ai,
        stageHeight: 420,
        builder: (_, _) => const _PromptComposerDemo(),
        code: '''AiPromptComposer(
  placeholder: 'Ask anything, or type / for commands...',
  modelLabel: 'Gemini 4 Pro',
  isStreaming: isStreaming,
  onSend: (text) => sendMessage(text),
  onStop: () => cancelStream(),
)''',
        props: const [
          DemoPropDoc('isStreaming', 'bool', 'false', '切换发送按钮为停止生成按钮'),
          DemoPropDoc('modelLabel', 'String?', 'null', '左下角模型切换胶囊文本'),
          DemoPropDoc('onSend', 'ValueChanged<String>?', 'null', '按下 Enter 或点击发送触发'),
          DemoPropDoc('onStop', 'VoidCallback?', 'null', '流式输出期间点击停止触发'),
        ],
      ),
      DemoSpec(
        id: 'ai_chat_bubble',
        title: 'AI Chat Bubble',
        subtitle: '用户/助手消息气泡，支持引用来源标签、一键复制、重新生成与赞/踩反馈',
        badge: 'AI Chat',
        category: DemoCategory.ai,
        stageHeight: 440,
        builder: (_, _) => const _ChatBubbleDemo(),
        code: '''AiChatBubble(
  role: AiMessageRole.assistant,
  senderName: 'Assistant',
  modelTag: 'Gemini 4 Pro',
  content: 'Compiled all 9 GLSL fragment shaders cleanly.',
  citations: const [AiCitation(title: 'aurora.frag', index: 1)],
)''',
      ),
      DemoSpec(
        id: 'ai_streaming_text',
        title: 'AI Streaming Text',
        subtitle: '按词逐帧淡入流式输出文本与闪烁光标，支持播放/暂停/重放控制',
        badge: 'Streaming',
        category: DemoCategory.ai,
        stageHeight: 360,
        builder: (_, seed) => SizedBox(
          width: 580,
          child: AiStreamingText(
            key: ValueKey('stream_$seed'),
            text:
                'Fake Bits renders smooth token-by-token streaming responses directly on the GPU canvas with zero layout jitter, respecting reduced motion preferences automatically.',
            showControls: true,
          ),
        ),
        code: '''AiStreamingText(
  text: 'Streaming response token by token...',
  showControls: true,
)''',
      ),
      DemoSpec(
        id: 'ai_thinking_block',
        title: 'AI Thinking Block',
        subtitle: '可折叠深度推理思考链面板（脉冲思考态 / 耗时摘要 / 编号推理步骤）',
        badge: 'Reasoning',
        category: DemoCategory.ai,
        stageHeight: 400,
        builder: (_, _) => const _ThinkingBlockDemo(),
        code: '''AiThinkingBlock(
  isThinking: false,
  durationLabel: '3.2s',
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
        subtitle: 'MCP / Function Calling 执行卡片，展示运行态、耗时与可折叠 JSON 入参/结果',
        badge: 'MCP / Tools',
        category: DemoCategory.ai,
        stageHeight: 420,
        builder: (_, _) => const SizedBox(
          width: 560,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AiToolCallCard(
                toolName: 'search_knowledge_base',
                serverName: 'rooter-mcp',
                status: AiToolCallStatus.success,
                latencyLabel: '142ms',
                initiallyExpanded: true,
                arguments: '{\n  "query": "Impeller GLSL shader uniforms",\n  "limit": 5\n}',
                output: '{\n  "hits": 5,\n  "topMatch": "shaders/aurora.frag"\n}',
              ),
              SizedBox(height: 12),
              AiToolCallCard(
                toolName: 'run_workflow_pipeline',
                serverName: 'local-runner',
                status: AiToolCallStatus.running,
                latencyLabel: 'running',
                arguments: '{\n  "workflowId": "wf_release_web"\n}',
              ),
            ],
          ),
        ),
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
        subtitle: '带语言标头、行号、语法着色、自动换行切换与一键复制反馈的代码块',
        badge: 'Code UI',
        category: DemoCategory.ai,
        stageHeight: 380,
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
        subtitle: '按提供商分组的可搜索模型选择器，带上下文长度与能力标签',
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
        subtitle: '实时语音输入与 AI 播报多柱声波可视化器，点击麦克风切换状态',
        badge: 'Voice UI',
        category: DemoCategory.ai,
        stageHeight: 340,
        builder: (_, _) => const _VoiceWaveformDemo(),
        code: '''AiVoiceWaveform(state: AiVoiceState.listening, onToggleMic: () {})''',
      ),
      DemoSpec(
        id: 'ai_suggestion_chips',
        title: 'AI Suggestion Chips',
        subtitle: '交错淡入的快捷提示词卡片与追问建议胶囊',
        badge: 'Prompt Starters',
        category: DemoCategory.ai,
        stageHeight: 380,
        builder: (context, seed) => SizedBox(
          width: 580,
          child: AiSuggestionChips(
            key: ValueKey('sug_$seed'),
            layout: AiSuggestionLayout.cards,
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
        subtitle: '上下文附件芯片栏与实时 Token 配额进度条（支持移除与追加）',
        badge: 'Context Budget',
        category: DemoCategory.ai,
        stageHeight: 340,
        builder: (_, _) => const _ContextPillBarDemo(),
        code: '''AiContextPillBar(items: items, maxTokens: 128000, onRemove: (i) {})''',
      ),
    ];

class _PromptComposerDemo extends StatefulWidget {
  const _PromptComposerDemo();
  @override
  State<_PromptComposerDemo> createState() => _PromptComposerDemoState();
}

class _PromptComposerDemoState extends State<_PromptComposerDemo> {
  bool _streaming = false;
  String _modelId = 'gemini-4-pro';
  final List<AiComposerAttachment> _files = [
    const AiComposerAttachment(id: '1', name: 'architecture.md', meta: '14 KB'),
    const AiComposerAttachment(id: '2', name: 'aurora.frag', meta: '3.2 KB', icon: Icons.code_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 600,
      child: AiPromptComposer(
        isStreaming: _streaming,
        attachments: _files,
        onRemoveAttachment: (a) => setState(() => _files.removeWhere((f) => f.id == a.id)),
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
            onRegenerate: () => BitsToast.show(context, title: 'Regenerating response...'),
          ),
        ],
      ),
    );
  }
}

class _ThinkingBlockDemo extends StatefulWidget {
  const _ThinkingBlockDemo();
  @override
  State<_ThinkingBlockDemo> createState() => _ThinkingBlockDemoState();
}

class _ThinkingBlockDemoState extends State<_ThinkingBlockDemo> {
  bool _thinking = false;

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
  const _VoiceWaveformDemo();
  @override
  State<_VoiceWaveformDemo> createState() => _VoiceWaveformDemoState();
}

class _VoiceWaveformDemoState extends State<_VoiceWaveformDemo> {
  AiVoiceState _state = AiVoiceState.listening;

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
          '点击麦克风循环切换：Listening → Speaking → Idle',
          style: TextStyle(fontSize: 12.5, color: BitsTheme.of(context).mutedForeground),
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
