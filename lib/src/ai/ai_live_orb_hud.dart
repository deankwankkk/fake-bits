import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';
import 'ai_visual_effects.dart';

/// Spatial presence states for [AiLiveOrbHUD], inspired by Gemini Live and
/// ChatGPT Advanced Voice multimodal consoles.
enum AiOrbPresenceState {
  /// Serene ambient breathing while awaiting activation.
  idle,

  /// Inward acoustic ripples actively capturing user voice input.
  listening,

  /// Counter-rotating orbital prism rings during neural reasoning.
  thinking,

  /// Multi-harmonic radial pulses synchronized with synthesized speech.
  speaking,

  /// Optical HUD scanning reticle crosshairs for live camera/screen vision.
  vision,
}

/// Interactive tactile quick-action item rendered in the bottom dock of
/// [AiLiveOrbHUD].
@immutable
class AiOrbQuickAction {
  const AiOrbQuickAction({
    required this.icon,
    required this.label,
    this.active = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback? onTap;
}

/// Flagship Gemini Live / ChatGPT Advanced Voice spatial presence console.
///
/// Features:
/// - Floating top **Spatial Telemetry Arc / Header** with pulsing presence dot,
///   model readout chip, latency pill, and interactive 5-state switcher pills.
/// - Centerpiece **Interactive Multi-Layered Plasma-Glass Orb** rendered via
///   [CustomPainter]: morphing harmonic metaball silhouette, rotating internal
///   aurora swirl, specular caustic highlight, orbital telemetry tick ring with
///   scanner arc, and distinct kinetic signatures for every
///   [AiOrbPresenceState].
/// - Bottom **Floating Glass Live Caption Ribbon** and tactile **Quick Action
///   Dock** (`Mute`, `Vision`, `Interrupt`, `End` by default).
class AiLiveOrbHUD extends StatefulWidget {
  const AiLiveOrbHUD({
    super.key,
    this.state = AiOrbPresenceState.listening,
    this.onStateChanged,
    this.subtitle,
    this.latencyLabel = '148ms',
    this.modelName = 'Gemini Live · Multimodal',
    this.orbSize = 152,
    this.actions,
    this.onActionTap,
  });

  final AiOrbPresenceState state;
  final ValueChanged<AiOrbPresenceState>? onStateChanged;
  final String? subtitle;
  final String latencyLabel;
  final String modelName;
  final double orbSize;
  final List<AiOrbQuickAction>? actions;
  final ValueChanged<AiOrbQuickAction>? onActionTap;

  @override
  State<AiLiveOrbHUD> createState() => _AiLiveOrbHUDState();
}

class _AiLiveOrbHUDState extends State<AiLiveOrbHUD>
    with TickerProviderStateMixin {
  late AiOrbPresenceState _state;
  late final AnimationController _loopCtrl;
  late final AnimationController _tapPulseCtrl;

  bool _muted = false;
  bool _orbHovered = false;
  bool _animationsDisabled = false;

  @override
  void initState() {
    super.initState();
    _state = widget.state;
    _loopCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6400),
    );
    _tapPulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disabled = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _animationsDisabled = disabled;
    if (disabled) {
      if (_loopCtrl.isAnimating) {
        _loopCtrl.stop();
      }
      _loopCtrl.value = 0.25;
    } else if (!_loopCtrl.isAnimating) {
      _loopCtrl.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant AiLiveOrbHUD oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) {
      _state = widget.state;
      if (_state != AiOrbPresenceState.idle) {
        _muted = false;
      }
    }
  }

  @override
  void dispose() {
    _loopCtrl.dispose();
    _tapPulseCtrl.dispose();
    super.dispose();
  }

  void _setStateAndNotify(AiOrbPresenceState next) {
    if (_state != next) {
      setState(() {
        _state = next;
        if (next != AiOrbPresenceState.idle) {
          _muted = false;
        }
      });
    }
    if (!_animationsDisabled) {
      _tapPulseCtrl.forward(from: 0.0);
    }
    widget.onStateChanged?.call(next);
  }

  void _cycleState() {
    const values = AiOrbPresenceState.values;
    final next = values[(_state.index + 1) % values.length];
    _setStateAndNotify(next);
  }

