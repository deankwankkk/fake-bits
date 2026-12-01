import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

/// Monospace AI code viewer with language header bar, optional line numbers,
/// lightweight keyword/string/comment/number syntax tinting, word-wrap toggle,
/// and 1-click Copy button with copied confirmation.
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
    final lines = widget.code.split('\n');
    final lineNumberWidth = (lines.length.toString().length * 9.0) + 28.0;

    final codeContent = _CodeLinesView(
      lines: lines,
      showLineNumbers: widget.showLineNumbers,
      lineNumberWidth: lineNumberWidth,
      wrapLines: _wrapLines,
      theme: theme,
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
        color: theme.isDark ? theme.background : theme.surface,
        borderRadius: theme.borderRadiusMd,
        border: Border.all(color: theme.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
            decoration: BoxDecoration(
              color: theme.surfaceElevated,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(theme.radiusMd - 1),
              ),
              border: Border(bottom: BorderSide(color: theme.border)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: theme.surface,
                    borderRadius: BorderRadius.circular(theme.radiusSm - 1),
                    border: Border.all(color: theme.border),
                  ),
                  child: Text(
                    widget.language.toLowerCase(),
                    style: TextStyle(
                      color: theme.foreground,
                      fontSize: 11,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (widget.filename != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.filename!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: theme.mutedForeground,
                        fontSize: 12,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ] else
                  const Spacer(),
                _HeaderChipButton(
                  icon: Icons.wrap_text_rounded,
                  label: 'Wrap',
                  active: _wrapLines,
                  onTap: () => setState(() => _wrapLines = !_wrapLines),
                ),
                const SizedBox(width: 6),
                _HeaderChipButton(
                  icon: _copied ? Icons.check_rounded : Icons.copy_rounded,
                  label: _copied ? 'Copied' : 'Copy',
                  active: _copied,
                  activeColor: theme.success,
                  onTap: _handleCopy,
                ),
              ],
            ),
          ),
          body,
        ],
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
  });

  final List<String> lines;
  final bool showLineNumbers;
  final double lineNumberWidth;
  final bool wrapLines;
  final BitsThemeData theme;

  @override
  Widget build(BuildContext context) {
    final baseStyle = TextStyle(
      color: theme.foreground,
      fontFamily: 'monospace',
      fontSize: 12.5,
      height: 1.55,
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
                    padding: const EdgeInsets.only(left: 12, right: 10),
                    alignment: Alignment.topRight,
                    child: Text(
                      '${i + 1}',
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        color: theme.mutedForeground.withValues(alpha: 0.6),
                        fontFamily: 'monospace',
                        fontSize: 11.5,
                        height: 1.65,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  )
                else
                  const SizedBox(width: 12),
                if (wrapLines)
                  Expanded(
                    child: SelectableText.rich(
                      TextSpan(
                        style: baseStyle,
                        children: _highlightLine(lines[i], theme, baseStyle),
                      ),
                    ),
                  )
                else
                  SelectableText.rich(
                    TextSpan(
                      style: baseStyle,
                      children: _highlightLine(lines[i], theme, baseStyle),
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
  'fn',
  'for',
  'from',
  'function',
  'if',
  'implements',
  'import',
  'in',
  'int',
  'interface',
  'is',
  'late',
  'let',
  'new',
  'null',
  'override',
  'pub',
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
  'true',
  'try',
  'type',
  'var',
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
  r'\b\d+(?:\.\d+)?\b|'
  r'\b[A-Za-z_][A-Za-z0-9_]*\b)',
);

List<InlineSpan> _highlightLine(
  String line,
  BitsThemeData theme,
  TextStyle baseStyle,
) {
  if (line.isEmpty) {
    return [TextSpan(text: ' ', style: baseStyle)];
  }

  final keywordColor =
      theme.accent == theme.foreground ? theme.info : theme.accent;
  final stringColor = theme.success;
  final numberColor = theme.warning;
  final commentColor = theme.mutedForeground.withValues(alpha: 0.78);
  final typeColor = theme.info;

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
    } else if (RegExp(r'^\d').hasMatch(token)) {
      tokenStyle = baseStyle.copyWith(color: numberColor);
    } else if (_kKeywords.contains(token)) {
      tokenStyle = baseStyle.copyWith(
        color: keywordColor,
        fontWeight: FontWeight.w600,
      );
    } else if (token.length > 1 &&
        token[0] == token[0].toUpperCase() &&
        token[0] != token[0].toLowerCase()) {
      tokenStyle = baseStyle.copyWith(color: typeColor);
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
    required this.label,
    required this.onTap,
    this.active = false,
    this.activeColor,
  });

  final IconData icon;
  final String label;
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

    final fg = widget.active
        ? (widget.activeColor ?? theme.foreground)
        : (_hovered ? theme.foreground : theme.mutedForeground);

    final bg = widget.active
        ? (widget.activeColor ?? theme.primary)
            .withValues(alpha: theme.isDark ? 0.16 : 0.10)
        : (_hovered
            ? theme.surfaceHover
            : theme.surfaceHover.withValues(alpha: 0.0));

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
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(theme.radiusSm - 1),
            border: Border.all(
              color: widget.active
                  ? (widget.activeColor ?? theme.primary).withValues(alpha: 0.35)
                  : (_hovered
                      ? theme.border
                      : theme.border.withValues(alpha: 0.0)),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 13, color: fg),
              const SizedBox(width: 4),
              Text(
                widget.label,
                style: TextStyle(
                  color: fg,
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
