import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Word-by-word blur-to-sharp staggered text reveal inspired by Aceternity UI's
/// Text Generate Effect.
class TextGenerateEffect extends StatefulWidget {
  const TextGenerateEffect({
    super.key,
    required this.words,
    this.duration = const Duration(milliseconds: 520),
    this.staggerDelay = const Duration(milliseconds: 110),
    this.enableBlur = true,
    this.blurSigma = 10.0,
    this.style,
    this.textAlign = TextAlign.start,
  });

  /// Input text split into words and revealed sequentially.
  final String words;

  /// Fade/unblur duration for each individual word.
  final Duration duration;

  /// Delay between consecutive word reveals.
  final Duration staggerDelay;

  /// Whether each word unblurs from [blurSigma] to `0.0` as it fades in.
  final bool enableBlur;

  /// Initial Gaussian blur sigma when [enableBlur] is true.
  final double blurSigma;

  /// Optional text style override.
  final TextStyle? style;

  /// Alignment of wrapped word lines.
  final TextAlign textAlign;

  @override
  State<TextGenerateEffect> createState() => _TextGenerateEffectState();
}

class _TextGenerateEffectState extends State<TextGenerateEffect>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late List<String> _tokens;

  @override
  void initState() {
    super.initState();
    _tokens = _tokenize(widget.words);
    _controller = AnimationController(
      vsync: this,
      duration: _computeTotalDuration(),
    );
    _controller.forward();
  }

  @override
  void didUpdateWidget(TextGenerateEffect oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wordsChanged = oldWidget.words != widget.words;
    final timingChanged = oldWidget.duration != widget.duration ||
        oldWidget.staggerDelay != widget.staggerDelay;

    if (wordsChanged || timingChanged) {
      _tokens = _tokenize(widget.words);
      _controller.duration = _computeTotalDuration();
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<String> _tokenize(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return const [];
    return trimmed.split(RegExp(r'\s+'));
  }

  Duration _computeTotalDuration() {
    if (_tokens.isEmpty) return widget.duration;
    final staggerMs = widget.staggerDelay.inMilliseconds * (_tokens.length - 1);
    final totalMs = math.max(1, staggerMs + widget.duration.inMilliseconds);
    return Duration(milliseconds: totalMs);
  }

  WrapAlignment get _wrapAlignment {
    return switch (widget.textAlign) {
      TextAlign.center => WrapAlignment.center,
      TextAlign.right || TextAlign.end => WrapAlignment.end,
      _ => WrapAlignment.start,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final baseStyle = widget.style ??
        TextStyle(
          color: theme.foreground,
          fontSize: 22,
          fontWeight: FontWeight.w600,
          height: 1.45,
          letterSpacing: -0.3,
        );
    final wordGap = (baseStyle.fontSize ?? 20.0) * 0.30;

    if (disableAnimations) {
      return Text(
        widget.words,
        style: baseStyle,
        textAlign: widget.textAlign,
      );
    }

    final totalMs = _computeTotalDuration().inMilliseconds.toDouble();
    final wordMs = math.max(1.0, widget.duration.inMilliseconds.toDouble());
    final staggerMs = widget.staggerDelay.inMilliseconds.toDouble();

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final elapsedMs = _controller.value * totalMs;
        return Wrap(
          alignment: _wrapAlignment,
          spacing: wordGap,
          runSpacing: 2.0,
          children: List.generate(_tokens.length, (i) {
            final startMs = i * staggerMs;
            final rawT = ((elapsedMs - startMs) / wordMs).clamp(0.0, 1.0);
            final t = Curves.easeOutCubic.transform(rawT);
            final sigma = widget.enableBlur ? (1.0 - t) * widget.blurSigma : 0.0;

            Widget wordWidget = Text(_tokens[i], style: baseStyle);
            if (sigma > 0.08) {
              wordWidget = ImageFiltered(
                imageFilter: ui.ImageFilter.blur(
                  sigmaX: sigma,
                  sigmaY: sigma,
                ),
                child: wordWidget,
              );
            }

            return Opacity(
              opacity: t,
              child: Transform.translate(
                offset: Offset(0, (1.0 - t) * 5.0),
                child: wordWidget,
              ),
            );
          }),
        );
      },
    );
  }
}

/// Cycling animated word switcher inspired by Aceternity UI's Flip Words.
///
/// Outgoing words rise smoothly upward with subtle scale, 3D tilt, and blur
/// fade-out while incoming words stagger in with a crisp springy entrance.
class FlipWords extends StatefulWidget {
  const FlipWords({
    super.key,
    required this.words,
    this.interval = const Duration(milliseconds: 2800),
    this.duration = const Duration(milliseconds: 580),
    this.style,
    this.accentColor,
  });

