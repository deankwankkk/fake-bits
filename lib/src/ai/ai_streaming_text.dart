import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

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

/// Real-time token-by-token streaming text widget with blinking cursor,
/// smooth per-word fade-in, and optional play/pause/replay controller support.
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

  /// When true, renders a compact inline Play/Pause & Replay toolbar below the
  /// streaming text.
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

  @override
  void initState() {
    super.initState();
    _tokens = _tokenize(widget.text);
    if (widget.controller == null) {
      _internalController = AiStreamingTextController(autoPlay: widget.autoStart);
    }
    _observedReplayVersion = _controller._version;
    _controller.addListener(_onControllerChanged);

    _cursorController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    )..repeat(reverse: true);

    _ticker = createTicker(_onTick);
    if (_controller.isPlaying && _tokens.isNotEmpty) {
      _ticker.start();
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
    final shouldRun = _controller.isPlaying &&
        _tokens.isNotEmpty &&
        _elapsedMs < _totalDurationMs;
    if (shouldRun && !_ticker.isActive) {
      _lastTick = null;
      _ticker.start();
    } else if (!shouldRun && _ticker.isActive) {
      _ticker.stop();
      _lastTick = null;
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

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final baseStyle = TextStyle(
      color: theme.foreground,
      fontSize: 14,
      height: 1.6,
      letterSpacing: -0.1,
    ).merge(widget.style);

    final baseColor = baseStyle.color ?? theme.foreground;
    final cursorColor = widget.cursorColor ?? theme.primary;
    final fontSize = baseStyle.fontSize ?? 14;

    final List<InlineSpan> spans = [];

    if (disableAnimations || _controller._shouldComplete) {
      spans.add(TextSpan(text: widget.text, style: baseStyle));
    } else {
      for (var i = 0; i < _tokens.length; i++) {
        final startMs = i * _tokenIntervalMs;
        if (_elapsedMs < startMs) break;
        final t = ((_elapsedMs - startMs) / _fadeMs).clamp(0.0, 1.0);
        final alpha = Curves.easeOut.transform(t);
        spans.add(
          TextSpan(
            text: _tokens[i],
            style: baseStyle.copyWith(
              color: baseColor.withValues(alpha: baseColor.a * alpha),
            ),
          ),
        );
      }
    }

    final isDone =
        disableAnimations || _tokens.isEmpty || _elapsedMs >= _totalDurationMs;

    if (widget.showCursor && !disableAnimations && !isDone) {
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: FadeTransition(
            opacity: _cursorController,
            child: Container(
              width: widget.cursorWidth,
              height: fontSize * 1.15,
              margin: const EdgeInsets.only(left: 1.5),
              decoration: BoxDecoration(
                color: cursorColor,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        textWidget,
        const SizedBox(height: 10),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _MiniStreamControl(
              icon: _controller.isPlaying
                  ? Icons.pause_rounded
                  : Icons.play_arrow_rounded,
              label: _controller.isPlaying ? 'Pause' : 'Play',
              onTap: _controller.toggle,
            ),
            const SizedBox(width: 6),
            _MiniStreamControl(
              icon: Icons.replay_rounded,
              label: 'Replay',
              onTap: _controller.replay,
            ),
          ],
        ),
      ],
    );
  }
}

class _MiniStreamControl extends StatefulWidget {
  const _MiniStreamControl({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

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
              : const Duration(milliseconds: 130),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: _hovered ? theme.surfaceHover : theme.surfaceElevated,
            borderRadius: theme.borderRadiusSm,
            border: Border.all(
              color: _hovered ? theme.borderStrong : theme.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 13.5, color: theme.foreground),
              const SizedBox(width: 4),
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
