import 'dart:async';

import 'package:flutter/widgets.dart';

import '../theme/bits_theme.dart';
import 'bits_icon_types.dart';

/// Imperative playback controller for [BitsIcon], enabling external play/pause,
/// reverse, reset, and interactive timeline scrubbing (matching Lordicon's
/// Inspector scrubber).
class BitsIconController extends ChangeNotifier {
  BitsIconController({double initialProgress = 0.0})
      : _progress = initialProgress.clamp(0.0, 1.0);

  double _progress;
  bool _isPlaying = false;

  VoidCallback? _onPlay;
  VoidCallback? _onPause;
  VoidCallback? _onReverse;
  VoidCallback? _onReset;
  ValueChanged<double>? _onScrub;

  /// Current normalized animation progress (`0.0` .. `1.0`).
  double get progress => _progress;

  /// Whether the attached [BitsIcon] is actively animating.
  bool get isPlaying => _isPlaying;

  /// Plays the icon animation from the start (or resumes from current progress).
  void play({bool fromStart = true}) {
    if (fromStart) {
      _onReset?.call();
    }
    _onPlay?.call();
  }

  /// Pauses playback at the current frame.
  void pause() => _onPause?.call();

  /// Plays the animation backward toward `0.0`.
  void reverse() => _onReverse?.call();

  /// Stops and resets the icon cleanly to its resting frame (`0.0`).
  void reset() => _onReset?.call();

  /// Scrubs directly to a normalized progress value (`0.0` .. `1.0`).
  void scrubTo(double t) {
    final clamped = t.clamp(0.0, 1.0);
    _progress = clamped;
    _isPlaying = false;
    _onScrub?.call(clamped);
    notifyListeners();
  }

  void _attach({
    required VoidCallback onPlay,
    required VoidCallback onPause,
    required VoidCallback onReverse,
    required VoidCallback onReset,
    required ValueChanged<double> onScrub,
  }) {
    _onPlay = onPlay;
    _onPause = onPause;
    _onReverse = onReverse;
    _onReset = onReset;
    _onScrub = onScrub;
  }

  void _detach() {
    _onPlay = null;
    _onPause = null;
    _onReverse = null;
    _onReset = null;
    _onScrub = null;
  }

  void _syncState(double progress, bool isPlaying) {
    final changed =
        (_progress - progress).abs() > 0.0005 || _isPlaying != isPlaying;
    _progress = progress;
    _isPlaying = isPlaying;
    if (changed) notifyListeners();
  }
}

/// Signature dual-tone animated vector icon widget for **Fake Bits**,
/// modeled after Lordicon's Wired & System icon families.
///
/// Renders pure Flutter `CustomPainter` vector artwork on a crisp 24×24 grid
/// with zero third-party packages and full Flutter Web / WASM compatibility.
class BitsIcon extends StatefulWidget {
  const BitsIcon(
    this.icon, {
    super.key,
    this.size = 32.0,
    this.style = BitsIconStyle.wiredOutline,
    this.stroke = BitsIconStroke.regular,
    this.strokeWidth,
    this.primaryColor,
    this.secondaryColor,
    this.surfaceColor,
    this.trigger = BitsIconTrigger.hover,
    this.duration,
    this.speed = 1.0,
    this.delay = Duration.zero,
    this.progress,
    this.controller,
    this.onTap,
    this.semanticLabel,
  });

  /// The animated vector icon descriptor from [BitsIcons].
  final BitsIconData icon;

  /// Rendered square size in logical pixels.
  final double size;

  /// Visual style family (`wiredOutline`, `wiredLineal`, `wiredFlat`,
  /// `wiredGradient`, `systemOutline`, `systemSolid`).
  final BitsIconStyle style;

  /// Stroke weight preset (`light`, `regular`, `bold`).
  final BitsIconStroke stroke;

  /// Optional explicit stroke width override on the canonical 24×24 grid.
  final double? strokeWidth;

  /// Primary structural ink color. Defaults to `BitsTheme.of(context).foreground`.
  final Color? primaryColor;

  /// Secondary accent color (Lordicon dual-tone slot).
  /// Defaults to emerald `#08A88A` in light/monochrome themes or `theme.accent`.
  final Color? secondaryColor;

  /// Contrasting background surface color used for negative-space cutouts in
  /// [BitsIconStyle.systemSolid]. Defaults to `BitsTheme.of(context).surface`.
  final Color? surfaceColor;

  /// Runtime interaction trigger (`hover`, `click`, `loop`, `loopOnHover`,
  /// `boomerang`, `inReveal`, `manual`).
  final BitsIconTrigger trigger;

  /// Optional single-cycle duration override. Defaults to `icon.defaultDuration`.
  final Duration? duration;

  /// Playback speed multiplier (`0.25` .. `3.0`).
  final double speed;

  /// Optional pause between cycles when using [BitsIconTrigger.loop] or
  /// [BitsIconTrigger.loopOnHover].
  final Duration delay;

