import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';
import 'ai_visual_effects.dart';

/// Monospace AI code viewer with Neural Prism IDE chrome, 1.5px top neural
/// gradient hairline, glowing language badge, line-count pill, optional line
/// numbers, dark/light-tuned syntax highlighting, word-wrap toggle, and
/// 1-click Copy button with emerald confirmation feedback.
class AiCodeBlock extends StatefulWidget {
  const AiCodeBlock({
    super.key,
    required this.code,
    this.language = 'dart',
    this.filename,
    this.showLineNumbers = true,
    this.initialWrap = false,
    this.maxHeight,
    this.onCopied,
  });

  final String code;
  final String language;
  final String? filename;
  final bool showLineNumbers;
  final bool initialWrap;
  final double? maxHeight;
  final VoidCallback? onCopied;

  @override
  State<AiCodeBlock> createState() => _AiCodeBlockState();
}

class _AiCodeBlockState extends State<AiCodeBlock> {
  late bool _wrapLines;
  bool _copied = false;
  Timer? _copyTimer;

  @override
  void initState() {
    super.initState();
    _wrapLines = widget.initialWrap;
  }

  @override
  void didUpdateWidget(covariant AiCodeBlock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialWrap != widget.initialWrap) {
      _wrapLines = widget.initialWrap;
    }
  }

  @override
  void dispose() {
    _copyTimer?.cancel();
    super.dispose();
  }

  Future<void> _handleCopy() async {
    await Clipboard.setData(ClipboardData(text: widget.code));
    widget.onCopied?.call();
    if (!mounted) return;
    setState(() => _copied = true);
    _copyTimer?.cancel();
    _copyTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _copied = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final lines = widget.code.split('\n');
    final lineCount = lines.length;
    final lineCountLabel = lineCount == 1 ? '1 line' : '$lineCount lines';
    final lineNumberWidth = (lineCount.toString().length * 9.0) + 28.0;

    final canvasBg = theme.isDark
        ? Color.lerp(theme.background, ai.surfaceTint, 0.55)!
        : Color.lerp(theme.surface, ai.surfaceTint, 0.25)!;
    final headerBg = theme.isDark
        ? Color.lerp(theme.surfaceElevated, ai.surfaceTint, 0.45)!
        : Color.lerp(theme.surfaceElevated, ai.surfaceTint, 0.35)!;
    final borderColor = Color.lerp(
      theme.border,
      ai.cyan,
      theme.isDark ? 0.18 : 0.14,
    )!;
    final langFg = theme.isDark
        ? Color.lerp(ai.cyan, Colors.white, 0.22)!
        : Color.lerp(ai.cyan, const Color(0xFF0C4A6E), 0.36)!;

    final codeContent = _CodeLinesView(
      lines: lines,
      showLineNumbers: widget.showLineNumbers,
      lineNumberWidth: lineNumberWidth,
      wrapLines: _wrapLines,
      theme: theme,
      ai: ai,
    );

    Widget body = _wrapLines
        ? Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: codeContent,
          )
        : SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: codeContent,
          );

    if (widget.maxHeight != null) {
      body = ConstrainedBox(
        constraints: BoxConstraints(maxHeight: widget.maxHeight!),
        child: SingleChildScrollView(child: body),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: canvasBg,
        borderRadius: theme.borderRadiusMd,
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: (theme.isDark ? Colors.black : ai.cyan).withValues(
              alpha: theme.isDark ? 0.26 : 0.06,
            ),
            blurRadius: theme.isDark ? 16 : 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          (theme.radiusMd - 1).clamp(0.0, 999.0),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1.5px top neural gradient hairline across the code canvas header
            Container(
              height: 1.5,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [ai.cyan, ai.violet, ai.emerald],
                ),
              ),
            ),
            // IDE / Artifact studio chrome header
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
              decoration: BoxDecoration(
                color: headerBg,
                border: Border(
                  bottom: BorderSide(
                    color: theme.border.withValues(alpha: 0.9),
                  ),
                ),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final showDots = constraints.maxWidth >= 300;
                  final showLinePill = constraints.maxWidth >= 340;
                  final compactButtons = constraints.maxWidth < 260;

                  return Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            if (showDots) ...[
                              _StudioWindowDots(ai: ai, isDark: theme.isDark),
                              const SizedBox(width: 10),
                            ],
                            // Glowing language pill badge
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7.5,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: ai.cyan.withValues(
                                  alpha: theme.isDark ? 0.16 : 0.11,
                                ),
                                borderRadius: BorderRadius.circular(
                                  (theme.radiusSm - 1).clamp(4.0, 99.0),
                                ),
                                border: Border.all(
                                  color: ai.cyan.withValues(
                                    alpha: theme.isDark ? 0.44 : 0.34,
                                  ),
                                ),
                                boxShadow: theme.isDark
                                    ? [
                                        BoxShadow(
                                          color: ai.cyan.withValues(alpha: 0.18),
                                          blurRadius: 8,
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Text(
                                widget.language.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: langFg,
                                  fontSize: 10.5,
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.65,
                                ),
                              ),
                            ),
                            if (widget.filename != null) ...[
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  widget.filename!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: theme.foreground
                                        .withValues(alpha: 0.78),
                                    fontSize: 12,
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                            if (showLinePill) ...[
                              const SizedBox(width: 8),
                              Flexible(
                                flex: 0,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6.5,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.surface.withValues(
                                      alpha: theme.isDark ? 0.65 : 0.9,
                                    ),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color:
                                          theme.border.withValues(alpha: 0.85),
                                    ),
                                  ),
                                  child: Text(
                                    lineCountLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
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
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _HeaderChipButton(
                        icon: Icons.wrap_text_rounded,
                        label: compactButtons ? null : 'Wrap',
                        active: _wrapLines,
                        activeColor: ai.violet,
                        onTap: () => setState(() => _wrapLines = !_wrapLines),
                      ),
                      const SizedBox(width: 6),
                      _HeaderChipButton(
                        icon: _copied
                            ? Icons.check_rounded
                            : Icons.copy_rounded,
                        label: compactButtons
                            ? null
                            : (_copied ? 'Copied ✓' : 'Copy'),
                        active: _copied,
                        activeColor: ai.emerald,
                        onTap: _handleCopy,
                      ),
                    ],
                  );
                },
              ),
            ),
            body,
          ],
        ),
      ),
    );
  }
}

