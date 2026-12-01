import 'package:flutter/material.dart';
import 'package:fake_bits/fake_bits.dart';

import 'demo_entry.dart';

String _hexC(Color c) =>
    'Color(0x${c.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()})';

/// React Bits `Micro` 1:1 tactile physics interaction demos (12 widgets)
/// with live Customize parameter controls.
List<DemoSpec> buildMicroDemos() => [
      DemoSpec(
        id: 'micro_hold_button',
        title: 'Hold Button',
        subtitle:
            'React Bits Micro 1:1 长按蓄力确认按钮：按住平滑扫色填充与微缩反馈，松手回弹取消，满格弹性确认',
        badge: 'React Bits · Micro',
        category: DemoCategory.micro,
        stageHeight: 280,
        controls: const [
          DemoControl.slider(
            key: 'durationMs',
            label: 'Hold Duration',
            defaultValue: 1100,
            min: 400,
            max: 2400,
            unit: 'ms',
            decimals: 0,
          ),
          DemoControl.toggle(
            key: 'destructive',
            label: 'Destructive Tone',
            defaultValue: false,
          ),
        ],
        liveBuilder: (_, p, _) => HoldButton(
          label: (p['destructive'] as bool?) == true
              ? 'Hold to delete'
              : 'Hold to confirm',
          completedLabel: (p['destructive'] as bool?) == true
              ? 'Deleted'
              : 'Confirmed',
          holdDuration: Duration(
            milliseconds: ((p['durationMs'] as double?) ?? 1100).round(),
          ),
          destructive: (p['destructive'] as bool?) ?? false,
          onComplete: () {},
        ),
        codeBuilder: (p) => '''HoldButton(
  holdDuration: Duration(milliseconds: ${(p['durationMs'] as double).round()}),
  destructive: ${p['destructive']},
  onComplete: () => executeAction(),
)''',
      ),
      DemoSpec(
        id: 'micro_squish_switch',
        title: 'Squish Switch',
        subtitle:
            'React Bits Micro 1:1 果冻挤压开关：按压横向拉伸、切换时弹性过冲回弹，支持点击与横向拖拽',
        badge: 'React Bits · Micro',
        category: DemoCategory.micro,
        stageHeight: 260,
        controls: const [
          DemoControl.slider(
            key: 'squish',
            label: 'Squish Elasticity',
            defaultValue: 1.0,
            min: 0.2,
            max: 1.8,
            decimals: 2,
          ),
          DemoControl.color(
            key: 'color',
            label: 'Active Track Color',
            defaultValue: Color(0xFF10B981),
          ),
        ],
        liveBuilder: (_, p, _) => _SquishSwitchPreview(
          squishIntensity: (p['squish'] as double?) ?? 1.0,
          activeColor: (p['color'] as Color?) ?? const Color(0xFF10B981),
        ),
        codeBuilder: (p) => '''SquishSwitch(
  value: enabled,
  squishIntensity: ${(p['squish'] as double).toStringAsFixed(2)},
  activeColor: ${_hexC(p['color'] as Color)},
  onChanged: (v) => setState(() => enabled = v),
)''',
      ),
      DemoSpec(
        id: 'micro_spring_check',
        title: 'Spring Check',
        subtitle:
            'React Bits Micro 1:1 弹簧勾选框：勾选触发弹簧缩放过冲、外圈脉冲环与 PathMetric 逐笔绘制勾号',
        badge: 'React Bits · Micro',
        category: DemoCategory.micro,
        stageHeight: 260,
        controls: const [
          DemoControl.slider(
            key: 'bounciness',
            label: 'Spring Bounciness',
            defaultValue: 0.7,
            min: 0.1,
            max: 1.0,
            decimals: 2,
          ),
          DemoControl.color(
            key: 'color',
            label: 'Check Color',
            defaultValue: Color(0xFF3B82F6),
          ),
        ],
        liveBuilder: (_, p, _) => _SpringCheckPreview(
          bounciness: (p['bounciness'] as double?) ?? 0.7,
          activeColor: (p['color'] as Color?) ?? const Color(0xFF3B82F6),
        ),
        codeBuilder: (p) => '''SpringCheck(
  value: checked,
  label: 'Ship zero-dependency motion',
  bounciness: ${(p['bounciness'] as double).toStringAsFixed(2)},
  activeColor: ${_hexC(p['color'] as Color)},
  onChanged: (v) => setState(() => checked = v),
)''',
      ),
      DemoSpec(
        id: 'micro_slide_commit',
        title: 'Slide Commit',
        subtitle:
            'React Bits Micro 1:1 滑动解锁提交条：微光文字随拖拽渐隐、未达阈值弹簧回弹、滑到底部锁定并可一键复位',
        badge: 'React Bits · Micro',
        category: DemoCategory.micro,
        stageHeight: 280,
        controls: const [
          DemoControl.color(
            key: 'color',
            label: 'Accent Color',
            defaultValue: Color(0xFF10B981),
          ),
        ],
        liveBuilder: (_, p, _) => SlideCommit(
          label: 'Slide to deploy',
          completedLabel: 'Deployed to Edge',
          accentColor: (p['color'] as Color?) ?? const Color(0xFF10B981),
          onCommit: () {},
        ),
        codeBuilder: (p) => '''SlideCommit(
  label: 'Slide to deploy',
  accentColor: ${_hexC(p['color'] as Color)},
  onCommit: () => deploy(),
)''',
      ),
      DemoSpec(
        id: 'micro_rubber_segment',
        title: 'Rubber Segment',
        subtitle:
            'React Bits Micro 1:1 橡皮筋分段控制器：左右边缘独立弹簧求解，滑块切换时产生真实的橡胶拉长与弹性过冲',
        badge: 'React Bits · Micro',
        category: DemoCategory.micro,
        stageHeight: 260,
        controls: const [
          DemoControl.slider(
            key: 'elasticity',
            label: 'Rubber Elasticity',
            defaultValue: 0.75,
            min: 0.2,
            max: 1.0,
            decimals: 2,
          ),
        ],
        liveBuilder: (_, p, _) => _RubberSegmentPreview(
          elasticity: (p['elasticity'] as double?) ?? 0.75,
        ),
        codeBuilder: (p) => '''RubberSegment<String>(
  selected: tab,
  elasticity: ${(p['elasticity'] as double).toStringAsFixed(2)},
  segments: segments,
  onChanged: (v) => setState(() => tab = v),
)''',
      ),
      DemoSpec(
        id: 'micro_tear_ticket',
        title: 'Tear Ticket',
        subtitle:
            'React Bits Micro 1:1 可撕票据交互：半圆缺口与齿孔虚线，向右/向下拖拽副券可沿虚线弯折撕离并一键还原',
        badge: 'React Bits · Micro',
        category: DemoCategory.micro,
        stageHeight: 340,
        controls: const [
          DemoControl.color(
            key: 'color',
            label: 'Ticket Accent',
            defaultValue: Color(0xFFF59E0B),
          ),
        ],
        liveBuilder: (_, p, _) => TearTicket(
          title: 'FAKE BITS LIVE',
          subtitle: 'ZURICH · DESIGN SYSTEMS',
          code: 'GATE A-04',
          meta: 'ROW 02 · SEAT 14B',
          accentColor: (p['color'] as Color?) ?? const Color(0xFFF59E0B),
        ),
        codeBuilder: (p) => '''TearTicket(
  title: 'FAKE BITS LIVE',
  accentColor: ${_hexC(p['color'] as Color)},
  onTorn: () => onTicketRedeemed(),
)''',
      ),
      DemoSpec(
        id: 'micro_scrub_field',
        title: 'Scrub Field',
        subtitle:
            'React Bits Micro 1:1 水平拖曳数值调节框（Figma/Blender 风格）：按住左右拖动平滑调值，双击复位',
        badge: 'React Bits · Micro',
        category: DemoCategory.micro,
        stageHeight: 280,
        controls: const [
          DemoControl.slider(
            key: 'sensitivity',
            label: 'Drag Sensitivity',
            defaultValue: 1.0,
            min: 0.3,
            max: 2.5,
            unit: '×',
            decimals: 1,
          ),
        ],
        liveBuilder: (_, p, _) => _ScrubFieldPreview(
          sensitivity: (p['sensitivity'] as double?) ?? 1.0,
        ),
        codeBuilder: (p) => '''ScrubField(
  label: 'Blur Radius',
  value: blur,
  min: 0,
  max: 100,
  unit: 'px',
  sensitivity: ${(p['sensitivity'] as double).toStringAsFixed(1)},
  onChanged: (v) => setState(() => blur = v),
)''',
      ),
      DemoSpec(
        id: 'micro_comet_dial',
        title: 'Comet Dial',
        subtitle:
            'React Bits Micro 1:1 精密慧星旋钮：270° 刻度盘与扫掠发光慧尾弧，支持环形或垂直拖拽精准调参',
        badge: 'React Bits · Micro',
        category: DemoCategory.micro,
        darkStage: true,
        stageHeight: 320,
        controls: const [
          DemoControl.slider(
            key: 'ticks',
            label: 'Dial Ticks',
            defaultValue: 24,
            min: 12,
            max: 40,
            divisions: 14,
            decimals: 0,
          ),
          DemoControl.color(
            key: 'color',
            label: 'Comet Color',
            defaultValue: Color(0xFF06B6D4),
          ),
        ],
        liveBuilder: (_, p, _) => _CometDialPreview(
          ticks: ((p['ticks'] as double?) ?? 24).round(),
          accentColor: (p['color'] as Color?) ?? const Color(0xFF06B6D4),
        ),
        codeBuilder: (p) => '''CometDial(
  value: gain,
  ticks: ${(p['ticks'] as double).round()},
  accentColor: ${_hexC(p['color'] as Color)},
  label: 'GAIN',
  onChanged: (v) => setState(() => gain = v),
)''',
      ),
      DemoSpec(
        id: 'micro_code_slots',
        title: 'Code Slots (OTP)',
        subtitle:
            'React Bits Micro 1:1 弹性验证码输入槽：每位数字输入带弹簧弹出、脉动光标、完成波浪起跳与整段粘贴支持',
        badge: 'React Bits · Micro',
        category: DemoCategory.micro,
        stageHeight: 280,
        controls: const [
          DemoControl.toggle(
            key: 'obscure',
            label: 'Obscure Digits',
            defaultValue: false,
          ),
        ],
        liveBuilder: (_, p, _) => CodeSlots(
          length: 6,
          obscure: (p['obscure'] as bool?) ?? false,
          initialValue: '428',
        ),
        codeBuilder: (p) => '''CodeSlots(
  length: 6,
  obscure: ${p['obscure']},
  onCompleted: (code) => verifyOtp(code),
)''',
      ),
      DemoSpec(
        id: 'micro_pulse_heart',
        title: 'Pulse Heart',
        subtitle:
            'React Bits Micro 1:1 脉动点赞爱心：点击触发果冻弹跳、扩散光环、8 组放射彩色微粒火花与滚轮计数器',
        badge: 'React Bits · Micro',
        category: DemoCategory.micro,
        stageHeight: 260,
        controls: const [
          DemoControl.color(
            key: 'color',
            label: 'Heart Color',
            defaultValue: Color(0xFFEF4444),
          ),
        ],
        liveBuilder: (_, p, _) => _PulseHeartPreview(
          activeColor: (p['color'] as Color?) ?? const Color(0xFFEF4444),
        ),
        codeBuilder: (p) => '''PulseHeart(
  liked: liked,
  count: likes,
  activeColor: ${_hexC(p['color'] as Color)},
  onChanged: (v) => toggleLike(v),
)''',
      ),
      DemoSpec(
        id: 'micro_peek_rating',
        title: 'Peek Rating',
        subtitle:
            'React Bits Micro 1:1 灵动五星评分条：鼠标滑过时目标星与相邻星波浪式探头倾斜，实时浮出情绪标签',
        badge: 'React Bits · Micro',
        category: DemoCategory.micro,
        stageHeight: 280,
        controls: const [
          DemoControl.color(
            key: 'color',
            label: 'Star Color',
            defaultValue: Color(0xFFF59E0B),
          ),
        ],
        liveBuilder: (_, p, _) => _PeekRatingPreview(
          activeColor: (p['color'] as Color?) ?? const Color(0xFFF59E0B),
        ),
        codeBuilder: (p) => '''PeekRating(
  rating: score,
  activeColor: ${_hexC(p['color'] as Color)},
  onChanged: (v) => setState(() => score = v),
)''',
      ),
      DemoSpec(
        id: 'micro_flip_card',
        title: 'Flip Card (3D)',
        subtitle:
            'React Bits Micro 1:1 3D 翻面卡片：支持点击或悬停触发水平/垂直 180° 透视翻转、精准背面消隐与翻折扫光',
        badge: 'React Bits · Micro',
        category: DemoCategory.micro,
        stageHeight: 360,
        controls: const [
          DemoControl.select(
            key: 'axis',
            label: 'Flip Axis',
            defaultValue: 'Horizontal',
            options: ['Horizontal', 'Vertical'],
          ),
          DemoControl.toggle(
            key: 'flipOnHover',
            label: 'Flip on Hover',
            defaultValue: false,
          ),
        ],
        liveBuilder: (_, p, _) => FlipCard(
          width: 280,
          height: 200,
          axis: (p['axis'] as String?) == 'Vertical'
              ? Axis.vertical
              : Axis.horizontal,
          flipOnHover: (p['flipOnHover'] as bool?) ?? false,
          front: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF18181B), Color(0xFF27272A)],
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'FRONT FACE',
                  style: TextStyle(
                    fontFamily: 'Menlo',
                    fontSize: 10,
                    letterSpacing: 1.4,
                    color: Color(0xFFA1A1AA),
                  ),
                ),
                Spacer(),
                Text(
                  'Tap to Flip',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  '180° perspective with specular sheen',
                  style: TextStyle(fontSize: 12, color: Color(0xFFA1A1AA)),
                ),
              ],
            ),
          ),
          back: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0F766E), Color(0xFF1E3A8A)],
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'BACK FACE',
                  style: TextStyle(
                    fontFamily: 'Menlo',
                    fontSize: 10,
                    letterSpacing: 1.4,
                    color: Color(0xFF99F6E4),
                  ),
                ),
                Spacer(),
                Text(
                  'Zero Dependencies',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Pure Matrix4 perspective & backface culling',
                  style: TextStyle(fontSize: 12, color: Colors.white70),
                ),
              ],
            ),
          ),
        ),
        codeBuilder: (p) => '''FlipCard(
  axis: Axis.${(p['axis'] as String).toLowerCase()},
  flipOnHover: ${p['flipOnHover']},
  front: frontFace,
  back: backFace,
)''',
      ),
    ];

