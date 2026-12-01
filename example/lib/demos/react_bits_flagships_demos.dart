import 'package:flutter/material.dart';
import 'package:fake_bits/fake_bits.dart';

import 'demo_entry.dart';

String _hex(Color c) =>
    'Color(0x${c.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()})';

/// Newly replicated React Bits 1:1 flagship components (`LanyardCard`,
/// `SloshGauge`, `SplitFlapText`) organized into their functional categories
/// with full live Customize parameter playgrounds.
List<DemoSpec> buildReactBitsFlagshipDemos() => [
      DemoSpec(
        id: 'lanyard_card',
        title: 'Lanyard Card',
        subtitle:
            'React Bits 1:1 物理悬挂 3D 吊牌：可抓取拖拽甩动、点击 180° 翻转背面，实时调节重力、阻尼、弹性、微风与金属扣件材质',
        badge: 'React Bits · Physics',
        category: DemoCategory.cards,
        darkStage: true,
        fullBleed: true,
        stageHeight: 500,
        controls: const [
          DemoControl.select(
            key: 'metal',
            label: 'Metal Hardware',
            defaultValue: 'Silver',
            options: ['Silver', 'Gold', 'Obsidian'],
          ),
          DemoControl.slider(
            key: 'bandLength',
            label: 'Band Length',
            defaultValue: 115,
            min: 60,
            max: 180,
            unit: 'px',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'gravity',
            label: 'Gravity',
            defaultValue: 1.0,
            min: 0.3,
            max: 2.2,
            decimals: 2,
          ),
          DemoControl.slider(
            key: 'damping',
            label: 'Damping',
            defaultValue: 0.5,
            min: 0.1,
            max: 0.95,
            decimals: 2,
          ),
          DemoControl.slider(
            key: 'elasticity',
            label: 'Elasticity',
            defaultValue: 0.5,
            min: 0.1,
            max: 1.0,
            decimals: 2,
          ),
          DemoControl.slider(
            key: 'breeze',
            label: 'Ambient Breeze',
            defaultValue: 0.5,
            min: 0.0,
            max: 1.5,
            decimals: 2,
          ),
          DemoControl.color(
            key: 'bandColor',
            label: 'Strap Color',
            defaultValue: Color(0xFF18181B),
            swatches: [
              Color(0xFF18181B),
              Color(0xFF1E3A8A),
              Color(0xFF065F46),
              Color(0xFF7F1D1D),
              Color(0xFF581C87),
            ],
          ),
          DemoControl.toggle(
            key: 'flipOnClick',
            label: 'Flip on Click',
            defaultValue: true,
          ),
        ],
        liveBuilder: (_, p, _) {
          final metal = switch (p['metal'] as String? ?? 'Silver') {
            'Gold' => LanyardCard.gold,
            'Obsidian' => LanyardCard.obsidian,
            _ => LanyardCard.silver,
          };
          return Center(
            child: LanyardCard(
              width: 200,
              height: 280,
              bandLength: (p['bandLength'] as double?) ?? 115,
              bandColor: (p['bandColor'] as Color?) ?? const Color(0xFF18181B),
              metalColor: metal,
              gravity: (p['gravity'] as double?) ?? 1.0,
              damping: (p['damping'] as double?) ?? 0.5,
              elasticity: (p['elasticity'] as double?) ?? 0.5,
              breeze: (p['breeze'] as double?) ?? 0.5,
              flipOnClick: (p['flipOnClick'] as bool?) ?? true,
            ),
          );
        },
        codeBuilder: (p) => '''LanyardCard(
  bandLength: ${(p['bandLength'] as double).round()},
  bandColor: ${_hex(p['bandColor'] as Color)},
  metalColor: LanyardCard.${(p['metal'] as String).toLowerCase()},
  gravity: ${(p['gravity'] as double).toStringAsFixed(2)},
  damping: ${(p['damping'] as double).toStringAsFixed(2)},
  elasticity: ${(p['elasticity'] as double).toStringAsFixed(2)},
  breeze: ${(p['breeze'] as double).toStringAsFixed(2)},
  flipOnClick: ${p['flipOnClick']},
)''',
        props: const [
          DemoPropDoc('gravity', 'double', '1.0', '重力加速度系数'),
          DemoPropDoc('damping', 'double', '0.5', '摆动阻尼系数'),
          DemoPropDoc('elasticity', 'double', '0.5', '挂绳拉伸回弹刚度'),
          DemoPropDoc('breeze', 'double', '0.5', '环境微风轻拂扰动'),
          DemoPropDoc('flipOnClick', 'bool', 'true', '点击吊牌 3D 翻转查看背面'),
        ],
      ),

      DemoSpec(
        id: 'slosh_gauge',
        title: 'Slosh Gauge',
        subtitle:
            'React Bits Micro 1:1 液态玻璃罐仪表：流体物理追随目标数值并产生液面晃动、粘滞阻尼与飞溅波峰，支持直接上下拖拽调值',
        badge: 'React Bits · Micro',
        category: DemoCategory.micro,
        darkStage: true,
        stageHeight: 360,
        controls: const [
          DemoControl.slider(
            key: 'value',
            label: 'Fill Value',
            defaultValue: 62,
            min: 0,
            max: 100,
            unit: '%',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'viscosity',
            label: 'Viscosity',
            defaultValue: 0.15,
            min: 0.04,
            max: 0.55,
            decimals: 2,
          ),
          DemoControl.slider(
            key: 'tilt',
            label: 'Surface Tilt',
            defaultValue: 0.45,
            min: 0.0,
            max: 1.0,
            decimals: 2,
          ),
          DemoControl.slider(
            key: 'splash',
            label: 'Splash Wave',
            defaultValue: 0.42,
            min: 0.0,
            max: 1.0,
            decimals: 2,
          ),
          DemoControl.slider(
            key: 'ticks',
            label: 'Scale Ticks',
            defaultValue: 4,
            min: 0,
            max: 10,
            divisions: 10,
            decimals: 0,
          ),
          DemoControl.color(
            key: 'liquidColor',
            label: 'Liquid Color',
            defaultValue: Color(0xFFF5F5F5),
          ),
          DemoControl.toggle(
            key: 'showValue',
            label: 'Show Numeric Readout',
            defaultValue: true,
          ),
          DemoControl.toggle(
            key: 'interactive',
            label: 'Drag to Scrub',
            defaultValue: true,
          ),
        ],
        liveBuilder: (_, p, _) => _InteractiveSloshPreview(
          value: (p['value'] as double?) ?? 62,
          viscosity: (p['viscosity'] as double?) ?? 0.15,
          tilt: (p['tilt'] as double?) ?? 0.45,
          splash: (p['splash'] as double?) ?? 0.42,
          ticks: ((p['ticks'] as double?) ?? 4).round(),
          liquidColor: (p['liquidColor'] as Color?) ?? const Color(0xFFF5F5F5),
          showValue: (p['showValue'] as bool?) ?? true,
          interactive: (p['interactive'] as bool?) ?? true,
        ),
        codeBuilder: (p) => '''SloshGauge(
  value: ${(p['value'] as double).round()},
  viscosity: ${(p['viscosity'] as double).toStringAsFixed(2)},
  tilt: ${(p['tilt'] as double).toStringAsFixed(2)},
  splash: ${(p['splash'] as double).toStringAsFixed(2)},
  ticks: ${(p['ticks'] as double).round()},
  liquidColor: ${_hex(p['liquidColor'] as Color)},
  showValue: ${p['showValue']},
  interactive: ${p['interactive']},
)''',
        props: const [
          DemoPropDoc('value', 'double', '62.0', '目标液位百分比（0..100）'),
          DemoPropDoc('viscosity', 'double', '0.15', '液体粘滞阻尼系数'),
          DemoPropDoc('tilt', 'double', '0.45', '液面惯性晃动倾角强度'),
          DemoPropDoc('splash', 'double', '0.42', '水位变化时的波浪飞溅振幅'),
        ],
      ),

      DemoSpec(
        id: 'split_flap_text',
        title: 'Split Flap Board',
        subtitle:
            'React Bits & Aceternity 1:1 机械翻牌屏（Vestaboard 风格）：上下双瓣 3D 透视翻折、动态折页阴影与中缝转轴细节',
        badge: 'React Bits · Vestaboard',
        category: DemoCategory.text,
        darkStage: true,
        stageHeight: 320,
        controls: const [
          DemoControl.select(
            key: 'phrase',
            label: 'Board Message',
            defaultValue: 'FAKE BITS',
            options: ['FAKE BITS', 'GATE A12 NOW', '120HZ NATIVE', 'SHIP IT LIVE'],
          ),
          DemoControl.slider(
            key: 'speedMs',
            label: 'Flap Speed',
            defaultValue: 55,
            min: 22,
            max: 130,
            unit: 'ms',
            decimals: 0,
          ),
          DemoControl.slider(
            key: 'fontSize',
            label: 'Font Size',
            defaultValue: 32,
            min: 20,
            max: 44,
            unit: 'px',
            decimals: 0,
          ),
          DemoControl.color(
            key: 'textColor',
            label: 'Glyph Color',
            defaultValue: Color(0xFFFFFFFF),
          ),
        ],
        liveBuilder: (_, p, seed) {
          final fontSize = (p['fontSize'] as double?) ?? 32;
          return SplitFlapText(
            key: ValueKey('flap-$seed'),
            text: (p['phrase'] as String?) ?? 'FAKE BITS',
            length: 12,
            fontSize: fontSize,
            tileWidth: fontSize * 1.25,
            tileHeight: fontSize * 1.8,
            flapSpeed: Duration(
              milliseconds: ((p['speedMs'] as double?) ?? 55).round(),
            ),
            textColor: (p['textColor'] as Color?) ?? Colors.white,
          );
        },
        codeBuilder: (p) => '''SplitFlapText(
  text: '${p['phrase']}',
  length: 12,
  fontSize: ${(p['fontSize'] as double).round()},
  flapSpeed: Duration(milliseconds: ${(p['speedMs'] as double).round()}),
  textColor: ${_hex(p['textColor'] as Color)},
)''',
        props: const [
          DemoPropDoc('text', 'String', 'required', '翻牌显示目标字符串，变化时自动机械轮转'),
          DemoPropDoc('length', 'int?', 'null', '固定格数，自动右侧补空格'),
          DemoPropDoc('flapSpeed', 'Duration', '55ms', '每翻过一格字符的机械翻转时长'),
        ],
      ),
    ];