class _StudioWindowDots extends StatelessWidget {
  const _StudioWindowDots({
    required this.ai,
    required this.isDark,
  });

  final AiNeuralColors ai;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final alpha = isDark ? 0.58 : 0.48;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _dot(const Color(0xFFFF5F56).withValues(alpha: alpha)),
        const SizedBox(width: 5),
        _dot(const Color(0xFFFFBD2E).withValues(alpha: alpha)),
        const SizedBox(width: 5),
        _dot(ai.emerald.withValues(alpha: isDark ? 0.7 : 0.58)),
      ],
    );
  }

  Widget _dot(Color color) {
    return Container(
      width: 7.5,
      height: 7.5,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(
          color: color.withValues(alpha: (color.a + 0.25).clamp(0.0, 1.0)),
          width: 0.75,
        ),
      ),
    );
  }
}

class _CodeLinesView extends StatelessWidget {
  const _CodeLinesView({
    required this.lines,
    required this.showLineNumbers,
    required this.lineNumberWidth,
    required this.wrapLines,
    required this.theme,
    required this.ai,
  });

  final List<String> lines;
  final bool showLineNumbers;
  final double lineNumberWidth;
  final bool wrapLines;
  final BitsThemeData theme;
  final AiNeuralColors ai;

  @override
  Widget build(BuildContext context) {
    final baseStyle = TextStyle(
      color: theme.foreground,
      fontFamily: 'monospace',
      fontSize: 12.5,
      height: 1.58,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < lines.length; i++)
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: wrapLines ? MainAxisSize.max : MainAxisSize.min,
              children: [
                if (showLineNumbers)
                  Container(
                    width: lineNumberWidth,
                    margin: const EdgeInsets.only(right: 10),
                    padding: const EdgeInsets.only(left: 10, right: 10),
                    alignment: Alignment.topRight,
                    decoration: BoxDecoration(
                      border: Border(
                        right: BorderSide(
                          color: theme.border.withValues(alpha: 0.45),
                        ),
                      ),
                    ),
                    child: Text(
                      '${i + 1}',
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        color: theme.mutedForeground.withValues(alpha: 0.55),
                        fontFamily: 'monospace',
                        fontSize: 11.5,
                        height: 1.68,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  )
                else
                  const SizedBox(width: 14),
                if (wrapLines)
                  Expanded(
                    child: SelectableText.rich(
                      TextSpan(
                        style: baseStyle,
                        children:
                            _highlightLine(lines[i], theme, ai, baseStyle),
                      ),
                    ),
                  )
                else
                  SelectableText.rich(
                    TextSpan(
                      style: baseStyle,
                      children: _highlightLine(lines[i], theme, ai, baseStyle),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

const Set<String> _kKeywords = {
  'abstract',
  'as',
  'async',
  'await',
  'bool',
  'break',
  'case',
  'catch',
  'class',
  'const',
  'continue',
  'def',
  'default',
  'double',
  'else',
  'enum',
  'export',
  'extends',
  'false',
  'final',
  'finally',
  'float',
  'fn',
  'for',
  'from',
  'function',
  'if',
  'impl',
  'implements',
  'import',
  'in',
  'int',
  'interface',
  'is',
  'late',
  'let',
  'match',
  'new',
  'null',
  'out',
  'override',
  'precision',
  'pub',
  'readonly',
  'required',
  'return',
  'select',
  'SELECT',
  'FROM',
  'WHERE',
  'static',
  'struct',
  'super',
  'switch',
  'this',
  'throw',
  'trait',
  'true',
  'try',
  'type',
  'uniform',
  'use',
  'var',
  'vec2',
  'vec3',
  'vec4',
  'void',
  'while',
  'with',
  'yield',
};

final RegExp _kTokenPattern = RegExp(
  r'(//.*$|#.*$|/\*.*?\*/|'
  r"'(?:\\.|[^'\\])*'|"
  r'"(?:\\.|[^"\\])*"|'
  r'`(?:\\.|[^`\\])*`|'
  r'@[A-Za-z_][A-Za-z0-9_]*|'
  r'\b0x[0-9A-Fa-f]+\b|'
  r'\b\d+(?:\.\d+)?\b|'
  r'\b[A-Za-z_][A-Za-z0-9_]*\b)',
);

List<InlineSpan> _highlightLine(
  String line,
  BitsThemeData theme,
  AiNeuralColors ai,
  TextStyle baseStyle,
) {
  if (line.isEmpty) {
    return [TextSpan(text: ' ', style: baseStyle)];
  }

  final isDark = theme.isDark;
  final keywordColor = isDark
      ? Color.lerp(ai.violet, const Color(0xFFD8B4FE), 0.32)!
      : Color.lerp(ai.violet, const Color(0xFF5B21B6), 0.42)!;
  final typeColor = isDark
      ? Color.lerp(ai.cyan, const Color(0xFF7DD3FC), 0.25)!
      : Color.lerp(ai.cyan, const Color(0xFF0369A1), 0.44)!;
  final stringColor = isDark
      ? Color.lerp(ai.emerald, const Color(0xFF6EE7B7), 0.25)!
      : Color.lerp(ai.emerald, const Color(0xFF047857), 0.42)!;
  final numberColor = isDark
      ? const Color(0xFFFBBF24)
      : const Color(0xFFB45309);
  final annotationColor = isDark
      ? const Color(0xFFF472B6)
      : const Color(0xFFBE185D);
  final commentColor = theme.mutedForeground.withValues(
    alpha: isDark ? 0.72 : 0.78,
  );

  final spans = <InlineSpan>[];
  var cursor = 0;

  for (final match in _kTokenPattern.allMatches(line)) {
    if (match.start > cursor) {
      spans.add(
        TextSpan(text: line.substring(cursor, match.start), style: baseStyle),
      );
    }

    final token = match.group(0)!;
    TextStyle tokenStyle = baseStyle;

    if (token.startsWith('//') ||
        token.startsWith('#') ||
        token.startsWith('/*')) {
      tokenStyle = baseStyle.copyWith(
        color: commentColor,
        fontStyle: FontStyle.italic,
      );
    } else if (token.startsWith("'") ||
        token.startsWith('"') ||
        token.startsWith('`')) {
      tokenStyle = baseStyle.copyWith(color: stringColor);
    } else if (token.startsWith('@')) {
      tokenStyle = baseStyle.copyWith(
        color: annotationColor,
        fontWeight: FontWeight.w500,
      );
    } else if (RegExp(r'^\d').hasMatch(token)) {
      tokenStyle = baseStyle.copyWith(
        color: numberColor,
        fontWeight: FontWeight.w500,
      );
    } else if (_kKeywords.contains(token)) {
      tokenStyle = baseStyle.copyWith(
        color: keywordColor,
        fontWeight: FontWeight.w600,
      );
    } else if (token.length > 1 &&
        token[0] == token[0].toUpperCase() &&
        token[0] != token[0].toLowerCase()) {
      tokenStyle = baseStyle.copyWith(
        color: typeColor,
        fontWeight: FontWeight.w500,
      );
    }

    spans.add(TextSpan(text: token, style: tokenStyle));
    cursor = match.end;
  }

  if (cursor < line.length) {
    spans.add(TextSpan(text: line.substring(cursor), style: baseStyle));
  }

  return spans;
}

class _HeaderChipButton extends StatefulWidget {
  const _HeaderChipButton({
    required this.icon,
    required this.onTap,
    this.label,
    this.active = false,
    this.activeColor,
  });

  final IconData icon;
  final String? label;
  final VoidCallback onTap;
  final bool active;
  final Color? activeColor;

  @override
  State<_HeaderChipButton> createState() => _HeaderChipButtonState();
}

class _HeaderChipButtonState extends State<_HeaderChipButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final accent = widget.activeColor ?? theme.primary;
    final activeFg = theme.isDark
        ? Color.lerp(accent, Colors.white, 0.2)!
        : Color.lerp(accent, Colors.black, 0.25)!;

    final fg = widget.active
        ? activeFg
        : (_hovered ? theme.foreground : theme.mutedForeground);

    final bg = widget.active
        ? accent.withValues(alpha: theme.isDark ? 0.18 : 0.12)
        : (_hovered
            ? theme.surfaceHover
            : theme.surfaceHover.withValues(alpha: 0.0));

    final borderColor = widget.active
        ? accent.withValues(alpha: theme.isDark ? 0.48 : 0.38)
        : (_hovered ? theme.borderStrong : theme.border.withValues(alpha: 0.0));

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
          padding: const EdgeInsets.symmetric(horizontal: 7.5, vertical: 4),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(
              (theme.radiusSm - 1).clamp(4.0, 99.0),
            ),
            border: Border.all(color: borderColor),
            boxShadow: widget.active && theme.isDark
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.22),
                      blurRadius: 8,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 13, color: fg),
              if (widget.label != null) ...[
                const SizedBox(width: 4),
                Text(
                  widget.label!,
                  style: TextStyle(
                    color: fg,
                    fontSize: 11.5,
                    fontWeight:
                        widget.active ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