  List<AiOrbQuickAction> _buildDefaultActions() {
    return [
      AiOrbQuickAction(
        icon: _muted ? Icons.mic_off_rounded : Icons.mic_rounded,
        label: _muted ? 'Muted' : 'Mute',
        active: _muted,
        onTap: () {
          setState(() => _muted = !_muted);
          if (_muted) {
            _setStateAndNotify(AiOrbPresenceState.idle);
          } else {
            _setStateAndNotify(AiOrbPresenceState.listening);
          }
        },
      ),
      AiOrbQuickAction(
        icon: Icons.videocam_rounded,
        label: 'Vision',
        active: _state == AiOrbPresenceState.vision,
        onTap: () {
          final next = _state == AiOrbPresenceState.vision
              ? AiOrbPresenceState.listening
              : AiOrbPresenceState.vision;
          _setStateAndNotify(next);
        },
      ),
      AiOrbQuickAction(
        icon: Icons.front_hand_rounded,
        label: 'Interrupt',
        active: _state == AiOrbPresenceState.thinking,
        onTap: () => _setStateAndNotify(AiOrbPresenceState.listening),
      ),
      AiOrbQuickAction(
        icon: Icons.call_end_rounded,
        label: 'End',
        active: false,
        onTap: () => _setStateAndNotify(AiOrbPresenceState.idle),
      ),
    ];
  }

  String _defaultSubtitleFor(AiOrbPresenceState s) => switch (s) {
        AiOrbPresenceState.idle =>
          'Standing by · Tap the plasma orb or choose a mode to begin.',
        AiOrbPresenceState.listening =>
          'Listening with spatial noise isolation · Speak naturally...',
        AiOrbPresenceState.thinking =>
          'Synthesizing multimodal context across audio & spatial frames...',
        AiOrbPresenceState.speaking =>
          '“I’ve aligned the telemetry grid and balanced contrast for both themes.”',
        AiOrbPresenceState.vision =>
          'Optical HUD locked · Analyzing live visual scene & UI hierarchy.',
      };

  String _stateLabel(AiOrbPresenceState s) => switch (s) {
        AiOrbPresenceState.idle => 'Idle',
        AiOrbPresenceState.listening => 'Listening',
        AiOrbPresenceState.thinking => 'Thinking',
        AiOrbPresenceState.speaking => 'Speaking',
        AiOrbPresenceState.vision => 'Vision',
      };

  Color _stateAccent(AiOrbPresenceState s, AiNeuralColors ai, BitsThemeData t) =>
      switch (s) {
        AiOrbPresenceState.idle => t.mutedForeground,
        AiOrbPresenceState.listening => ai.cyan,
        AiOrbPresenceState.thinking => ai.violet,
        AiOrbPresenceState.speaking => ai.emerald,
        AiOrbPresenceState.vision => Color.lerp(ai.cyan, ai.emerald, 0.5)!,
      };

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final isDark = theme.isDark;
    final stateColor = _stateAccent(_state, ai, theme);
    final caption = widget.subtitle ?? _defaultSubtitleFor(_state);
    final actions = widget.actions ?? _buildDefaultActions();
    final isActive = _state != AiOrbPresenceState.idle;

    final panelBg = isDark
        ? Color.lerp(theme.background, ai.surfaceTint, 0.72)!
        : Color.lerp(theme.surface, ai.surfaceTint, 0.48)!;
    final panelBorder = Color.lerp(
      theme.border,
      stateColor,
      isActive ? (isDark ? 0.34 : 0.28) : 0.12,
    )!;

    final radius = BorderRadius.circular(math.max(theme.radiusLg, 16.0));

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth.isFinite ? constraints.maxWidth : 520.0;
        final stageDiameter = math
            .min(widget.orbSize + 76.0, math.max(150.0, maxW - 36.0))
            .clamp(150.0, 290.0);
        final effectiveOrbSize = (stageDiameter - 72.0).clamp(84.0, widget.orbSize);

