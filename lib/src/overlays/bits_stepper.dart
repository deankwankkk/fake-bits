import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// A single step definition inside [BitsStepper].
@immutable
class BitsStep {
  const BitsStep({
    required this.title,
    required this.content,
    this.subtitle,
    this.icon,
    this.canProceed = true,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget content;
  final bool canProceed;
}

/// React Bits-inspired animated multi-step stepper with circular progress
/// indicators, animated connecting bars, directional content transitions,
/// and Back / Next / Complete controls.
class BitsStepper extends StatefulWidget {
  const BitsStepper({
    super.key,
    required this.steps,
    this.initialStep = 0,
    this.currentStep,
    this.onStepChanged,
    this.onCompleted,
    this.allowStepClick = true,
    this.showControls = true,
    this.backLabel = 'Back',
    this.nextLabel = 'Continue',
    this.completeLabel = 'Complete',
    this.accentColor,
    this.padding = const EdgeInsets.all(22),
  }) : assert(steps.length > 0, 'BitsStepper requires at least one step.');

  final List<BitsStep> steps;
  final int initialStep;

  /// Optional controlled step index (0-based). When null, [BitsStepper] manages
  /// its own step index starting at [initialStep].
  final int? currentStep;
  final ValueChanged<int>? onStepChanged;
  final VoidCallback? onCompleted;
  final bool allowStepClick;
  final bool showControls;
  final String backLabel;
  final String nextLabel;
  final String completeLabel;
  final Color? accentColor;
  final EdgeInsetsGeometry padding;

  @override
  State<BitsStepper> createState() => _BitsStepperState();
}

class _BitsStepperState extends State<BitsStepper> {
  late int _internalStep;
  int _direction = 1;
  bool _completed = false;

  int get _activeStep =>
      (widget.currentStep ?? _internalStep).clamp(0, widget.steps.length - 1);

  @override
  void initState() {
    super.initState();
    _internalStep = widget.initialStep.clamp(0, widget.steps.length - 1);
  }

  @override
  void didUpdateWidget(covariant BitsStepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentStep != null &&
        oldWidget.currentStep != null &&
        widget.currentStep != oldWidget.currentStep) {
      _direction = widget.currentStep! >= oldWidget.currentStep! ? 1 : -1;
      if (widget.currentStep! < widget.steps.length - 1) {
        _completed = false;
      }
    }
  }

  void _goToStep(int target) {
    final clamped = target.clamp(0, widget.steps.length - 1);
    if (clamped == _activeStep) return;
    setState(() {
      _direction = clamped > _activeStep ? 1 : -1;
      _completed = false;
      if (widget.currentStep == null) {
        _internalStep = clamped;
      }
    });
    widget.onStepChanged?.call(clamped);
  }

  void _handleNext() {
    final current = _activeStep;
    if (!widget.steps[current].canProceed) return;
    if (current < widget.steps.length - 1) {
      _goToStep(current + 1);
    } else {
      setState(() => _completed = true);
      widget.onCompleted?.call();
    }
  }

  void _handleBack() {
    if (_activeStep > 0) {
      _goToStep(_activeStep - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final accent = widget.accentColor ?? theme.primary;
    final activeIndex = _activeStep;
    final activeStep = widget.steps[activeIndex];
    final isLastStep = activeIndex == widget.steps.length - 1;

    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: theme.borderRadiusLg,
        border: Border.all(color: theme.border),
        boxShadow: theme.floatingShadow,
      ),
      child: Padding(
        padding: widget.padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildStepIndicators(
              theme: theme,
              accent: accent,
              activeIndex: activeIndex,
              disableAnimations: disableAnimations,
            ),
            const SizedBox(height: 18),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activeStep.title,
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w600,
                    color: theme.foreground,
                    letterSpacing: -0.2,
                  ),
                ),
                if (activeStep.subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    activeStep.subtitle!,
                    style: TextStyle(
                      fontSize: 13,
                      color: theme.mutedForeground,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            AnimatedSize(
              duration: disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: ClipRect(
                child: AnimatedSwitcher(
                  duration: disableAnimations
                      ? Duration.zero
                      : const Duration(milliseconds: 260),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    if (disableAnimations) return child;
                    final isIncoming =
                        child.key == ValueKey<int>(activeIndex);
                    final offset = isIncoming
                        ? Offset(0.1 * _direction, 0)
                        : Offset(-0.1 * _direction, 0);
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: offset,
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: KeyedSubtree(
                    key: ValueKey<int>(activeIndex),
                    child: SizedBox(
                      width: double.infinity,
                      child: activeStep.content,
                    ),
                  ),
                ),
              ),
            ),
            if (widget.showControls) ...[
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AnimatedOpacity(
                    duration: disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    opacity: activeIndex > 0 ? 1.0 : 0.0,
                    child: IgnorePointer(
                      ignoring: activeIndex == 0,
                      child: _StepperButton(
                        label: widget.backLabel,
                        isPrimary: false,
                        accent: accent,
                        enabled: activeIndex > 0,
                        onTap: _handleBack,
                      ),
                    ),
                  ),
                  _StepperButton(
                    label: isLastStep ? widget.completeLabel : widget.nextLabel,
                    isPrimary: true,
                    accent: accent,
                    enabled: activeStep.canProceed,
                    onTap: _handleNext,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStepIndicators({
    required BitsThemeData theme,
    required Color accent,
    required int activeIndex,
    required bool disableAnimations,
  }) {
    final rowChildren = <Widget>[];
    for (var i = 0; i < widget.steps.length; i++) {
      final isCompleted = i < activeIndex || (_completed && i == activeIndex);
      final isActive = i == activeIndex && !_completed;
      final step = widget.steps[i];

      rowChildren.add(
        _StepCircle(
          index: i,
          icon: step.icon,
          isActive: isActive,
          isCompleted: isCompleted,
          clickable: widget.allowStepClick,
          accent: accent,
          disableAnimations: disableAnimations,
          onTap: () => _goToStep(i),
        ),
      );

      if (i < widget.steps.length - 1) {
        final filled = i < activeIndex || _completed;
        rowChildren.add(
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Container(
                height: 3,
                decoration: BoxDecoration(
                  color: theme.border,
                  borderRadius: BorderRadius.circular(999),
                ),
                clipBehavior: Clip.antiAlias,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AnimatedFractionallySizedBox(
                    duration: disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 320),
                    curve: Curves.easeOutCubic,
                    widthFactor: filled ? 1.0 : 0.0,
                    child: Container(
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }
    }

    return Row(children: rowChildren);
  }
}

class _StepCircle extends StatefulWidget {
  const _StepCircle({
    required this.index,
    required this.icon,
    required this.isActive,
    required this.isCompleted,
    required this.clickable,
    required this.accent,
    required this.disableAnimations,
    required this.onTap,
  });

  final int index;
  final IconData? icon;
  final bool isActive;
  final bool isCompleted;
  final bool clickable;
  final Color accent;
  final bool disableAnimations;
  final VoidCallback onTap;

  @override
  State<_StepCircle> createState() => _StepCircleState();
}

class _StepCircleState extends State<_StepCircle> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final duration = widget.disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 240);

    final bgColor = widget.isCompleted || widget.isActive
        ? widget.accent
        : theme.secondary;

    final borderColor = widget.isCompleted || widget.isActive
        ? widget.accent
        : _hovered && widget.clickable
            ? theme.borderStrong
            : theme.border;

    return MouseRegion(
      cursor:
          widget.clickable ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.clickable ? widget.onTap : null,
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOutCubic,
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: bgColor,
            shape: BoxShape.circle,
            border: Border.all(color: borderColor, width: 1.5),
          ),
          alignment: Alignment.center,
          child: AnimatedSwitcher(
            duration: duration,
            transitionBuilder: (child, anim) => ScaleTransition(
              scale: anim,
              child: FadeTransition(opacity: anim, child: child),
            ),
            child: widget.isCompleted
                ? Icon(
                    Icons.check_rounded,
                    key: const ValueKey<String>('check'),
                    size: 17,
                    color: theme.primaryForeground,
                  )
                : widget.isActive
                    ? Container(
                        key: const ValueKey<String>('active-dot'),
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: theme.primaryForeground,
                          shape: BoxShape.circle,
                        ),
                      )
                    : widget.icon != null
                        ? Icon(
                            widget.icon,
                            key: ValueKey<String>('icon-${widget.index}'),
                            size: 15,
                            color: theme.mutedForeground,
                          )
                        : Text(
                            '${widget.index + 1}',
                            key: ValueKey<String>('num-${widget.index}'),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: theme.mutedForeground,
                            ),
                          ),
          ),
        ),
      ),
    );
  }
}

class _StepperButton extends StatefulWidget {
  const _StepperButton({
    required this.label,
    required this.isPrimary,
    required this.accent,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool isPrimary;
  final Color accent;
  final bool enabled;
  final VoidCallback onTap;

  @override
  State<_StepperButton> createState() => _StepperButtonState();
}

class _StepperButtonState extends State<_StepperButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final bg = !widget.enabled
        ? widget.accent.withValues(alpha: 0.0)
        : widget.isPrimary
            ? (_hovered
                ? widget.accent.withValues(alpha: 0.9)
                : widget.accent)
            : widget.accent.withValues(alpha: 0.0);

    final fg = !widget.enabled
        ? theme.mutedForeground.withValues(alpha: 0.45)
        : widget.isPrimary
            ? theme.primaryForeground
            : (_hovered ? theme.primary : theme.mutedForeground);

    return MouseRegion(
      cursor:
          widget.enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.enabled ? widget.onTap : null,
        child: AnimatedContainer(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            border: widget.isPrimary
                ? null
                : Border.all(
                    color: _hovered && widget.enabled
                        ? theme.primary.withValues(alpha: 0.65)
                        : theme.border,
                  ),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}
