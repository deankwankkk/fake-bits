import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Hairline horizontal or vertical divider with optional centered label.
class BitsDivider extends StatelessWidget {
  const BitsDivider({
    super.key,
    this.axis = Axis.horizontal,
    this.thickness = 1.0,
    this.color,
    this.indent = 0.0,
    this.endIndent = 0.0,
    this.label,
    this.labelWidget,
    this.spacing = 12.0,
    this.length,
  });

  final Axis axis;
  final double thickness;
  final Color? color;
  final double indent;
  final double endIndent;
  final String? label;
  final Widget? labelWidget;
  final double spacing;

  /// Optional explicit length (height when vertical, width when horizontal).
  final double? length;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final lineColor = color ?? theme.border;
    final hasLabel = labelWidget != null || (label != null && label!.isNotEmpty);

    if (axis == Axis.vertical) {
      return Padding(
        padding: EdgeInsets.only(top: indent, bottom: endIndent),
        child: Container(
          width: thickness,
          height: length ?? 20,
          color: lineColor,
        ),
      );
    }

    if (!hasLabel) {
      return Padding(
        padding: EdgeInsets.only(left: indent, right: endIndent),
        child: Container(
          width: length ?? double.infinity,
          height: thickness,
          color: lineColor,
        ),
      );
    }

    final centerChild = labelWidget ??
        Text(
          label!,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: theme.mutedForeground,
            letterSpacing: 0.2,
          ),
        );

    final row = Row(
      children: [
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(left: indent),
            child: Container(height: thickness, color: lineColor),
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: spacing),
          child: centerChild,
        ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: endIndent),
            child: Container(height: thickness, color: lineColor),
          ),
        ),
      ],
    );

    if (length != null) {
      return SizedBox(width: length, child: row);
    }
    return row;
  }
}
