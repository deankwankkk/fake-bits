import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';
import 'ai_visual_effects.dart';

/// Controller for [AiStreamingText] supporting play, pause, replay, and instant
/// completion.
class AiStreamingTextController extends ChangeNotifier {
  AiStreamingTextController({bool autoPlay = true}) : _isPlaying = autoPlay;

  bool _isPlaying;
  bool _isCompleted = false;
  double _progress = 0;
  int _replayVersion = 0;
  bool _forceComplete = false;

  bool get isPlaying => _isPlaying;
  bool get isCompleted => _isCompleted;
  double get progress => _progress;
  int get _version => _replayVersion;
  bool get _shouldComplete => _forceComplete;

  void play() {
    if (_isCompleted) {
      replay();
      return;
    }
    if (!_isPlaying) {
      _isPlaying = true;
      notifyListeners();
    }
  }

  void pause() {
    if (_isPlaying) {
      _isPlaying = false;
      notifyListeners();
    }
  }

  void toggle() {
    if (_isPlaying) {
      pause();
    } else {
      play();
    }
  }

  void replay() {
    _replayVersion++;
    _isCompleted = false;
    _forceComplete = false;
    _progress = 0;
    _isPlaying = true;
    notifyListeners();
  }

  void complete() {
    _forceComplete = true;
    _isPlaying = false;
    _isCompleted = true;
    _progress = 1.0;
    notifyListeners();
  }

  void _syncState({required double progress, required bool completed}) {
    final changed =
        (_progress - progress).abs() > 0.005 || _isCompleted != completed;
    _progress = progress.clamp(0.0, 1.0);
    _isCompleted = completed;
    if (completed) {
      _isPlaying = false;
    }
    if (changed) {
      notifyListeners();
    }
  }
}

/// Real-time token-by-token streaming text widget with glowing neural plasma
/// cursor, materializing trailing token emphasis, and optional live stream
/// telemetry controls.
class AiStreamingText extends StatefulWidget {
  const AiStreamingText({
    super.key,
    required this.text,
    this.controller,
    this.style,
    this.tokenInterval = const Duration(milliseconds: 42),
    this.wordFadeDuration = const Duration(milliseconds: 220),
    this.autoStart = true,
    this.showCursor = true,
    this.cursorColor,
    this.cursorWidth = 2.0,
    this.showControls = false,
    this.onCompleted,
  });

  final String text;
  final AiStreamingTextController? controller;
  final TextStyle? style;
  final Duration tokenInterval;
  final Duration wordFadeDuration;
  final bool autoStart;
  final bool showCursor;
  final Color? cursorColor;
  final double cursorWidth;

  /// When true, renders the streaming output inside a subtle neural ambient
  /// frame with a live stream telemetry strip & Play/Pause/Replay controls.
  final bool showControls;
  final VoidCallback? onCompleted;

  @override
  State<AiStreamingText> createState() => _AiStreamingTextState();
}