  /// Ordered list of words to cycle through endlessly.
  final List<String> words;

  /// Pause duration between consecutive word flips.
  final Duration interval;

  /// Duration of the flip/blur exit and staggered spring entrance transition.
  final Duration duration;

  /// Optional text style override.
  final TextStyle? style;

  /// Optional accent color applied to the animated word.
  final Color? accentColor;

  @override
  State<FlipWords> createState() => _FlipWordsState();
}

class _FlipWordsState extends State<FlipWords>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flipController;
  Timer? _timer;
  int _currentIndex = 0;
  int? _previousIndex;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: 1.0,
    );
    _scheduleTimer();
  }

  @override
  void didUpdateWidget(FlipWords oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.words.isNotEmpty && _currentIndex >= widget.words.length) {
      _currentIndex = 0;
      _previousIndex = null;
    }
    if (oldWidget.duration != widget.duration) {
      _flipController.duration = widget.duration;
    }
    if (oldWidget.interval != widget.interval ||
        oldWidget.words.length != widget.words.length) {
      _scheduleTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _flipController.dispose();
    super.dispose();
  }

  void _scheduleTimer() {
    _timer?.cancel();
    if (widget.words.length <= 1) return;
    _timer = Timer.periodic(widget.interval, (_) => _advance());
  }

  void _advance() {
    if (!mounted || widget.words.length <= 1) return;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    setState(() {
      _previousIndex = _currentIndex;
      _currentIndex = (_currentIndex + 1) % widget.words.length;
    });
    if (disableAnimations) {
      _flipController.value = 1.0;
    } else {
      _flipController.forward(from: 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.words.isEmpty) return const SizedBox.shrink();

    final theme = BitsTheme.of(context);
    final baseStyle = (widget.style ??
            TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
              color: widget.accentColor ?? theme.foreground,
            ))
        .copyWith(
      color: widget.accentColor ?? widget.style?.color ?? theme.foreground,
    );

    final currentWord = widget.words[_currentIndex % widget.words.length];
    final previousWord = _previousIndex != null
        ? widget.words[_previousIndex! % widget.words.length]
        : null;

    return AnimatedSize(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      alignment: Alignment.centerLeft,
      child: AnimatedBuilder(
        animation: _flipController,
        builder: (context, _) {
          final progress = _flipController.value;

          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.centerLeft,
            children: [
              // Outgoing word: rises upward & right, scales up, blurs & fades out.
              if (previousWord != null && progress < 0.99)
                Positioned(
                  left: 0,
                  child: IgnorePointer(
                    child: _buildExitingWord(previousWord, baseStyle, progress),
                  ),
                ),

              // Incoming word: per-letter staggered spring entrance.
              _buildEnteringWord(currentWord, baseStyle, progress),
            ],
          );
        },
      ),
    );
  }

  Widget _buildExitingWord(String word, TextStyle style, double progress) {
    final t = Curves.easeInCubic.transform((progress * 1.25).clamp(0.0, 1.0));
    final opacity = (1.0 - t).clamp(0.0, 1.0);
    final sigma = t * 8.0;
    final scale = 1.0 + t * 0.35;

    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 0.0015)
      ..multiply(Matrix4.translationValues(t * 18.0, -t * 28.0, 0.0))
      ..rotateX(t * 0.45)
      ..multiply(Matrix4.diagonal3Values(scale, scale, 1.0));

    Widget text = Text(word, style: style);
    if (sigma > 0.1) {
      text = ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: text,
      );
    }

    return Opacity(
      opacity: opacity,
      child: Transform(
        alignment: Alignment.centerLeft,
        transform: matrix,
        child: text,
      ),
    );
  }

  Widget _buildEnteringWord(String word, TextStyle style, double progress) {
    final chars = word.characters.toList(growable: false);
    if (chars.isEmpty) return const SizedBox.shrink();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(chars.length, (i) {
        final staggerSpan = 0.45;
        final start = chars.length > 1
            ? (i / (chars.length - 1)) * staggerSpan
            : 0.0;
        final localRaw =
            ((progress - start) / (1.0 - staggerSpan)).clamp(0.0, 1.0);
        final bounceT = Curves.easeOutBack.transform(localRaw);
        final smoothT = Curves.easeOutCubic.transform(localRaw);
        final sigma = (1.0 - smoothT) * 6.0;

        Widget glyph = Text(chars[i], style: style);
        if (sigma > 0.1) {
          glyph = ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            child: glyph,
          );
        }

        return Opacity(
          opacity: smoothT,
          child: Transform.translate(
            offset: Offset(0, (1.0 - bounceT) * 14.0),
            child: glyph,
          ),
        );
      }),
    );
  }
}

