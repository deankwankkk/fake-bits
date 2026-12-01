import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Pill search & prompt input with rotating sliding placeholders and a
/// pixel-dissolve vanish explosion on submit, inspired by Aceternity UI's
/// Placeholders And Vanish Input.
///
/// When idle and empty, [placeholders] smoothly slide and fade upward on
/// [placeholderInterval]. Submitting via Enter or the animated circular arrow
/// button rasterizes the typed characters into a crisp swarm of ink/pixel
/// particles that sweep and drift rightward until vanishing cleanly.
class PlaceholdersAndVanishInput extends StatefulWidget {
  const PlaceholdersAndVanishInput({
    super.key,
    this.placeholders = const [
      'What\'s the first rule of Fight Club?',
      'Who is Tyler Durden?',
      'Where is Andrew Laeddis hiding?',
      'Write a Flutter shader for liquid glass',
      'How do you center a div in 2026?',
    ],
    this.placeholderInterval = const Duration(seconds: 3),
    this.onChanged,
    this.onSubmit,
    this.vanishColor,
    this.controller,
    this.focusNode,
    this.backgroundColor,
    this.textColor,
    this.placeholderColor,
    this.borderColor,
    this.height = 48.0,
    this.maxWidth = 576.0,
  });

  /// Cycling placeholder prompts animated vertically when input is empty.
  final List<String> placeholders;

  /// Interval between placeholder transitions.
  final Duration placeholderInterval;

  /// Called whenever the input text changes.
  final ValueChanged<String>? onChanged;

  /// Called with the submitted text right as the vanish animation triggers.
  final ValueChanged<String>? onSubmit;

  /// Optional color override for the disintegrating ink/pixel particles.
  final Color? vanishColor;

  /// Optional external [TextEditingController].
  final TextEditingController? controller;

  /// Optional external [FocusNode].
  final FocusNode? focusNode;

  /// Optional surface fill override for the pill container.
  final Color? backgroundColor;

  /// Optional input text color override.
  final Color? textColor;

  /// Optional placeholder text color override.
  final Color? placeholderColor;

  /// Optional border hairline color override.
  final Color? borderColor;

  /// Height of the pill input in logical pixels.
  final double height;

  /// Maximum width constraint for the pill input.
  final double maxWidth;

  @override
  State<PlaceholdersAndVanishInput> createState() =>
      _PlaceholdersAndVanishInputState();
}