class _AiStreamingTextState extends State<AiStreamingText>
    with TickerProviderStateMixin {
  AiStreamingTextController? _internalController;
  late final Ticker _ticker;
  late final AnimationController _cursorController;
  late final AnimationController _ambientController;

  late List<String> _tokens;
  double _elapsedMs = 0;
  Duration? _lastTick;
  int _observedReplayVersion = 0;
  bool _completedFired = false;

  AiStreamingTextController get _controller =>
      widget.controller ?? _internalController!;

  double get _tokenIntervalMs =>
      widget.tokenInterval.inMicroseconds <= 0
          ? 1.0
          : widget.tokenInterval.inMicroseconds / 1000.0;

  double get _fadeMs =>
      widget.wordFadeDuration.inMicroseconds <= 0
          ? 1.0
          : widget.wordFadeDuration.inMicroseconds / 1000.0;

  double get _totalDurationMs =>
      _tokens.isEmpty ? 0 : (_tokens.length - 1) * _tokenIntervalMs + _fadeMs;

  bool get _isActivelyStreaming =>
      _controller.isPlaying &&
      _tokens.isNotEmpty &&
      _elapsedMs < _totalDurationMs;

  @override
  void initState() {
    super.initState();
    _tokens = _tokenize(widget.text);
    if (widget.controller == null) {
      _internalController =
          AiStreamingTextController(autoPlay: widget.autoStart);
    }
    _observedReplayVersion = _controller._version;
    _controller.addListener(_onControllerChanged);

    _cursorController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    )..repeat(reverse: true);

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    _ticker = createTicker(_onTick);
    if (_controller.isPlaying && _tokens.isNotEmpty) {
      _ticker.start();
      _ambientController.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      if (_ticker.isActive) {
        _ticker.stop();
        _lastTick = null;
      }
      if (_cursorController.isAnimating) {
        _cursorController.stop();
      }
      if (_ambientController.isAnimating) {
        _ambientController.stop();
      }
    } else {
      if (!_cursorController.isAnimating) {
        _cursorController.repeat(reverse: true);
      }
      _syncTicker();
    }
  }

  @override
  void didUpdateWidget(covariant AiStreamingText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_onControllerChanged);
      if (widget.controller == null && _internalController == null) {
        _internalController =
            AiStreamingTextController(autoPlay: widget.autoStart);
      }
      _observedReplayVersion = _controller._version;
      _controller.addListener(_onControllerChanged);
    }
    if (oldWidget.text != widget.text) {
      _tokens = _tokenize(widget.text);
      _elapsedMs = 0;
      _lastTick = null;
      _completedFired = false;
      _syncTicker();
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _internalController?.dispose();
    _ticker.dispose();
    _cursorController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

  List<String> _tokenize(String input) {
    if (input.isEmpty) return const [];
    final matches = RegExp(r'\S+\s*|\s+').allMatches(input);
    return matches.map((m) => m.group(0)!).toList(growable: false);
  }

  void _onControllerChanged() {
    if (_controller._version != _observedReplayVersion) {
      _observedReplayVersion = _controller._version;
      _elapsedMs = 0;
      _lastTick = null;
      _completedFired = false;
    }
    if (_controller._shouldComplete) {
      _elapsedMs = _totalDurationMs;
      _lastTick = null;
      if (!_completedFired) {
        _completedFired = true;
        widget.onCompleted?.call();
      }
    }
    _syncTicker();
    if (mounted) {
      setState(() {});
    }
  }

  void _syncTicker() {
    final disableAnimations =
        mounted ? (MediaQuery.maybeDisableAnimationsOf(context) ?? false) : false;
    final shouldRun = !disableAnimations && _isActivelyStreaming;
    if (shouldRun && !_ticker.isActive) {
      _lastTick = null;
      _ticker.start();
    } else if (!shouldRun && _ticker.isActive) {
      _ticker.stop();
      _lastTick = null;
    }

    if (shouldRun && !_ambientController.isAnimating) {
      _ambientController.repeat();
    } else if (!shouldRun && _ambientController.isAnimating) {
      _ambientController.stop();
    }
  }

  void _onTick(Duration elapsed) {
    if (_lastTick == null) {
      _lastTick = elapsed;
      return;
    }
    final dtMs = (elapsed - _lastTick!).inMicroseconds / 1000.0;
    _lastTick = elapsed;
    _elapsedMs += dtMs;

    final total = _totalDurationMs;
    final done = total <= 0 || _elapsedMs >= total;
    if (done) {
      _elapsedMs = total;
      _ticker.stop();
      _lastTick = null;
      if (_ambientController.isAnimating) {
        _ambientController.stop();
      }
      _controller._syncState(progress: 1.0, completed: true);
      if (!_completedFired) {
        _completedFired = true;
        widget.onCompleted?.call();
      }
    } else {
      _controller._syncState(
        progress: _elapsedMs / total,
        completed: false,
      );
    }

    if (mounted) {
      setState(() {});
    }
  }

  Color _readableAccent(Color color, bool isDark) {
    if (isDark) return color;
    final hsl = HSLColor.fromColor(color);
    return hsl.withLightness(math.min(hsl.lightness, 0.40)).toColor();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final baseStyle = TextStyle(
      color: theme.foreground,
      fontSize: 14,
      height: 1.62,
      letterSpacing: -0.1,
    ).merge(widget.style);

    final baseColor = baseStyle.color ?? theme.foreground;
    final cursorPrimary = widget.cursorColor ?? ai.cyan;
    final cursorSecondary = ai.violet;
    final fontSize = baseStyle.fontSize ?? 14;
    final readableCyan = _readableAccent(ai.cyan, theme.isDark);
    final readableEmerald = _readableAccent(ai.emerald, theme.isDark);

    final List<InlineSpan> spans = [];
    int revealedTokens = 0;

    if (disableAnimations || _controller._shouldComplete) {
      spans.add(TextSpan(text: widget.text, style: baseStyle));
      revealedTokens = _tokens.length;
    } else {
      final settledBuffer = StringBuffer();
      for (var i = 0; i < _tokens.length; i++) {
        final startMs = i * _tokenIntervalMs;
        if (_elapsedMs < startMs) break;
        revealedTokens = i + 1;
        final t = ((_elapsedMs - startMs) / _fadeMs).clamp(0.0, 1.0);
        if (t >= 0.999) {
          settledBuffer.write(_tokens[i]);
        } else {
          if (settledBuffer.isNotEmpty) {
            spans.add(TextSpan(text: settledBuffer.toString(), style: baseStyle));
            settledBuffer.clear();
          }
          final alpha = Curves.easeOut.transform(t);
          final glowStrength = (1.0 - Curves.easeOutCubic.transform(t));
          final tintedColor = Color.lerp(
            readableCyan,
            baseColor,
            Curves.easeOutCubic.transform(t),
          )!;
          spans.add(
            TextSpan(
              text: _tokens[i],
              style: baseStyle.copyWith(
                color: tintedColor.withValues(alpha: baseColor.a * alpha),
                shadows: glowStrength > 0.08
                    ? [
                        Shadow(
                          color: ai.cyan.withValues(
                            alpha: glowStrength * (theme.isDark ? 0.58 : 0.34),
                          ),
                          blurRadius: 9.0 * glowStrength,
                        ),
                        Shadow(
                          color: ai.violet.withValues(
                            alpha: glowStrength * (theme.isDark ? 0.36 : 0.18),
                          ),
                          blurRadius: 14.0 * glowStrength,
                        ),
                      ]
                    : null,
              ),
            ),
          );
        }
      }
      if (settledBuffer.isNotEmpty) {
        spans.add(TextSpan(text: settledBuffer.toString(), style: baseStyle));
      }
    }

    final isDone =
        disableAnimations || _tokens.isEmpty || _elapsedMs >= _totalDurationMs;
    final isStreaming = !isDone && _controller.isPlaying;
    final progress = _tokens.isEmpty
        ? 1.0
        : (isDone ? 1.0 : (revealedTokens / _tokens.length).clamp(0.0, 1.0));

    if (widget.showCursor && !disableAnimations && !isDone) {
      final cursorW = math.max(widget.cursorWidth, 2.5);
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: AnimatedBuilder(
            animation: _cursorController,
            builder: (context, _) {
              final pulse = Curves.easeInOut.transform(_cursorController.value);
              final opacity = 0.42 + 0.58 * pulse;
              return Opacity(
                opacity: opacity,
                child: Container(
                  width: cursorW,
                  height: fontSize * 1.18,
                  margin: const EdgeInsets.only(left: 2.0),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [cursorPrimary, cursorSecondary],
                    ),
                    borderRadius: BorderRadius.circular(99),
                    boxShadow: [
                      BoxShadow(
                        color: cursorPrimary.withValues(
                          alpha: (theme.isDark ? 0.65 : 0.45) * opacity,
                        ),
                        blurRadius: 8.0,
                        spreadRadius: 0.8,
                      ),
                      BoxShadow(
                        color: cursorSecondary.withValues(
                          alpha: (theme.isDark ? 0.40 : 0.25) * opacity,
                        ),
                        blurRadius: 14.0,
                        spreadRadius: 0.4,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      );
    }

    final textWidget = RichText(
      text: TextSpan(children: spans),
    );

    if (!widget.showControls) {
      return textWidget;
    }

    final statusColor = isStreaming
        ? ai.cyan
        : (isDone ? ai.emerald : theme.mutedForeground);
    final readableStatusColor = isStreaming
        ? readableCyan
        : (isDone ? readableEmerald : theme.mutedForeground);
    final statusLabel = isStreaming
        ? 'STREAMING'
        : (isDone ? 'COMPLETE' : 'PAUSED');

    final surfaceBase = Color.lerp(
      theme.surface,
      ai.surfaceTint,
      theme.isDark ? 0.62 : 0.48,
    )!;

    return AnimatedBuilder(
      animation: Listenable.merge([_ambientController, _cursorController]),
      builder: (context, child) {
        final borderIntensity = isStreaming
            ? (theme.isDark ? 0.72 : 0.54)
            : 0.0;
        final dotPulse = disableAnimations
            ? 0.7
            : Curves.easeInOut.transform(_cursorController.value);

        return CustomPaint(
          foregroundPainter: AiNeuralBorderPainter(
            progress: _ambientController.value,
            colors: ai.spectrum,
            radius: theme.borderRadiusLg,
            strokeWidth: 1.35,
            intensity: borderIntensity,
          ),
          child: ClipRRect(
            borderRadius: theme.borderRadiusLg,
            child: Container(
              decoration: BoxDecoration(
                color: surfaceBase,
                borderRadius: theme.borderRadiusLg,
                border: Border.all(
                  color: isStreaming
                      ? ai.cyan.withValues(alpha: theme.isDark ? 0.28 : 0.22)
                      : theme.border,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isStreaming && !disableAnimations)
                    SizedBox(
                      height: 2,
                      child: CustomPaint(
                        painter: AiScanLinePainter(
                          progress: _ambientController.value,
                          colors: [ai.cyan, ai.violet, ai.emerald],
                        ),
                      ),
                    )
                  else
                    const SizedBox(height: 2),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    child: textWidget,
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
                    decoration: BoxDecoration(
                      color: theme.isDark
                          ? Colors.black.withValues(alpha: 0.22)
                          : theme.surfaceElevated.withValues(alpha: 0.68),
                      border: Border(
                        top: BorderSide(
                          color: isStreaming
                              ? ai.cyan.withValues(alpha: 0.22)
                              : theme.border,
                        ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Live progress energy bar
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: SizedBox(
                            height: 4,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                ColoredBox(
                                  color: theme.border.withValues(
                                    alpha: theme.isDark ? 0.55 : 0.75,
                                  ),
                                ),
                                FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: progress.clamp(0.0, 1.0),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          ai.cyan,
                                          ai.violet,
                                          ai.emerald,
                                        ],
                                      ),
                                      boxShadow: isStreaming
                                          ? [
                                              BoxShadow(
                                                color: ai.cyan.withValues(
                                                  alpha: 0.55,
                                                ),
                                                blurRadius: 6,
                                              ),
                                            ]
                                          : null,
                                    ),
                                  ),
                                ),
                                if (isStreaming && !disableAnimations)
                                  CustomPaint(
                                    painter: AiScanLinePainter(
                                      progress: _ambientController.value,
                                      colors: [
                                        Colors.white.withValues(alpha: 0.85),
                                        ai.cyan,
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 9),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            // Status + token progress readout
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: statusColor,
                                    shape: BoxShape.circle,
                                    boxShadow: isStreaming
                                        ? [
                                            BoxShadow(
                                              color: statusColor.withValues(
                                                alpha: 0.45 + 0.45 * dotPulse,
                                              ),
                                              blurRadius: 7,
                                              spreadRadius: 1,
                                            ),
                                          ]
                                        : null,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  statusLabel,
                                  style: TextStyle(
                                    color: readableStatusColor,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.75,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6.5,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.surfaceElevated,
                                    borderRadius: BorderRadius.circular(5),
                                    border: Border.all(
                                      color: isStreaming
                                          ? ai.cyan.withValues(alpha: 0.28)
                                          : theme.border,
                                    ),
                                  ),
                                  child: Text(
                                    '$revealedTokens / ${_tokens.length} tokens',
                                    style: TextStyle(
                                      color: theme.mutedForeground,
                                      fontSize: 10.5,
                                      fontFamily: 'monospace',
                                      fontWeight: FontWeight.w500,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            // Play / Pause / Replay glass controls
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _MiniStreamControl(
                                  icon: _controller.isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  label:
                                      _controller.isPlaying ? 'Pause' : 'Play',
                                  accent: ai.cyan,
                                  active: _controller.isPlaying,
                                  onTap: _controller.toggle,
                                ),
                                const SizedBox(width: 6),
                                _MiniStreamControl(
                                  icon: Icons.replay_rounded,
                                  label: 'Replay',
                                  accent: ai.violet,
                                  onTap: _controller.replay,
                                ),
                              ],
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
  }
}

class _MiniStreamControl extends StatefulWidget {
  const _MiniStreamControl({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;
  final bool active;

  @override
  State<_MiniStreamControl> createState() => _MiniStreamControlState();
}

class _MiniStreamControlState extends State<_MiniStreamControl> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final fillColor = _hovered
        ? Color.lerp(
            theme.surfaceHover,
            widget.accent,
            theme.isDark ? 0.16 : 0.10,
          )!
        : (widget.active
            ? Color.lerp(
                theme.surfaceElevated,
                widget.accent,
                theme.isDark ? 0.12 : 0.08,
              )!
            : theme.surfaceElevated);

    final borderColor = _hovered
        ? widget.accent.withValues(alpha: theme.isDark ? 0.55 : 0.45)
        : (widget.active
            ? widget.accent.withValues(alpha: theme.isDark ? 0.35 : 0.28)
            : theme.border);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: theme.borderRadiusSm,
            border: Border.all(color: borderColor),
            boxShadow: _hovered
                ? [
                    BoxShadow(
                      color: widget.accent.withValues(
                        alpha: theme.isDark ? 0.22 : 0.12,
                      ),
                      blurRadius: 10,
                      spreadRadius: -2,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.icon,
                size: 13.5,
                color: _hovered || widget.active
                    ? (theme.isDark ? widget.accent : theme.foreground)
                    : theme.foreground,
              ),
              const SizedBox(width: 4.5),
              Text(
                widget.label,
                style: TextStyle(
                  color: theme.foreground,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
