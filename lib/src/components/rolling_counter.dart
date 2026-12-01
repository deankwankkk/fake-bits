import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../theme/bits_theme.dart';

/// Mechanical odometer / rolling-digit counter where each digit column slides
/// vertically with spring physics whenever [value] changes.
class RollingCounter extends StatelessWidget {
  const RollingCounter({
    super.key,
    required this.value,
    this.decimalPlaces = 0,
    this.minDigits = 1,
    this.useGrouping = false,
    this.prefix,
    this.suffix,
    this.textStyle,
    this.digitHeight,
    this.digitWidth,
    this.gap = 1.0,
    this.showGradientFade = true,
    this.backgroundColor,
    this.borderColor,
    this.borderRadius,
    this.padding,
  });

  /// Numeric value to display and animate smoothly toward.
  final num value;

  /// Number of digits rendered after the decimal point.
  final int decimalPlaces;

  /// Minimum integer digit slots (zero-padded on the left if needed).
  final int minDigits;

  /// Inserts thousand comma separators when true.
  final bool useGrouping;

  /// Optional static prefix (e.g. `'$'`).
  final String? prefix;

  /// Optional static suffix (e.g. `'%'`, `'+'`).
  final String? suffix;

  /// Text style applied to digits and punctuation.
  final TextStyle? textStyle;

  /// Explicit vertical slot height per digit. Derived from fontSize if omitted.
  final double? digitHeight;

  /// Explicit horizontal width per digit column. Derived from fontSize if omitted.
  final double? digitWidth;

  /// Horizontal spacing between digit columns.
  final double gap;

  /// Applies soft top/bottom cylinder fade masks like a mechanical wheel.
  final bool showGradientFade;

  /// Optional container background color.
  final Color? backgroundColor;

  /// Optional container border color.
  final Color? borderColor;

  /// Optional container corner radius.
  final BorderRadius? borderRadius;

  /// Optional container padding.
  final EdgeInsetsGeometry? padding;

  String _formatValue() {
    final isNeg = value < 0;
    final absVal = value.abs();
    final fixed = absVal.toStringAsFixed(decimalPlaces.clamp(0, 6));
    final parts = fixed.split('.');
    var intPart = parts[0].padLeft(minDigits.clamp(1, 12), '0');

    if (useGrouping && intPart.length > 3) {
      final buf = StringBuffer();
      final rem = intPart.length % 3;
      for (var i = 0; i < intPart.length; i++) {
        if (i > 0 && (i - rem) % 3 == 0) {
          buf.write(',');
        }
        buf.write(intPart[i]);
      }
      intPart = buf.toString();
    }

    final sign = isNeg ? '-' : '';
    final frac = parts.length > 1 ? '.${parts[1]}' : '';
    return '$sign$intPart$frac';
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final effectiveStyle = (textStyle ??
            TextStyle(
              color: theme.foreground,
              fontSize: 38,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ))
        .copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
      height: 1.0,
    );

    final fontSize = effectiveStyle.fontSize ?? 38.0;
    final slotH = digitHeight ?? (fontSize * 1.24);
    final slotW = digitWidth ?? (fontSize * 0.66);

    final formatted = _formatValue();
    final chars = formatted.split('');
    final totalChars = chars.length;

    Widget row = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (prefix != null)
          Padding(
            padding: EdgeInsets.only(right: gap + 2),
            child: Text(prefix!, style: effectiveStyle),
          ),
        for (var i = 0; i < totalChars; i++) ...[
          _buildCharSlot(
            char: chars[i],
            placeKey: totalChars - 1 - i,
            style: effectiveStyle,
            slotH: slotH,
            slotW: slotW,
          ),
          if (i < totalChars - 1 && gap > 0) SizedBox(width: gap),
        ],
        if (suffix != null)
          Padding(
            padding: EdgeInsets.only(left: gap + 2),
            child: Text(suffix!, style: effectiveStyle),
          ),
      ],
    );

    if (showGradientFade) {
      row = ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            Colors.black,
            Colors.black,
            Colors.transparent,
          ],
          stops: [0.0, 0.16, 0.84, 1.0],
        ).createShader(bounds),
        child: row,
      );
    }

    if (backgroundColor == null && borderColor == null && padding == null) {
      return row;
    }

    return Container(
      padding: padding ?? const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: backgroundColor ?? theme.surface,
        borderRadius: borderRadius ?? theme.borderRadiusMd,
        border: Border.all(
          color: borderColor ?? theme.border,
          width: 1,
        ),
      ),
      child: row,
    );
  }

  Widget _buildCharSlot({
    required String char,
    required int placeKey,
    required TextStyle style,
    required double slotH,
    required double slotW,
  }) {
    final parsed = int.tryParse(char);
    if (parsed == null) {
      return SizedBox(
        height: slotH,
        child: Center(child: Text(char, style: style)),
      );
    }
    return _RollingDigitColumn(
      key: ValueKey<int>(placeKey),
      digit: parsed,
      height: slotH,
      width: slotW,
      style: style,
    );
  }
}

class _RollingDigitColumn extends StatefulWidget {
  const _RollingDigitColumn({
    super.key,
    required this.digit,
    required this.height,
    required this.width,
    required this.style,
  });

  final int digit;
  final double height;
  final double width;
  final TextStyle style;

  @override
  State<_RollingDigitColumn> createState() => _RollingDigitColumnState();
}

class _RollingDigitColumnState extends State<_RollingDigitColumn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(
      vsync: this,
      value: widget.digit.toDouble(),
    );
  }

  @override
  void didUpdateWidget(_RollingDigitColumn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.digit != widget.digit) {
      final reducedMotion =
          MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      final target = widget.digit.toDouble();
      if (reducedMotion) {
        _controller.value = target;
      } else {
        const spring = SpringDescription(mass: 1.0, stiffness: 180, damping: 20);
        _controller.animateWith(
          SpringSimulation(
            spring,
            _controller.value,
            target,
            _controller.velocity,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: ClipRect(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final current = _controller.value;
            return Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                for (var n = 0; n < 10; n++)
                  _buildDigitFace(n, current),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildDigitFace(int n, double current) {
    // Shortest circular wrap distance across 0..9 so 9->0 rolls smoothly forward.
    var delta = (n - current) % 10.0;
    if (delta > 5.0) delta -= 10.0;
    if (delta < -5.0) delta += 10.0;

    if (delta.abs() > 1.6) {
      return const SizedBox.shrink();
    }

    final dy = delta * widget.height;
    return Transform.translate(
      offset: Offset(0, dy),
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: Center(
          child: Text('$n', style: widget.style),
        ),
      ),
    );
  }
}
