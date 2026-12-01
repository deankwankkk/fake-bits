import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Immutable audio track descriptor used by [BitsMediaPlayerWidget].
@immutable
class BitsTrack {
  const BitsTrack({
    required this.title,
    required this.artist,
    required this.duration,
    this.accentColor,
  });

  final String title;
  final String artist;
  final Duration duration;
  final Color? accentColor;
}

/// Compact audio/media player micro-widget with a procedural geometric album
/// cover, track title/artist, animated 5-bar equalizer while playing,
/// Play/Pause/Prev/Next controls, and a draggable progress scrub bar.
class BitsMediaPlayerWidget extends StatefulWidget {
  const BitsMediaPlayerWidget({
    super.key,
    this.tracks,
    this.initialTrackIndex = 0,
    this.initialProgress = 0.34,
    this.initialPlaying = false,
    this.onPlayStateChanged,
    this.onTrackChanged,
    this.width,
  });

  final List<BitsTrack>? tracks;
  final int initialTrackIndex;
  final double initialProgress;
  final bool initialPlaying;
  final ValueChanged<bool>? onPlayStateChanged;
  final ValueChanged<int>? onTrackChanged;
  final double? width;

  @override
  State<BitsMediaPlayerWidget> createState() => _BitsMediaPlayerWidgetState();
}

