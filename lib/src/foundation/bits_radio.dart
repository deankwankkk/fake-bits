import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

/// Descriptor for a single item inside [BitsRadioGroup].
@immutable
class BitsRadioOption<T> {
  const BitsRadioOption({
    required this.value,
    required this.label,
    this.description,
    this.icon,
    this.disabled = false,
  });

  final T value;
  final String label;
  final String? description;
  final IconData? icon;
  final bool disabled;
}

/// Radio selection group supporting vertical/horizontal layouts, animated
/// inner dot transitions, and optional card-style options.
class BitsRadioGroup<T> extends StatelessWidget {
  const BitsRadioGroup({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.direction = Axis.vertical,
    this.cardStyle = false,
    this.spacing = 10,
    this.enabled = true,
    this.activeColor,
  });

  final T? value;
  final List<BitsRadioOption<T>> options;
  final ValueChanged<T>? onChanged;
  final Axis direction;
  final bool cardStyle;
  final double spacing;
  final bool enabled;
  final Color? activeColor;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    for (var i = 0; i < options.length; i++) {
      final option = options[i];
      final itemEnabled = enabled && !option.disabled && onChanged != null;
      items.add(
        _BitsRadioTile<T>(
          option: option,
          selected: option.value == value,
          enabled: itemEnabled,
          cardStyle: cardStyle,
          activeColor: activeColor,
          onSelect: () => onChanged?.call(option.value),
        ),
      );
      if (i < options.length - 1) {
        items.add(
          direction == Axis.vertical
              ? SizedBox(height: spacing)
              : SizedBox(width: spacing),
        );
      }
    }

    if (direction == Axis.horizontal) {
      return Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: [
          for (final option in options)
            _BitsRadioTile<T>(
              option: option,
              selected: option.value == value,
              enabled: enabled && !option.disabled && onChanged != null,
              cardStyle: cardStyle,
              activeColor: activeColor,
              onSelect: () => onChanged?.call(option.value),
            ),
        ],
      );
    }

    return Column(
      crossAxisAlignment:
          cardStyle ? CrossAxisAlignment.stretch : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: items,
    );
  }
}

class _BitsRadioTile<T> extends StatefulWidget {
  const _BitsRadioTile({
    required this.option,
    required this.selected,
    required this.enabled,
    required this.cardStyle,
    required this.onSelect,
    this.activeColor,
  });

  final BitsRadioOption<T> option;
  final bool selected;
  final bool enabled;
  final bool cardStyle;
  final Color? activeColor;
  final VoidCallback onSelect;

  @override
  State<_BitsRadioTile<T>> createState() => _BitsRadioTileState<T>();
}

class _BitsRadioTileState<T> extends State<_BitsRadioTile<T>> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 180);
    final accent = widget.activeColor ?? theme.primary;

    final radioCircle = AnimatedContainer(
      duration: duration,
      curve: Curves.easeOutCubic,
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: theme.surface,
        border: Border.all(
          color: widget.selected
              ? accent
              : (_hovered && widget.enabled)
                  ? theme.borderStrong
                  : theme.border,
          width: widget.selected ? 2.0 : 1.5,
        ),
        boxShadow: [
          if (_focused)
            BoxShadow(
              color: accent.withValues(alpha: 0.34),
              blurRadius: 0,
              spreadRadius: 3,
            ),
        ],
      ),
      child: AnimatedScale(
        scale: widget.selected ? 1.0 : 0.0,
        duration: duration,
        curve: Curves.easeOutBack,
        child: Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: accent,
          ),
        ),
      ),
    );

    final content = Row(
      mainAxisSize: widget.cardStyle ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: widget.option.description != null
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        Padding(
          padding: EdgeInsets.only(
            top: widget.option.description != null ? 1.5 : 0,
          ),
          child: radioCircle,
        ),
        const SizedBox(width: 10),
        if (widget.option.icon != null) ...[
          Icon(
            widget.option.icon,
            size: 18,
            color: widget.selected ? accent : theme.mutedForeground,
          ),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.option.label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight:
                      widget.selected ? FontWeight.w600 : FontWeight.w500,
                  color: theme.foreground,
                  height: 1.3,
                ),
              ),
              if (widget.option.description != null) ...[
                const SizedBox(height: 2),
                Text(
                  widget.option.description!,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: theme.mutedForeground,
                    height: 1.35,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );

    final body = widget.cardStyle
        ? AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: widget.selected
                  ? accent.withValues(alpha: theme.isDark ? 0.12 : 0.07)
                  : (_hovered && widget.enabled)
                      ? theme.surfaceHover.withValues(alpha: 0.65)
                      : theme.surface,
              borderRadius: theme.borderRadiusMd,
              border: Border.all(
                color: widget.selected
                    ? accent
                    : (_hovered && widget.enabled)
                        ? theme.borderStrong
                        : theme.border,
                width: widget.selected ? 1.5 : 1.0,
              ),
            ),
            child: content,
          )
        : content;

    return FocusableActionDetector(
      enabled: widget.enabled,
      mouseCursor: widget.enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onShowHoverHighlight: (v) => setState(() => _hovered = v),
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
      },
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            if (widget.enabled) widget.onSelect();
            return null;
          },
        ),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.enabled ? widget.onSelect : null,
        child: Semantics(
          inMutuallyExclusiveGroup: true,
          checked: widget.selected,
          enabled: widget.enabled,
          label: widget.option.label,
          child: AnimatedOpacity(
            opacity: widget.enabled ? 1.0 : 0.45,
            duration: duration,
            child: body,
          ),
        ),
      ),
    );
  }
}