/// Giant outline-stroked display typography with a cursor-driven radial
/// gradient spotlight inspired by Aceternity UI's x.ai Text Hover Effect.
class TextHoverEffect extends StatefulWidget {
  const TextHoverEffect({
    super.key,
    required this.text,
    this.fontSize = 96.0,
    this.gradientColors = const [
      Color(0xFFEAB308),
      Color(0xFFEF4444),
      Color(0xFF3B82F6),
      Color(0xFF06B6D4),
      Color(0xFF8B5CF6),
    ],
    this.spotlightRadius = 150.0,
    this.strokeWidth = 1.8,
    this.fontWeight = FontWeight.w800,
    this.fontFamily,
    this.letterSpacing = -2.0,
    this.baseStrokeColor,
    this.automatic = false,
    this.height,
  });

  /// Display wordmark text rendered in large outline typography.
  final String text;

  /// Font size of the outline typography.
  final double fontSize;

  /// Multi-stop vibrant gradient revealed inside the hover spotlight.
  final List<Color> gradientColors;

  /// Radius of the radial spotlight mask following the cursor.
  final double spotlightRadius;

  /// Outline stroke thickness in logical pixels.
  final double strokeWidth;

  /// Font weight of the display typography.
  final FontWeight fontWeight;

  /// Optional custom font family.
  final String? fontFamily;

  /// Letter spacing applied to [text].
  final double letterSpacing;

  /// Resting ghost outline stroke color override.
  final Color? baseStrokeColor;

  /// When true, gently sweeps the spotlight across the wordmark while idle.
  final bool automatic;

  /// Optional fixed container height.
  final double? height;

  @override
  State<TextHoverEffect> createState() => _TextHoverEffectState();
}