class _SquishSwitchPreview extends StatefulWidget {
  const _SquishSwitchPreview({
    required this.squishIntensity,
    required this.activeColor,
  });

  final double squishIntensity;
  final Color activeColor;

  @override
  State<_SquishSwitchPreview> createState() => _SquishSwitchPreviewState();
}

class _SquishSwitchPreviewState extends State<_SquishSwitchPreview> {
  bool _v1 = true;
  bool _v2 = false;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SquishSwitch(
          value: _v1,
          squishIntensity: widget.squishIntensity,
          activeColor: widget.activeColor,
          onChanged: (v) => setState(() => _v1 = v),
        ),
        const SizedBox(width: 24),
        SquishSwitch(
          value: _v2,
          squishIntensity: widget.squishIntensity,
          activeColor: widget.activeColor,
          onChanged: (v) => setState(() => _v2 = v),
        ),
      ],
    );
  }
}

class _SpringCheckPreview extends StatefulWidget {
  const _SpringCheckPreview({
    required this.bounciness,
    required this.activeColor,
  });

  final double bounciness;
  final Color activeColor;

  @override
  State<_SpringCheckPreview> createState() => _SpringCheckPreviewState();
}

class _SpringCheckPreviewState extends State<_SpringCheckPreview> {
  bool _a = true;
  bool _b = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SpringCheck(
          value: _a,
          label: 'Zero-dependency Impeller shaders',
          bounciness: widget.bounciness,
          activeColor: widget.activeColor,
          onChanged: (v) => setState(() => _a = v),
        ),
        const SizedBox(height: 14),
        SpringCheck(
          value: _b,
          label: 'Enable 120Hz spring physics',
          bounciness: widget.bounciness,
          activeColor: widget.activeColor,
          onChanged: (v) => setState(() => _b = v),
        ),
      ],
    );
  }
}