class _PlaceholdersAndVanishInputState extends State<PlaceholdersAndVanishInput>
    with TickerProviderStateMixin {
  TextEditingController? _internalController;
  FocusNode? _internalFocusNode;
  Timer? _placeholderTimer;
  late final Ticker _particleTicker;
  late final AnimationController _arrowController;

  Duration _lastElapsed = Duration.zero;
  int _placeholderIndex = 0;
  bool _hasText = false;
  bool _isFocused = false;
  bool _isVanishing = false;
  bool _isButtonHovered = false;
  bool _isButtonPressed = false;

  final List<_VanishParticle> _particles = [];
  double _sweepX = 0.0;
  double _sweepSpeed = 420.0;
  double _canvasWidth = 420.0;

  TextEditingController get _effectiveController =>
      widget.controller ?? (_internalController ??= TextEditingController());

  FocusNode get _effectiveFocusNode =>
      widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _hasText = _effectiveController.text.isNotEmpty;
    _effectiveController.addListener(_onTextChanged);
    _effectiveFocusNode.addListener(_onFocusChanged);

    _arrowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
      value: _hasText ? 1.0 : 0.0,
    );

    _particleTicker = createTicker(_onParticleTick);
    _startPlaceholderTimer();
  }

  @override
  void didUpdateWidget(PlaceholdersAndVanishInput oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _internalController)
          ?.removeListener(_onTextChanged);
      _effectiveController.addListener(_onTextChanged);
      _syncHasText();
    }

    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _internalFocusNode)
          ?.removeListener(_onFocusChanged);
      _effectiveFocusNode.addListener(_onFocusChanged);
      _isFocused = _effectiveFocusNode.hasFocus;
    }

    if (oldWidget.placeholderInterval != widget.placeholderInterval ||
        oldWidget.placeholders.length != widget.placeholders.length) {
      if (widget.placeholders.isNotEmpty) {
        _placeholderIndex = _placeholderIndex % widget.placeholders.length;
      } else {
        _placeholderIndex = 0;
      }
      _startPlaceholderTimer();
    }
  }

  @override
  void dispose() {
    _placeholderTimer?.cancel();
    _particleTicker.dispose();
    _arrowController.dispose();
    (widget.controller ?? _internalController)?.removeListener(_onTextChanged);
    (widget.focusNode ?? _internalFocusNode)?.removeListener(_onFocusChanged);
    _internalController?.dispose();
    _internalFocusNode?.dispose();
    super.dispose();
  }

  void _startPlaceholderTimer() {
    _placeholderTimer?.cancel();
    if (widget.placeholders.length <= 1) return;
    _placeholderTimer = Timer.periodic(widget.placeholderInterval, (_) {
      if (!mounted || _hasText || _isVanishing) return;
      setState(() {
        _placeholderIndex =
            (_placeholderIndex + 1) % widget.placeholders.length;
      });
    });
  }

  void _onFocusChanged() {
    if (!mounted) return;
    final next = _effectiveFocusNode.hasFocus;
    if (next != _isFocused) {
      setState(() => _isFocused = next);
    }
  }

  void _onTextChanged() {
    if (!mounted) return;
    _syncHasText();
    widget.onChanged?.call(_effectiveController.text);
  }

  void _syncHasText() {
    final next = _effectiveController.text.isNotEmpty;
    if (next != _hasText) {
      setState(() => _hasText = next);
      if (next) {
        _arrowController.forward();
      } else {
        _arrowController.reverse();
      }
    }
  }

  Future<void> _handleSubmit() async {
    final rawText = _effectiveController.text;
    if (rawText.trim().isEmpty || _isVanishing) return;

    widget.onSubmit?.call(rawText);

    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      _effectiveController.clear();
      return;
    }

    final theme = BitsTheme.of(context);
    final particleColor = widget.vanishColor ??
        widget.textColor ??
        (theme.isDark ? Colors.white : const Color(0xFF09090B));

    setState(() {
      _isVanishing = true;
    });

    final textStyle = TextStyle(
      color: particleColor,
      fontSize: 15,
      fontWeight: FontWeight.w400,
      height: 1.25,
    );

    final particles = await _rasterizeTextToParticles(
      text: rawText,
      style: textStyle,
      color: particleColor,
      width: _canvasWidth,
      height: widget.height,
    );

    if (!mounted) return;

    _effectiveController.clear();

    if (particles.isEmpty) {
      setState(() => _isVanishing = false);
      return;
    }

    double maxX = 0.0;
    for (final p in particles) {
      if (p.x > maxX) maxX = p.x;
    }

    _particles
      ..clear()
      ..addAll(particles);
    _sweepX = maxX + 10.0;
    _sweepSpeed = math.max(300.0, maxX * 2.1);
    _lastElapsed = Duration.zero;

    if (!_particleTicker.isActive) {
      _particleTicker.start();
    }
    setState(() {});
  }

  Future<List<_VanishParticle>> _rasterizeTextToParticles({
    required String text,
    required TextStyle style,
    required Color color,
    required double width,
    required double height,
  }) async {
    const leftPad = 20.0;
    const rightPad = 56.0;
    final availableWidth = math.max(80.0, width - leftPad - rightPad);

    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '',
    )..layout(maxWidth: availableWidth);

    final textWidth = painter.width.clamp(1.0, availableWidth);
    final textHeight = painter.height.clamp(1.0, height);
    final yOffset = ((height - textHeight) * 0.5).clamp(0.0, height);
    final rng = math.Random();

    // Primary high-fidelity path: rasterize glyph pixels offscreen.
    try {
      final imgW = math.max(2, (textWidth + 8).ceil());
      final imgH = math.max(2, (textHeight + 6).ceil());
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      painter.paint(canvas, const Offset(2, 2));
      final picture = recorder.endRecording();
      final image = await picture.toImage(imgW, imgH);
      final byteData =
          await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      image.dispose();
      picture.dispose();

      if (byteData != null) {
        final bytes = byteData.buffer.asUint8List();
        final result = <_VanishParticle>[];
        // Stride scales gently for very long strings to keep 120fps crisp.
        final stride = text.length > 36 ? 2 : 1;

        for (int py = 0; py < imgH; py += stride) {
          for (int px = 0; px < imgW; px += stride) {
            final idx = (py * imgW + px) * 4;
            final alphaByte = bytes[idx + 3];
            if (alphaByte > 48) {
              final normAlpha = alphaByte / 255.0;
              result.add(
                _VanishParticle(
                  x: leftPad + px - 2.0,
                  y: yOffset + py - 2.0,
                  vx: 42.0 + rng.nextDouble() * 98.0,
                  vy: (rng.nextDouble() - 0.52) * 58.0,
                  radius: (stride == 1 ? 0.85 : 1.15) + rng.nextDouble() * 0.55,
                  alpha: normAlpha.clamp(0.4, 1.0),
                  decay: 1.05 + rng.nextDouble() * 0.95,
                  color: color,
                ),
              );
            }
          }
        }
        if (result.isNotEmpty) {
          return result;
        }
      }
    } catch (_) {
      // Fallback below guarantees reliability across all backends.
    }

    // Fallback: procedural ink particles distributed over glyph boxes.
    final fallback = <_VanishParticle>[];
    final boxes = painter.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: text.length),
    );
    for (final box in boxes) {
      for (double x = box.left; x < box.right; x += 2.2) {
        for (double y = box.top + 2; y < box.bottom - 2; y += 2.4) {
          if (rng.nextDouble() < 0.65) {
            fallback.add(
              _VanishParticle(
                x: leftPad + x,
                y: yOffset + y,
                vx: 45.0 + rng.nextDouble() * 95.0,
                vy: (rng.nextDouble() - 0.5) * 54.0,
                radius: 0.95 + rng.nextDouble() * 0.6,
                alpha: 0.9,
                decay: 1.1 + rng.nextDouble() * 0.85,
                color: color,
              ),
            );
          }
        }
      }
    }
    return fallback;
  }

  void _onParticleTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 1 / 60
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastElapsed = elapsed;

    _sweepX -= _sweepSpeed * dt;

    var alive = 0;
    for (int i = 0; i < _particles.length; i++) {
      final p = _particles[i];
      if (p.alpha <= 0.01 || p.radius <= 0.05) continue;

      if (p.x >= _sweepX) {
        p.x += p.vx * dt;
        p.y += p.vy * dt;
        // Subtle aerodynamic flutter as particles disperse rightward.
        p.vx += 26.0 * dt;
        p.vy *= math.pow(0.96, dt * 60).toDouble();
        p.alpha -= p.decay * dt;
        p.radius = math.max(0.0, p.radius - 0.65 * dt);
      }

      if (p.alpha > 0.01 && p.radius > 0.05) {
        alive++;
      }
    }

    if (alive == 0) {
      _particles.clear();
      _particleTicker.stop();
      if (mounted) {
        setState(() => _isVanishing = false);
      }
      return;
    }

    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final isDark = theme.isDark;

    final resolvedBg = widget.backgroundColor ??
        (isDark ? const Color(0xFF27272A) : Colors.white);
    final resolvedText =
        widget.textColor ?? (isDark ? Colors.white : const Color(0xFF09090B));
    final resolvedPlaceholder = widget.placeholderColor ??
        (isDark ? const Color(0xFF9CA3AF) : const Color(0xFF71717A));
    final resolvedBorder = widget.borderColor ??
        (_isFocused
            ? (isDark
                ? Colors.white.withValues(alpha: 0.24)
                : const Color(0xFFA1A1AA))
            : (isDark
                ? Colors.white.withValues(alpha: 0.1)
                : const Color(0xFFE4E4E7)));

    final activeBtnBg =
        isDark ? const Color(0xFF18181B) : const Color(0xFF09090B);
    final inactiveBtnBg =
        isDark ? const Color(0xFF1F1F23) : const Color(0xFFF4F4F5);
    final activeIconColor = Colors.white;
    final inactiveIconColor =
        isDark ? const Color(0xFF71717A) : const Color(0xFFA1A1AA);

    final currentPlaceholder = widget.placeholders.isEmpty
        ? ''
        : widget.placeholders[_placeholderIndex % widget.placeholders.length];

    final pillRadius = BorderRadius.circular(widget.height * 0.5);

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: widget.maxWidth),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth.isFinite && constraints.maxWidth > 0) {
            _canvasWidth = constraints.maxWidth;
          }

          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            height: widget.height,
            decoration: BoxDecoration(
              color: resolvedBg,
              borderRadius: pillRadius,
              border: Border.all(color: resolvedBorder, width: 1.0),
              boxShadow: isDark
                  ? const [
                      BoxShadow(
                        color: Color(0x45000000),
                        blurRadius: 18,
                        offset: Offset(0, 6),
                      ),
                    ]
                  : const [
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 16,
                        offset: Offset(0, 4),
                      ),
                      BoxShadow(
                        color: Color(0x0A000000),
                        blurRadius: 3,
                        offset: Offset(0, 1),
                      ),
                    ],
            ),
            child: ClipRRect(
              borderRadius: pillRadius,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  // Animated upward-sliding placeholder layer
                  if (!_hasText && !_isVanishing && currentPlaceholder.isNotEmpty)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 20, right: 54),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 360),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              layoutBuilder: (currentChild, previousChildren) {
                                return Stack(
                                  alignment: Alignment.centerLeft,
                                  children: [
                                    ...previousChildren,
                                    ?currentChild,
                                  ],
                                );
                              },
                              transitionBuilder: (child, animation) {
                                final isIncoming = child.key ==
                                    ValueKey<int>(_placeholderIndex);
                                return AnimatedBuilder(
                                  animation: animation,
                                  builder: (context, inner) {
                                    final t = animation.value;
                                    final dy = isIncoming
                                        ? (1.0 - t) * 12.0
                                        : -(1.0 - t) * 14.0;
                                    return Transform.translate(
                                      offset: Offset(0, dy),
                                      child: Opacity(
                                        opacity: t.clamp(0.0, 1.0),
                                        child: inner,
                                      ),
                                    );
                                  },
                                  child: child,
                                );
                              },
                              child: Text(
                                currentPlaceholder,
                                key: ValueKey<int>(_placeholderIndex),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: resolvedPlaceholder,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                  // Text input field (hidden while vanishing)
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 20, right: 54),
                      child: Center(
                        child: TextField(
                          controller: _effectiveController,
                          focusNode: _effectiveFocusNode,
                          enabled: !_isVanishing,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _handleSubmit(),
                          cursorColor: resolvedText,
                          style: TextStyle(
                            color: _isVanishing
                                ? Colors.transparent
                                : resolvedText,
                            fontSize: 15,
                            fontWeight: FontWeight.w400,
                            height: 1.25,
                          ),
                          decoration: const InputDecoration(
                            isCollapsed: true,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            disabledBorder: InputBorder.none,
                            filled: false,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Vanish pixel/ink particle swarm canvas
                  if (_isVanishing && _particles.isNotEmpty)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: RepaintBoundary(
                          child: CustomPaint(
                            painter: _VanishParticlesPainter(
                              particles: _particles,
                            ),
                          ),
                        ),
                      ),
                    ),

                  // Circular submit arrow button on the right
                  Positioned(
                    right: 7,
                    child: MouseRegion(
                      cursor: _hasText && !_isVanishing
                          ? SystemMouseCursors.click
                          : SystemMouseCursors.basic,
                      onEnter: (_) => setState(() => _isButtonHovered = true),
                      onExit: (_) => setState(() {
                        _isButtonHovered = false;
                        _isButtonPressed = false;
                      }),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: _hasText && !_isVanishing
                            ? (_) => setState(() => _isButtonPressed = true)
                            : null,
                        onTapUp: _hasText && !_isVanishing
                            ? (_) => setState(() => _isButtonPressed = false)
                            : null,
                        onTapCancel: () =>
                            setState(() => _isButtonPressed = false),
                        onTap:
                            _hasText && !_isVanishing ? _handleSubmit : null,
                        child: AnimatedScale(
                          scale: _isButtonPressed
                              ? 0.92
                              : (_isButtonHovered && _hasText ? 1.05 : 1.0),
                          duration: const Duration(milliseconds: 140),
                          curve: Curves.easeOutCubic,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _hasText ? activeBtnBg : inactiveBtnBg,
                              border: isDark
                                  ? Border.all(
                                      color: _hasText
                                          ? Colors.white
                                              .withValues(alpha: 0.16)
                                          : Colors.white
                                              .withValues(alpha: 0.06),
                                      width: 1,
                                    )
                                  : null,
                            ),
                            child: Center(
                              child: AnimatedBuilder(
                                animation: _arrowController,
                                builder: (context, _) {
                                  return CustomPaint(
                                    size: const Size(16, 16),
                                    painter: _SubmitArrowPainter(
                                      shaftProgress: Curves.easeOutCubic
                                          .transform(_arrowController.value),
                                      color: _hasText
                                          ? activeIconColor
                                          : inactiveIconColor,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _VanishParticle {
  _VanishParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.radius,
    required this.alpha,
    required this.decay,
    required this.color,
  });

  double x;
  double y;
  double vx;
  double vy;
  double radius;
  double alpha;
  final double decay;
  final Color color;
}

class _VanishParticlesPainter extends CustomPainter {
  const _VanishParticlesPainter({required this.particles});

  final List<_VanishParticle> particles;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    for (final p in particles) {
      if (p.alpha <= 0.01 || p.radius <= 0.05) continue;
      paint.color = p.color.withValues(alpha: p.alpha.clamp(0.0, 1.0));
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(p.x, p.y),
          width: p.radius * 1.9,
          height: p.radius * 1.9,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_VanishParticlesPainter oldDelegate) => true;
}

class _SubmitArrowPainter extends CustomPainter {
  const _SubmitArrowPainter({
    required this.shaftProgress,
    required this.color,
  });

  final double shaftProgress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final midY = size.height * 0.5;
    final tipX = size.width * 0.78;
    final tailStartX = size.width * 0.22;

    // Animated extending horizontal shaft matching Aceternity's SVG strokeDashoffset.
    if (shaftProgress > 0.01) {
      final currentStart = ui.lerpDouble(tipX, tailStartX, shaftProgress)!;
      canvas.drawLine(
        Offset(currentStart, midY),
        Offset(tipX, midY),
        paint,
      );
    }

    // Crisp chevron arrowhead
    final head = Path()
      ..moveTo(size.width * 0.50, size.height * 0.22)
      ..lineTo(tipX, midY)
      ..lineTo(size.width * 0.50, size.height * 0.78);
    canvas.drawPath(head, paint);
  }

  @override
  bool shouldRepaint(_SubmitArrowPainter oldDelegate) {
    return oldDelegate.shaftProgress != shaftProgress ||
        oldDelegate.color != color;
  }
}
