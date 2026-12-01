import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

/// Animated verification / OTP code input slots with spring digit pops,
/// pulsing active caret, keyboard navigation, backspace, and full paste
/// support.
class CodeSlots extends StatefulWidget {
  const CodeSlots({
    super.key,
    this.length = 6,
    this.onCompleted,
    this.onChanged,
    this.obscure = false,
    this.slotSize = 48,
    this.spacing = 8,
    this.accentColor,
    this.autofocus = false,
    this.initialValue = '',
  });

  /// Number of character slots.
  final int length;

  /// Called once all [length] slots are filled.
  final ValueChanged<String>? onCompleted;

  /// Called on every input change.
  final ValueChanged<String>? onChanged;

  /// Masks entered characters with tactile dots when true.
  final bool obscure;

  /// Width and height of each code slot box.
  final double slotSize;

  /// Horizontal spacing between adjacent slots.
  final double spacing;

  /// Optional focus ring and caret accent color.
  final Color? accentColor;

  /// Requests focus automatically on mount when true.
  final bool autofocus;

  /// Optional initial code value.
  final String initialValue;

  @override
  State<CodeSlots> createState() => _CodeSlotsState();
}

class _CodeSlotsState extends State<CodeSlots> with TickerProviderStateMixin {
  late final TextEditingController _textController;
  late final FocusNode _focusNode;
  late final AnimationController _caretController;
  late final AnimationController _completeWaveController;
  final List<AnimationController> _slotPopControllers = [];

  String _previousText = '';
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    final safeInitial = _sanitize(widget.initialValue);
    _previousText = safeInitial;
    _textController = TextEditingController(text: safeInitial);
    _focusNode = FocusNode()..addListener(_handleFocusChange);

