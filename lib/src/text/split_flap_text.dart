import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// A Vestaboard-style mechanical split-flap display board that cycles each tile
/// step-by-step through an uppercase character drum using true 3D perspective
/// `Matrix4.rotationX` folds, dynamic fold lighting, and a mechanical hinge seam.
///
/// Faithfully inspired by React Bits Split Flap Text and Aceternity Text Flipping Board.
class SplitFlapText extends StatefulWidget {
  const SplitFlapText({
    super.key,
    required this.text,
    this.length,
    this.tileWidth = 40.0,
    this.tileHeight = 58.0,
    this.flapSpeed = const Duration(milliseconds: 55),
    this.tileColor,
    this.textColor,
    this.dividerColor,
    this.fontSize = 32.0,
    this.borderRadius = 6.0,
    this.spacing = 5.0,
    this.runSpacing = 8.0,
    this.wrap = true,
    this.alignment = WrapAlignment.center,
    this.stagger = const Duration(milliseconds: 35),
    this.alphabet = defaultAlphabet,
    this.fontWeight = FontWeight.w700,
    this.fontFamily,
    this.animateOnMount = true,
  });

  /// Classic mechanical split-flap drum ordering (space, A-Z, 0-9, punctuation).
  static const String defaultAlphabet =
      ' ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,!?:;-+/#@&*()';

  /// Target text displayed on the split-flap board.
  final String text;

  /// Optional fixed tile count. Shorter strings are right-padded with spaces;
  /// longer strings are truncated to [length]. When null, matches `text.length`.
  final int? length;

  /// Width of each mechanical flap tile in logical pixels.
  final double tileWidth;

  /// Height of each mechanical flap tile in logical pixels.
  final double tileHeight;

  /// Duration of each single mechanical character flip on the drum.
  final Duration flapSpeed;

  /// Surface color of each mechanical flip tile. Defaults to dark carbon charcoal.
  final Color? tileColor;

  /// Glyph color painted on the flap halves. Defaults to crisp off-white ivory.
  final Color? textColor;

  /// Center horizontal hinge seam & recessed shadow color.
  final Color? dividerColor;

  /// Character font size inside each tile.
  final double fontSize;

  /// Corner radius of each mechanical tile.
  final double borderRadius;

  /// Horizontal spacing between adjacent tiles.
  final double spacing;

  /// Vertical spacing between wrapped rows when [wrap] is true.
  final double runSpacing;

  /// When true, renders tiles in a responsive [Wrap] grid; when false, a single [Row].
  final bool wrap;

  /// Alignment of wrapped tile rows when [wrap] is true.
  final WrapAlignment alignment;

  /// Left-to-right cascade delay between adjacent tiles when beginning a flip sequence.
  final Duration stagger;

  /// Character sequence on the mechanical drum.
  final String alphabet;

  /// Font weight of the split-flap glyphs.
  final FontWeight fontWeight;

  /// Optional custom font family (e.g. a geometric grotesk or monospace face).
  final String? fontFamily;

  /// Whether tiles rattle in from blank on initial mount.
  final bool animateOnMount;

  @override
  State<SplitFlapText> createState() => _SplitFlapTextState();
}

class _FlapTileState {
  _FlapTileState({
    required this.currentChar,
    required this.nextChar,
    required this.targetChar,
    required this.remainingSteps,
    required this.delaySeconds,
  });

  String currentChar;
  String nextChar;
  String targetChar;
  int remainingSteps;
  double delaySeconds;
  double progress = 0.0;

  bool get isFlipping => remainingSteps > 0 || progress > 0.0;
}

