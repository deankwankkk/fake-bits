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
      // ── New Spatial & Agentic Flagships ────────────────────────────────────
      DemoSpec(
        id: 'ai_live_orb_hud',
        title: 'AI Live Orb HUD',
        subtitle: '全息空间存在感核心球控制台，支持 5 态神经变形（Idle/Listening/Thinking/Speaking/Vision）、实时字幕与快捷舱',
        badge: 'Multimodal HUD',
        category: DemoCategory.ai,
        stageHeight: 490,
        controls: const [
          DemoControl.select(
            key: 'presenceState',
            label: 'Presence State',
            defaultValue: 'listening',
            options: ['idle', 'listening', 'thinking', 'speaking', 'vision'],
          ),
          DemoControl.slider(
            key: 'orbSize',
            label: 'Orb Size',
            defaultValue: 148,
            min: 110,
            max: 190,
            divisions: 16,
            unit: 'px',
            decimals: 0,
          ),
        ],
        liveBuilder: (_, params, _) {
          final state = switch (params['presenceState'] as String) {
            'idle' => AiOrbPresenceState.idle,
            'thinking' => AiOrbPresenceState.thinking,
            'speaking' => AiOrbPresenceState.speaking,
            'vision' => AiOrbPresenceState.vision,
            _ => AiOrbPresenceState.listening,
          };
          return SizedBox(
            width: 560,
            child: AiLiveOrbHUD(
              state: state,
              orbSize: (params['orbSize'] as double),
              latencyLabel: '138ms',
              modelName: 'Gemini Live · Multimodal',
              subtitle: switch (state) {
                AiOrbPresenceState.vision =>
                  'Scanning Flutter widget tree & shader uniforms on screen...',
                AiOrbPresenceState.thinking =>
                  'Synthesizing 3 layout options with zero RenderFlex overflow...',
                AiOrbPresenceState.speaking =>
                  'Ready — I refactored the prompt composer into a spatial cockpit.',
                AiOrbPresenceState.idle =>
                  'Tap the holographic core or pick a presence mode to begin.',
                AiOrbPresenceState.listening =>
                  'Listening in real time — ask me to inspect code or sketch a UI.',
              },
            ),
          );
        },
        code: '''AiLiveOrbHUD(
  state: AiOrbPresenceState.listening,
  orbSize: 148,
  latencyLabel: '138ms',
  subtitle: 'Listening in real time...',
)''',
        props: const [
          DemoPropDoc('state', 'AiOrbPresenceState', 'listening', '核心球 5 态模式：idle/listening/thinking/speaking/vision'),
          DemoPropDoc('orbSize', 'double', '152', '全息等离子光球直径'),
          DemoPropDoc('subtitle', 'String?', 'null', '底部悬浮毛玻璃实时字幕内容'),
          DemoPropDoc('actions', 'List<AiOrbQuickAction>?', 'default 4', '底部快捷交互胶囊（默认静音/视觉/打断/结束）'),
        ],
      ),
      DemoSpec(
        id: 'ai_agent_orchestrator',
        title: 'AI Agent Orchestrator',
        subtitle: '多 Agent 协作拓扑中控台：主控核心向子 Agent 发射动态贝塞尔能量束，点击节点展开实时日志检查抽屉',
        badge: 'Multi-Agent',
        category: DemoCategory.ai,
        stageHeight: 540,
        builder: (_, _) => const _AgentOrchestratorDemo(),
        code: '''AiAgentOrchestrator(
  coordinatorName: 'Coordinator',
  goal: 'Rebuild AI component architecture & verify release build',
  agents: agents,
)''',
        props: const [
          DemoPropDoc('coordinatorName', 'String', "'Orchestrator'", '中心调度核心标签'),
          DemoPropDoc('goal', 'String', 'required', '顶部任务目标总览文本'),
          DemoPropDoc('agents', 'List<AiAgentNode>', 'required', '子 Agent 节点列表（状态、耗时、Token 与 trace 日志）'),
          DemoPropDoc('onSelectAgent', 'ValueChanged<AiAgentNode>?', 'null', '点击任意子 Agent 节点回调'),
        ],
      ),
      DemoSpec(
        id: 'ai_artifact_canvas',
        title: 'AI Artifact Canvas',
        subtitle: 'Claude Artifacts / v0 风格双栏实时产物工作台，支持 Preview/Code/Split 可拖拽分屏与多版本热切',
        badge: 'Artifacts',
        category: DemoCategory.ai,
        stageHeight: 500,
        controls: const [
          DemoControl.select(
            key: 'viewMode',
            label: 'Workbench Mode',
            defaultValue: 'split',
            options: ['split', 'preview', 'code'],
          ),
        ],
        liveBuilder: (_, params, _) {
          final mode = switch (params['viewMode'] as String) {
            'preview' => AiArtifactViewMode.preview,
            'code' => AiArtifactViewMode.code,
            _ => AiArtifactViewMode.split,
          };
          return SizedBox(
            width: 640,
            child: _ArtifactCanvasDemo(mode: mode),
          );
        },
        code: '''AiArtifactCanvas(
  title: 'Neural Pricing Card',
  language: 'dart',
  initialMode: AiArtifactViewMode.split,
  versions: versions,
)''',
      ),
      DemoSpec(
        id: 'ai_diff_reviewer',
        title: 'AI Diff Reviewer',
        subtitle: 'Cursor 风格 AI 代码 Diff 审阅器，支持 Unified/Split 切换、逐块 Accept/Reject Hunk 与一键全部应用',
        badge: 'Code Agent',
        category: DemoCategory.ai,
        stageHeight: 520,
        controls: const [
          DemoControl.select(
            key: 'diffMode',
            label: 'Diff View',
            defaultValue: 'unified',
            options: ['unified', 'split'],
          ),
        ],
        liveBuilder: (context, params, _) {
          final mode = params['diffMode'] == 'split'
              ? AiDiffViewMode.split
              : AiDiffViewMode.unified;
          return SizedBox(
            width: 620,
            child: AiDiffReviewer(
              filename: 'lib/src/ai/ai_neural_pipeline.dart',
              language: 'dart',
              initialMode: mode,
              onDecisionChanged: (id, d) => BitsToast.show(
                context,
                title: 'Hunk $id → ${d.name}',
              ),
              hunks: const [
                AiDiffHunk(
                  id: 'hunk_1',
                  header: '@@ -18,5 +18,7 @@',
                  summary: 'Eliminate transparent black-lerp hover flash',
                  lines: [
                    AiDiffLine(
                      kind: AiDiffLineKind.context,
                      oldLineNumber: 18,
                      newLineNumber: 18,
                      content: 'final bg = hovered',
                    ),
                    AiDiffLine(
                      kind: AiDiffLineKind.removed,
                      oldLineNumber: 19,
                      content: '    ? theme.surfaceHover : Colors.transparent;',
                    ),
                    AiDiffLine(
                      kind: AiDiffLineKind.added,
                      newLineNumber: 19,
                      content: '    ? theme.surfaceHover',
                    ),
                    AiDiffLine(
                      kind: AiDiffLineKind.added,
                      newLineNumber: 20,
                      content: '    : theme.surfaceHover.withValues(alpha: 0.0);',
                    ),
                  ],
                ),
                AiDiffHunk(
                  id: 'hunk_2',
                  header: '@@ -42,4 +44,6 @@',
                  summary: 'Respect reduced motion for continuous conic border',
                  lines: [
                    AiDiffLine(
                      kind: AiDiffLineKind.context,
                      oldLineNumber: 42,
                      newLineNumber: 44,
                      content: 'if (!disableAnimations) {',
                    ),
                    AiDiffLine(
                      kind: AiDiffLineKind.added,
                      newLineNumber: 45,
                      content: '  _borderCtrl.repeat();',
                    ),
                    AiDiffLine(
                      kind: AiDiffLineKind.added,
                      newLineNumber: 46,
                      content: '}',
                    ),
                  ],
                ),
              ],
            ),
          );
        },
        code: '''AiDiffReviewer(
  filename: 'lib/src/ai/ai_neural_pipeline.dart',
  initialMode: AiDiffViewMode.unified,
  hunks: hunks,
)''',
      ),
      DemoSpec(
        id: 'ai_approval_gate',
        title: 'AI Approval Gate',
        subtitle: 'Human-in-the-Loop 高危操作审批闸门：风险雷达评级、终端命令检视、影响范围清单与审计状态转换',
        badge: 'HITL Safety',
        category: DemoCategory.ai,
        stageHeight: 490,
        controls: const [
          DemoControl.select(
            key: 'riskLevel',
            label: 'Risk Level',
            defaultValue: 'high',
            options: ['low', 'medium', 'high', 'critical'],
          ),
        ],
        liveBuilder: (_, params, _) {
          final risk = switch (params['riskLevel'] as String) {
            'low' => AiRiskLevel.low,
            'medium' => AiRiskLevel.medium,
            'critical' => AiRiskLevel.critical,
            _ => AiRiskLevel.high,
          };
          return SizedBox(
            width: 580,
            child: AiApprovalGate(
              key: ValueKey('gate_${risk.name}'),
              agentName: 'Release Agent · v2',
              actionTitle: 'Deploy production bundle & prune old build cache',
              command:
                  'flutter build web --release --wasm && gh workflow run deploy-web.yml',
              targetPath: 'github.com/deankwankkk/fake-bits (master)',
              riskLevel: risk,
              impacts: const [
                AiApprovalImpactItem(
                  label: 'Public GitHub Pages',
                  detail: 'Updates live documentation deployment on master',
                ),
                AiApprovalImpactItem(
                  label: 'Prune build cache',
                  detail: 'Removes stale .dart_tool/build artifacts before compiling',
                  isDestructive: true,
                ),
                AiApprovalImpactItem(
                  label: 'Zero secret exposure',
                  detail: 'Uses ephemeral OIDC workflow token only',
                ),
              ],
            ),
          );
        },
        code: '''AiApprovalGate(
  agentName: 'Release Agent',
  actionTitle: 'Deploy production bundle',
  command: 'flutter build web --release',
  riskLevel: AiRiskLevel.high,
  impacts: impacts,
)''',
      ),
      DemoSpec(
        id: 'ai_research_citation_panel',
        title: 'AI Research Citation Panel',
        subtitle: 'Perplexity 深度研究溯源矩阵：动画检索漏斗指标、双向联动论点-来源高亮与圆形相关度评分环',
        badge: 'Deep Research',
        category: DemoCategory.ai,
        stageHeight: 540,
        builder: (context, _) => SizedBox(
          width: 620,
          child: AiResearchCitationPanel(
            query: 'Impeller GLSL shader portability across Metal, Vulkan & WebGL',
            sourcesScanned: 48,
            onSourceTap: (s) => BitsToast.show(
              context,
              title: '[${s.index}] ${s.domain}',
              description: s.title,
            ),
            claims: const [
              AiGroundedClaim(
                claim:
                    'Flutter FragmentProgram compiles standard GLSL 460 es shaders to SPIR-V & MSL ahead of time.',
                sourceIndices: [1, 2],
                confidence: 0.97,
              ),
              AiGroundedClaim(
                claim:
                    'Avoiding dart:io guarantees single-codebase execution on Flutter Web and WASM.',
                sourceIndices: [2, 3],
                confidence: 0.95,
              ),
            ],
            sources: const [
              AiResearchSource(
                index: 1,
                title: 'Writing and using fragment shaders in Flutter',
                domain: 'docs.flutter.dev',
                snippet:
                    'Shaders are compiled into Impeller IPLR bundles at build time for zero runtime stutter.',
                relevance: 0.98,
                tag: 'Official',
              ),
              AiResearchSource(
                index: 2,
                title: 'Impeller Rendering Architecture & WebGPU Roadmap',
                domain: 'github.com/flutter',
                snippet:
                    'Unified uniform layout ensures consistent rendering across Metal, Vulkan, and CanvasKit.',
                relevance: 0.94,
                tag: 'Architecture',
              ),
              AiResearchSource(
                index: 3,
                title: 'WASM Compatibility Checklist for Dart Packages',
                domain: 'dart.dev',
                snippet:
                    'Packages avoiding dart:io and dart:html compile cleanly to WebAssembly GC targets.',
                relevance: 0.91,
                tag: 'WASM',
              ),
            ],
          ),
        ),
        code: '''AiResearchCitationPanel(
  query: 'Impeller GLSL shader portability',
  sourcesScanned: 48,
  sources: sources,
  claims: claims,
)''',
      ),
      DemoSpec(
        id: 'ai_memory_vault',
        title: 'AI Memory Vault',
        subtitle: 'AI 长期记忆与人设知识胶囊库：按 Global/Workspace/Session 过滤、置信度进度条、钉选遗忘与实时注入',
        badge: 'Memory',
        category: DemoCategory.ai,
        stageHeight: 500,
        builder: (_, _) => const _MemoryVaultDemo(),
        code: '''AiMemoryVault(
  title: 'Neural Memory Vault',
  entries: entries,
  onAddMemory: (fact) {},
)''',
      ),
      DemoSpec(
        id: 'ai_prompt_template_lab',
        title: 'AI Prompt Template Lab',
        subtitle: '可交互 {{variable}} 行内胶囊提示词实验室：正文中直接点选变参、预设热切、完成度环与实时 Token 编译',
        badge: 'Prompt Lab',
        category: DemoCategory.ai,
        stageHeight: 490,
        builder: (context, _) => SizedBox(
          width: 600,
          child: AiPromptTemplateLab(
            title: 'Prompt Variable Lab',
            template:
                'Act as a {{role}} and redesign {{component}} with {{aesthetic}} structure, targeting {{platform}} at 120Hz.',
            variables: const [
              AiPromptVariable(
                key: 'role',
                label: 'Persona Role',
                value: 'Principal Flutter Architect',
                presets: [
                  'Principal Flutter Architect',
                  'Motion Design Director',
                  'GPU Shader Engineer',
                ],
              ),
              AiPromptVariable(
                key: 'component',
                label: 'Target Component',
                value: 'AI Spatial Cockpit',
                presets: [
                  'AI Spatial Cockpit',
                  'Multi-Agent Topology',
                  'Live Voice Orb HUD',
                ],
              ),
              AiPromptVariable(
                key: 'aesthetic',
                label: 'Visual System',
                value: 'Neural Prism',
                presets: [
                  'Neural Prism',
                  'Obsidian Glass',
                  'Editorial Precision',
                ],
              ),
              AiPromptVariable(
                key: 'platform',
                label: 'Target Runtime',
                value: 'Web WASM & macOS',
                presets: [
                  'Web WASM & macOS',
                  'iOS Metal Impeller',
                  'Cross-Platform 60/120fps',
                ],
              ),
            ],
            onRunPrompt: (compiled) => BitsToast.show(
              context,
              title: 'Compiled Prompt Dispatched',
              description: compiled,
            ),
          ),
        ),
        code: '''AiPromptTemplateLab(
  template: 'Act as a {{role}} and redesign {{component}}...',
  variables: variables,
  onRunPrompt: (compiled) {},
)''',
      ),
      DemoSpec(
        id: 'ai_micro_kit',
        title: 'AI Micro-HUD Kit',
        subtitle: '4 大高频 AI 微功能套件：划词悬浮改写工具条、推理速率/TTFT 遥测条、事实置信度徽章与斜杠命令浮层',
        badge: 'Micro Features',
        category: DemoCategory.ai,
        stageHeight: 540,
        controls: const [
          DemoControl.slider(
            key: 'confidence',
            label: 'Confidence Score',
            defaultValue: 0.94,
            min: 0.35,
            max: 1.0,
            divisions: 13,
            decimals: 2,
          ),
          DemoControl.toggle(
            key: 'streaming',
            label: 'Live Telemetry',
            defaultValue: true,
          ),
        ],
        liveBuilder: (context, params, _) => SizedBox(
          width: 600,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  AiTokenSpeedMeter(
                    tokensPerSecond: 112.4,
                    ttftMs: 184,
                    contextUsed: 24800,
                    contextLimit: 128000,
                    streaming: params['streaming'] as bool,
                  ),
                  AiConfidencePill(
                    score: params['confidence'] as double,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              AiQuickRewriteBar(
                onApply: (rewritten) => BitsToast.show(
                  context,
                  title: 'Applied AI Rewrite',
                  description: rewritten,
                ),
              ),
              const SizedBox(height: 14),
              AiSlashCommandPalette(
                maxHeight: 205,
                onSelect: (cmd) => BitsToast.show(
                  context,
                  title: '${cmd.command} · ${cmd.title}',
                  description: cmd.description,
                ),
              ),
            ],
          ),
        ),
        code: '''Column(
  children: [
    AiTokenSpeedMeter(tokensPerSecond: 112.4, ttftMs: 184),
    AiConfidencePill(score: 0.94),
    AiQuickRewriteBar(onApply: (text) {}),
    AiSlashCommandPalette(onSelect: (cmd) {}),
  ],
)''',
      ),

      // ── Structurally Re-Architected Core AI Suite ──────────────────────────
      DemoSpec(
        id: 'ai_prompt_composer',
        title: 'AI Prompt Composer',
        subtitle: '双层空间指令台：顶部实时 Token 遥测光带、内置 / 斜杠命令浮层 HUD、全息流光边框与分栏能力舱',
        badge: 'AI Core',
        category: DemoCategory.ai,
        stageHeight: 460,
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
          DemoPropDoc('slashCommands', 'List<AiComposerSlashCommand>?', 'default 5', '自定义 / 斜杠命令浮层条目'),
          DemoPropDoc('showTelemetryRibbon', 'bool', 'true', '显示顶部实时状态与估算 Token 遥测光带'),
          DemoPropDoc('onSend', 'ValueChanged<String>?', 'null', '按下 Enter 或点击发送触发'),
        ],
      ),
      DemoSpec(
        id: 'ai_chat_bubble',
        title: 'AI Chat Bubble',
        subtitle: '空间神经线程卡片：左侧全息光脊时间轴、顶部耗时/Token 元信息 HUD、点击展开内联引用溯源抽屉',
        badge: 'AI Chat',
        category: DemoCategory.ai,
        stageHeight: 490,
        builder: (_, _) => const _ChatBubbleDemo(),
        code: '''AiChatBubble(
  role: AiMessageRole.assistant,
  senderName: 'Fake Bits AI',
  modelTag: 'Gemini 4 Pro',
  latencyLabel: '1.2s',
  tokenLabel: '312 tok',
  content: 'Compiled all 9 GLSL fragment shaders cleanly.',
  citations: const [AiCitation(title: 'aurora.frag', index: 1, snippet: '...')],
)''',
      ),
      DemoSpec(
        id: 'ai_thinking_block',
        title: 'AI Thinking Block',
        subtitle: '双视图深度推理 HUD：阶段进度光带（Analyzing/Synthesizing/Verifying）与 Timeline / Neural Map 思维拓扑切换',
        badge: 'Reasoning',
        category: DemoCategory.ai,
        stageHeight: 470,
        controls: const [
          DemoControl.toggle(
            key: 'isThinking',
            label: 'Active Thinking',
            defaultValue: true,
          ),
          DemoControl.select(
            key: 'viewMode',
            label: 'Reasoning View',
            defaultValue: 'neuralMap',
            options: ['neuralMap', 'timeline'],
          ),
        ],
        liveBuilder: (_, params, _) => _ThinkingBlockDemo(
          externalThinking: params['isThinking'] as bool,
          externalViewMode: params['viewMode'] == 'timeline'
              ? AiThinkingViewMode.timeline
              : AiThinkingViewMode.neuralMap,
        ),
        code: '''AiThinkingBlock(
  isThinking: true,
  initialViewMode: AiThinkingViewMode.neuralMap,
  durationLabel: '3.4s',
  initiallyExpanded: true,
  steps: steps,
)''',
      ),
      DemoSpec(
        id: 'ai_voice_waveform',
        title: 'AI Voice Waveform',
        subtitle: '对称空间声学控制台：中央全息光球与声呐波纹、双翼镜像霓虹频谱、谐波丝带及实时 dB/转写遥测条',
        badge: 'Voice UI',
        category: DemoCategory.ai,
        stageHeight: 420,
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
  transcript: 'Draft a neural agent topology with live Bezier beams...',
  onToggleMic: (_) {},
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

// ── Interactive Stateful Demos ───────────────────────────────────────────────

class _AgentOrchestratorDemo extends StatelessWidget {
  const _AgentOrchestratorDemo();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 640,
      child: AiAgentOrchestrator(
        coordinatorName: 'Swarm Core',
        goal: 'Architect Neural AI Suite & ship verified Flutter Web WASM build',
        agents: const [
          AiAgentNode(
            id: 'planner',
            name: 'Planner',
            role: 'System Architect',
            status: AiAgentNodeStatus.completed,
            currentTask: 'Decomposed 9 spatial AI specs & API contracts',
            tokensUsed: 4210,
            latencyMs: 680,
            icon: Icons.hub_outlined,
            logs: [
              '[00.12s] Mapped 10 legacy widgets + 9 new agentic specs',
              '[00.48s] Verified 100% constructor backwards compatibility',
              '[00.68s] Dispatched parallel workstreams to 4 specialists',
            ],
          ),
          AiAgentNode(
            id: 'coder',
            name: 'Coder',
            role: 'Flutter & Shader Dev',
            status: AiAgentNodeStatus.executing,
            currentTask: 'Painting harmonic metaball orb & Bezier beams',
            tokensUsed: 12840,
            latencyMs: 1420,
            icon: Icons.code_rounded,
            logs: [
              '[01.02s] Generated CustomPainter neural orbit & scanline layers',
              '[01.35s] Eliminated transparent color lerps across 19 files',
              '[01.42s] Streaming live preview bindings...',
            ],
          ),
          AiAgentNode(
            id: 'researcher',
            name: 'Researcher',
            role: 'Grounding Verifier',
            status: AiAgentNodeStatus.thinking,
            currentTask: 'Cross-checking Impeller & WASM constraints',
            tokensUsed: 3890,
            latencyMs: 540,
            icon: Icons.travel_explore_rounded,
            logs: [
              '[00.30s] Audited dart:io & dart:html imports (0 found)',
              '[00.54s] Validating Flutter 3.32–3.47 API compatibility...',
            ],
          ),
          AiAgentNode(
            id: 'reviewer',
            name: 'Verifier',
            role: 'QA & Overflow Guard',
            status: AiAgentNodeStatus.handoff,
            currentTask: 'Running widget test matrix & narrow-width sweep',
            tokensUsed: 2950,
            latencyMs: 410,
            icon: Icons.verified_user_outlined,
            logs: [
              '[00.19s] Received handoff payload from Coder',
              '[00.41s] Checking Ahem font flex constraints across all 19 cards',
            ],
          ),
        ],
      ),
    );
  }
}

