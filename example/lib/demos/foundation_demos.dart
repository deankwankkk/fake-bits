import 'package:flutter/material.dart';
import 'package:fake_bits/fake_bits.dart';

import 'demo_entry.dart';

List<DemoSpec> buildFoundationDemos() => [
      DemoSpec(
        id: 'bits_button',
        title: 'Button & IconButton',
        subtitle: '6 种语义变体（含 Glow 发光按钮）、3 种尺寸、加载态与图标按钮',
        badge: 'Foundation',
        category: DemoCategory.foundation,
        builder: (context, _) => const _ButtonDemo(),
        code: '''BitsButton(
  label: 'Deploy Release',
  icon: Icons.rocket_launch_rounded,
  variant: BitsButtonVariant.glow,
  onPressed: () {},
)''',
      ),
      DemoSpec(
        id: 'bits_input',
        title: 'Input & TextArea',
        subtitle: '带聚焦高亮光环、密码切换、清空按钮、错误提示与字数统计的输入框',
        badge: 'Foundation',
        category: DemoCategory.foundation,
        builder: (context, _) => const _InputDemo(),
        code: '''BitsInput(
  label: 'API Endpoint',
  hintText: 'https://api.example.com/v1',
  prefixIcon: Icons.link_rounded,
  clearable: true,
)''',
      ),
      DemoSpec(
        id: 'bits_selection',
        title: 'Checkbox, Switch & Radio',
        subtitle: '自定义路径勾画复选框、按压拉伸开关与卡片式单选组',
        badge: 'Foundation',
        category: DemoCategory.foundation,
        builder: (context, _) => const _SelectionDemo(),
        code: '''BitsSwitch(
  value: enabled,
  label: 'GPU Hardware Acceleration',
  onChanged: (v) => setState(() => enabled = v),
)''',
      ),
      DemoSpec(
        id: 'bits_slider',
        title: 'Slider & Elastic Slider',
        subtitle: '现代提示气泡滑块 + React Bits 弹性橡皮筋过拉回弹滑块',
        badge: 'Foundation · Spring',
        category: DemoCategory.foundation,
        builder: (context, _) => const _SliderDemo(),
        code: '''ElasticSlider(
  value: volume,
  leadingIcon: Icons.volume_down_rounded,
  trailingIcon: Icons.volume_up_rounded,
  onChanged: (v) => setState(() => volume = v),
)''',
      ),
      DemoSpec(
        id: 'bits_select',
        title: 'Select Dropdown',
        subtitle: '支持搜索过滤、键盘 Esc 关闭、平滑弹出动画的浮层选择器',
        badge: 'Foundation',
        category: DemoCategory.foundation,
        builder: (context, _) => const _SelectDemo(),
        code: '''BitsSelect<String>(
  label: 'AI Model',
  searchable: true,
  value: selected,
  options: const [
    BitsSelectOption(value: 'gemini', label: 'Gemini 4 Pro'),
    BitsSelectOption(value: 'claude', label: 'Claude Opus'),
  ],
  onChanged: (v) => setState(() => selected = v),
)''',
      ),
      DemoSpec(
        id: 'bits_badge_avatar',
        title: 'Badge & Avatar Group',
        subtitle: '多变体语义徽章（带圆点与关闭）及带在线状态点的重叠头像组',
        badge: 'Foundation',
        category: DemoCategory.foundation,
        builder: (context, _) => const _BadgeAvatarDemo(),
        code: '''BitsAvatarGroup(
  avatars: const [
    BitsAvatar(initials: 'DK', status: BitsAvatarStatus.online),
    BitsAvatar(initials: 'AL', status: BitsAvatarStatus.busy),
  ],
)''',
      ),
      DemoSpec(
        id: 'bits_card_alert',
        title: 'Card, Alert & Divider',
        subtitle: 'shadcn 风格信息卡片、四态语义通知横幅与居中文字分割线',
        badge: 'Foundation',
        category: DemoCategory.foundation,
        builder: (context, _) => const _CardAlertDemo(),
        code: '''BitsAlert(
  variant: BitsAlertVariant.success,
  title: 'Shaders Compiled',
  description: 'All 9 GLSL shaders built cleanly on Impeller.',
)''',
      ),
      DemoSpec(
        id: 'bits_progress_skeleton',
        title: 'Progress & Skeleton',
        subtitle: '线性与环形进度指示器 + 连续微光扫描骨架屏占位组件',
        badge: 'Foundation',
        category: DemoCategory.foundation,
        builder: (context, _) => const _ProgressSkeletonDemo(),
        code: '''BitsProgress(value: 0.72, showLabel: true)
BitsSkeleton(width: 240, height: 16)''',
      ),
    ];

