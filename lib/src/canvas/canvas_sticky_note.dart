import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Muted editorial color tones available for [CanvasStickyNote].
enum StickyNoteTone {
  warmSand('Warm Sand'),
  sage('Sage'),
  slate('Slate'),
  rose('Rose'),
  obsidian('Obsidian');

  const StickyNoteTone(this.label);

  final String label;
}

@immutable
class _StickyNotePalette {
  const _StickyNotePalette({
    required this.background,
    required this.header,
    required this.border,
    required this.foreground,
    required this.muted,
    required this.swatch,
  });

  final Color background;
  final Color header;
  final Color border;
  final Color foreground;
  final Color muted;
  final Color swatch;

  static _StickyNotePalette resolve(StickyNoteTone tone, bool isDark) {
    if (isDark) {
      return switch (tone) {
        StickyNoteTone.warmSand => const _StickyNotePalette(
            background: Color(0xFF262118),
            header: Color(0xFF30291D),
            border: Color(0xFF493E2A),
            foreground: Color(0xFFF5ECDB),
            muted: Color(0xFFB3A387),
            swatch: Color(0xFFCBB07A),
          ),
        StickyNoteTone.sage => const _StickyNotePalette(
            background: Color(0xFF19231C),
            header: Color(0xFF202E24),
            border: Color(0xFF314738),
            foreground: Color(0xFFE5F0E7),
            muted: Color(0xFF8EA894),
            swatch: Color(0xFF74A37D),
          ),
        StickyNoteTone.slate => const _StickyNotePalette(
            background: Color(0xFF191F29),
            header: Color(0xFF202836),
            border: Color(0xFF323F54),
            foreground: Color(0xFFE6EDF7),
            muted: Color(0xFF8E9DB5),
            swatch: Color(0xFF7692BA),
          ),
        StickyNoteTone.rose => const _StickyNotePalette(
            background: Color(0xFF281A1F),
            header: Color(0xFF332127),
            border: Color(0xFF4F333D),
            foreground: Color(0xFFF6E5EA),
            muted: Color(0xFFB5909C),
            swatch: Color(0xFFC28294),
          ),
        StickyNoteTone.obsidian => const _StickyNotePalette(
            background: Color(0xFF15161A),
            header: Color(0xFF1D1F24),
            border: Color(0xFF32353E),
            foreground: Color(0xFFEDEDEF),
            muted: Color(0xFF8D929E),
            swatch: Color(0xFF525763),
          ),
      };
    }

    return switch (tone) {
      StickyNoteTone.warmSand => const _StickyNotePalette(
          background: Color(0xFFFAF3E3),
          header: Color(0xFFF2E6CA),
          border: Color(0xFFE2D0AA),
          foreground: Color(0xFF2B2316),
          muted: Color(0xFF7D6E55),
          swatch: Color(0xFFD1B172),
        ),
      StickyNoteTone.sage => const _StickyNotePalette(
          background: Color(0xFFECF3EC),
          header: Color(0xFFDFEBDF),
          border: Color(0xFFC4D8C6),
          foreground: Color(0xFF1B291E),
          muted: Color(0xFF5A6F5E),
          swatch: Color(0xFF7DA683),
        ),
      StickyNoteTone.slate => const _StickyNotePalette(
          background: Color(0xFFEDF1F7),
          header: Color(0xFFE0E8F2),
          border: Color(0xFFC5D1E3),
          foreground: Color(0xFF1B2330),
          muted: Color(0xFF5A687D),
          swatch: Color(0xFF7C95B8),
        ),
      StickyNoteTone.rose => const _StickyNotePalette(
          background: Color(0xFFF8ECEF),
          header: Color(0xFFF0DFE4),
          border: Color(0xFFDFC1CA),
          foreground: Color(0xFF2E1B21),
          muted: Color(0xFF7E5B66),
          swatch: Color(0xFFC78A9A),
        ),
      StickyNoteTone.obsidian => const _StickyNotePalette(
          background: Color(0xFF1E1F23),
          header: Color(0xFF282A30),
          border: Color(0xFF3A3D45),
          foreground: Color(0xFFF2F3F5),
          muted: Color(0xFF9BA0AB),
          swatch: Color(0xFF383C45),
        ),
    };
  }
}

/// Tactile sticky note card designed for [BitsInfiniteCanvas].
///
/// Features a subtle draggable top header strip, muted editorial color tone
/// picker dots, crisp hairline border, and an inline borderless [TextField].
class CanvasStickyNote extends StatefulWidget {
  const CanvasStickyNote({
    super.key,
    this.initialText = '',
    this.controller,
    this.initialTone = StickyNoteTone.warmSand,
    this.tone,
    this.onChanged,
    this.onToneChanged,
    this.title,
    this.placeholder = 'Write a note...',
    this.readOnly = false,
    this.showTonePicker = true,
    this.borderRadius,
  });

  /// Initial note text used when [controller] is not provided.
  final String initialText;

  /// Optional external text controller.
  final TextEditingController? controller;

  /// Initial editorial tone when [tone] is not externally controlled.
  final StickyNoteTone initialTone;

  /// Optional controlled tone overriding internal tone state.
  final StickyNoteTone? tone;

  /// Called whenever the note text changes.
  final ValueChanged<String>? onChanged;

  /// Called when the user selects a new tone dot in the header strip.
  final ValueChanged<StickyNoteTone>? onToneChanged;

  /// Optional small uppercase label displayed beside the grip dots.
  final String? title;

  /// Placeholder text displayed when the note is empty.
  final String placeholder;

  /// Disables text editing when `true`.
  final bool readOnly;

