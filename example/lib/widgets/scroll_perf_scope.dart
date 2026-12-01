import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Tracks outer-page scrolling (`depth == 0`) and exposes a [ValueListenable]
/// so heavy continuous decorative animations (GLSL shaders, particle fields,
/// live miniature catalog thumbnails, electric borders) can smoothly pause
/// their [Ticker]s during active scroll frames and resume seamlessly once the
/// scroll settles.
///
/// This keeps scrolling locked at 60/120fps on Flutter Web (CanvasKit) without
/// resetting animation state or causing visual flicker.
class ScrollPerfScope extends StatefulWidget {
  const ScrollPerfScope({
    super.key,
    required this.child,
    this.resumeDelay = const Duration(milliseconds: 110),
  });

  final Widget child;
  final Duration resumeDelay;

  static ValueListenable<bool>? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<_ScrollPerfInherited>()
        ?.isScrolling;
  }

  @override
  State<ScrollPerfScope> createState() => _ScrollPerfScopeState();
}

class _ScrollPerfScopeState extends State<ScrollPerfScope> {
  final ValueNotifier<bool> _isScrolling = ValueNotifier<bool>(false);
  Timer? _resumeTimer;

  @override
  void dispose() {
    _resumeTimer?.cancel();
    _isScrolling.dispose();
    super.dispose();
  }

  void _markScrolling() {
    _resumeTimer?.cancel();
    if (!_isScrolling.value) {
      _isScrolling.value = true;
    }
  }

  void _scheduleResume() {
    _resumeTimer?.cancel();
    _resumeTimer = Timer(widget.resumeDelay, () {
      if (mounted && _isScrolling.value) {
        _isScrolling.value = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return _ScrollPerfInherited(
      isScrolling: _isScrolling,
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          // Only react to the primary outer page scroll container so nested
          // scrollables (code blocks, workflow editors, carousels) stay live.
          if (notification.depth != 0) return false;
          if (notification is ScrollStartNotification ||
              notification is ScrollUpdateNotification) {
            _markScrolling();
          } else if (notification is ScrollEndNotification) {
            _scheduleResume();
          }
          return false;
        },
        child: widget.child,
      ),
    );
  }
}

class _ScrollPerfInherited extends InheritedWidget {
  const _ScrollPerfInherited({
    required this.isScrolling,
    required super.child,
  });

  final ValueListenable<bool> isScrolling;

  @override
  bool updateShouldNotify(_ScrollPerfInherited oldWidget) =>
      oldWidget.isScrolling != isScrolling;
}

/// Pauses descendant animation [Ticker]s while an enclosing [ScrollPerfScope]
/// is actively scrolling, while preserving their exact visual frame and state.
class ScrollPausedTicker extends StatelessWidget {
  const ScrollPausedTicker({
    super.key,
    required this.child,
    this.enabled = true,
  });

  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    final listenable = ScrollPerfScope.maybeOf(context);
    if (listenable == null) return child;

    return ValueListenableBuilder<bool>(
      valueListenable: listenable,
      child: child,
      builder: (context, isScrolling, inner) {
        return TickerMode(
          enabled: !isScrolling,
          child: inner!,
        );
      },
    );
  }
}