        return AnimatedBuilder(
          animation: Listenable.merge([_loopCtrl, _tapPulseCtrl]),
          builder: (context, _) {
            final t = _loopCtrl.value;
            final tapPulse = Curves.easeOutCubic.transform(_tapPulseCtrl.value);

            return Container(
              decoration: BoxDecoration(
                color: panelBg,
                borderRadius: radius,
                border: Border.all(color: panelBorder),
                boxShadow: [
                  BoxShadow(
                    color: stateColor.withValues(
                      alpha: isActive ? (isDark ? 0.16 : 0.10) : 0.04,
                    ),
                    blurRadius: isActive ? 28 : 14,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(
                  (math.max(theme.radiusLg, 16.0) - 1).clamp(0.0, 999.0),
                ),
                child: CustomPaint(
                  foregroundPainter: AiNeuralBorderPainter(
                    progress: t,
                    colors: [
                      stateColor,
                      ai.violet,
                      ai.cyan,
                      stateColor,
                    ],
                    radius: BorderRadius.circular(
                      (math.max(theme.radiusLg, 16.0) - 1).clamp(0.0, 999.0),
                    ),
                    strokeWidth: isActive ? 1.4 : 0.8,
                    intensity: isActive ? (isDark ? 0.72 : 0.48) : 0.14,
                  ),
                  child: Stack(
                    children: [
                      // Subtle spatial HUD radial atmosphere & telemetry horizon
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _SpatialBackdropPainter(
                            t: t,
                            state: _state,
                            ai: ai,
                            stateColor: stateColor,
                            isDark: isDark,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // 1. Top Floating Spatial Telemetry Arc / Header
                            _TelemetryHeader(
                              modelName: widget.modelName,
                              latencyLabel: widget.latencyLabel,
                              state: _state,
                              stateLabel: _stateLabel(_state),
                              stateColor: stateColor,
                              pulsePhase: t,
                              theme: theme,
                              ai: ai,
                            ),
                            const SizedBox(height: 12),

                            // Interactive 5-state telemetry pill bar
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final mode in AiOrbPresenceState.values)
                                  _StateModePill(
                                    label: _stateLabel(mode),
                                    icon: _iconForState(mode),
                                    selected: mode == _state,
                                    accent: _stateAccent(mode, ai, theme),
                                    theme: theme,
                                    onTap: () => _setStateAndNotify(mode),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            // 2. Centerpiece Multi-Layered Plasma-Glass Orb
                            Center(
                              child: MouseRegion(
                                cursor: SystemMouseCursors.click,
                                onEnter: (_) =>
                                    setState(() => _orbHovered = true),
                                onExit: (_) =>
                                    setState(() => _orbHovered = false),
                                child: GestureDetector(
                                  onTap: _cycleState,
                                  behavior: HitTestBehavior.opaque,
                                  child: AnimatedScale(
                                    scale: _orbHovered ? 1.035 : 1.0,
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOutCubic,
                                    child: RepaintBoundary(
                                      child: SizedBox(
                                        width: stageDiameter,
                                        height: stageDiameter,
                                        child: CustomPaint(
                                          painter: _LivePlasmaOrbPainter(
                                            t: t,
                                            tapPulse: _tapPulseCtrl.isAnimating
                                                ? tapPulse
                                                : 0.0,
                                            orbRadius: effectiveOrbSize * 0.48,
                                            state: _state,
                                            ai: ai,
                                            stateColor: stateColor,
                                            isDark: isDark,
                                            hovered: _orbHovered,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            // Subtle spatial mode caption hint
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Text(
                                  'Tap orb to cycle · ${_stateLabel(_state).toUpperCase()}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    letterSpacing: 1.1,
                                    fontWeight: FontWeight.w600,
                                    color: theme.mutedForeground
                                        .withValues(alpha: 0.85),
                                  ),
                                ),
                              ),
                            ),

                            // 3. Bottom Floating Glass Live Caption Ribbon
                            _LiveCaptionRibbon(
                              caption: caption,
                              state: _state,
                              stateColor: stateColor,
                              t: t,
                              theme: theme,
                              ai: ai,
                            ),
                            const SizedBox(height: 12),

                            // 4. Tactile Quick Action Dock
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final action in actions)
                                  _QuickActionButton(
                                    action: action,
                                    isEndAction: action.label.toLowerCase() ==
                                        'end',
                                    theme: theme,
                                    ai: ai,
                                    stateColor: stateColor,
                                    onPressed: () {
                                      action.onTap?.call();
                                      widget.onActionTap?.call(action);
                                    },
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  IconData _iconForState(AiOrbPresenceState s) => switch (s) {
        AiOrbPresenceState.idle => Icons.bedtime_outlined,
        AiOrbPresenceState.listening => Icons.graphic_eq_rounded,
        AiOrbPresenceState.thinking => Icons.auto_awesome_rounded,
        AiOrbPresenceState.speaking => Icons.spatial_audio_off_rounded,
        AiOrbPresenceState.vision => Icons.center_focus_weak_rounded,
      };
}

class _TelemetryHeader extends StatelessWidget {
  const _TelemetryHeader({
    required this.modelName,
    required this.latencyLabel,
    required this.state,
    required this.stateLabel,
    required this.stateColor,
    required this.pulsePhase,
    required this.theme,
    required this.ai,
  });

  final String modelName;
  final String latencyLabel;
  final AiOrbPresenceState state;
  final String stateLabel;
  final Color stateColor;
  final double pulsePhase;
  final BitsThemeData theme;
  final AiNeuralColors ai;

  @override
  Widget build(BuildContext context) {
    final isDark = theme.isDark;
    final pulse = 0.55 + 0.45 * math.sin(pulsePhase * math.pi * 4.0);
    final pillBg = isDark
        ? theme.surfaceElevated.withValues(alpha: 0.78)
        : theme.surface.withValues(alpha: 0.86);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: pillBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: Color.lerp(theme.border, stateColor, 0.24)!,
        ),
      ),
      child: Row(
        children: [
          // Live pulsing presence indicator
          SizedBox(
            width: 16,
            height: 16,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (state != AiOrbPresenceState.idle)
                  Container(
                    width: 10 + 5 * pulse,
                    height: 10 + 5 * pulse,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: stateColor.withValues(
                        alpha: (1.0 - pulse) * 0.42,
                      ),
                    ),
                  ),
                Container(
                  width: 7.5,
                  height: 7.5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: stateColor,
                    boxShadow: [
                      BoxShadow(
                        color: stateColor.withValues(alpha: 0.55),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    modelName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: theme.foreground,
                      letterSpacing: -0.1,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  flex: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: stateColor.withValues(alpha: isDark ? 0.18 : 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      stateLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? Color.lerp(stateColor, Colors.white, 0.25)!
                            : Color.lerp(stateColor, theme.foreground, 0.25)!,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Latency telemetry badge
          Flexible(
            flex: 0,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: theme.surfaceHover.withValues(alpha: isDark ? 0.7 : 0.9),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: theme.border.withValues(alpha: 0.8),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.bolt_rounded,
                      size: 11,
                      color: ai.emerald,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      latencyLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w600,
                        color: theme.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StateModePill extends StatefulWidget {
  const _StateModePill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.accent,
    required this.theme,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color accent;
  final BitsThemeData theme;
  final VoidCallback onTap;

  @override
  State<_StateModePill> createState() => _StateModePillState();
}

class _StateModePillState extends State<_StateModePill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = widget.theme.isDark;
    final bg = widget.selected
        ? widget.accent.withValues(alpha: isDark ? 0.22 : 0.14)
        : (_hovered
            ? widget.theme.surfaceHover.withValues(alpha: 0.85)
            : widget.theme.surfaceElevated.withValues(alpha: 0.55));
    final border = widget.selected
        ? widget.accent.withValues(alpha: isDark ? 0.65 : 0.50)
        : (_hovered
            ? widget.theme.borderStrong
            : widget.theme.border.withValues(alpha: 0.75));
    final fg = widget.selected
        ? (isDark
            ? Color.lerp(widget.accent, Colors.white, 0.35)!
            : Color.lerp(widget.accent, widget.theme.foreground, 0.32)!)
        : widget.theme.mutedForeground;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 12.5, color: fg),
              const SizedBox(width: 4.5),
              Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight:
                      widget.selected ? FontWeight.w600 : FontWeight.w500,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LiveCaptionRibbon extends StatelessWidget {
  const _LiveCaptionRibbon({
    required this.caption,
    required this.state,
    required this.stateColor,
    required this.t,
    required this.theme,
    required this.ai,
  });

  final String caption;
  final AiOrbPresenceState state;
  final Color stateColor;
  final double t;
  final BitsThemeData theme;
  final AiNeuralColors ai;

  @override
  Widget build(BuildContext context) {
    final isDark = theme.isDark;
    final bg = isDark
        ? theme.surfaceElevated.withValues(alpha: 0.72)
        : theme.surface.withValues(alpha: 0.88);
    final border = Color.lerp(
      theme.border,
      stateColor,
      state == AiOrbPresenceState.idle ? 0.12 : 0.32,
    )!;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: theme.borderRadiusMd,
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          // Mini reactive 3-bar audio/vision meter
          SizedBox(
            width: 16,
            height: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: List.generate(3, (i) {
                final active = state != AiOrbPresenceState.idle;
                final wave = active
                    ? (0.35 +
                        0.65 *
                            (0.5 +
                                0.5 *
                                    math.sin(
                                      t * math.pi * 6.0 + i * 1.4,
                                    )))
                    : 0.28;
                return Container(
                  width: 3,
                  height: 14 * wave,
                  decoration: BoxDecoration(
                    color: stateColor.withValues(alpha: active ? 0.92 : 0.45),
                    borderRadius: BorderRadius.circular(2),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: Text(
                caption,
                key: ValueKey(caption),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.38,
                  fontWeight: FontWeight.w500,
                  color: theme.foreground,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionButton extends StatefulWidget {
  const _QuickActionButton({
    required this.action,
    required this.isEndAction,
    required this.theme,
    required this.ai,
    required this.stateColor,
    required this.onPressed,
  });

  final AiOrbQuickAction action;
  final bool isEndAction;
  final BitsThemeData theme;
  final AiNeuralColors ai;
  final Color stateColor;
  final VoidCallback onPressed;

  @override
  State<_QuickActionButton> createState() => _QuickActionButtonState();
}

class _QuickActionButtonState extends State<_QuickActionButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final isDark = theme.isDark;
    final accent =
        widget.isEndAction ? theme.destructive : widget.stateColor;
    final active = widget.action.active;

    final bg = active
        ? accent.withValues(alpha: isDark ? 0.24 : 0.15)
        : widget.isEndAction
            ? theme.destructive.withValues(
                alpha: _hovered
                    ? (isDark ? 0.24 : 0.16)
                    : (isDark ? 0.12 : 0.08),
              )
            : (_hovered
                ? theme.surfaceHover
                : theme.surfaceElevated.withValues(alpha: 0.78));

    final border = active
        ? accent.withValues(alpha: isDark ? 0.75 : 0.55)
        : widget.isEndAction
            ? theme.destructive.withValues(alpha: _hovered ? 0.6 : 0.32)
            : (_hovered ? theme.borderStrong : theme.border);

    final fg = active
        ? (isDark
            ? Color.lerp(accent, Colors.white, 0.35)!
            : Color.lerp(accent, theme.foreground, 0.25)!)
        : widget.isEndAction
            ? theme.destructive
            : theme.foreground;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 170),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: border),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: active ? 0.24 : 0.0),
                blurRadius: active ? 12 : 0,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.action.icon, size: 15, color: fg),
              const SizedBox(width: 6),
              Text(
                widget.action.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Subtle ambient HUD backdrop behind the orb console.
class _SpatialBackdropPainter extends CustomPainter {
  const _SpatialBackdropPainter({
    required this.t,
    required this.state,
    required this.ai,
    required this.stateColor,
    required this.isDark,
  });

  final double t;
  final AiOrbPresenceState state;
  final AiNeuralColors ai;
  final Color stateColor;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.48);
    final maxR = math.max(size.width, size.height) * 0.65;

    // Soft radial ambient glow
    final glowAlpha = switch (state) {
      AiOrbPresenceState.idle => isDark ? 0.08 : 0.05,
      AiOrbPresenceState.speaking => isDark ? 0.22 : 0.14,
      AiOrbPresenceState.vision => isDark ? 0.18 : 0.11,
      _ => isDark ? 0.16 : 0.10,
    };

    canvas.drawCircle(
      center,
      maxR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            stateColor.withValues(alpha: glowAlpha),
            ai.violet.withValues(alpha: glowAlpha * 0.42),
            stateColor.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: maxR)),
    );

    // Subtle spatial dot matrix in vision/thinking states
    if (state == AiOrbPresenceState.vision ||
        state == AiOrbPresenceState.thinking) {
      final dotPaint = Paint()
        ..color = stateColor.withValues(alpha: isDark ? 0.12 : 0.10);
      const step = 22.0;
      for (double x = step * 0.5; x < size.width; x += step) {
        for (double y = step * 0.5; y < size.height; y += step) {
          final dist = (Offset(x, y) - center).distance;
          if (dist < maxR * 0.72) {
            canvas.drawCircle(Offset(x, y), 0.9, dotPaint);
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SpatialBackdropPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.state != state ||
      oldDelegate.stateColor != stateColor ||
      oldDelegate.isDark != isDark;
}

/// Multi-layered plasma-glass orb painter with distinct kinetic signatures
/// across all 5 [AiOrbPresenceState] modes.
class _LivePlasmaOrbPainter extends CustomPainter {
  const _LivePlasmaOrbPainter({
    required this.t,
    required this.tapPulse,
    required this.orbRadius,
    required this.state,
    required this.ai,
    required this.stateColor,
    required this.isDark,
    required this.hovered,
  });

  final double t;
  final double tapPulse;
  final double orbRadius;
  final AiOrbPresenceState state;
  final AiNeuralColors ai;
  final Color stateColor;
  final bool isDark;
  final bool hovered;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final phase = t * math.pi * 2.0;
    final baseR = orbRadius;

    // 1. State-specific outer kinetic field (ripples, orbits, reticle)
    _paintKineticField(canvas, center, baseR, phase);

    // 2. Orbital telemetry tick ring + rotating scanner arc
    _paintTelemetryRing(canvas, center, baseR, phase);

    // 3. Tap confirmation ripple
    if (tapPulse > 0.001 && tapPulse < 0.999) {
      final pulseR = baseR * (1.02 + tapPulse * 0.55);
      canvas.drawCircle(
        center,
        pulseR,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0 * (1.0 - tapPulse)
          ..color = stateColor.withValues(alpha: (1.0 - tapPulse) * 0.65),
      );
    }

    // 4. Morphing harmonic metaball silhouette
    final blobPath = _buildMetaballPath(center, baseR, phase);

    // Outer ambient bloom tightly hugging the orb
    final bloomR = baseR * (hovered ? 1.48 : 1.38);
    canvas.drawCircle(
      center,
      bloomR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            stateColor.withValues(alpha: isDark ? 0.36 : 0.22),
            ai.violet.withValues(alpha: isDark ? 0.16 : 0.10),
            stateColor.withValues(alpha: 0.0),
          ],
          stops: const [0.2, 0.62, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: bloomR)),
    );

    canvas.save();
    canvas.clipPath(blobPath);

    final blobRect = Rect.fromCircle(center: center, radius: baseR * 1.25);

    // Primary rotating aurora plasma swirl
    final swirlColors = switch (state) {
      AiOrbPresenceState.idle => [
          Color.lerp(ai.cyan, ai.violet, 0.35)!.withValues(alpha: 0.78),
          ai.violet.withValues(alpha: 0.72),
          ai.cyan.withValues(alpha: 0.78),
          Color.lerp(ai.cyan, ai.violet, 0.35)!.withValues(alpha: 0.78),
        ],
      AiOrbPresenceState.listening => [
          ai.cyan,
          ai.violet,
          ai.emerald,
          ai.cyan,
        ],
      AiOrbPresenceState.thinking => [
          ai.violet,
          ai.cyan,
          Color.lerp(ai.violet, ai.emerald, 0.4)!,
          ai.violet,
        ],
      AiOrbPresenceState.speaking => [
          ai.emerald,
          ai.cyan,
          ai.violet,
          ai.emerald,
        ],
      AiOrbPresenceState.vision => [
          ai.emerald,
          ai.cyan,
          Color.lerp(ai.cyan, ai.violet, 0.45)!,
          ai.emerald,
        ],
    };

    canvas.drawRect(
      blobRect,
      Paint()
        ..shader = SweepGradient(
          colors: swirlColors,
          transform: GradientRotation(
            phase * (state == AiOrbPresenceState.speaking ? 2.0 : 1.0),
          ),
        ).createShader(blobRect),
    );

    // Secondary counter-rotating internal plasma cloud
    final swirlCenter = Offset(
      center.dx + math.cos(-phase * 1.5) * baseR * 0.24,
      center.dy + math.sin(-phase * 1.5) * baseR * 0.24,
    );
    canvas.drawCircle(
      swirlCenter,
      baseR * 0.92,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: state == AiOrbPresenceState.speaking ? 0.56 : 0.36),
            stateColor.withValues(alpha: 0.38),
            ai.violet.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(Rect.fromCircle(center: swirlCenter, radius: baseR * 0.92)),
    );

    // Deep liquid glass core shading for 3D spherical volume
    canvas.drawRect(
      blobRect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.34, -0.36),
          radius: 1.05,
          colors: [
            Colors.white.withValues(alpha: 0.48),
            Colors.white.withValues(alpha: 0.06),
            Colors.black.withValues(alpha: isDark ? 0.34 : 0.18),
          ],
          stops: const [0.0, 0.46, 1.0],
        ).createShader(blobRect),
    );

    // Vision optical scanline sweep inside the glass lens
    if (state == AiOrbPresenceState.vision) {
      final scanY = center.dy - baseR + (baseR * 2.0) * ((t * 2.0) % 1.0);
      final scanRect = Rect.fromLTWH(
        center.dx - baseR * 1.2,
        scanY - 8,
        baseR * 2.4,
        16,
      );
      canvas.drawRect(
        scanRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: 0.0),
              Colors.white.withValues(alpha: 0.55),
              Colors.white.withValues(alpha: 0.0),
            ],
          ).createShader(scanRect),
      );
    }

    // Specular caustic top-left glass crescent highlight
    final specCenter = Offset(
      center.dx - baseR * 0.30,
      center.dy - baseR * 0.32,
    );
    canvas.save();
    canvas.translate(specCenter.dx, specCenter.dy);
    canvas.rotate(-0.62);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: baseR * 0.58,
        height: baseR * 0.28,
      ),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.72),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromCenter(
            center: Offset.zero,
            width: baseR * 0.58,
            height: baseR * 0.28,
          ),
        ),
    );
    canvas.restore();

    // Bottom caustic bounce light
    final causticCenter = Offset(
      center.dx + baseR * 0.24,
      center.dy + baseR * 0.38,
    );
    canvas.drawCircle(
      causticCenter,
      baseR * 0.34,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.34),
            stateColor.withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromCircle(center: causticCenter, radius: baseR * 0.34),
        ),
    );

    // Inner neural core emblem
    _paintCoreEmblem(canvas, center, baseR, phase);

    canvas.restore();

    // Crisp specular glass Fresnel rim around the organic silhouette
    canvas.drawPath(
      blobPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: isDark ? 0.62 : 0.78),
            stateColor.withValues(alpha: 0.36),
            Colors.white.withValues(alpha: 0.20),
          ],
        ).createShader(blobRect),
    );
  }

  Path _buildMetaballPath(Offset center, double baseR, double phase) {
    final (amp, freqA, freqB, breath) = switch (state) {
      AiOrbPresenceState.idle => (0.022, 2.0, 3.0, 0.025 * math.sin(phase)),
      AiOrbPresenceState.listening => (
          0.048,
          3.0,
          4.0,
          0.03 * math.sin(phase * 2.0),
        ),
      AiOrbPresenceState.thinking => (
          0.056,
          4.0,
          3.0,
          0.02 * math.cos(phase * 2.0),
        ),
      AiOrbPresenceState.speaking => (
          0.092,
          5.0,
          3.0,
          0.055 * math.sin(phase * 3.0),
        ),
      AiOrbPresenceState.vision => (
          0.020,
          4.0,
          2.0,
          0.014 * math.sin(phase * 2.0),
        ),
    };

    final path = Path();
    const segments = 64;
    for (int i = 0; i <= segments; i++) {
      final a = (i / segments) * math.pi * 2.0;
      final wave = math.sin(a * freqA + phase * 2.0) * amp +
          math.cos(a * freqB - phase * 1.5) * (amp * 0.65);
      final rad = baseR * (1.0 + breath + wave);
      final p = Offset(
        center.dx + math.cos(a) * rad,
        center.dy + math.sin(a) * rad,
      );
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    return path;
  }

  void _paintTelemetryRing(
    Canvas canvas,
    Offset center,
    double baseR,
    double phase,
  ) {
    final ringR = baseR * 1.24;
    const tickCount = 48;
    final tickPaint = Paint()..strokeCap = StrokeCap.round;

    for (int i = 0; i < tickCount; i++) {
      final a = (i / tickCount) * math.pi * 2.0;
      final isMajor = i % 6 == 0;
      final len = isMajor ? 5.5 : 2.6;
      final p0 = Offset(
        center.dx + math.cos(a) * ringR,
        center.dy + math.sin(a) * ringR,
      );
      final p1 = Offset(
        center.dx + math.cos(a) * (ringR + len),
        center.dy + math.sin(a) * (ringR + len),
      );
      tickPaint
        ..strokeWidth = isMajor ? 1.3 : 0.9
        ..color = stateColor.withValues(
          alpha: isMajor ? (isDark ? 0.50 : 0.42) : (isDark ? 0.22 : 0.18),
        );
      canvas.drawLine(p0, p1, tickPaint);
    }

    // Rotating luminous scanner arc along the telemetry track
    final speed = switch (state) {
      AiOrbPresenceState.idle => 0.5,
      AiOrbPresenceState.listening => 1.0,
      AiOrbPresenceState.thinking => 2.0,
      AiOrbPresenceState.speaking => 1.5,
      AiOrbPresenceState.vision => 1.5,
    };
    final arcRect = Rect.fromCircle(center: center, radius: ringR + 2.5);
    canvas.drawArc(
      arcRect,
      phase * speed,
      math.pi * 0.42,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: 0,
          endAngle: math.pi * 0.44,
          colors: [
            stateColor.withValues(alpha: 0.0),
            stateColor.withValues(alpha: 0.92),
          ],
          transform: GradientRotation(phase * speed),
        ).createShader(arcRect),
    );
  }

  void _paintKineticField(
    Canvas canvas,
    Offset center,
    double baseR,
    double phase,
  ) {
    switch (state) {
      case AiOrbPresenceState.idle:
        final breath = 0.5 + 0.5 * math.sin(phase);
        canvas.drawCircle(
          center,
          baseR * (1.12 + 0.06 * breath),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0
            ..color = stateColor.withValues(alpha: 0.16 + 0.10 * breath),
        );

      case AiOrbPresenceState.listening:
        // Inward acoustic ripples converging toward the orb
        for (int i = 0; i < 3; i++) {
          final progress = ((t * 1.8) + i / 3.0) % 1.0;
          final r = baseR * (1.58 - progress * 0.54);
          final fade = math.sin(progress * math.pi);
          canvas.drawCircle(
            center,
            r,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.4
              ..color = ai.cyan.withValues(alpha: fade * (isDark ? 0.52 : 0.40)),
          );
        }

      case AiOrbPresenceState.thinking:
        // Counter-rotating tilted orbital rings with photon beads
        for (int orbit = 0; orbit < 2; orbit++) {
          final tilt = orbit == 0 ? 0.48 : -0.48;
          final dir = orbit == 0 ? 1.0 : -1.0;
          final orbAngle = phase * 2.0 * dir + orbit * 1.4;
          final rx = baseR * 1.44;
          final ry = baseR * 0.62;
          canvas.save();
          canvas.translate(center.dx, center.dy);
          canvas.rotate(tilt);
          canvas.drawOval(
            Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.3
              ..color = (orbit == 0 ? ai.violet : ai.cyan).withValues(
                alpha: isDark ? 0.48 : 0.36,
              ),
          );
          final bx = math.cos(orbAngle) * rx;
          final by = math.sin(orbAngle) * ry;
          canvas.drawCircle(
            Offset(bx, by),
            3.4,
            Paint()..color = orbit == 0 ? ai.cyan : ai.violet,
          );
          canvas.drawCircle(
            Offset(bx, by),
            7.5,
            Paint()
              ..color = (orbit == 0 ? ai.cyan : ai.violet)
                  .withValues(alpha: 0.32),
          );
          canvas.restore();
        }

      case AiOrbPresenceState.speaking:
        // Multi-harmonic radial waveform ring + outward pulse waves
        for (int w = 0; w < 2; w++) {
          final progress = ((t * 2.4) + w * 0.5) % 1.0;
          final r = baseR * (1.06 + progress * 0.56);
          canvas.drawCircle(
            center,
            r,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.8 * (1.0 - progress)
              ..color = ai.emerald.withValues(
                alpha: (1.0 - progress) * (isDark ? 0.56 : 0.44),
              ),
          );
        }
        final wavePath = Path();
        const segs = 72;
        for (int i = 0; i <= segs; i++) {
          final a = (i / segs) * math.pi * 2.0;
          final h = math.sin(a * 6 + phase * 4.0) * 6.0 +
              math.cos(a * 9 - phase * 3.0) * 3.5;
          final r = baseR * 1.36 + h;
          final p = Offset(
            center.dx + math.cos(a) * r,
            center.dy + math.sin(a) * r,
          );
          if (i == 0) {
            wavePath.moveTo(p.dx, p.dy);
          } else {
            wavePath.lineTo(p.dx, p.dy);
          }
        }
        wavePath.close();
        canvas.drawPath(
          wavePath,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = ai.cyan.withValues(alpha: isDark ? 0.55 : 0.42),
        );

      case AiOrbPresenceState.vision:
        // Optical HUD scanning reticle crosshairs + corner framing brackets
        final reticleR = baseR * 1.46;
        final bracketPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round
          ..color = stateColor.withValues(alpha: isDark ? 0.85 : 0.72);

        // 4 optical corner brackets
        const bracketAngles = [
          math.pi * 0.25,
          math.pi * 0.75,
          math.pi * 1.25,
          math.pi * 1.75,
        ];
        final frameRect = Rect.fromCircle(center: center, radius: reticleR);
        for (final a in bracketAngles) {
          canvas.drawArc(
            frameRect,
            a - 0.16,
            0.32,
            false,
            bracketPaint,
          );
        }

        // 4 cardinal crosshair hairlines
        final crossPaint = Paint()
          ..strokeWidth = 1.3
          ..strokeCap = StrokeCap.round
          ..color = stateColor.withValues(alpha: isDark ? 0.70 : 0.58);
        for (int i = 0; i < 4; i++) {
          final a = i * math.pi * 0.5;
          final p0 = Offset(
            center.dx + math.cos(a) * (baseR * 1.08),
            center.dy + math.sin(a) * (baseR * 1.08),
          );
          final p1 = Offset(
            center.dx + math.cos(a) * (reticleR + 6),
            center.dy + math.sin(a) * (reticleR + 6),
          );
          canvas.drawLine(p0, p1, crossPaint);
        }

        // Rotating optical radar wedge
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: reticleR - 2),
          phase * 1.5,
          0.65,
          true,
          Paint()
            ..shader = SweepGradient(
              startAngle: 0,
              endAngle: 0.65,
              colors: [
                stateColor.withValues(alpha: 0.0),
                stateColor.withValues(alpha: isDark ? 0.20 : 0.14),
              ],
              transform: GradientRotation(phase * 1.5),
            ).createShader(frameRect),
        );
    }
  }

  void _paintCoreEmblem(
    Canvas canvas,
    Offset center,
    double baseR,
    double phase,
  ) {
    if (state == AiOrbPresenceState.vision) {
      // Optical focus iris ring inside the orb
      final irisR = baseR * (0.28 + 0.03 * math.sin(phase * 2.0));
      canvas.drawCircle(
        center,
        irisR,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = Colors.white.withValues(alpha: 0.86),
      );
      canvas.drawCircle(
        center,
        irisR * 0.34,
        Paint()..color = Colors.white.withValues(alpha: 0.92),
      );
      return;
    }

    // Crisp 4-point neural sparkle core
    final sr = baseR *
        (state == AiOrbPresenceState.speaking ? 0.32 : 0.25) *
        (1.0 + 0.08 * math.sin(phase * 2.0));
    final inner = sr * 0.22;
    final spark = Path()
      ..moveTo(center.dx, center.dy - sr)
      ..quadraticBezierTo(
        center.dx + inner * 0.4,
        center.dy - inner * 0.4,
        center.dx + sr,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx + inner * 0.4,
        center.dy + inner * 0.4,
        center.dx,
        center.dy + sr,
      )
      ..quadraticBezierTo(
        center.dx - inner * 0.4,
        center.dy + inner * 0.4,
        center.dx - sr,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx - inner * 0.4,
        center.dy - inner * 0.4,
        center.dx,
        center.dy - sr,
      )
      ..close();

    canvas.drawPath(
      spark,
      Paint()
        ..color = Colors.white.withValues(
          alpha: state == AiOrbPresenceState.idle ? 0.65 : 0.94,
        ),
    );
  }

  @override
  bool shouldRepaint(covariant _LivePlasmaOrbPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.tapPulse != tapPulse ||
      oldDelegate.orbRadius != orbRadius ||
      oldDelegate.state != state ||
      oldDelegate.stateColor != stateColor ||
      oldDelegate.isDark != isDark ||
      oldDelegate.hovered != hovered;
}