  /// Displays the 5 editorial color tone dots in the header strip.
  final bool showTonePicker;

  /// Optional custom corner radius (defaults to `BitsTheme.of(context).radiusMd`).
  final double? borderRadius;

  @override
  State<CanvasStickyNote> createState() => _CanvasStickyNoteState();
}

class _CanvasStickyNoteState extends State<CanvasStickyNote> {
  TextEditingController? _internalController;
  late final FocusNode _focusNode;
  late StickyNoteTone _localTone;

  TextEditingController get _effectiveController =>
      widget.controller ?? _internalController!;

  StickyNoteTone get _activeTone => widget.tone ?? _localTone;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _internalController = TextEditingController(text: widget.initialText);
    }
    _focusNode = FocusNode();
    _localTone = widget.tone ?? widget.initialTone;
  }

  @override
  void didUpdateWidget(covariant CanvasStickyNote oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (widget.controller == null && _internalController == null) {
        _internalController = TextEditingController(text: widget.initialText);
      } else if (widget.controller != null && _internalController != null) {
        _internalController!.dispose();
        _internalController = null;
      }
    }
    if (widget.tone != null && widget.tone != _localTone) {
      _localTone = widget.tone!;
    }
  }

  @override
  void dispose() {
    _internalController?.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _selectTone(StickyNoteTone nextTone) {
    if (_activeTone == nextTone) return;
    if (widget.tone == null) {
      setState(() => _localTone = nextTone);
    }
    widget.onToneChanged?.call(nextTone);
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final palette = _StickyNotePalette.resolve(_activeTone, theme.isDark);
    final radius = widget.borderRadius ?? theme.radiusMd;
    final animDuration =
        reducedMotion ? Duration.zero : const Duration(milliseconds: 160);

    return AnimatedContainer(
      duration: animDuration,
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: palette.border, width: 1.0),
        boxShadow: theme.isDark
            ? const [
                BoxShadow(
                  color: Color(0x48000000),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
                BoxShadow(
                  color: Color(0x24000000),
                  blurRadius: 3,
                  offset: Offset(0, 1),
                ),
              ]
            : const [
                BoxShadow(
                  color: Color(0x12000000),
                  blurRadius: 14,
                  offset: Offset(0, 5),
                ),
                BoxShadow(
                  color: Color(0x08000000),
                  blurRadius: 2,
                  offset: Offset(0, 1),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius > 1 ? radius - 1 : 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top tactile header strip.
            AnimatedContainer(
              duration: animDuration,
              height: 32,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: palette.header,
                border: Border(
                  bottom: BorderSide(color: palette.border, width: 1.0),
                ),
              ),
              child: Row(
                children: [
                  _GripDots(color: palette.muted.withValues(alpha: 0.7)),
                  if (widget.title != null && widget.title!.isNotEmpty) ...[
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        widget.title!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                          color: palette.muted,
                        ),
                      ),
                    ),
                  ] else
                    const Spacer(),
                  if (widget.showTonePicker) ...[
                    const SizedBox(width: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < StickyNoteTone.values.length; i++)
                          Padding(
                            padding: EdgeInsets.only(left: i == 0 ? 0 : 5),
                            child: _ToneDot(
                              tone: StickyNoteTone.values[i],
                              swatch: _StickyNotePalette.resolve(
                                StickyNoteTone.values[i],
                                theme.isDark,
                              ).swatch,
                              ringColor: palette.foreground,
                              selected: StickyNoteTone.values[i] == _activeTone,
                              reducedMotion: reducedMotion,
                              onTap: () =>
                                  _selectTone(StickyNoteTone.values[i]),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // Editable note body.
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: TextField(
                  controller: _effectiveController,
                  focusNode: _focusNode,
                  readOnly: widget.readOnly,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  cursorColor: palette.foreground,
                  cursorWidth: 1.5,
                  onChanged: widget.onChanged,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.48,
                    fontWeight: FontWeight.w400,
                    color: palette.foreground,
                  ),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintText: widget.placeholder,
                    hintStyle: TextStyle(
                      fontSize: 13.5,
                      height: 1.48,
                      color: palette.muted.withValues(alpha: 0.72),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GripDots extends StatelessWidget {
  const _GripDots({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(10, 12),
      painter: _GripDotsPainter(color: color),
    );
  }
}

class _GripDotsPainter extends CustomPainter {
  const _GripDotsPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    const cols = 2;
    const rows = 3;
    const gapX = 4.0;
    const gapY = 4.0;
    const startX = 3.0;
    const startY = 2.0;

    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        canvas.drawCircle(
          Offset(startX + c * gapX, startY + r * gapY),
          1.05,
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GripDotsPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _ToneDot extends StatefulWidget {
  const _ToneDot({
    required this.tone,
    required this.swatch,
    required this.ringColor,
    required this.selected,
    required this.reducedMotion,
    required this.onTap,
  });

  final StickyNoteTone tone;
  final Color swatch;
  final Color ringColor;
  final bool selected;
  final bool reducedMotion;
  final VoidCallback onTap;

  @override
  State<_ToneDot> createState() => _ToneDotState();
}

class _ToneDotState extends State<_ToneDot> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tone.label,
      waitDuration: const Duration(milliseconds: 450),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedScale(
            duration: widget.reducedMotion
                ? Duration.zero
                : const Duration(milliseconds: 110),
            scale: _hovered ? 1.18 : 1.0,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.swatch,
                border: Border.all(
                  color: widget.selected
                      ? widget.ringColor.withValues(alpha: 0.9)
                      : widget.ringColor.withValues(alpha: 0.22),
                  width: widget.selected ? 1.6 : 0.9,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
