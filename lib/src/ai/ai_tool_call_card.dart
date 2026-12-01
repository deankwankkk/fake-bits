import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';
import 'ai_visual_effects.dart';

/// Execution status of an MCP or function tool invocation in [AiToolCallCard].
enum AiToolCallStatus {
  pending,
  running,
  success,
  error,
}

/// Expandable MCP / function-call execution card displaying a live telemetry
/// header, running neural energy scan beam & dual-arc spinner, execution
/// latency badge, and syntax-highlighted monospace JSON payloads.
class AiToolCallCard extends StatefulWidget {
  const AiToolCallCard({
    super.key,
    required this.toolName,
    this.serverName,
    this.status = AiToolCallStatus.success,
    this.latency,
    this.latencyLabel,
    this.arguments,
    this.output,
    this.errorMessage,
    this.icon = Icons.terminal_rounded,
    this.initiallyExpanded = false,
    this.expanded,
    this.onExpandedChanged,
  });

  final String toolName;
  final String? serverName;
  final AiToolCallStatus status;
  final Duration? latency;
  final String? latencyLabel;

  /// Accepts a `String`, `Map`, `List`, or any JSON-encodable object.
  final Object? arguments;

  /// Accepts a `String`, `Map`, `List`, or any JSON-encodable object.
  final Object? output;

  final String? errorMessage;
  final IconData icon;
  final bool initiallyExpanded;
  final bool? expanded;
  final ValueChanged<bool>? onExpandedChanged;

  @override
  State<AiToolCallCard> createState() => _AiToolCallCardState();
}