class _RubberSegmentPreview extends StatefulWidget {
  const _RubberSegmentPreview({required this.elasticity});
  final double elasticity;

  @override
  State<_RubberSegmentPreview> createState() => _RubberSegmentPreviewState();
}

class _RubberSegmentPreviewState extends State<_RubberSegmentPreview> {
  String _selected = 'motion';

  @override
  Widget build(BuildContext context) {
    return RubberSegment<String>(
      selected: _selected,
      elasticity: widget.elasticity,
      onChanged: (v) => setState(() => _selected = v),
      segments: const [
        RubberSegmentItem(value: 'design', label: 'Design', icon: Icons.palette_outlined),
        RubberSegmentItem(value: 'motion', label: 'Motion', icon: Icons.auto_awesome_outlined),
        RubberSegmentItem(value: 'code', label: 'Code', icon: Icons.code_rounded),
      ],
    );
  }
}

class _ScrubFieldPreview extends StatefulWidget {
  const _ScrubFieldPreview({required this.sensitivity});
  final double sensitivity;

  @override
  State<_ScrubFieldPreview> createState() => _ScrubFieldPreviewState();
}

class _ScrubFieldPreviewState extends State<_ScrubFieldPreview> {
  double _blur = 24;
  double _opacity = 85;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        ScrubField(
          label: 'Blur',
          value: _blur,
          min: 0,
          max: 100,
          unit: 'px',
          defaultValue: 24,
          sensitivity: widget.sensitivity,
          onChanged: (v) => setState(() => _blur = v),
        ),
        ScrubField(
          label: 'Opacity',
          value: _opacity,
          min: 0,
          max: 100,
          unit: '%',
          defaultValue: 85,
          sensitivity: widget.sensitivity,
          onChanged: (v) => setState(() => _opacity = v),
        ),
      ],
    );
  }
}