class _ButtonDemo extends StatefulWidget {
  const _ButtonDemo();
  @override
  State<_ButtonDemo> createState() => _ButtonDemoState();
}

class _ButtonDemoState extends State<_ButtonDemo> {
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 640,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              BitsButton(label: 'Primary', onPressed: () {}),
              BitsButton(
                label: 'Glow CTA',
                leadingIcon: Icons.auto_awesome,
                variant: BitsButtonVariant.glow,
                onPressed: () {},
              ),
              BitsButton(
                label: 'Secondary',
                variant: BitsButtonVariant.secondary,
                onPressed: () {},
              ),
              BitsButton(
                label: 'Outline',
                variant: BitsButtonVariant.outline,
                onPressed: () {},
              ),
              BitsButton(
                label: 'Ghost',
                variant: BitsButtonVariant.ghost,
                onPressed: () {},
              ),
              BitsButton(
                label: 'Destructive',
                leadingIcon: Icons.delete_outline,
                variant: BitsButtonVariant.destructive,
                onPressed: () {},
              ),
            ],
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.center,
            children: [
              BitsButton(
                label: 'Small',
                size: BitsButtonSize.sm,
                variant: BitsButtonVariant.outline,
                onPressed: () {},
              ),
              BitsButton(
                label: _loading ? 'Building...' : 'Click to Toggle Loading',
                loading: _loading,
                onPressed: () => setState(() => _loading = !_loading),
              ),
              BitsButton(
                label: 'Large',
                size: BitsButtonSize.lg,
                variant: BitsButtonVariant.secondary,
                onPressed: () {},
              ),
              BitsIconButton(
                icon: Icons.favorite_border_rounded,
                variant: BitsButtonVariant.outline,
                onPressed: () {},
              ),
              BitsIconButton(
                icon: Icons.bolt_rounded,
                variant: BitsButtonVariant.glow,
                onPressed: () {},
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InputDemo extends StatefulWidget {
  const _InputDemo();
  @override
  State<_InputDemo> createState() => _InputDemoState();
}

class _InputDemoState extends State<_InputDemo> {
  final _c1 = TextEditingController(text: 'https://api.fakebits.dev');
  final _c2 = TextEditingController(text: 'sk-live-94a2f8b0');
  double _replicas = 4;

  @override
  void dispose() {
    _c1.dispose();
    _c2.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 440,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BitsInput(
            controller: _c1,
            label: 'Workspace Endpoint',
            hint: 'https://...',
            prefixIcon: Icons.link_rounded,
            clearable: true,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: BitsInput(
                  controller: _c2,
                  label: 'API Secret Key',
                  prefixIcon: Icons.key_rounded,
                  obscureText: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: BitsNumberInput(
                  label: 'Replicas (↑/↓)',
                  value: _replicas,
                  min: 1,
                  max: 32,
                  suffix: 'pods',
                  onChanged: (v) => setState(() => _replicas = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const BitsTextArea(
            label: 'System Prompt',
            hint: 'Describe your agent instructions...',
            maxLength: 240,
            showCounter: true,
          ),
        ],
      ),
    );
  }
}

class _SelectionDemo extends StatefulWidget {
  const _SelectionDemo();
  @override
  State<_SelectionDemo> createState() => _SelectionDemoState();
}

class _SelectionDemoState extends State<_SelectionDemo> {
  bool _checked = true;
  bool _indeterminate = false;
  bool _switched = true;
  String _plan = 'pro';

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 460,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BitsCheckbox(
            value: _indeterminate ? null : _checked,
            tristate: true,
            label: 'Enable Impeller GLSL Shaders',
            description: 'Compile custom fragment shaders into native Metal / Vulkan pipelines.',
            onChanged: (v) => setState(() {
              if (v == null) {
                _indeterminate = true;
              } else {
                _indeterminate = false;
                _checked = v;
              }
            }),
          ),
          const SizedBox(height: 18),
          BitsSwitch(
            value: _switched,
            label: 'Zero-Idle Ticker Optimization',
            description: 'Automatically sleep animation tickers when components settle.',
            onChanged: (v) => setState(() => _switched = v),
          ),
          const SizedBox(height: 22),
          BitsRadioGroup<String>(
            value: _plan,
            cardStyle: true,
            options: const [
              BitsRadioOption(
                value: 'starter',
                label: 'Starter Kit',
                description: '30 Foundation UI widgets + Dark/Light tokens',
              ),
              BitsRadioOption(
                value: 'pro',
                label: 'Full Fake Bits',
                description: '95+ Foundation, Motion, Cursors & 9 GLSL Shaders',
              ),
            ],
            onChanged: (v) => setState(() => _plan = v),
          ),
        ],
      ),
    );
  }
}