class _InteractiveSloshPreview extends StatefulWidget {
  const _InteractiveSloshPreview({
    required this.value,
    required this.viscosity,
    required this.tilt,
    required this.splash,
    required this.ticks,
    required this.liquidColor,
    required this.showValue,
    required this.interactive,
  });

  final double value;
  final double viscosity;
  final double tilt;
  final double splash;
  final int ticks;
  final Color liquidColor;
  final bool showValue;
  final bool interactive;

  @override
  State<_InteractiveSloshPreview> createState() =>
      _InteractiveSloshPreviewState();
}

class _InteractiveSloshPreviewState extends State<_InteractiveSloshPreview> {
  late double _localValue = widget.value;

  @override
  void didUpdateWidget(covariant _InteractiveSloshPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _localValue = widget.value;
    }
  }

  void _setVal(double v) {
    setState(() => _localValue = v);
    DemoParamScope.of(context)?.call('value', v);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SloshGauge(
          value: _localValue,
          viscosity: widget.viscosity,
          tilt: widget.tilt,
          splash: widget.splash,
          ticks: widget.ticks,
          liquidColor: widget.liquidColor,
          showValue: widget.showValue,
          interactive: widget.interactive,
          onChanged: _setVal,
        ),
        const SizedBox(width: 24),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Drag tank vertically\nor click presets',
              style: TextStyle(
                fontSize: 12.5,
                height: 1.45,
                color: Color(0xFFA1A1AA),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final preset in const [15.0, 50.0, 88.0])
                  BitsButton(
                    label: '${preset.round()}%',
                    size: BitsButtonSize.sm,
                    variant: BitsButtonVariant.outline,
                    onPressed: () => _setVal(preset),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