    _caretController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _completeWaveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    );

    _rebuildSlotControllers(widget.length, initialFilled: safeInitial.length);
  }

  void _rebuildSlotControllers(int count, {int initialFilled = 0}) {
    for (final c in _slotPopControllers) {
      c.dispose();
    }
    _slotPopControllers.clear();
    for (var i = 0; i < count; i++) {
      _slotPopControllers.add(
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 280),
          value: i < initialFilled ? 1.0 : 0.0,
        ),
      );
    }
  }

  @override
  void didUpdateWidget(CodeSlots oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.length != widget.length) {
      final trimmed = _sanitize(_textController.text);
      _textController.value = TextEditingValue(
        text: trimmed,
        selection: TextSelection.collapsed(offset: trimmed.length),
      );
      _previousText = trimmed;
      _rebuildSlotControllers(widget.length, initialFilled: trimmed.length);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    _textController.dispose();
    _caretController.dispose();
    _completeWaveController.dispose();
    for (final c in _slotPopControllers) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  String _sanitize(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toUpperCase();
    final maxLen = widget.length.clamp(1, 12);
    return cleaned.length > maxLen ? cleaned.substring(0, maxLen) : cleaned;
  }

  void _handleFocusChange() {
    if (!mounted) return;
    setState(() => _isFocused = _focusNode.hasFocus);
  }

  void _handleTextChanged(String raw) {
    final sanitized = _sanitize(raw);
    if (sanitized != raw) {
      _textController.value = TextEditingValue(
        text: sanitized,
        selection: TextSelection.collapsed(offset: sanitized.length),
      );
    }

    final prev = _previousText;
    _previousText = sanitized;

    // Trigger spring pop animations on newly filled or changed slots
    for (var i = 0; i < _slotPopControllers.length; i++) {
      final hadChar = i < prev.length;
      final hasChar = i < sanitized.length;
      final charChanged = hadChar && hasChar && prev[i] != sanitized[i];

      if (hasChar && (!hadChar || charChanged)) {
        if (_reduceMotion) {
          _slotPopControllers[i].value = 1.0;
        } else {
          _slotPopControllers[i].forward(from: 0.0);
        }
      } else if (!hasChar && hadChar) {
        _slotPopControllers[i].value = 0.0;
      }
    }

    setState(() {});
    widget.onChanged?.call(sanitized);

    if (sanitized.length == widget.length && prev.length < widget.length) {
      if (!_reduceMotion) {
        _completeWaveController.forward(from: 0.0);
      }
      widget.onCompleted?.call(sanitized);
    }
  }

  void _requestFocus() {
    _focusNode.requestFocus();
    final len = _textController.text.length;
    _textController.selection = TextSelection.collapsed(offset: len);
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final accent = widget.accentColor ?? theme.primary;
    final count = widget.length.clamp(1, 12);
    final text = _textController.text;
    final activeIndex =
        text.length < count ? text.length : (count - 1);
    final totalWidth = count * widget.slotSize + (count - 1) * widget.spacing;

    return MouseRegion(
      cursor: SystemMouseCursors.text,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _requestFocus,
        child: SizedBox(
          width: totalWidth,
          height: widget.slotSize,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Native hidden input handling keyboard, backspace & full paste
              Positioned.fill(
                child: Opacity(
                  opacity: 0.0,
                  child: TextField(
                    controller: _textController,
                    focusNode: _focusNode,
                    autofocus: widget.autofocus,
                    maxLength: count,
                    enableInteractiveSelection: true,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                      LengthLimitingTextInputFormatter(count),
                    ],
                    decoration: const InputDecoration(
                      counterText: '',
                      border: InputBorder.none,
                    ),
                    onChanged: _handleTextChanged,
                  ),
                ),
              ),

              // Visual machined code slots
              IgnorePointer(
                child: AnimatedBuilder(
                  animation: Listenable.merge([
                    _caretController,
                    _completeWaveController,
                    ..._slotPopControllers,
                  ]),
                  builder: (context, _) {
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < count; i++) ...[
                          if (i > 0) SizedBox(width: widget.spacing),
                          _buildSlot(
                            index: i,
                            count: count,
                            char: i < text.length ? text[i] : null,
                            isActive: _isFocused && i == activeIndex,
                            isComplete: text.length == count,
                            popProgress: i < _slotPopControllers.length
                                ? _slotPopControllers[i].value
                                : 1.0,
                            theme: theme,
                            accent: accent,
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSlot({
    required int index,
    required int count,
    required String? char,
    required bool isActive,
    required bool isComplete,
    required double popProgress,
    required BitsThemeData theme,
    required Color accent,
  }) {
    final hasChar = char != null;
    final radius = theme.borderRadiusMd;

    // Staggered completion wave pulse across all slots
    double waveLift = 0.0;
    if (_completeWaveController.isAnimating) {
      final slotPhase =
          (_completeWaveController.value * 1.45 - (index / math.max(1, count)) * 0.45)
              .clamp(0.0, 1.0);
      waveLift = math.sin(slotPhase * math.pi) * 4.5;
    }

    // Spring pop curve for incoming character
    final easedPop = Curves.easeOutBack.transform(popProgress.clamp(0.0, 1.0));
    final charScale = hasChar ? (0.45 + 0.55 * easedPop) : 0.0;
    final charOpacity = hasChar ? popProgress.clamp(0.0, 1.0) : 0.0;

    final borderColor = isComplete
        ? accent.withValues(alpha: 0.9)
        : isActive
            ? accent
            : hasChar
                ? theme.borderStrong
                : theme.border;

    final caretOpacity = _reduceMotion
        ? 1.0
        : (0.25 + 0.75 * Curves.easeInOutSine.transform(_caretController.value));

    return Transform.translate(
      offset: Offset(0, -waveLift),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        width: widget.slotSize,
        height: widget.slotSize,
        decoration: BoxDecoration(
          color: isActive
              ? (theme.isDark ? theme.surfaceHover : theme.surface)
              : theme.surfaceElevated,
          borderRadius: radius,
          border: Border.all(
            color: borderColor,
            width: isActive ? 1.6 : 1.0,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.22),
                    blurRadius: 10,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        child: Center(
          child: hasChar
              ? Opacity(
                  opacity: charOpacity,
                  child: Transform.scale(
                    scale: charScale,
                    child: widget.obscure
                        ? Container(
                            width: (widget.slotSize * 0.22).clamp(8.0, 14.0),
                            height: (widget.slotSize * 0.22).clamp(8.0, 14.0),
                            decoration: BoxDecoration(
                              color: theme.foreground,
                              shape: BoxShape.circle,
                            ),
                          )
                        : Text(
                            char,
                            style: TextStyle(
                              color: theme.foreground,
                              fontSize: (widget.slotSize * 0.42).clamp(15.0, 26.0),
                              fontWeight: FontWeight.w700,
                              height: 1.0,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                  ),
                )
              : (isActive
                  ? Opacity(
                      opacity: caretOpacity,
                      child: Container(
                        width: 2.0,
                        height: widget.slotSize * 0.44,
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(1.0),
                        ),
                      ),
                    )
                  : null),
        ),
      ),
    );
  }
}
