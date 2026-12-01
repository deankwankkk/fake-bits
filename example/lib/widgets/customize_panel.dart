import 'package:flutter/material.dart';
import 'package:fake_bits/fake_bits.dart';

import '../demos/demo_entry.dart';
import '../l10n/site_i18n.dart';

/// React Bits-style live parameter playground rendered beneath the component
/// preview stage. Adjusting any slider, toggle, select, or color swatch updates
/// both the live preview and the generated Dart Usage snippet in real time.
class CustomizePanel extends StatelessWidget {
  const CustomizePanel({
    super.key,
    required this.controls,
    required this.values,
    required this.onChanged,
    required this.onReset,
  });

  final List<DemoControl> controls;
  final Map<String, dynamic> values;
  final void Function(String key, dynamic value) onChanged;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    if (controls.isEmpty) return const SizedBox.shrink();
    final theme = BitsTheme.of(context);
    final i18n = SiteI18n.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(theme.radiusLg),
        border: Border.all(color: theme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.tune_rounded,
                size: 15,
                color: theme.foreground,
              ),
              const SizedBox(width: 8),
              Text(
                i18n.customizeTitle,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                  color: theme.foreground,
                ),
              ),
              const SizedBox(width: 8),
              BitsBadge(
                label: i18n.liveParamsBadge(controls.length),
                variant: BitsBadgeVariant.outline,
              ),
              const Spacer(),
              BitsButton(
                label: i18n.resetBtn,
                leadingIcon: Icons.restart_alt_rounded,
                size: BitsButtonSize.sm,
                variant: BitsButtonVariant.ghost,
                onPressed: onReset,
              ),
            ],
          ),
          const SizedBox(height: 16),
          const BitsDivider(),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 560;
              if (!twoCols) {
                return Column(
                  children: [
                    for (int i = 0; i < controls.length; i++) ...[
                      _ControlTile(
                        control: controls[i],
                        value: values[controls[i].key] ?? controls[i].defaultValue,
                        onChanged: (v) => onChanged(controls[i].key, v),
                      ),
                      if (i < controls.length - 1) const SizedBox(height: 14),
                    ],
                  ],
                );
              }
              final rows = <Widget>[];
              for (int i = 0; i < controls.length; i += 2) {
                final left = controls[i];
                final right = i + 1 < controls.length ? controls[i + 1] : null;
                rows.add(
                  Padding(
                    padding: EdgeInsets.only(
                      bottom: i + 2 < controls.length ? 16 : 0,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _ControlTile(
                            control: left,
                            value: values[left.key] ?? left.defaultValue,
                            onChanged: (v) => onChanged(left.key, v),
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          child: right == null
                              ? const SizedBox.shrink()
                              : _ControlTile(
                                  control: right,
                                  value: values[right.key] ?? right.defaultValue,
                                  onChanged: (v) => onChanged(right.key, v),
                                ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return Column(children: rows);
            },
          ),
        ],
      ),
    );
  }
}

class _ControlTile extends StatelessWidget {
  const _ControlTile({
    required this.control,
    required this.value,
    required this.onChanged,
  });

  final DemoControl control;
  final dynamic value;
  final ValueChanged<dynamic> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final label = SiteI18n.of(context).controlLabel(control.label);

    return switch (control.kind) {
      DemoControlKind.slider => _buildSlider(theme, label),
      DemoControlKind.toggle => _buildToggle(theme, label),
      DemoControlKind.select => _buildSelect(theme, label),
      DemoControlKind.color => _buildColor(theme, label),
    };
  }

  Widget _buildSlider(BitsThemeData theme, String label) {
    final current = ((value as num?)?.toDouble() ?? (control.defaultValue as double))
        .clamp(control.min, control.max);
    final formatted = control.decimals == 0
        ? current.round().toString()
        : current.toStringAsFixed(control.decimals);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: theme.foreground,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: theme.surfaceElevated,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: theme.border),
              ),
              child: Text(
                '$formatted${control.unit}',
                style: TextStyle(
                  fontFamily: 'Menlo',
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: theme.foreground,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        BitsSlider(
          value: current,
          min: control.min,
          max: control.max,
          divisions: control.divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildToggle(BitsThemeData theme, String label) {
    final current = (value as bool?) ?? (control.defaultValue as bool);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: theme.surfaceElevated,
        borderRadius: BorderRadius.circular(theme.radiusSm),
        border: Border.all(color: theme.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: theme.foreground,
              ),
            ),
          ),
          BitsSwitch(
            value: current,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildSelect(BitsThemeData theme, String label) {
    final current = (value as String?) ?? (control.defaultValue as String);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: theme.foreground,
          ),
        ),
        const SizedBox(height: 7),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final opt in control.options)
              _SelectChip(
                label: opt,
                selected: opt == current,
                onTap: () => onChanged(opt),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildColor(BitsThemeData theme, String label) {
    final current = (value as Color?) ?? (control.defaultValue as Color);
    final hex =
        '#${(current.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: theme.foreground,
                ),
              ),
            ),
            Text(
              hex,
              style: TextStyle(
                fontFamily: 'Menlo',
                fontSize: 11,
                color: theme.mutedForeground,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final swatch in control.swatches)
              _ColorDot(
                color: swatch,
                selected: swatch.toARGB32() == current.toARGB32(),
                onTap: () => onChanged(swatch),
              ),
          ],
        ),
      ],
    );
  }
}

class _SelectChip extends StatefulWidget {
  const _SelectChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_SelectChip> createState() => _SelectChipState();
}

class _SelectChipState extends State<_SelectChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: widget.selected ? theme.foreground : Colors.transparent,
            borderRadius: BorderRadius.circular(theme.radiusSm),
            border: Border.all(
              color: widget.selected || _hovered
                  ? theme.foreground
                  : theme.border,
            ),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: widget.selected ? FontWeight.w600 : FontWeight.w500,
              color: widget.selected
                  ? theme.background
                  : (_hovered ? theme.foreground : theme.mutedForeground),
            ),
          ),
        ),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 24,
          height: 24,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? theme.foreground : theme.border,
              width: selected ? 1.8 : 1,
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}
