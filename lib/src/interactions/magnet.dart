import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Pulls its [child] magnetically toward the cursor within an invisible
/// attraction halo and snaps back with spring physics, inspired by React Bits Magnet.
class Magnet extends StatefulWidget {
  const Magnet({
    super.key,
    required this.child,
    this.padding = 48.0,
    this.magnetStrength = 2.6,
    this.stiffness = 220.0,
    this.damping = 16.0,
    this.disabled = false,
  });

  final Widget child;

  /// Extra attraction zone around the child in logical pixels.
  final double padding;

  /// Higher values mean subtler displacement (`offset / magnetStrength`).
  final double magnetStrength;
  final double stiffness;
  final double damping;
  final bool disabled;

  @override
  State<Magnet> createState() => _MagnetState();
}

class _MagnetState extends State<Magnet> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Offset _target = Offset.zero;
  Offset _offset = Offset.zero;
  Offset _velocity = Offset.zero;
  Duration? _lastTick;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _ensureTicking() {
    if (!_ticker.isActive) {
      _lastTick = null;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == null
        ? 1 / 60.0
        : ((elapsed - _lastTick!).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastTick = elapsed;

    final diff = _target - _offset;
    final acc = diff * widget.stiffness - _velocity * widget.damping;
    _velocity += acc * dt;
    _offset += _velocity * dt;

    if (diff.distance < 0.08 && _velocity.distance < 0.08) {
      _offset = _target;
      _velocity = Offset.zero;
      _ticker.stop();
    }

    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.disabled || reduceMotion) {
      return Padding(
        padding: EdgeInsets.all(widget.padding),
        child: widget.child,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return MouseRegion(
          hitTestBehavior: HitTestBehavior.translucent,
          onHover: (event) {
            final box = context.findRenderObject() as RenderBox?;
            if (box == null) return;
            final center = Offset(box.size.width / 2, box.size.height / 2);
            final delta = event.localPosition - center;
            final strength = widget.magnetStrength.clamp(0.5, 20.0);
            _target = Offset(delta.dx / strength, delta.dy / strength);
            _ensureTicking();
          },
          onExit: (_) {
            _target = Offset.zero;
            _ensureTicking();
          },
          child: Padding(
            padding: EdgeInsets.all(widget.padding),
            child: Transform.translate(
              offset: _offset,
              child: widget.child,
            ),
          ),
        );
      },
    );
  }
}