class _SplitFlapTextState extends State<SplitFlapText>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration? _lastTick;
  final List<_FlapTileState> _tiles = [];

  String get _drum =>
      widget.alphabet.isEmpty ? SplitFlapText.defaultAlphabet : widget.alphabet;

  List<String> _resolveTargetChars() {
    final normalized = widget.text.toUpperCase();
    final chars = normalized.split('');
    final targetLen = widget.length ?? chars.length;
    if (targetLen <= 0) return const [];
    if (chars.length >= targetLen) {
      return chars.sublist(0, targetLen);
    }
    return [
      ...chars,
      for (int i = chars.length; i < targetLen; i++) ' ',
    ];
  }

  int _drumDistance(String from, String to) {
    if (from == to) return 0;
    final drum = _drum;
    final iFrom = drum.indexOf(from);
    final iTo = drum.indexOf(to);
    if (iFrom == -1 || iTo == -1) {
      return 6;
    }
    final raw = (iTo - iFrom + drum.length) % drum.length;
    return raw == 0 ? 0 : raw;
  }

  String _advanceDrumChar(String current, String target, int stepsLeft) {
    if (stepsLeft <= 1) return target;
    final drum = _drum;
    final idx = drum.indexOf(current);
    final targetIdx = drum.indexOf(target);
    if (idx == -1 || targetIdx == -1) {
      return drum[(stepsLeft * 3) % drum.length];
    }
    // Step smoothly along the drum; accelerate stride slightly on very long jumps
    // while always stepping 1-by-1 across the final 10 mechanical flaps.
    final dist = (targetIdx - idx + drum.length) % drum.length;
    if (dist <= 1) return target;
    final stride = dist > 14 ? 2 : 1;
    return drum[(idx + stride) % drum.length];
  }

  int _plannedSteps(String from, String to) {
    if (from == to) return 0;
    final dist = _drumDistance(from, to);
    if (dist <= 14) return dist;
    // Compress very long drum jumps so the rattle stays crisp (~0.8-1.1s max).
    return 14 + ((dist - 14) / 2).ceil();
  }

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _syncTiles(isInitialMount: true);
  }

  @override
  void didUpdateWidget(SplitFlapText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text ||
        oldWidget.length != widget.length ||
        oldWidget.alphabet != widget.alphabet) {
      _syncTiles(isInitialMount: false);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _syncTiles({required bool isInitialMount}) {
    final targets = _resolveTargetChars();
    final staggerSec =
        widget.stagger.inMicroseconds.clamp(0, 500000) / 1e6;

    // Resize tile state list cleanly while preserving existing tile characters.
    while (_tiles.length > targets.length) {
      _tiles.removeLast();
    }
    while (_tiles.length < targets.length) {
      _tiles.add(
        _FlapTileState(
          currentChar: ' ',
          nextChar: ' ',
          targetChar: ' ',
          remainingSteps: 0,
          delaySeconds: 0.0,
        ),
      );
    }

    bool anyActive = false;
    for (int i = 0; i < targets.length; i++) {
      final tile = _tiles[i];
      final target = targets[i];

      if (isInitialMount && !widget.animateOnMount) {
        tile.currentChar = target;
        tile.nextChar = target;
        tile.targetChar = target;
        tile.remainingSteps = 0;
        tile.progress = 0.0;
        tile.delaySeconds = 0.0;
        continue;
      }

      if (tile.targetChar == target &&
          tile.currentChar == target &&
          tile.remainingSteps == 0 &&
          tile.progress == 0.0) {
        continue;
      }

      // If mid-flip, finish settling from nextChar (or currentChar) toward new target.
      final startFrom = tile.progress >= 0.5 ? tile.nextChar : tile.currentChar;
      tile.targetChar = target;
      final steps = _plannedSteps(startFrom, target);

      if (steps == 0) {
        tile.currentChar = target;
        tile.nextChar = target;
        tile.remainingSteps = 0;
        tile.progress = 0.0;
        tile.delaySeconds = 0.0;
      } else {
        if (tile.progress == 0.0) {
          tile.currentChar = startFrom;
          tile.nextChar = _advanceDrumChar(startFrom, target, steps);
        }
        tile.remainingSteps = steps;
        tile.delaySeconds = i * staggerSec;
        anyActive = true;
      }
    }

    if (anyActive) {
      if (!_ticker.isActive) {
        _lastTick = null;
        _ticker.start();
      }
    } else if (_ticker.isActive) {
      _ticker.stop();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == null
        ? 1 / 60.0
        : ((elapsed - _lastTick!).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastTick = elapsed;

    final flapSec =
        (widget.flapSpeed.inMicroseconds / 1e6).clamp(0.018, 1.0);
    bool anyActive = false;

    for (final tile in _tiles) {
      if (tile.remainingSteps <= 0 && tile.progress <= 0.0) continue;

      if (tile.delaySeconds > 0.0) {
        tile.delaySeconds = math.max(0.0, tile.delaySeconds - dt);
        anyActive = true;
        continue;
      }

      tile.progress += dt / flapSec;

      while (tile.progress >= 1.0 && tile.remainingSteps > 0) {
        tile.progress -= 1.0;
        tile.currentChar = tile.nextChar;
        tile.remainingSteps -= 1;

        if (tile.remainingSteps <= 0 || tile.currentChar == tile.targetChar) {
          tile.currentChar = tile.targetChar;
          tile.nextChar = tile.targetChar;
          tile.remainingSteps = 0;
          tile.progress = 0.0;
          break;
        } else {
          tile.nextChar = _advanceDrumChar(
            tile.currentChar,
            tile.targetChar,
            tile.remainingSteps,
          );
        }
      }

      if (tile.remainingSteps > 0 || tile.progress > 0.0) {
        anyActive = true;
      }
    }

    if (!anyActive && _ticker.isActive) {
      _ticker.stop();
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final effectiveTileColor = widget.tileColor ??
        (theme.isDark ? const Color(0xFF141519) : const Color(0xFF1A1C21));
    final effectiveTextColor = widget.textColor ?? const Color(0xFFF4F5F7);
    final effectiveDividerColor = widget.dividerColor ?? const Color(0xFF050608);

    final tileWidgets = List<Widget>.generate(_tiles.length, (i) {
      final t = _tiles[i];
      final current = reduceMotion ? t.targetChar : t.currentChar;
      final next = reduceMotion ? t.targetChar : t.nextChar;
      final progress = reduceMotion ? 0.0 : t.progress.clamp(0.0, 1.0);

      return _MechanicalFlapTile(
        currentChar: current,
        nextChar: next,
        progress: progress,
        width: widget.tileWidth,
        height: widget.tileHeight,
        tileColor: effectiveTileColor,
        textColor: effectiveTextColor,
        dividerColor: effectiveDividerColor,
        fontSize: widget.fontSize,
        fontWeight: widget.fontWeight,
        fontFamily: widget.fontFamily,
        borderRadius: widget.borderRadius,
        isDarkTheme: theme.isDark,
      );
    });

    if (!widget.wrap) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < tileWidgets.length; i++) ...[
            if (i > 0) SizedBox(width: widget.spacing),
            tileWidgets[i],
          ],
        ],
      );
    }

    return Wrap(
      alignment: widget.alignment,
      spacing: widget.spacing,
      runSpacing: widget.runSpacing,
      children: tileWidgets,
    );
  }
}