  /// Optional explicit normalized progress (`0.0` .. `1.0`). When non-null,
  /// overrides internal animation playback (useful for scrubbing or scroll-linked motion).
  final double? progress;

  /// Optional imperative controller for external play/pause/scrub control.
  final BitsIconController? controller;

  /// Optional tap callback (also triggers animation when `trigger == click`).
  final VoidCallback? onTap;

  /// Optional accessibility label. Defaults to `icon.name`.
  final String? semanticLabel;

  /// Signature Lordicon-inspired emerald teal secondary accent.
  static const Color defaultSecondaryColor = Color(0xFF08A88A);

  @override
  State<BitsIcon> createState() => _BitsIconState();
}

class _BitsIconState extends State<BitsIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  Timer? _loopDelayTimer;
  bool _hovered = false;
  bool _inDidUpdate = false;

  Duration get _effectiveDuration {
    final baseMs =
        (widget.duration ?? widget.icon.defaultDuration).inMilliseconds;
    final safeSpeed = widget.speed.clamp(0.2, 4.0);
    return Duration(milliseconds: (baseMs / safeSpeed).round().clamp(120, 6000));
  }

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: _effectiveDuration,
      value: widget.progress?.clamp(0.0, 1.0) ?? 0.0,
    )
      ..addListener(_handleTick)
      ..addStatusListener(_handleStatus);

    _bindController(widget.controller);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _applyTriggerOnMount();
    });
  }

  @override
  void didUpdateWidget(covariant BitsIcon oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._detach();
      _bindController(widget.controller);
    }

    final nextDuration = _effectiveDuration;
    if (_anim.duration != nextDuration) {
      _anim.duration = nextDuration;
    }

    if (widget.progress != null) {
      _inDidUpdate = true;
      _cancelLoopDelay();
      _anim.stop();
      _anim.value = widget.progress!.clamp(0.0, 1.0);
      _inDidUpdate = false;
      return;
    }

    if (oldWidget.trigger != widget.trigger ||
        oldWidget.delay != widget.delay ||
        oldWidget.icon.id != widget.icon.id) {
      _inDidUpdate = true;
      _cancelLoopDelay();
      _anim.stop();
      _anim.value = 0.0;
      _inDidUpdate = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _handleTick();
        _applyTriggerOnMount();
      });
    }
  }

  @override
  void dispose() {
    _cancelLoopDelay();
    widget.controller?._detach();
    _anim.dispose();
    super.dispose();
  }

  void _bindController(BitsIconController? controller) {
    controller?._attach(
      onPlay: () {
        if (!mounted || _animationsDisabled) return;
        _cancelLoopDelay();
        if (_anim.value >= 0.999) _anim.value = 0.0;
        _anim.forward();
      },
      onPause: () {
        _cancelLoopDelay();
        _anim.stop();
        _handleTick();
      },
      onReverse: () {
        if (!mounted || _animationsDisabled) return;
        _cancelLoopDelay();
        _anim.reverse();
      },
      onReset: () {
        _cancelLoopDelay();
        _anim.stop();
        _anim.value = 0.0;
        _handleTick();
      },
      onScrub: (t) {
        _cancelLoopDelay();
        _anim.stop();
        _anim.value = t.clamp(0.0, 1.0);
      },
    );
  }

  bool get _animationsDisabled =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _cancelLoopDelay() {
    _loopDelayTimer?.cancel();
    _loopDelayTimer = null;
  }

  void _applyTriggerOnMount() {
    if (!mounted || widget.progress != null || _animationsDisabled) return;
    switch (widget.trigger) {
      case BitsIconTrigger.loop:
        _anim.forward(from: 0.0);
      case BitsIconTrigger.inReveal:
        _anim.forward(from: 0.0);
      case BitsIconTrigger.loopOnHover:
        if (_hovered) _anim.forward(from: 0.0);
      case BitsIconTrigger.hover:
      case BitsIconTrigger.click:
      case BitsIconTrigger.boomerang:
      case BitsIconTrigger.manual:
        break;
    }
  }

  void _handleTick() {
    if (_inDidUpdate) return;
    widget.controller?._syncState(_anim.value, _anim.isAnimating);
  }

  void _handleStatus(AnimationStatus status) {
    if (!mounted || widget.progress != null) return;
    if (status == AnimationStatus.completed) {
      if (widget.trigger == BitsIconTrigger.loop ||
          (widget.trigger == BitsIconTrigger.loopOnHover && _hovered)) {
        if (widget.delay > Duration.zero) {
          _cancelLoopDelay();
          _anim.value = 0.0;
          _loopDelayTimer = Timer(widget.delay, () {
            if (!mounted) return;
            if (widget.trigger == BitsIconTrigger.loop ||
                (widget.trigger == BitsIconTrigger.loopOnHover && _hovered)) {
              _anim.forward(from: 0.0);
            }
          });
        } else {
          _anim.forward(from: 0.0);
        }
      } else if (widget.trigger == BitsIconTrigger.hover ||
          widget.trigger == BitsIconTrigger.click) {
        // Settle cleanly back to crisp resting state after completing cycle.
        _anim.value = 0.0;
      }
    }
    _handleTick();
  }

  void _handleEnter() {
    _hovered = true;
    if (widget.progress != null || _animationsDisabled) return;
    switch (widget.trigger) {
      case BitsIconTrigger.hover:
        if (!_anim.isAnimating) {
          _anim.forward(from: 0.0);
        }
      case BitsIconTrigger.loopOnHover:
        _cancelLoopDelay();
        if (!_anim.isAnimating) {
          _anim.forward(from: 0.0);
        }
      case BitsIconTrigger.boomerang:
        _anim.forward();
      case BitsIconTrigger.click:
      case BitsIconTrigger.loop:
      case BitsIconTrigger.inReveal:
      case BitsIconTrigger.manual:
        break;
    }
  }

  void _handleExit() {
    _hovered = false;
    if (widget.progress != null || _animationsDisabled) return;
    switch (widget.trigger) {
      case BitsIconTrigger.boomerang:
        _anim.reverse();
      case BitsIconTrigger.loopOnHover:
        _cancelLoopDelay();
        if (!_anim.isAnimating) {
          _anim.value = 0.0;
        }
      case BitsIconTrigger.hover:
      case BitsIconTrigger.click:
      case BitsIconTrigger.loop:
      case BitsIconTrigger.inReveal:
      case BitsIconTrigger.manual:
        break;
    }
  }

  void _handleTap() {
    if (widget.progress == null && !_animationsDisabled) {
      if (widget.trigger == BitsIconTrigger.click ||
          widget.trigger == BitsIconTrigger.hover) {
        _cancelLoopDelay();
        _anim.forward(from: 0.0);
      } else if (widget.trigger == BitsIconTrigger.boomerang) {
        if (_anim.value > 0.5) {
          _anim.reverse();
        } else {
          _anim.forward();
        }
      }
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final primary = widget.primaryColor ?? theme.foreground;
    final secondary = widget.secondaryColor ?? BitsIcon.defaultSecondaryColor;
    final surface = widget.surfaceColor ?? theme.surface;
    final strokeW = widget.strokeWidth ?? widget.stroke.width;

    Widget iconPaint = RepaintBoundary(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _anim,
          builder: (context, _) {
            final t = (widget.progress ?? _anim.value).clamp(0.0, 1.0);
            return CustomPaint(
              size: Size.square(widget.size),
              painter: _BitsIconCustomPainter(
                icon: widget.icon,
                progress: t,
                style: widget.style,
                strokeWidth: strokeW,
                primaryColor: primary,
                secondaryColor: secondary,
                surfaceColor: surface,
              ),
            );
          },
        ),
      ),
    );

    final needsPointer = widget.trigger == BitsIconTrigger.hover ||
        widget.trigger == BitsIconTrigger.loopOnHover ||
        widget.trigger == BitsIconTrigger.boomerang ||
        widget.trigger == BitsIconTrigger.click ||
        widget.onTap != null;

    if (needsPointer) {
      final interactiveClick =
          widget.trigger == BitsIconTrigger.click || widget.onTap != null;
      iconPaint = MouseRegion(
        cursor:
            interactiveClick ? SystemMouseCursors.click : MouseCursor.defer,
        onEnter: (_) => _handleEnter(),
        onExit: (_) => _handleExit(),
        child: interactiveClick || widget.trigger == BitsIconTrigger.hover
            ? GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _handleTap,
                child: iconPaint,
              )
            : iconPaint,
      );
    }

    return Semantics(
      label: widget.semanticLabel ?? widget.icon.name,
      image: true,
      child: iconPaint,
    );
  }
}

class _BitsIconCustomPainter extends CustomPainter {
  const _BitsIconCustomPainter({
    required this.icon,
    required this.progress,
    required this.style,
    required this.strokeWidth,
    required this.primaryColor,
    required this.secondaryColor,
    required this.surfaceColor,
  });

  final BitsIconData icon;
  final double progress;
  final BitsIconStyle style;
  final double strokeWidth;
  final Color primaryColor;
  final Color secondaryColor;
  final Color surfaceColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    canvas.save();
    canvas.scale(size.width / 24.0, size.height / 24.0);
    final g = BitsIconCanvas(
      canvas: canvas,
      style: style,
      strokeWidth: strokeWidth,
      primaryColor: primaryColor,
      secondaryColor: secondaryColor,
      surfaceColor: surfaceColor,
    );
    icon.paint(g, progress);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BitsIconCustomPainter oldDelegate) {
    return oldDelegate.icon.id != icon.id ||
        oldDelegate.progress != progress ||
        oldDelegate.style != style ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.secondaryColor != secondaryColor ||
        oldDelegate.surfaceColor != surfaceColor;
  }
}