class _SliderDemo extends StatefulWidget {
  const _SliderDemo();
  @override
  State<_SliderDemo> createState() => _SliderDemoState();
}

class _SliderDemoState extends State<_SliderDemo> {
  double _basic = 0.65;
  double _elastic = 0.5;
  RangeValues _range = const RangeValues(20, 75);

  @override
  Widget build(BuildContext context) {
    final t = BitsTheme.of(context);
    return SizedBox(
      width: 440,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Standard BitsSlider', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: t.foreground)),
          const SizedBox(height: 10),
          BitsSlider(
            value: _basic,
            onChanged: (v) => setState(() => _basic = v),
          ),
          const SizedBox(height: 28),
          Text('BitsRangeSlider（双滑块区间选择）', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: t.foreground)),
          const SizedBox(height: 8),
          BitsRangeSlider(
            values: _range,
            min: 0,
            max: 100,
            labelBuilder: (v) => '${v.round()}%',
            onChanged: (v) => setState(() => _range = v),
          ),
          const SizedBox(height: 26),
          Text('ElasticSlider（拖过左右两端感受橡皮筋弹性拉伸）', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: t.foreground)),
          const SizedBox(height: 12),
          ElasticSlider(
            value: _elastic,
            leadingIcon: Icons.volume_down_rounded,
            trailingIcon: Icons.volume_up_rounded,
            onChanged: (v) => setState(() => _elastic = v),
          ),
        ],
      ),
    );
  }
}

class _SelectDemo extends StatefulWidget {
  const _SelectDemo();
  @override
  State<_SelectDemo> createState() => _SelectDemoState();
}

class _SelectDemoState extends State<_SelectDemo> {
  String? _model = 'gemini-4';
  Set<String> _tags = {'shaders', 'motion'};

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 380,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BitsSelect<String>(
            label: 'Single Select（可搜索 + 一键清空）',
            placeholder: 'Choose a model...',
            searchable: true,
            clearable: true,
            value: _model,
            onCleared: () => setState(() => _model = null),
            options: const [
              BitsSelectOption(value: 'gemini-4', label: 'Gemini 4 Pro', icon: Icons.auto_awesome),
              BitsSelectOption(value: 'claude-4', label: 'Claude 4 Sonnet', icon: Icons.psychology_outlined),
              BitsSelectOption(value: 'gpt-5', label: 'GPT-5 Codex', icon: Icons.code_rounded),
              BitsSelectOption(value: 'local-qwen', label: 'Local Qwen 32B', icon: Icons.memory_rounded),
            ],
            onChanged: (v) => setState(() => _model = v),
          ),
          const SizedBox(height: 20),
          BitsMultiSelect<String>(
            label: 'Multi Select（可搜索 + 标签芯片 + 全选/清空）',
            selectedValues: _tags,
            options: const [
              BitsSelectOption(value: 'shaders', label: 'GLSL Shaders', icon: Icons.layers_outlined),
              BitsSelectOption(value: 'motion', label: 'Spring Motion', icon: Icons.waves_rounded),
              BitsSelectOption(value: 'cursors', label: 'Custom Cursors', icon: Icons.mouse_outlined),
              BitsSelectOption(value: 'foundation', label: 'Foundation UI', icon: Icons.widgets_outlined),
              BitsSelectOption(value: 'a11y', label: 'Keyboard Nav', icon: Icons.keyboard_outlined),
            ],
            onChanged: (next) => setState(() => _tags = next),
          ),
        ],
      ),
    );
  }
}