class _ArtifactCanvasDemo extends StatelessWidget {
  const _ArtifactCanvasDemo({required this.mode});
  final AiArtifactViewMode mode;

  @override
  Widget build(BuildContext context) {
    return AiArtifactCanvas(
      key: ValueKey('artifact_${mode.name}'),
      title: 'Neural Telemetry Card',
      language: 'dart',
      initialMode: mode,
      height: 410,
      versions: [
        AiArtifactVersion(
          versionLabel: 'v1',
          summary: 'Initial static metric card layout',
          timestamp: '2m ago',
          code: '''Container(
  padding: EdgeInsets.all(16),
  decoration: BoxDecoration(
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: Colors.white24),
  ),
  child: Column(
    children: [
      Text('GPU Frame Budget'),
      Text('8.3 ms · 120 Hz'),
    ],
  ),
)''',
          previewBuilder: (ctx) {
            final t = BitsTheme.of(ctx);
            return Container(
              width: 240,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: t.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: t.border),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('GPU Frame Budget',
                      style: TextStyle(fontSize: 12, color: t.mutedForeground)),
                  const SizedBox(height: 6),
                  Text('8.3 ms · 120 Hz',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: t.foreground,
                      )),
                ],
              ),
            );
          },
        ),
        AiArtifactVersion(
          versionLabel: 'v2',
          summary: 'Added live AiPrismOrb + neural token throughput meter',
          timestamp: 'Just now',
          code: '''Container(
  padding: EdgeInsets.all(18),
  decoration: BoxDecoration(
    borderRadius: BorderRadius.circular(16),
    gradient: LinearGradient(colors: [ai.cyan, ai.violet]),
  ),
  child: Column(
    children: [
      AiPrismOrb(size: 36, active: true),
      Text('Neural Engine Online'),
      AiTokenSpeedMeter(tokensPerSecond: 128.6, ttftMs: 142),
    ],
  ),
)''',
          previewBuilder: (ctx) {
            final t = BitsTheme.of(ctx);
            final ai = AiNeuralColors.of(t);
            return Container(
              width: 260,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: t.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: ai.cyan.withValues(alpha: 0.45)),
                boxShadow: [
                  BoxShadow(
                    color: ai.cyan.withValues(alpha: 0.16),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AiPrismOrb(size: 40, active: true),
                  const SizedBox(height: 10),
                  Text(
                    'Neural Engine Online',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: t.foreground,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '9 GLSL Shaders · 120Hz Impeller',
                    style: TextStyle(fontSize: 11.5, color: t.mutedForeground),
                  ),
                  const SizedBox(height: 12),
                  const AiTokenSpeedMeter(
                    tokensPerSecond: 128.6,
                    ttftMs: 142,
                    compact: true,
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _MemoryVaultDemo extends StatefulWidget {
  const _MemoryVaultDemo();
  @override
  State<_MemoryVaultDemo> createState() => _MemoryVaultDemoState();
}

class _MemoryVaultDemoState extends State<_MemoryVaultDemo> {
  final List<AiMemoryEntry> _entries = [
    const AiMemoryEntry(
      id: 'm1',
      title: 'Zero Third-Party Policy',
      content: 'Keep Fake Bits 100% pure Flutter with zero external pub packages.',
      scope: AiMemoryScope.global,
      confidence: 0.99,
      pinned: true,
      updatedLabel: 'Pinned',
      tags: ['architecture', 'core'],
    ),
    const AiMemoryEntry(
      id: 'm2',
      title: 'Hover Transition Guard',
      content: 'Never lerp Colors.transparent inside AnimatedContainer; use target.withValues(alpha: 0).',
      scope: AiMemoryScope.workspace,
      confidence: 0.96,
      updatedLabel: '12m ago',
      tags: ['rendering', 'qa'],
    ),
    const AiMemoryEntry(
      id: 'm3',
      title: 'Current Design Direction',
      content: 'Prioritize unconventional spatial AI structures over generic chat cards.',
      scope: AiMemoryScope.session,
      confidence: 0.93,
      updatedLabel: 'Just now',
      tags: ['ai-ui'],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 600,
      child: AiMemoryVault(
        entries: _entries,
        onTogglePin: (entry) => setState(() {
          final idx = _entries.indexWhere((e) => e.id == entry.id);
          if (idx >= 0) {
            _entries[idx] = entry.copyWith(pinned: !entry.pinned);
          }
        }),
        onDelete: (entry) => setState(() {
          _entries.removeWhere((e) => e.id == entry.id);
        }),
        onAddMemory: (text) => setState(() {
          _entries.insert(
            0,
            AiMemoryEntry(
              id: 'm_${DateTime.now().microsecondsSinceEpoch}',
              title: 'Injected Note',
              content: text,
              scope: AiMemoryScope.session,
              confidence: 0.95,
              tags: const ['custom'],
            ),
          );
        }),
      ),
    );
  }
}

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
            latencyLabel: '1.1s',
            tokenLabel: '284 tok',
            timestamp: '22:36',
            content:
                'Yes — all 9 fragment shaders compile cleanly via Impeller to Metal, Vulkan, and WebGL/WASM with zero dart:io dependencies. Tap any citation badge below to inspect the source inline.',
            citations: const [
              AiCitation(
                title: 'aurora.frag',
                index: 1,
                source: 'shaders/aurora.frag',
                snippet: '2D Simplex Noise GPU aurora curtain with 3 independent color stops and mouse drift.',
              ),
              AiCitation(
                title: 'holo_foil.frag',
                index: 2,
                source: 'shaders/holo_foil.frag',
                snippet: 'Diffraction grating foil shader compiled ahead of time via Flutter FragmentProgram.',
              ),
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
  const _ThinkingBlockDemo({
    this.externalThinking = true,
    this.externalViewMode = AiThinkingViewMode.neuralMap,
  });
  final bool externalThinking;
  final AiThinkingViewMode externalViewMode;

  @override
  State<_ThinkingBlockDemo> createState() => _ThinkingBlockDemoState();
}

class _ThinkingBlockDemoState extends State<_ThinkingBlockDemo> {
  late bool _thinking = widget.externalThinking;
  late AiThinkingViewMode _viewMode = widget.externalViewMode;

  @override
  void didUpdateWidget(covariant _ThinkingBlockDemo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.externalThinking != widget.externalThinking) {
      _thinking = widget.externalThinking;
    }
    if (oldWidget.externalViewMode != widget.externalViewMode) {
      _viewMode = widget.externalViewMode;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 580,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AiThinkingBlock(
            isThinking: _thinking,
            viewMode: _viewMode,
            onViewModeChanged: (m) => setState(() => _viewMode = m),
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
    return SizedBox(
      width: 560,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AiVoiceWaveform(
            state: _state,
            transcript: switch (_state) {
              AiVoiceState.listening =>
                '“Architect a multi-agent orchestrator with live Bezier energy beams...”',
              AiVoiceState.speaking =>
                '“Done — I wired all 19 AI components with live Customize controls.”',
              AiVoiceState.idle =>
                'Tap the central holographic orb to begin voice capture',
            },
            onToggleMic: (_) => setState(() {
              _state = switch (_state) {
                AiVoiceState.idle => AiVoiceState.listening,
                AiVoiceState.listening => AiVoiceState.speaking,
                AiVoiceState.speaking => AiVoiceState.idle,
              };
            }),
          ),
          const SizedBox(height: 12),
          Text(
            '点击中央全息光球循环切换：Listening → Speaking → Idle',
            style: TextStyle(
                fontSize: 12.5, color: BitsTheme.of(context).mutedForeground),
          ),
        ],
      ),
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
    const AiContextItem(
        id: '1',
        label: 'bits_theme.dart',
        type: AiContextItemType.code,
        tokens: 4200),
    const AiContextItem(
        id: '2',
        label: 'Design Spec v3',
        type: AiContextItemType.document,
        tokens: 6800),
    const AiContextItem(
        id: '3',
        label: 'metrics_2026',
        type: AiContextItemType.table,
        tokens: 3100),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 580,
      child: AiContextPillBar(
        items: _items,
        maxTokens: 64000,
        onRemove: (item) =>
            setState(() => _items.removeWhere((e) => e.id == item.id)),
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