class _BitsMediaPlayerWidgetState extends State<BitsMediaPlayerWidget>
    with SingleTickerProviderStateMixin {
  static const List<BitsTrack> _defaultTracks = [
    BitsTrack(
      title: 'Tape Loop 04',
      artist: 'Klangwerk Studio',
      duration: Duration(minutes: 3, seconds: 42),
    ),
    BitsTrack(
      title: 'Solitude in C',
      artist: 'Nils & Ensemble',
      duration: Duration(minutes: 4, seconds: 18),
    ),
    BitsTrack(
      title: 'Quiet Meridian',
      artist: 'Atelier Nord',
      duration: Duration(minutes: 2, seconds: 56),
    ),
  ];

  late final AnimationController _eqController;
  Timer? _playbackTimer;
  late int _trackIndex;
  late bool _isPlaying;
  late double _progress;
  bool _isScrubbing = false;
  bool _scrubHovered = false;
  bool _disableAnimations = false;

  List<BitsTrack> get _tracks =>
      (widget.tracks != null && widget.tracks!.isNotEmpty)
          ? widget.tracks!
          : _defaultTracks;

  BitsTrack get _currentTrack => _tracks[_trackIndex % _tracks.length];

  @override
  void initState() {
    super.initState();
    _trackIndex = widget.initialTrackIndex.clamp(0, _tracks.length - 1);
    _progress = widget.initialProgress.clamp(0.0, 1.0);
    _isPlaying = widget.initialPlaying;
    _eqController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (_isPlaying) {
      _startPlaybackTimer();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _syncEqualizer();
  }

  void _syncEqualizer() {
    if (_isPlaying && !_disableAnimations) {
      if (!_eqController.isAnimating) {
        _eqController.repeat();
      }
    } else {
      _eqController.stop();
    }
  }

  void _startPlaybackTimer() {
    _playbackTimer?.cancel();
    _playbackTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted || !_isPlaying || _isScrubbing) return;
      final totalMs = math.max(1000, _currentTrack.duration.inMilliseconds);
      final delta = 250.0 / totalMs;
      setState(() {
        _progress += delta;
        if (_progress >= 1.0) {
          _progress = 0.0;
          _trackIndex = (_trackIndex + 1) % _tracks.length;
          widget.onTrackChanged?.call(_trackIndex);
        }
      });
    });
  }

  void _togglePlay() {
    setState(() => _isPlaying = !_isPlaying);
    if (_isPlaying) {
      _startPlaybackTimer();
    } else {
      _playbackTimer?.cancel();
      _playbackTimer = null;
    }
    _syncEqualizer();
    widget.onPlayStateChanged?.call(_isPlaying);
  }

  void _stepTrack(int delta) {
    setState(() {
      _trackIndex = (_trackIndex + delta) % _tracks.length;
      if (_trackIndex < 0) _trackIndex += _tracks.length;
      _progress = 0.0;
    });
    widget.onTrackChanged?.call(_trackIndex);
  }

  void _updateScrub(double dx, double width) {
    if (width <= 0) return;
    setState(() {
      _progress = (dx / width).clamp(0.0, 1.0);
    });
  }

  String _formatDuration(Duration d) {
    final totalSecs = d.inSeconds.clamp(0, 35999);
    final mins = totalSecs ~/ 60;
    final secs = totalSecs % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _playbackTimer?.cancel();
    _eqController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final track = _currentTrack;
    final accent = track.accentColor ??
        (theme.preset == BitsColorPreset.industrial
            ? theme.primary
            : theme.accent);
    final elapsed = Duration(
      milliseconds: (track.duration.inMilliseconds * _progress).round(),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final resolvedWidth = widget.width ??
            (constraints.maxWidth.isFinite ? null : 300.0);
        return Container(
          width: resolvedWidth,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: theme.borderRadiusLg,
            border: Border.all(color: theme.border, width: 1),
          ),
          child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              // Procedural geometric studio album art.
              ClipRRect(
                borderRadius: theme.borderRadiusSm,
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: CustomPaint(
                    painter: _GeometricAlbumArtPainter(
                      variant: _trackIndex,
                      surface: theme.surfaceElevated,
                      border: theme.borderStrong,
                      foreground: theme.foreground,
                      accent: accent,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.1,
                        color: theme.foreground,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      track.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.mutedForeground,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              // Animated 5-bar precision equalizer.
              AnimatedBuilder(
                animation: _eqController,
                builder: (context, _) {
                  return SizedBox(
                    width: 24,
                    height: 18,
                    child: CustomPaint(
                      painter: _EqualizerBarsPainter(
                        phase: _eqController.value,
                        playing: _isPlaying,
                        reducedMotion: _disableAnimations,
                        activeColor: accent,
                        idleColor: theme.mutedForeground.withValues(alpha: 0.45),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Interactive draggable scrub bar.
          LayoutBuilder(
            builder: (context, constraints) {
              final barW = constraints.maxWidth;
              final showThumb = _scrubHovered || _isScrubbing;

              return MouseRegion(
                cursor: SystemMouseCursors.click,
                onEnter: (_) => setState(() => _scrubHovered = true),
                onExit: (_) => setState(() => _scrubHovered = false),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => _updateScrub(d.localPosition.dx, barW),
                  onHorizontalDragStart: (d) {
                    setState(() => _isScrubbing = true);
                    _updateScrub(d.localPosition.dx, barW);
                  },
                  onHorizontalDragUpdate: (d) =>
                      _updateScrub(d.localPosition.dx, barW),
                  onHorizontalDragEnd: (_) =>
                      setState(() => _isScrubbing = false),
                  child: SizedBox(
                    height: 18,
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Container(
                          height: showThumb ? 4 : 3,
                          decoration: BoxDecoration(
                            color: theme.surfaceElevated,
                            borderRadius: BorderRadius.circular(2),
                            border: Border.all(
                              color: theme.border.withValues(alpha: 0.7),
                              width: 0.5,
                            ),
                          ),
                        ),
                        FractionallySizedBox(
                          widthFactor: _progress.clamp(0.0, 1.0),
                          child: Container(
                            height: showThumb ? 4 : 3,
                            decoration: BoxDecoration(
                              color: theme.foreground,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        if (showThumb)
                          Positioned(
                            left: (_progress * barW - 5)
                                .clamp(0.0, math.max(0.0, barW - 10)),
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: theme.foreground,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: theme.surface,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _formatDuration(elapsed),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: theme.mutedForeground,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                _formatDuration(track.duration),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: theme.mutedForeground,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Transport controls.
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _TransportButton(
                icon: Icons.skip_previous_rounded,
                tooltip: 'Previous',
                theme: theme,
                onTap: () => _stepTrack(-1),
              ),
              const SizedBox(width: 12),
              _TransportButton(
                icon: _isPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                tooltip: _isPlaying ? 'Pause' : 'Play',
                primary: true,
                theme: theme,
                onTap: _togglePlay,
              ),
              const SizedBox(width: 12),
              _TransportButton(
                icon: Icons.skip_next_rounded,
                tooltip: 'Next',
                theme: theme,
                onTap: () => _stepTrack(1),
              ),
            ],
          ),
        ],
      ),
        );
      },
    );
  }
}

class _TransportButton extends StatefulWidget {
  const _TransportButton({
    required this.icon,
    required this.tooltip,
    required this.theme,
    required this.onTap,
    this.primary = false,
  });

  final IconData icon;
  final String tooltip;
  final BitsThemeData theme;
  final VoidCallback onTap;
  final bool primary;

  @override
  State<_TransportButton> createState() => _TransportButtonState();
}

class _TransportButtonState extends State<_TransportButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final size = widget.primary ? 36.0 : 30.0;
    final bg = widget.primary
        ? (_hovered
            ? widget.theme.primary.withValues(alpha: 0.88)
            : widget.theme.primary)
        : (_hovered
            ? widget.theme.surfaceHover
            : widget.theme.surfaceHover.withValues(alpha: 0.0));
    final fg = widget.primary
        ? widget.theme.primaryForeground
        : (_hovered ? widget.theme.foreground : widget.theme.mutedForeground);

    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bg,
              shape: BoxShape.circle,
              border: widget.primary
                  ? null
                  : Border.all(
                      color: _hovered
                          ? widget.theme.border
                          : widget.theme.border.withValues(alpha: 0.0),
                      width: 1,
                    ),
            ),
            child: Icon(
              widget.icon,
              size: widget.primary ? 20 : 18,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}

class _GeometricAlbumArtPainter extends CustomPainter {
  const _GeometricAlbumArtPainter({
    required this.variant,
    required this.surface,
    required this.border,
    required this.foreground,
    required this.accent,
  });

  final int variant;
  final Color surface;
  final Color border;
  final Color foreground;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = surface);

    final center = Offset(size.width / 2, size.height / 2);
    final mode = variant % 3;

    if (mode == 0) {
      // Minimal Braun vinyl disc & grid.
      canvas.drawCircle(
        center,
        size.width * 0.36,
        Paint()..color = foreground.withValues(alpha: 0.12),
      );
      canvas.drawCircle(
        center,
        size.width * 0.36,
        Paint()
          ..color = foreground.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
      canvas.drawCircle(center, size.width * 0.13, Paint()..color = accent);
      canvas.drawCircle(center, size.width * 0.04, Paint()..color = surface);
    } else if (mode == 1) {
      // Swiss bauhaus split arcs.
      canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width * 0.5, size.height),
        Paint()..color = foreground.withValues(alpha: 0.08),
      );
      canvas.drawCircle(
        Offset(size.width * 0.62, size.height * 0.38),
        size.width * 0.24,
        Paint()..color = accent.withValues(alpha: 0.85),
      );
      canvas.drawLine(
        Offset(size.width * 0.18, size.height * 0.72),
        Offset(size.width * 0.82, size.height * 0.72),
        Paint()
          ..color = foreground.withValues(alpha: 0.65)
          ..strokeWidth = 1.6,
      );
    } else {
      // Precision acoustic wave rings.
      for (int i = 1; i <= 3; i++) {
        canvas.drawCircle(
          Offset(size.width * 0.28, size.height * 0.72),
          size.width * 0.18 * i,
          Paint()
            ..color = (i == 2 ? accent : foreground.withValues(alpha: 0.32))
            ..style = PaintingStyle.stroke
            ..strokeWidth = i == 2 ? 1.8 : 1.0,
        );
      }
    }

    canvas.drawRect(
      rect.deflate(0.5),
      Paint()
        ..color = border.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_GeometricAlbumArtPainter oldDelegate) {
    return oldDelegate.variant != variant ||
        oldDelegate.surface != surface ||
        oldDelegate.accent != accent ||
        oldDelegate.foreground != foreground;
  }
}

class _EqualizerBarsPainter extends CustomPainter {
  const _EqualizerBarsPainter({
    required this.phase,
    required this.playing,
    required this.reducedMotion,
    required this.activeColor,
    required this.idleColor,
  });

  final double phase;
  final bool playing;
  final bool reducedMotion;
  final Color activeColor;
  final Color idleColor;

  @override
  void paint(Canvas canvas, Size size) {
    const barCount = 5;
    const gap = 2.5;
    final barW = (size.width - gap * (barCount - 1)) / barCount;
    final paint = Paint()..color = playing ? activeColor : idleColor;

    const seeds = [0.0, 1.3, 2.5, 0.7, 1.9];
    const staticHeights = [0.42, 0.78, 0.56, 0.90, 0.48];

    for (int i = 0; i < barCount; i++) {
      final double norm;
      if (!playing) {
        norm = 0.18;
      } else if (reducedMotion) {
        norm = staticHeights[i];
      } else {
        final wave =
            0.5 + 0.5 * math.sin(phase * math.pi * 2 * 2 + seeds[i] * 2.1);
        final mod = 0.5 + 0.5 * math.cos(phase * math.pi * 2 + i * 1.1);
        norm = (0.22 + 0.78 * (wave * 0.65 + mod * 0.35)).clamp(0.18, 1.0);
      }

      final h = math.max(3.0, size.height * norm);
      final left = i * (barW + gap);
      final top = size.height - h;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, barW, h),
          const Radius.circular(1.5),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_EqualizerBarsPainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.playing != playing ||
        oldDelegate.reducedMotion != reducedMotion ||
        oldDelegate.activeColor != activeColor;
  }
}