class _AiToolCallCardState extends State<AiToolCallCard>
    with TickerProviderStateMixin {
  late final AnimationController _spinController;
  late final AnimationController _scanController;
  late bool _localExpanded;
  bool _hovered = false;

  bool get _isExpanded => widget.expanded ?? _localExpanded;
  bool get _isRunning => widget.status == AiToolCallStatus.running;

  bool get _hasDetails =>
      widget.arguments != null ||
      widget.output != null ||
      widget.errorMessage != null;

  @override
  void initState() {
    super.initState();
    _localExpanded = widget.initiallyExpanded;
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    );
    if (_isRunning) {
      _spinController.repeat();
      _scanController.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncRunningAnimations();
  }

  @override
  void didUpdateWidget(covariant AiToolCallCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.status != widget.status) {
      _syncRunningAnimations();
    }
  }

  void _syncRunningAnimations() {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final shouldRun = _isRunning && !disableAnimations;
    if (shouldRun) {
      if (!_spinController.isAnimating) _spinController.repeat();
      if (!_scanController.isAnimating) _scanController.repeat();
    } else {
      if (_spinController.isAnimating) _spinController.stop();
      if (_scanController.isAnimating) _scanController.stop();
    }
  }

  @override
  void dispose() {
    _spinController.dispose();
    _scanController.dispose();
    super.dispose();
  }

  void _toggle() {
    if (!_hasDetails) return;
    final next = !_isExpanded;
    if (widget.expanded == null) {
      setState(() => _localExpanded = next);
    }
    widget.onExpandedChanged?.call(next);
  }

  String _formatPayload(Object value) {
    if (value is String) {
      final trimmed = value.trim();
      if ((trimmed.startsWith('{') && trimmed.endsWith('}')) ||
          (trimmed.startsWith('[') && trimmed.endsWith(']'))) {
        try {
          final decoded = jsonDecode(trimmed);
          return const JsonEncoder.withIndent('  ').convert(decoded);
        } catch (_) {
          return value;
        }
      }
      return value;
    }
    try {
      return const JsonEncoder.withIndent('  ').convert(value);
    } catch (_) {
      return value.toString();
    }
  }

  String? _resolvedLatency() {
    if (widget.latencyLabel != null) return widget.latencyLabel;
    if (widget.latency == null) return null;
    final ms = widget.latency!.inMilliseconds;
    if (ms >= 1000) {
      return '${(ms / 1000.0).toStringAsFixed(2)}s';
    }
    return '${ms}ms';
  }

  Color _readableAccent(Color color, bool isDark) {
    if (isDark) return color;
    final hsl = HSLColor.fromColor(color);
    return hsl.withLightness(math.min(hsl.lightness, 0.38)).toColor();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 190);
    final latencyText = _resolvedLatency();

    final coralError = theme.isDark
        ? const Color(0xFFFF6378)
        : const Color(0xFFE11D48);

    final statusColor = switch (widget.status) {
      AiToolCallStatus.pending => theme.mutedForeground,
      AiToolCallStatus.running => ai.cyan,
      AiToolCallStatus.success => ai.emerald,
      AiToolCallStatus.error => coralError,
    };

    final readableStatusColor = switch (widget.status) {
      AiToolCallStatus.pending => theme.mutedForeground,
      AiToolCallStatus.running => _readableAccent(ai.cyan, theme.isDark),
      AiToolCallStatus.success => _readableAccent(ai.emerald, theme.isDark),
      AiToolCallStatus.error => coralError,
    };

    final statusLabel = switch (widget.status) {
      AiToolCallStatus.pending => 'QUEUED',
      AiToolCallStatus.running => 'RUNNING',
      AiToolCallStatus.success => 'SUCCESS',
      AiToolCallStatus.error => 'ERROR',
    };

    final cardSurface = Color.lerp(
      theme.surface,
      ai.surfaceTint,
      _isRunning
          ? (theme.isDark ? 0.72 : 0.55)
          : (theme.isDark ? 0.38 : 0.28),
    )!;

    final borderColor = switch (widget.status) {
      AiToolCallStatus.error => coralError.withValues(alpha: 0.48),
      AiToolCallStatus.running =>
        ai.cyan.withValues(alpha: theme.isDark ? 0.36 : 0.30),
      _ => _hovered || _isExpanded ? theme.borderStrong : theme.border,
    };

    return AnimatedBuilder(
      animation: _scanController,
      builder: (context, child) {
        return CustomPaint(
          foregroundPainter: AiNeuralBorderPainter(
            progress: _scanController.value,
            colors: [ai.cyan, ai.violet, ai.emerald, ai.cyan],
            radius: theme.borderRadiusMd,
            strokeWidth: 1.35,
            intensity: _isRunning ? (theme.isDark ? 0.78 : 0.58) : 0.0,
          ),
          child: child,
        );
      },
      child: AnimatedContainer(
        duration: duration,
        decoration: BoxDecoration(
          color: cardSurface,
          borderRadius: theme.borderRadiusMd,
          border: Border.all(color: borderColor),
          boxShadow: _isRunning
              ? [
                  BoxShadow(
                    color: ai.cyan.withValues(
                      alpha: theme.isDark ? 0.14 : 0.08,
                    ),
                    blurRadius: 18,
                    spreadRadius: -4,
                  ),
                ]
              : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(
            math.max(0.0, theme.radiusMd - 1),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 2px sweeping neural scan beam along top edge when running
              if (_isRunning)
                SizedBox(
                  height: 2,
                  child: disableAnimations
                      ? DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [ai.cyan, ai.violet, ai.emerald],
                            ),
                          ),
                        )
                      : AnimatedBuilder(
                          animation: _scanController,
                          builder: (context, _) {
                            return CustomPaint(
                              painter: AiScanLinePainter(
                                progress: _scanController.value,
                                colors: [ai.cyan, ai.violet, ai.emerald],
                              ),
                            );
                          },
                        ),
                ),
              MouseRegion(
                cursor: _hasDetails
                    ? SystemMouseCursors.click
                    : SystemMouseCursors.basic,
                onEnter: (_) => setState(() => _hovered = true),
                onExit: (_) => setState(() => _hovered = false),
                child: GestureDetector(
                  onTap: _hasDetails ? _toggle : null,
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: duration,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: _hovered && _hasDetails
                          ? theme.surfaceHover.withValues(
                              alpha: theme.isDark ? 0.65 : 0.85,
                            )
                          : theme.surfaceHover.withValues(alpha: 0.0),
                    ),
                    child: Row(
                      children: [
                        // Futuristic tool icon well
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: _isRunning
                                ? ai.cyan.withValues(
                                    alpha: theme.isDark ? 0.14 : 0.10,
                                  )
                                : theme.surfaceElevated,
                            borderRadius: BorderRadius.circular(theme.radiusSm),
                            border: Border.all(
                              color: _isRunning
                                  ? ai.cyan.withValues(alpha: 0.42)
                                  : theme.border,
                            ),
                            boxShadow: _isRunning
                                ? [
                                    BoxShadow(
                                      color: ai.cyan.withValues(
                                        alpha: theme.isDark ? 0.22 : 0.12,
                                      ),
                                      blurRadius: 8,
                                    ),
                                  ]
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            widget.icon,
                            size: 14.5,
                            color: _isRunning
                                ? readableStatusColor
                                : theme.foreground,
                          ),
                        ),
                        const SizedBox(width: 10),
                        // MCP tool name + @serverName neural tag chip
                        Expanded(
                          child: Wrap(
                            spacing: 7,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                widget.toolName,
                                style: TextStyle(
                                  color: theme.foreground,
                                  fontSize: 13,
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              if (widget.serverName != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6.5,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: ai.violet.withValues(
                                      alpha: theme.isDark ? 0.12 : 0.08,
                                    ),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: ai.violet.withValues(
                                        alpha: theme.isDark ? 0.30 : 0.24,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 5,
                                        height: 5,
                                        decoration: BoxDecoration(
                                          color: statusColor,
                                          shape: BoxShape.circle,
                                          boxShadow: _isRunning
                                              ? [
                                                  BoxShadow(
                                                    color: statusColor
                                                        .withValues(alpha: 0.7),
                                                    blurRadius: 4,
                                                  ),
                                                ]
                                              : null,
                                        ),
                                      ),
                                      const SizedBox(width: 4.5),
                                      Text(
                                        '@${widget.serverName!}',
                                        style: TextStyle(
                                          color: _readableAccent(
                                            ai.violet,
                                            theme.isDark,
                                          ),
                                          fontSize: 10.5,
                                          fontFamily: 'monospace',
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Telemetry right cluster: latency + glowing status pill + chevron
                        if (latencyText != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6.5,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: theme.surfaceElevated,
                              borderRadius:
                                  BorderRadius.circular(theme.radiusSm),
                              border: Border.all(color: theme.border),
                            ),
                            child: Text(
                              latencyText,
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
                          const SizedBox(width: 7),
                        ],
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3.5,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(
                              alpha: theme.isDark ? 0.16 : 0.11,
                            ),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: statusColor.withValues(
                                alpha: theme.isDark ? 0.45 : 0.36,
                              ),
                            ),
                            boxShadow: widget.status != AiToolCallStatus.pending
                                ? [
                                    BoxShadow(
                                      color: statusColor.withValues(
                                        alpha: theme.isDark ? 0.22 : 0.12,
                                      ),
                                      blurRadius: 9,
                                      spreadRadius: -1,
                                    ),
                                  ]
                                : null,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _StatusGlyph(
                                status: widget.status,
                                color: readableStatusColor,
                                ai: ai,
                                controller: _spinController,
                                disableAnimations: disableAnimations,
                                isDark: theme.isDark,
                              ),
                              const SizedBox(width: 5.5),
                              Text(
                                statusLabel,
                                style: TextStyle(
                                  color: readableStatusColor,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.65,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_hasDetails) ...[
                          const SizedBox(width: 6),
                          AnimatedRotation(
                            turns: _isExpanded ? 0.5 : 0.0,
                            duration: duration,
                            curve: Curves.easeOutCubic,
                            child: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: theme.mutedForeground,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              ClipRect(
                child: AnimatedSize(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: _isExpanded && _hasDetails
                      ? Container(
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                color: _isRunning
                                    ? ai.cyan.withValues(alpha: 0.22)
                                    : theme.border,
                              ),
                            ),
                          ),
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (widget.arguments != null)
                                _PayloadWell(
                                  label: 'ARGUMENTS',
                                  content: _formatPayload(widget.arguments!),
                                  accentDot: ai.cyan,
                                ),
                              if (widget.arguments != null &&
                                  (widget.output != null ||
                                      widget.errorMessage != null))
                                const SizedBox(height: 10),
                              if (widget.errorMessage != null)
                                _PayloadWell(
                                  label: 'ERROR',
                                  content: widget.errorMessage!,
                                  accentDot: coralError,
                                  isError: true,
                                )
                              else if (widget.output != null)
                                _PayloadWell(
                                  label: 'OUTPUT',
                                  content: _formatPayload(widget.output!),
                                  accentDot: ai.emerald,
                                ),
                            ],
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusGlyph extends StatelessWidget {
  const _StatusGlyph({
    required this.status,
    required this.color,
    required this.ai,
    required this.controller,
    required this.disableAnimations,
    required this.isDark,
  });

  final AiToolCallStatus status;
  final Color color;
  final AiNeuralColors ai;
  final AnimationController controller;
  final bool disableAnimations;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      AiToolCallStatus.running => disableAnimations
          ? Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            )
          : AnimatedBuilder(
              animation: controller,
              builder: (context, _) {
                return CustomPaint(
                  size: const Size.square(13),
                  painter: _DualArcNeuralSpinnerPainter(
                    primary: ai.cyan,
                    secondary: ai.violet,
                    progress: controller.value,
                    isDark: isDark,
                  ),
                );
              },
            ),
      AiToolCallStatus.success => Icon(
          Icons.check_rounded,
          size: 12,
          color: color,
        ),
      AiToolCallStatus.error => Icon(
          Icons.error_outline_rounded,
          size: 12,
          color: color,
        ),
      AiToolCallStatus.pending => Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
    };
  }
}

class _DualArcNeuralSpinnerPainter extends CustomPainter {
  const _DualArcNeuralSpinnerPainter({
    required this.primary,
    required this.secondary,
    required this.progress,
    required this.isDark,
  });

  final Color primary;
  final Color secondary;
  final double progress;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = (size.shortestSide - 2) / 2;
    final innerRadius = outerRadius * 0.56;
    final angle = progress * math.pi * 2.0;

    // Soft radial aura behind the dual-arc spinner
    canvas.drawCircle(
      center,
      outerRadius * 1.25,
      Paint()
        ..shader = RadialGradient(
          colors: [
            primary.withValues(alpha: isDark ? 0.36 : 0.22),
            secondary.withValues(alpha: isDark ? 0.16 : 0.09),
            primary.withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromCircle(center: center, radius: outerRadius * 1.25),
        ),
    );

    // Subtle track
    canvas.drawCircle(
      center,
      outerRadius,
      Paint()
        ..color = primary.withValues(alpha: 0.20)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // Outer clockwise gradient arc (cyan -> violet)
    final outerRect = Rect.fromCircle(center: center, radius: outerRadius);
    final outerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: [primary, secondary, primary],
        transform: GradientRotation(angle),
      ).createShader(outerRect);
    canvas.drawArc(
      outerRect,
      angle,
      math.pi * 1.2,
      false,
      outerPaint,
    );

    // Inner counter-rotating neural core arc (violet -> cyan)
    final innerRect = Rect.fromCircle(center: center, radius: innerRadius);
    final innerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.35
      ..strokeCap = StrokeCap.round
      ..color = secondary.withValues(alpha: 0.92);
    canvas.drawArc(
      innerRect,
      -angle * 1.5,
      math.pi * 0.95,
      false,
      innerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _DualArcNeuralSpinnerPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.primary != primary ||
      oldDelegate.secondary != secondary;
}

class _PayloadWell extends StatefulWidget {
  const _PayloadWell({
    required this.label,
    required this.content,
    required this.accentDot,
    this.isError = false,
  });

  final String label;
  final String content;
  final Color accentDot;
  final bool isError;

  @override
  State<_PayloadWell> createState() => _PayloadWellState();
}

class _PayloadWellState extends State<_PayloadWell> {
  bool _copied = false;
  bool _hovered = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.content));
    if (!mounted) return;
    setState(() => _copied = true);
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  bool get _looksLikeJson {
    final t = widget.content.trim();
    return (t.startsWith('{') && t.endsWith('}')) ||
        (t.startsWith('[') && t.endsWith(']'));
  }

  Color _readableTokenColor(Color color, bool isDark) {
    if (isDark) return color;
    final hsl = HSLColor.fromColor(color);
    return hsl.withLightness(math.min(hsl.lightness, 0.37)).toColor();
  }

  List<TextSpan> _highlightJson({
    required String source,
    required Color keyColor,
    required Color stringColor,
    required Color literalColor,
    required Color punctColor,
    required Color baseColor,
  }) {
    final spans = <TextSpan>[];
    final len = source.length;
    var i = 0;

    bool isBoundaryChar(int index) {
      if (index < 0 || index >= len) return true;
      final c = source.codeUnitAt(index);
      final isWord = (c >= 48 && c <= 57) || // 0-9
          (c >= 65 && c <= 90) || // A-Z
          (c >= 97 && c <= 122) || // a-z
          c == 95; // _
      return !isWord;
    }

    while (i < len) {
      final ch = source.codeUnitAt(i);

      // Quoted string (JSON key or string value)
      if (ch == 34) {
        final start = i;
        i++;
        while (i < len) {
          final c = source.codeUnitAt(i);
          if (c == 92) {
            // Backslash escape
            i += (i + 1 < len) ? 2 : 1;
            continue;
          }
          if (c == 34) {
            i++;
            break;
          }
          i++;
        }
        // Look ahead past whitespace to see if followed by ':'
        var look = i;
        while (look < len) {
          final wc = source.codeUnitAt(look);
          if (wc == 32 || wc == 9 || wc == 10 || wc == 13) {
            look++;
          } else {
            break;
          }
        }
        final isKey = look < len && source.codeUnitAt(look) == 58; // ':'
        spans.add(
          TextSpan(
            text: source.substring(start, i),
            style: TextStyle(
              color: isKey ? keyColor : stringColor,
              fontWeight: isKey ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        );
        continue;
      }

      // Punctuation: { } [ ] : ,
      if (ch == 123 ||
          ch == 125 ||
          ch == 91 ||
          ch == 93 ||
          ch == 58 ||
          ch == 44) {
        spans.add(
          TextSpan(
            text: source[i],
            style: TextStyle(color: punctColor),
          ),
        );
        i++;
        continue;
      }

      // Numbers: -?digits(.digits)?([eE][+-]?digits)?
      final isDigit = ch >= 48 && ch <= 57;
      final isNegNumber = ch == 45 &&
          i + 1 < len &&
          source.codeUnitAt(i + 1) >= 48 &&
          source.codeUnitAt(i + 1) <= 57;
      if ((isDigit || isNegNumber) && isBoundaryChar(i - 1)) {
        final start = i;
        if (ch == 45) i++;
        while (i < len &&
            source.codeUnitAt(i) >= 48 &&
            source.codeUnitAt(i) <= 57) {
          i++;
        }
        if (i < len && source.codeUnitAt(i) == 46) {
          i++;
          while (i < len &&
              source.codeUnitAt(i) >= 48 &&
              source.codeUnitAt(i) <= 57) {
            i++;
          }
        }
        if (i < len &&
            (source.codeUnitAt(i) == 101 || source.codeUnitAt(i) == 69)) {
          i++;
          if (i < len &&
              (source.codeUnitAt(i) == 43 || source.codeUnitAt(i) == 45)) {
            i++;
          }
          while (i < len &&
              source.codeUnitAt(i) >= 48 &&
              source.codeUnitAt(i) <= 57) {
            i++;
          }
        }
        spans.add(
          TextSpan(
            text: source.substring(start, i),
            style: TextStyle(
              color: literalColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        );
        continue;
      }

      // Booleans / null literals
      if (isBoundaryChar(i - 1)) {
        String? matched;
        if (source.startsWith('true', i) && isBoundaryChar(i + 4)) {
          matched = 'true';
        } else if (source.startsWith('false', i) && isBoundaryChar(i + 5)) {
          matched = 'false';
        } else if (source.startsWith('null', i) && isBoundaryChar(i + 4)) {
          matched = 'null';
        }
        if (matched != null) {
          spans.add(
            TextSpan(
              text: matched,
              style: TextStyle(
                color: literalColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          );
          i += matched.length;
          continue;
        }
      }

      // Accumulate plain/whitespace run
      final start = i;
      i++;
      while (i < len) {
        final nc = source.codeUnitAt(i);
        if (nc == 34 ||
            nc == 123 ||
            nc == 125 ||
            nc == 91 ||
            nc == 93 ||
            nc == 58 ||
            nc == 44 ||
            nc == 45 ||
            (nc >= 48 && nc <= 57) ||
            nc == 116 || // t
            nc == 102 || // f
            nc == 110) {
          break;
        }
        i++;
      }
      spans.add(
        TextSpan(
          text: source.substring(start, i),
          style: TextStyle(color: baseColor),
        ),
      );
    }

    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);

    final borderColor = widget.isError
        ? widget.accentDot.withValues(alpha: 0.38)
        : theme.border;

    final wellBg = widget.isError
        ? widget.accentDot.withValues(alpha: theme.isDark ? 0.10 : 0.06)
        : (theme.isDark
            ? Color.lerp(const Color(0xFF090C12), ai.surfaceTint, 0.45)!
            : Color.lerp(theme.background, ai.surfaceTint, 0.65)!);

    final headerBg = widget.isError
        ? widget.accentDot.withValues(alpha: theme.isDark ? 0.12 : 0.07)
        : (theme.isDark
            ? Colors.white.withValues(alpha: 0.03)
            : Colors.black.withValues(alpha: 0.025));

    final isJson = !widget.isError && _looksLikeJson;
    final monoStyle = TextStyle(
      color: widget.isError ? widget.accentDot : theme.foreground,
      fontFamily: 'monospace',
      fontSize: 12,
      height: 1.55,
    );

    final keyColor = _readableTokenColor(ai.cyan, theme.isDark);
    final stringColor = _readableTokenColor(ai.emerald, theme.isDark);
    final literalColor = _readableTokenColor(ai.violet, theme.isDark);
    final punctColor = theme.mutedForeground.withValues(
      alpha: theme.isDark ? 0.72 : 0.80,
    );

    return Container(
      decoration: BoxDecoration(
        color: wellBg,
        borderRadius: theme.borderRadiusSm,
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(10, 6, 8, 6),
            decoration: BoxDecoration(
              color: headerBg,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(math.max(0.0, theme.radiusSm - 1)),
              ),
              border: Border(bottom: BorderSide(color: borderColor)),
            ),
            child: Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: widget.accentDot,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6.5),
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: widget.isError
                          ? widget.accentDot
                          : theme.mutedForeground,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.75,
                    ),
                  ),
                ),
                if (isJson) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: ai.cyan.withValues(
                        alpha: theme.isDark ? 0.14 : 0.10,
                      ),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'JSON',
                      style: TextStyle(
                        color: keyColor,
                        fontSize: 9,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  onEnter: (_) => setState(() => _hovered = true),
                  onExit: (_) => setState(() => _hovered = false),
                  child: GestureDetector(
                    onTap: _copy,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6.5,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: _hovered
                            ? theme.surfaceHover
                            : theme.surfaceHover.withValues(alpha: 0.0),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _copied ? Icons.check_rounded : Icons.copy_rounded,
                            size: 12,
                            color: _copied
                                ? _readableTokenColor(
                                    ai.emerald,
                                    theme.isDark,
                                  )
                                : theme.mutedForeground,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _copied ? 'Copied' : 'Copy',
                            style: TextStyle(
                              color: _copied
                                  ? _readableTokenColor(
                                      ai.emerald,
                                      theme.isDark,
                                    )
                                  : theme.mutedForeground,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(11),
            child: isJson
                ? SelectableText.rich(
                    TextSpan(
                      style: monoStyle,
                      children: _highlightJson(
                        source: widget.content,
                        keyColor: keyColor,
                        stringColor: stringColor,
                        literalColor: literalColor,
                        punctColor: punctColor,
                        baseColor: theme.foreground,
                      ),
                    ),
                  )
                : SelectableText(
                    widget.content,
                    style: monoStyle,
                  ),
          ),
        ],
      ),
    );
  }
}
