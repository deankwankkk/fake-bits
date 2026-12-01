import 'package:flutter/material.dart';
import 'package:fake_bits/fake_bits.dart';

import 'demo_entry.dart';

List<DemoSpec> buildIconsDemos() {
  return [
    DemoSpec(
      id: 'bits_icon',
      title: 'BitsIcon (Lordicon)',
      subtitle:
          '参考 Lordicon 打造的 60 个双色动效矢量图标，支持 Wired/System 六大风格、三档描边粗细与七种交互触发器。',
      badge: '60 ICONS',
      category: DemoCategory.foundation,
      codeBuilder: (params) {
        final styleName = (params['style'] as String?) ?? 'wiredOutline';
        final strokeName = (params['stroke'] as String?) ?? 'regular';
        final triggerName = (params['trigger'] as String?) ?? 'hover';
        final size = ((params['size'] as double?) ?? 40.0).round();
        final speed = ((params['speed'] as double?) ?? 1.0).toStringAsFixed(1);
        return '''
BitsIcon(
  BitsIcons.bell,
  size: $size,
  style: BitsIconStyle.$styleName,
  stroke: BitsIconStroke.$strokeName,
  trigger: BitsIconTrigger.$triggerName,
  speed: $speed,
)''';
      },
      controls: const [
        DemoControl.select(
          key: 'style',
          label: 'Style',
          defaultValue: 'wiredOutline',
          options: [
            'wiredOutline',
            'wiredLineal',
            'wiredFlat',
            'wiredGradient',
            'systemOutline',
            'systemSolid',
          ],
        ),
        DemoControl.select(
          key: 'stroke',
          label: 'Stroke Weight',
          defaultValue: 'regular',
          options: ['light', 'regular', 'bold'],
        ),
        DemoControl.select(
          key: 'trigger',
          label: 'Trigger',
          defaultValue: 'hover',
          options: ['hover', 'click', 'loop', 'loopOnHover', 'boomerang'],
        ),
        DemoControl.slider(
          key: 'size',
          label: 'Icon Size',
          defaultValue: 40,
          min: 24,
          max: 64,
          divisions: 20,
          unit: 'px',
          decimals: 0,
        ),
        DemoControl.slider(
          key: 'speed',
          label: 'Speed',
          defaultValue: 1.0,
          min: 0.4,
          max: 2.2,
          divisions: 18,
          unit: 'x',
          decimals: 1,
        ),
        DemoControl.color(
          key: 'secondaryColor',
          label: 'Secondary Accent',
          defaultValue: BitsIcon.defaultSecondaryColor,
        ),
      ],
      props: const [
        DemoPropDoc(
          'icon',
          'BitsIconData',
          'required',
          'Animated vector icon descriptor from BitsIcons (60 icons).',
        ),
        DemoPropDoc(
          'style',
          'BitsIconStyle',
          'wiredOutline',
          'Wired Outline / Lineal / Flat / Gradient, System Outline / Solid.',
        ),
        DemoPropDoc(
          'stroke',
          'BitsIconStroke',
          'regular',
          'Stroke weight preset: light (1.35), regular (1.85), bold (2.45).',
        ),
        DemoPropDoc(
          'trigger',
          'BitsIconTrigger',
          'hover',
          'hover, click, loop, loopOnHover, boomerang, inReveal, or manual.',
        ),
        DemoPropDoc(
          'primaryColor / secondaryColor',
          'Color?',
          'theme / #08A88A',
          'Lordicon-style dual-tone primary ink and secondary accent channels.',
        ),
        DemoPropDoc(
          'controller',
          'BitsIconController?',
          'null',
          'Imperative play(), pause(), reverse(), reset(), and scrubTo(t).',
        ),
      ],
      liveBuilder: (context, params, seed) {
        final theme = BitsTheme.of(context);
        final styleName = (params['style'] as String?) ?? 'wiredOutline';
        final strokeName = (params['stroke'] as String?) ?? 'regular';
        final triggerName = (params['trigger'] as String?) ?? 'hover';
        final size = (params['size'] as double?) ?? 40.0;
        final speed = (params['speed'] as double?) ?? 1.0;
        final secondary =
            (params['secondaryColor'] as Color?) ?? BitsIcon.defaultSecondaryColor;

        final style = BitsIconStyle.values.firstWhere(
          (e) => e.name == styleName,
          orElse: () => BitsIconStyle.wiredOutline,
        );
        final stroke = BitsIconStroke.values.firstWhere(
          (e) => e.name == strokeName,
          orElse: () => BitsIconStroke.regular,
        );
        final trigger = BitsIconTrigger.values.firstWhere(
          (e) => e.name == triggerName,
          orElse: () => BitsIconTrigger.hover,
        );

        final showcaseIcons = [
          BitsIcons.bell,
          BitsIcons.rocket,
          BitsIcons.trash,
          BitsIcons.heart,
          BitsIcons.search,
          BitsIcons.lock,
          BitsIcons.sparkles,
          BitsIcons.workflow,
          BitsIcons.settings,
          BitsIcons.mail,
          BitsIcons.cloud,
          BitsIcons.shield,
        ];

        return Center(
          child: Wrap(
            key: ValueKey('icons_demo_$seed'),
            spacing: 14,
            runSpacing: 14,
            alignment: WrapAlignment.center,
            children: [
              for (final item in showcaseIcons)
                Container(
                  width: 96,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: theme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.border),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BitsIcon(
                        item,
                        size: size,
                        style: style,
                        stroke: stroke,
                        trigger: trigger,
                        speed: speed,
                        secondaryColor: secondary,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        theme.locale == BitsLocale.zh ? item.nameZh : item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: theme.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    ),
  ];
}
