import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

/// Execution status of an MCP or function tool invocation in [AiToolCallCard].
enum AiToolCallStatus {
  pending,
  running,
  success,
  error,
}

/// Expandable MCP / function-call execution card displaying tool name, status
/// indicator (`running` spinner / `success` / `error`), execution latency
/// badge, and formatted monospace arguments & output payloads.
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
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinController;
  late bool _localExpanded;
  bool _hovered = false;

  bool get _isExpanded => widget.expanded ?? _localExpanded;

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
      duration: const Duration(milliseconds: 900),
    );
    if (widget.status == AiToolCallStatus.running) {
      _spinController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant AiToolCallCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.status != widget.status) {
      if (widget.status == AiToolCallStatus.running) {
        _spinController.repeat();
      } else {
        _spinController.stop();
      }
    }
  }

  @override
  void dispose() {
    _spinController.dispose();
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

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 190);
    final latencyText = _resolvedLatency();

    final statusColor = switch (widget.status) {
      AiToolCallStatus.pending => theme.mutedForeground,
      AiToolCallStatus.running => theme.info,
      AiToolCallStatus.success => theme.success,
      AiToolCallStatus.error => theme.destructive,
    };

    final statusLabel = switch (widget.status) {
      AiToolCallStatus.pending => 'Queued',
      AiToolCallStatus.running => 'Running',
      AiToolCallStatus.success => 'Done',
      AiToolCallStatus.error => 'Failed',
    };

    return AnimatedContainer(
      duration: duration,
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: theme.borderRadiusMd,
        border: Border.all(
          color: widget.status == AiToolCallStatus.error
              ? theme.destructive.withValues(alpha: 0.45)
              : (_hovered || _isExpanded ? theme.borderStrong : theme.border),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
                      ? theme.surfaceHover
                      : theme.surfaceHover.withValues(alpha: 0.0),
                  borderRadius: _isExpanded
                      ? BorderRadius.vertical(
                          top: Radius.circular(theme.radiusMd - 1),
                        )
                      : BorderRadius.circular(theme.radiusMd - 1),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: theme.surfaceElevated,
                        borderRadius: BorderRadius.circular(theme.radiusSm),
                        border: Border.all(color: theme.border),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        widget.icon,
                        size: 14,
                        color: theme.foreground,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (widget.serverName != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5.5,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: theme.surfaceElevated,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: theme.border),
                              ),
                              child: Text(
                                widget.serverName!,
                                style: TextStyle(
                                  color: theme.mutedForeground,
                                  fontSize: 10.5,
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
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
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (latencyText != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: theme.surfaceElevated,
                          borderRadius: BorderRadius.circular(theme.radiusSm),
                          border: Border.all(color: theme.border),
                        ),
                        child: Text(
                          latencyText,
                          style: TextStyle(
                            color: theme.mutedForeground,
                            fontSize: 10.5,
                            fontFamily: 'monospace',
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                    ],
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(
                          alpha: theme.isDark ? 0.16 : 0.10,
                        ),
                        borderRadius: BorderRadius.circular(theme.radiusSm),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _StatusGlyph(
                            status: widget.status,
                            color: statusColor,
                            controller: _spinController,
                            disableAnimations: disableAnimations,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            statusLabel,
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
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
                        border: Border(top: BorderSide(color: theme.border)),
                      ),
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (widget.arguments != null)
                            _PayloadWell(
                              label: 'ARGUMENTS',
                              content: _formatPayload(widget.arguments!),
                            ),
                          if (widget.arguments != null &&
                              (widget.output != null ||
                                  widget.errorMessage != null))
                            const SizedBox(height: 10),
                          if (widget.errorMessage != null)
                            _PayloadWell(
                              label: 'ERROR',
                              content: widget.errorMessage!,
                              isError: true,
                            )
                          else if (widget.output != null)
                            _PayloadWell(
                              label: 'OUTPUT',
                              content: _formatPayload(widget.output!),
                            ),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusGlyph extends StatelessWidget {
  const _StatusGlyph({
    required this.status,
    required this.color,
    required this.controller,
    required this.disableAnimations,
  });

  final AiToolCallStatus status;
  final Color color;
  final AnimationController controller;
  final bool disableAnimations;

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
                  size: const Size.square(11),
                  painter: _ArcSpinnerPainter(
                    color: color,
                    angle: controller.value * 2 * math.pi,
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

class _ArcSpinnerPainter extends CustomPainter {
  const _ArcSpinnerPainter({
    required this.color,
    required this.angle,
  });

  final Color color;
  final double angle;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - 2) / 2;
    final trackPaint = Paint()
      ..color = color.withValues(alpha: 0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawCircle(center, radius, trackPaint);

    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      angle,
      math.pi * 1.15,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ArcSpinnerPainter oldDelegate) =>
      oldDelegate.angle != angle || oldDelegate.color != color;
}

class _PayloadWell extends StatefulWidget {
  const _PayloadWell({
    required this.label,
    required this.content,
    this.isError = false,
  });

  final String label;
  final String content;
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

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final borderColor = widget.isError
        ? theme.destructive.withValues(alpha: 0.35)
        : theme.border;
    final bgColor = widget.isError
        ? theme.destructive.withValues(alpha: theme.isDark ? 0.10 : 0.06)
        : theme.background;

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: theme.borderRadiusSm,
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(10, 6, 8, 6),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: borderColor)),
            ),
            child: Row(
              children: [
                Text(
                  widget.label,
                  style: TextStyle(
                    color: widget.isError
                        ? theme.destructive
                        : theme.mutedForeground,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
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
                        horizontal: 6,
                        vertical: 2,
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
                                ? theme.success
                                : theme.mutedForeground,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _copied ? 'Copied' : 'Copy',
                            style: TextStyle(
                              color: _copied
                                  ? theme.success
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
            padding: const EdgeInsets.all(10),
            child: SelectableText(
              widget.content,
              style: TextStyle(
                color: widget.isError ? theme.destructive : theme.foreground,
                fontFamily: 'monospace',
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
