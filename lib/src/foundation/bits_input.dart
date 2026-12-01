import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

/// Styled single-line input field with label, helper/error text, icons,
/// clearable button, obscure text toggle, and an animated focus ring.
class BitsInput extends StatefulWidget {
  const BitsInput({
    super.key,
    this.controller,
    this.focusNode,
    this.initialValue,
    this.label,
    this.hint,
    this.helperText,
    this.errorText,
    this.prefixIcon,
    this.suffixIcon,
    this.prefix,
    this.suffix,
    this.clearable = false,
    this.obscureText = false,
    this.showObscureToggle = true,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.maxLength,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? initialValue;
  final String? label;
  final String? hint;
  final String? helperText;
  final String? errorText;
  final IconData? prefixIcon;
  final IconData? suffixIcon;
  final Widget? prefix;
  final Widget? suffix;
  final bool clearable;
  final bool obscureText;
  final bool showObscureToggle;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;

  @override
  State<BitsInput> createState() => _BitsInputState();
}

class _BitsInputState extends State<BitsInput> {
  TextEditingController? _internalController;
  FocusNode? _internalFocusNode;
  bool _focused = false;
  bool _hovered = false;
  late bool _obscured;

  TextEditingController get _controller =>
      widget.controller ?? _internalController!;

  FocusNode get _focusNode => widget.focusNode ?? _internalFocusNode!;

  @override
  void initState() {
    super.initState();
    _obscured = widget.obscureText;
    if (widget.controller == null) {
      _internalController = TextEditingController(text: widget.initialValue);
    }
    if (widget.focusNode == null) {
      _internalFocusNode = FocusNode();
    }
    _focusNode.addListener(_onFocusChange);
    _controller.addListener(_onTextChange);
  }

  @override
  void didUpdateWidget(covariant BitsInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.obscureText != widget.obscureText) {
      _obscured = widget.obscureText;
    }
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _internalFocusNode)?.removeListener(_onFocusChange);
      if (widget.focusNode == null && _internalFocusNode == null) {
        _internalFocusNode = FocusNode();
      }
      _focusNode.addListener(_onFocusChange);
      _focused = _focusNode.hasFocus;
    }
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _internalController)?.removeListener(_onTextChange);
      if (widget.controller == null && _internalController == null) {
        _internalController = TextEditingController(text: widget.initialValue);
      }
      _controller.addListener(_onTextChange);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _controller.removeListener(_onTextChange);
    _internalFocusNode?.dispose();
    _internalController?.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (_focused != _focusNode.hasFocus) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  void _onTextChange() {
    if (widget.clearable) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 160);

    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    final ringColor = hasError ? theme.destructive : theme.primary;
    final borderColor = hasError
        ? theme.destructive
        : _focused
            ? theme.primary
            : (_hovered && widget.enabled)
                ? theme.borderStrong
                : theme.border;

    final showClear = widget.clearable &&
        widget.enabled &&
        !widget.readOnly &&
        _controller.text.isNotEmpty;
    final showObscure = widget.obscureText && widget.showObscureToggle;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: hasError ? theme.destructive : theme.foreground,
            ),
          ),
          const SizedBox(height: 8),
        ],
        MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: AnimatedOpacity(
            opacity: widget.enabled ? 1.0 : 0.55,
            duration: duration,
            child: AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 13),
              decoration: BoxDecoration(
                color: theme.surface,
                borderRadius: BorderRadius.circular(theme.radiusSm + 2),
                border: Border.all(
                  color: _focused && !hasError
                      ? borderColor.withValues(alpha: theme.isDark ? 0.85 : 0.72)
                      : borderColor,
                  width: _focused ? 1.25 : 1.0,
                ),
                boxShadow: _focused
                    ? [
                        BoxShadow(
                          color: ringColor.withValues(
                            alpha: theme.isDark ? 0.20 : 0.10,
                          ),
                          blurRadius: 8,
                          spreadRadius: 0,
                        ),
                      ]
                    : const [],
              ),
              child: Row(
                children: [
                  if (widget.prefix != null) ...[
                    widget.prefix!,
                    const SizedBox(width: 8),
                  ] else if (widget.prefixIcon != null) ...[
                    Icon(
                      widget.prefixIcon,
                      size: 17,
                      color: _focused ? theme.primary : theme.mutedForeground,
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      enabled: widget.enabled,
                      readOnly: widget.readOnly,
                      autofocus: widget.autofocus,
                      obscureText: _obscured,
                      keyboardType: widget.keyboardType,
                      textInputAction: widget.textInputAction,
                      inputFormatters: widget.inputFormatters,
                      maxLength: widget.maxLength,
                      onChanged: widget.onChanged,
                      onSubmitted: widget.onSubmitted,
                      onTap: widget.onTap,
                      cursorColor: theme.primary,
                      style: TextStyle(
                        fontSize: 14,
                        color: theme.foreground,
                        height: 1.25,
                      ),
                      decoration: InputDecoration(
                        isCollapsed: true,
                        border: InputBorder.none,
                        counterText: '',
                        hintText: widget.hint,
                        hintStyle: TextStyle(
                          fontSize: 14,
                          color: theme.mutedForeground.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  ),
                  if (showClear) ...[
                    const SizedBox(width: 4),
                    _InputAdornmentButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Clear',
                      color: theme.mutedForeground,
                      hoverColor: theme.foreground,
                      onTap: () {
                        _controller.clear();
                        widget.onChanged?.call('');
                      },
                    ),
                  ],
                  if (showObscure) ...[
                    const SizedBox(width: 4),
                    _InputAdornmentButton(
                      icon: _obscured
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      tooltip: _obscured ? 'Show' : 'Hide',
                      color: theme.mutedForeground,
                      hoverColor: theme.foreground,
                      onTap: () => setState(() => _obscured = !_obscured),
                    ),
                  ],
                  if (widget.suffix != null) ...[
                    const SizedBox(width: 8),
                    widget.suffix!,
                  ] else if (widget.suffixIcon != null) ...[
                    const SizedBox(width: 8),
                    Icon(
                      widget.suffixIcon,
                      size: 17,
                      color: theme.mutedForeground,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (hasError || widget.helperText != null) ...[
          const SizedBox(height: 6),
          Text(
            hasError ? widget.errorText! : widget.helperText!,
            style: TextStyle(
              fontSize: 12,
              color: hasError ? theme.destructive : theme.mutedForeground,
            ),
          ),
        ],
      ],
    );
  }
}

/// Multi-line text area with animated focus ring, helper/error text,
/// and an optional live character counter.
class BitsTextArea extends StatefulWidget {
  const BitsTextArea({
    super.key,
    this.controller,
    this.focusNode,
    this.initialValue,
    this.label,
    this.hint,
    this.helperText,
    this.errorText,
    this.minLines = 3,
    this.maxLines = 6,
    this.maxLength,
    this.showCounter = true,
    this.enabled = true,
    this.readOnly = false,
    this.onChanged,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? initialValue;
  final String? label;
  final String? hint;
  final String? helperText;
  final String? errorText;
  final int minLines;
  final int maxLines;
  final int? maxLength;
  final bool showCounter;
  final bool enabled;
  final bool readOnly;
  final ValueChanged<String>? onChanged;

  @override
  State<BitsTextArea> createState() => _BitsTextAreaState();
}

class _BitsTextAreaState extends State<BitsTextArea> {
  TextEditingController? _internalController;
  FocusNode? _internalFocusNode;
  bool _focused = false;
  bool _hovered = false;

  TextEditingController get _controller =>
      widget.controller ?? _internalController!;

  FocusNode get _focusNode => widget.focusNode ?? _internalFocusNode!;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _internalController = TextEditingController(text: widget.initialValue);
    }
    if (widget.focusNode == null) {
      _internalFocusNode = FocusNode();
    }
    _focusNode.addListener(_onFocusChange);
    _controller.addListener(_onTextChange);
  }

  @override
  void didUpdateWidget(covariant BitsTextArea oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _internalFocusNode)?.removeListener(_onFocusChange);
      if (widget.focusNode == null && _internalFocusNode == null) {
        _internalFocusNode = FocusNode();
      }
      _focusNode.addListener(_onFocusChange);
      _focused = _focusNode.hasFocus;
    }
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _internalController)?.removeListener(_onTextChange);
      if (widget.controller == null && _internalController == null) {
        _internalController = TextEditingController(text: widget.initialValue);
      }
      _controller.addListener(_onTextChange);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _controller.removeListener(_onTextChange);
    _internalFocusNode?.dispose();
    _internalController?.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (_focused != _focusNode.hasFocus) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  void _onTextChange() {
    if (widget.showCounter) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 160);

    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    final ringColor = hasError ? theme.destructive : theme.primary;
    final borderColor = hasError
        ? theme.destructive
        : _focused
            ? theme.primary
            : (_hovered && widget.enabled)
                ? theme.borderStrong
                : theme.border;

    final count = _controller.text.length;
    final counterLabel = widget.maxLength != null
        ? '$count / ${widget.maxLength}'
        : '$count';
    final nearLimit =
        widget.maxLength != null && count >= (widget.maxLength! * 0.9);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: hasError ? theme.destructive : theme.foreground,
            ),
          ),
          const SizedBox(height: 8),
        ],
        MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: AnimatedOpacity(
            opacity: widget.enabled ? 1.0 : 0.55,
            duration: duration,
            child: AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: theme.surface,
                borderRadius: BorderRadius.circular(theme.radiusSm + 2),
                border: Border.all(
                  color: _focused && !hasError
                      ? borderColor.withValues(alpha: theme.isDark ? 0.85 : 0.72)
                      : borderColor,
                  width: _focused ? 1.25 : 1.0,
                ),
                boxShadow: _focused
                    ? [
                        BoxShadow(
                          color: ringColor.withValues(
                            alpha: theme.isDark ? 0.20 : 0.10,
                          ),
                          blurRadius: 8,
                          spreadRadius: 0,
                        ),
                      ]
                    : const [],
              ),
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                enabled: widget.enabled,
                readOnly: widget.readOnly,
                minLines: widget.minLines,
                maxLines: widget.maxLines,
                maxLength: widget.maxLength,
                onChanged: widget.onChanged,
                cursorColor: theme.primary,
                style: TextStyle(
                  fontSize: 14,
                  color: theme.foreground,
                  height: 1.45,
                ),
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  counterText: '',
                  hintText: widget.hint,
                  hintStyle: TextStyle(
                    fontSize: 14,
                    color: theme.mutedForeground.withValues(alpha: 0.7),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (hasError || widget.helperText != null || widget.showCounter) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  hasError ? widget.errorText! : (widget.helperText ?? ''),
                  style: TextStyle(
                    fontSize: 12,
                    color: hasError ? theme.destructive : theme.mutedForeground,
                  ),
                ),
              ),
              if (widget.showCounter)
                Text(
                  counterLabel,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: nearLimit ? theme.warning : theme.mutedForeground,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _InputAdornmentButton extends StatefulWidget {
  const _InputAdornmentButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.hoverColor,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final Color hoverColor;
  final VoidCallback onTap;

  @override
  State<_InputAdornmentButton> createState() => _InputAdornmentButtonState();
}

class _InputAdornmentButtonState extends State<_InputAdornmentButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Icon(
              widget.icon,
              size: 16,
              color: _hovered ? widget.hoverColor : widget.color,
            ),
          ),
        ),
      ),
    );
  }
}
