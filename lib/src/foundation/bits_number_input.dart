import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

/// Numeric stepper input supporting direct typing, +/- buttons,
/// min/max bounds, decimal step increments, and Up/Down arrow keys.
class BitsNumberInput extends StatefulWidget {
  const BitsNumberInput({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = double.negativeInfinity,
    this.max = double.infinity,
    this.step = 1,
    this.decimals = 0,
    this.label,
    this.prefix,
    this.suffix,
    this.enabled = true,
  });

  final double value;
  final ValueChanged<double>? onChanged;
  final double min;
  final double max;
  final double step;
  final int decimals;
  final String? label;
  final String? prefix;
  final String? suffix;
  final bool enabled;

  @override
  State<BitsNumberInput> createState() => _BitsNumberInputState();
}

class _BitsNumberInputState extends State<BitsNumberInput> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  bool _focused = false;

  String _format(double v) => v.toStringAsFixed(widget.decimals);

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _format(widget.value));
    _focusNode = FocusNode()..addListener(_onFocus);
  }

  @override
  void didUpdateWidget(covariant BitsNumberInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && !_focused) {
      _controller.text = _format(widget.value);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocus);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (_focused != _focusNode.hasFocus) {
      setState(() => _focused = _focusNode.hasFocus);
      if (!_focused) {
        _commitText();
      }
    }
  }

  void _commitText() {
    final parsed = double.tryParse(_controller.text.trim());
    if (parsed == null) {
      _controller.text = _format(widget.value);
      return;
    }
    final clamped = parsed.clamp(widget.min, widget.max);
    _controller.text = _format(clamped);
    if (clamped != widget.value) {
      widget.onChanged?.call(clamped);
    }
  }

  void _stepBy(int dir) {
    if (!widget.enabled || widget.onChanged == null) return;
    final next = (widget.value + widget.step * dir).clamp(widget.min, widget.max);
    _controller.text = _format(next);
    if (next != widget.value) {
      widget.onChanged!(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final canDec = widget.enabled && widget.value > widget.min;
    final canInc = widget.enabled && widget.value < widget.max;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: theme.foreground,
            ),
          ),
          const SizedBox(height: 8),
        ],
        CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.arrowUp): () => _stepBy(1),
            const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
                _stepBy(-1),
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            height: 40,
            decoration: BoxDecoration(
              color: theme.surface,
              borderRadius: theme.borderRadiusSm,
              border: Border.all(
                color: _focused
                    ? theme.primary.withValues(alpha: 0.85)
                    : theme.border,
                width: _focused ? 1.25 : 1.0,
              ),
            ),
            child: Row(
              children: [
                _StepBtn(
                  icon: Icons.remove_rounded,
                  enabled: canDec,
                  borderSide: Border(right: BorderSide(color: theme.border)),
                  onTap: () => _stepBy(-1),
                ),
                if (widget.prefix != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 10),
                    child: Text(
                      widget.prefix!,
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.mutedForeground,
                      ),
                    ),
                  ),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    enabled: widget.enabled,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: widget.decimals > 0,
                      signed: widget.min < 0,
                    ),
                    onSubmitted: (_) => _commitText(),
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: theme.foreground,
                    ),
                    decoration: const InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                    ),
                  ),
                ),
                if (widget.suffix != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Text(
                      widget.suffix!,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: theme.mutedForeground,
                      ),
                    ),
                  ),
                _StepBtn(
                  icon: Icons.add_rounded,
                  enabled: canInc,
                  borderSide: Border(left: BorderSide(color: theme.border)),
                  onTap: () => _stepBy(1),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StepBtn extends StatefulWidget {
  const _StepBtn({
    required this.icon,
    required this.enabled,
    required this.borderSide,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final Border borderSide;
  final VoidCallback onTap;

  @override
  State<_StepBtn> createState() => _StepBtnState();
}

class _StepBtnState extends State<_StepBtn> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    return MouseRegion(
      cursor:
          widget.enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.enabled ? widget.onTap : null,
        child: Container(
          width: 36,
          height: double.infinity,
          decoration: BoxDecoration(border: widget.borderSide),
          alignment: Alignment.center,
          child: Icon(
            widget.icon,
            size: 16,
            color: !widget.enabled
                ? theme.mutedForeground.withValues(alpha: 0.3)
                : _hovered
                    ? theme.foreground
                    : theme.mutedForeground,
          ),
        ),
      ),
    );
  }
}