class _CometDialPreview extends StatefulWidget {
  const _CometDialPreview({
    required this.ticks,
    required this.accentColor,
  });

  final int ticks;
  final Color accentColor;

  @override
  State<_CometDialPreview> createState() => _CometDialPreviewState();
}

class _CometDialPreviewState extends State<_CometDialPreview> {
  double _val = 0.64;

  @override
  Widget build(BuildContext context) {
    return CometDial(
      value: _val,
      ticks: widget.ticks,
      accentColor: widget.accentColor,
      label: 'OUTPUT',
      onChanged: (v) => setState(() => _val = v),
    );
  }
}

class _PulseHeartPreview extends StatefulWidget {
  const _PulseHeartPreview({required this.activeColor});
  final Color activeColor;

  @override
  State<_PulseHeartPreview> createState() => _PulseHeartPreviewState();
}

class _PulseHeartPreviewState extends State<_PulseHeartPreview> {
  bool _liked = false;
  int _count = 128;

  @override
  Widget build(BuildContext context) {
    return PulseHeart(
      liked: _liked,
      count: _count,
      activeColor: widget.activeColor,
      onChanged: (v) => setState(() {
        _liked = v;
        _count += v ? 1 : -1;
      }),
    );
  }
}

class _PeekRatingPreview extends StatefulWidget {
  const _PeekRatingPreview({required this.activeColor});
  final Color activeColor;

  @override
  State<_PeekRatingPreview> createState() => _PeekRatingPreviewState();
}

class _PeekRatingPreviewState extends State<_PeekRatingPreview> {
  int _rating = 4;

  @override
  Widget build(BuildContext context) {
    return PeekRating(
      rating: _rating,
      activeColor: widget.activeColor,
      onChanged: (v) => setState(() => _rating = v),
    );
  }
}