class _BadgeAvatarDemo extends StatelessWidget {
  const _BadgeAvatarDemo();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            BitsBadge(label: 'v0.2.0', variant: BitsBadgeVariant.solid),
            BitsBadge(label: 'Impeller GPU', variant: BitsBadgeVariant.soft, showDot: true),
            BitsBadge(label: 'Production', variant: BitsBadgeVariant.success, showDot: true),
            BitsBadge(label: 'Beta', variant: BitsBadgeVariant.warning),
            BitsBadge(label: 'Deprecated', variant: BitsBadgeVariant.destructive),
            BitsBadge(label: 'Outline', variant: BitsBadgeVariant.outline, icon: Icons.bolt),
          ],
        ),
        const SizedBox(height: 28),
        const BitsAvatarGroup(
          maxVisible: 4,
          avatars: [
            BitsAvatar(initials: 'DK', status: BitsAvatarStatus.online, backgroundColor: Color(0xFF27272A)),
            BitsAvatar(initials: 'AL', status: BitsAvatarStatus.busy, backgroundColor: Color(0xFF334155)),
            BitsAvatar(initials: 'MZ', status: BitsAvatarStatus.away, backgroundColor: Color(0xFF3F3F46)),
            BitsAvatar(initials: 'RY', backgroundColor: Color(0xFF57534E)),
            BitsAvatar(initials: 'JX', backgroundColor: Color(0xFF475569)),
            BitsAvatar(initials: 'KL', backgroundColor: Color(0xFF1F2937)),
          ],
        ),
      ],
    );
  }
}

class _CardAlertDemo extends StatelessWidget {
  const _CardAlertDemo();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 520,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BitsCard(
            title: 'Fake Bits Design System',
            subtitle: 'Unified dark & light tokens across 95+ native widgets',
            footer: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                BitsButton(
                  label: 'Docs',
                  size: BitsButtonSize.sm,
                  variant: BitsButtonVariant.ghost,
                  onPressed: () {},
                ),
                const SizedBox(width: 8),
                BitsButton(
                  label: 'Install',
                  size: BitsButtonSize.sm,
                  onPressed: () {},
                ),
              ],
            ),
            child: const Text(
              'Zero third-party dependencies. Built directly on Flutter rendering primitives and Impeller GLSL shaders.',
              style: TextStyle(fontSize: 13.5, height: 1.5),
            ),
          ),
          const SizedBox(height: 16),
          const BitsDivider(label: 'STATUS BANNERS'),
          const SizedBox(height: 16),
          const BitsAlert(
            variant: BitsAlertVariant.success,
            title: 'Build Verified',
            description: 'All 9 GLSL shaders compiled with 0 analyzer warnings.',
          ),
          const SizedBox(height: 10),
          const BitsAlert(
            variant: BitsAlertVariant.warning,
            title: 'High GPU Shaders Active',
            description: 'Respects system Reduce Motion setting automatically.',
          ),
        ],
      ),
    );
  }
}

class _ProgressSkeletonDemo extends StatefulWidget {
  const _ProgressSkeletonDemo();
  @override
  State<_ProgressSkeletonDemo> createState() => _ProgressSkeletonDemoState();
}

class _ProgressSkeletonDemoState extends State<_ProgressSkeletonDemo> {
  double _progress = 0.72;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 480,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(child: BitsProgress(value: _progress, showLabel: true)),
              const SizedBox(width: 14),
              BitsButton(
                label: '+15%',
                size: BitsButtonSize.sm,
                variant: BitsButtonVariant.outline,
                onPressed: () => setState(() => _progress = (_progress + 0.15) > 1 ? 0.15 : _progress + 0.15),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const BitsProgress(value: null),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              BitsCircularProgress(value: _progress, size: 64),
              const SizedBox(width: 32),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      BitsSkeleton(width: 40, height: 40, shape: BitsSkeletonShape.circle),
                      SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          BitsSkeleton(width: 150, height: 13),
                          SizedBox(height: 8),
                          BitsSkeleton(width: 100, height: 11),
                        ],
                      ),
                    ],
                  ),
                  SizedBox(height: 12),
                  BitsSkeleton(width: 240, height: 12),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