class _MechanicalFlapTile extends StatelessWidget {
  const _MechanicalFlapTile({
    required this.currentChar,
    required this.nextChar,
    required this.progress,
    required this.width,
    required this.height,
    required this.tileColor,
    required this.textColor,
    required this.dividerColor,
    required this.fontSize,
    required this.fontWeight,
    required this.fontFamily,
    required this.borderRadius,
    required this.isDarkTheme,
  });

  final String currentChar;
  final String nextChar;
  final double progress;
  final double width;
  final double height;
  final Color tileColor;
  final Color textColor;
  final Color dividerColor;
  final double fontSize;
  final FontWeight fontWeight;
  final String? fontFamily;
  final double borderRadius;
  final bool isDarkTheme;

  Widget _buildHalf({
    required String char,
    required bool isTop,
    required double shadeAlpha,
    required double highlightAlpha,
  }) {
    final radius = Radius.circular(borderRadius);
    final topColor = Color.lerp(tileColor, Colors.white, isTop ? 0.05 : 0.0)!;
    final bottomColor =
        Color.lerp(tileColor, Colors.black, isTop ? 0.06 : 0.16)!;

    return ClipRRect(
      borderRadius: isTop
          ? BorderRadius.only(topLeft: radius, topRight: radius)
          : BorderRadius.only(bottomLeft: radius, bottomRight: radius),
      child: Container(
        width: width,
        height: height * 0.5,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isTop
                ? [topColor, bottomColor]
                : [
                    Color.lerp(tileColor, Colors.black, 0.04)!,
                    bottomColor,
                  ],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ClipRect(
              child: Align(
                alignment: isTop ? Alignment.topCenter : Alignment.bottomCenter,
                heightFactor: 0.5,
                child: SizedBox(
                  width: width,
                  height: height,
                  child: Center(
                    child: Text(
                      char,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.visible,
                      style: TextStyle(
                        color: textColor,
                        fontSize: fontSize,
                        fontWeight: fontWeight,
                        fontFamily: fontFamily,
                        height: 1.0,
                        letterSpacing: 0.0,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Dynamic lighting / fold shadow overlay.
            if (shadeAlpha > 0.005)
              ColoredBox(
                color: Colors.black.withValues(alpha: shadeAlpha.clamp(0.0, 0.8)),
              ),
            if (highlightAlpha > 0.005)
              ColoredBox(
                color: Colors.white
                    .withValues(alpha: highlightAlpha.clamp(0.0, 0.35)),
              ),
            // Subtle top specular bevel on upper half.
            if (isTop)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 1.0,
                child: ColoredBox(
                  color: Colors.white.withValues(alpha: 0.12),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isFirstHalf = progress > 0.0 && progress <= 0.5;
    final isSecondHalf = progress > 0.5 && progress < 1.0;

    // First half (0 -> 0.5): top flap falls forward toward viewer (0 -> +pi/2).
    final topFoldT =
        isFirstHalf ? Curves.easeIn.transform(progress * 2.0) : 0.0;
    final topAngle = topFoldT * (math.pi * 0.5);

    // Second half (0.5 -> 1.0): bottom flap lands flat (-pi/2 -> 0).
    final bottomFoldT =
        isSecondHalf ? Curves.easeOut.transform((progress - 0.5) * 2.0) : 0.0;
    final bottomAngle = -(1.0 - bottomFoldT) * (math.pi * 0.5);

    // Cast shadow on static bottom half as top/bottom flap sweeps overhead.
    final staticBottomShadow = isFirstHalf
        ? topFoldT * 0.28
        : (isSecondHalf ? (1.0 - bottomFoldT) * 0.42 : 0.0);

    // Static top half revealed behind falling top flap gets a soft receding shadow.
    final staticTopChar = (isFirstHalf || isSecondHalf) ? nextChar : currentChar;
    final staticTopShadow = isFirstHalf ? (1.0 - topFoldT) * 0.32 : 0.0;

    final tileRadius = BorderRadius.circular(borderRadius);
    final halfH = height * 0.5;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: dividerColor,
        borderRadius: tileRadius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDarkTheme ? 0.52 : 0.24),
            blurRadius: 8.0,
            offset: const Offset(0, 3),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: isDarkTheme ? 0.32 : 0.12),
            blurRadius: 2.0,
            offset: const Offset(0, 1),
          ),
        ],
        border: Border.all(
          color: Colors.white.withValues(alpha: isDarkTheme ? 0.08 : 0.14),
          width: 0.75,
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // 1. Static upper half (shows nextChar while flipping).
          Positioned(
            top: 0,
            left: 0,
            width: width,
            height: halfH,
            child: _buildHalf(
              char: staticTopChar,
              isTop: true,
              shadeAlpha: staticTopShadow,
              highlightAlpha: 0.0,
            ),
          ),

          // 2. Static lower half (shows currentChar until landing flap covers it).
          Positioned(
            top: halfH,
            left: 0,
            width: width,
            height: halfH,
            child: _buildHalf(
              char: currentChar,
              isTop: false,
              shadeAlpha: staticBottomShadow,
              highlightAlpha: 0.0,
            ),
          ),

          // 3. Falling 3D top half (0.0 < progress <= 0.5).
          if (isFirstHalf)
            Positioned(
              top: 0,
              left: 0,
              width: width,
              height: halfH,
              child: Transform(
                alignment: Alignment.bottomCenter,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0042)
                  ..rotateX(topAngle),
                child: _buildHalf(
                  char: currentChar,
                  isTop: true,
                  shadeAlpha: topFoldT * 0.56,
                  highlightAlpha: 0.0,
                ),
              ),
            ),

          // 4. Landing 3D bottom half (0.5 < progress < 1.0).
          if (isSecondHalf)
            Positioned(
              top: halfH,
              left: 0,
              width: width,
              height: halfH,
              child: Transform(
                alignment: Alignment.topCenter,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0042)
                  ..rotateX(bottomAngle),
                child: _buildHalf(
                  char: nextChar,
                  isTop: false,
                  shadeAlpha: (1.0 - bottomFoldT) * 0.18,
                  highlightAlpha: (1.0 - bottomFoldT) * 0.16,
                ),
              ),
            ),

          // 5. Mechanical center hinge seam + left/right metal hinge notches.
          Positioned(
            top: halfH - 0.85,
            left: 0,
            right: 0,
            height: 1.7,
            child: ColoredBox(color: dividerColor),
          ),
          // Left mechanical hinge pin.
          Positioned(
            top: halfH - 3.0,
            left: 0.5,
            width: 2.6,
            height: 6.0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Color.lerp(dividerColor, Colors.white, 0.18),
                borderRadius: BorderRadius.circular(1.0),
              ),
            ),
          ),
          // Right mechanical hinge pin.
          Positioned(
            top: halfH - 3.0,
            right: 0.5,
            width: 2.6,
            height: 6.0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Color.lerp(dividerColor, Colors.white, 0.18),
                borderRadius: BorderRadius.circular(1.0),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