class _TextHoverEffectState extends State<TextHoverEffect>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;
  double _timeSeconds = 0.0;

  bool _isHovered = false;
  Offset _targetCursor = Offset.zero;
  Offset _currentCursor = Offset.zero;
  double _hoverOpacity = 0.0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    if (widget.automatic) {
      _ticker.start();
    }
  }

  @override
  void didUpdateWidget(TextHoverEffect oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.automatic && !_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _ensureTicking() {
    if (!_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 1 / 60
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastElapsed = elapsed;
    _timeSeconds += dt;

    final targetOpacity = (_isHovered || widget.automatic) ? 1.0 : 0.0;
    final alpha = 1.0 - math.exp(-14.0 * dt);

    final nextCursor = Offset(
      _currentCursor.dx + (_targetCursor.dx - _currentCursor.dx) * alpha,
      _currentCursor.dy + (_targetCursor.dy - _currentCursor.dy) * alpha,
    );
    final nextOpacity =
        _hoverOpacity + (targetOpacity - _hoverOpacity) * alpha;

    final settled = !widget.automatic &&
        (nextCursor - _targetCursor).distance < 0.25 &&
        (nextOpacity - targetOpacity).abs() < 0.002;

    setState(() {
      if (settled) {
        _currentCursor = _targetCursor;
        _hoverOpacity = targetOpacity;
      } else {
        _currentCursor = nextCursor;
        _hoverOpacity = nextOpacity;
      }
    });

    if (settled) {
      _ticker.stop();
    }
  }

  void _onPointer(Offset localPosition) {
    if (!_isHovered) {
      _currentCursor = localPosition;
    }
    _isHovered = true;
    _targetCursor = localPosition;
    _ensureTicking();
  }

  void _onExit() {
    _isHovered = false;
    _ensureTicking();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final baseStroke = widget.baseStrokeColor ??
        (theme.isDark
            ? Colors.white.withValues(alpha: 0.22)
            : Colors.black.withValues(alpha: 0.18));
    final effectiveHeight = widget.height ?? (widget.fontSize * 1.45);
    final colors = widget.gradientColors.length >= 2
        ? widget.gradientColors
        : const [
            Color(0xFFEAB308),
            Color(0xFFEF4444),
            Color(0xFF3B82F6),
            Color(0xFF06B6D4),
            Color(0xFF8B5CF6),
          ];

    return SizedBox(
      width: double.infinity,
      height: effectiveHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          final spotlightCenter = _isHovered
              ? _currentCursor
              : Offset(
                  size.width * (0.5 + 0.36 * math.sin(_timeSeconds * 1.1)),
                  size.height * 0.5,
                );

          return MouseRegion(
            onEnter: (e) => _onPointer(e.localPosition),
            onHover: (e) => _onPointer(e.localPosition),
            onExit: (_) => _onExit(),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanDown: (d) => _onPointer(d.localPosition),
              onPanUpdate: (d) => _onPointer(d.localPosition),
              onPanEnd: (_) => _onExit(),
              onPanCancel: _onExit,
              child: CustomPaint(
                size: size,
                painter: _TextHoverEffectPainter(
                  text: widget.text,
                  fontSize: widget.fontSize,
                  fontWeight: widget.fontWeight,
                  fontFamily: widget.fontFamily,
                  letterSpacing: widget.letterSpacing,
                  strokeWidth: widget.strokeWidth,
                  baseStrokeColor: baseStroke,
                  gradientColors: colors,
                  spotlightCenter: spotlightCenter,
                  spotlightRadius: widget.spotlightRadius,
                  spotlightOpacity: _hoverOpacity,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TextHoverEffectPainter extends CustomPainter {
  const _TextHoverEffectPainter({
    required this.text,
    required this.fontSize,
    required this.fontWeight,
    required this.fontFamily,
    required this.letterSpacing,
    required this.strokeWidth,
    required this.baseStrokeColor,
    required this.gradientColors,
    required this.spotlightCenter,
    required this.spotlightRadius,
    required this.spotlightOpacity,
  });

  final String text;
  final double fontSize;
  final FontWeight fontWeight;
  final String? fontFamily;
  final double letterSpacing;
  final double strokeWidth;
  final Color baseStrokeColor;
  final List<Color> gradientColors;
  final Offset spotlightCenter;
  final double spotlightRadius;
  final double spotlightOpacity;

  TextPainter _layoutText(Paint foregroundPaint, double maxWidth) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: fontWeight,
          fontFamily: fontFamily,
          letterSpacing: letterSpacing,
          foreground: foregroundPaint,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(maxWidth: maxWidth);
    return painter;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || text.isEmpty) return;

    // Auto-scale cleanly if the display wordmark exceeds container width.
    final probePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = baseStrokeColor;
    final basePainter = _layoutText(probePaint, double.infinity);

    final fitScale = basePainter.width > size.width * 0.94 && basePainter.width > 0
        ? (size.width * 0.94) / basePainter.width
        : 1.0;

    final scaledW = basePainter.width * fitScale;
    final scaledH = basePainter.height * fitScale;
    final origin = Offset(
      (size.width - scaledW) / 2,
      (size.height - scaledH) / 2,
    );

    // 1. Always-visible subtle outline typography.
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    if (fitScale != 1.0) canvas.scale(fitScale);
    basePainter.paint(canvas, Offset.zero);
    canvas.restore();

    // 2. Cursor-driven radial spotlight revealing vibrant multi-stop gradient.
    if (spotlightOpacity <= 0.005) return;

    final rect = Offset.zero & size;
    final textRect = Rect.fromLTWH(0, 0, basePainter.width, basePainter.height);
    final gradientShader = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: gradientColors,
    ).createShader(textRect);

    final glowStrokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * 2.6
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0)
      ..shader = gradientShader;
    final crispStrokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * 1.15
      ..shader = gradientShader;
    final subtleFillPaint = Paint()
      ..style = PaintingStyle.fill
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: gradientColors
            .map((c) => c.withValues(alpha: 0.14))
            .toList(growable: false),
      ).createShader(textRect);

    final glowPainter = _layoutText(glowStrokePaint, double.infinity);
    final crispPainter = _layoutText(crispStrokePaint, double.infinity);
    final fillPainter = _layoutText(subtleFillPaint, double.infinity);

    canvas.saveLayer(rect, Paint());

    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    if (fitScale != 1.0) canvas.scale(fitScale);
    fillPainter.paint(canvas, Offset.zero);
    glowPainter.paint(canvas, Offset.zero);
    crispPainter.paint(canvas, Offset.zero);
    canvas.restore();

    // Apply radial alpha spotlight centered at the pointer.
    final maskPaint = Paint()
      ..blendMode = BlendMode.dstIn
      ..shader = ui.Gradient.radial(
        spotlightCenter,
        spotlightRadius.clamp(30.0, math.max(size.width, size.height) * 1.5),
        [
          Colors.white.withValues(alpha: spotlightOpacity),
          Colors.white.withValues(alpha: spotlightOpacity * 0.72),
          Colors.transparent,
        ],
        const [0.0, 0.55, 1.0],
      );
    canvas.drawRect(rect, maskPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(_TextHoverEffectPainter oldDelegate) {
    return oldDelegate.text != text ||
        oldDelegate.fontSize != fontSize ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.baseStrokeColor != baseStrokeColor ||
        oldDelegate.gradientColors != gradientColors ||
        oldDelegate.spotlightCenter != spotlightCenter ||
        oldDelegate.spotlightRadius != spotlightRadius ||
        oldDelegate.spotlightOpacity != spotlightOpacity;
  }
}
