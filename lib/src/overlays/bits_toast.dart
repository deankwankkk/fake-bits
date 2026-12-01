import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Semantic style variant for a [BitsToast] notification.
enum BitsToastVariant {
  info,
  success,
  warning,
  error,
}

/// Screen corner where toast notifications stack.
enum BitsToastPosition {
  topRight,
  bottomRight,
  topLeft,
  bottomLeft,
}

/// Handle returned by [BitsToast.show] allowing programmatic dismissal.
class BitsToastHandle {
  BitsToastHandle._(this._onDismiss);

  final VoidCallback _onDismiss;
  bool _dismissed = false;

  bool get isDismissed => _dismissed;

  void dismiss() {
    if (_dismissed) return;
    _dismissed = true;
    _onDismiss();
  }
}

class _ToastEntryData {
  _ToastEntryData({
    required this.id,
    required this.title,
    required this.description,
    required this.variant,
    required this.duration,
    required this.position,
    required this.theme,
    required this.action,
    required this.dismissible,
    required this.showProgressBar,
  });

  final int id;
  final String title;
  final String? description;
  final BitsToastVariant variant;
  final Duration duration;
  final BitsToastPosition position;
  final BitsThemeData theme;
  final Widget? action;
  final bool dismissible;
  final bool showProgressBar;
}

/// Stackable floating desktop/app toast notification controller.
class BitsToast {
  BitsToast._();

  static int _nextId = 0;
  static final Map<OverlayState, _ToastOverlayHost> _hosts =
      <OverlayState, _ToastOverlayHost>{};

  /// Shows a floating toast notification that automatically stacks with other
  /// active toasts in the chosen corner.
  static BitsToastHandle show(
    BuildContext context, {
    required String title,
    String? description,
    BitsToastVariant variant = BitsToastVariant.info,
    Duration duration = const Duration(seconds: 4),
    BitsToastPosition position = BitsToastPosition.bottomRight,
    Widget? action,
    bool dismissible = true,
    bool showProgressBar = true,
  }) {
    final overlay = Overlay.of(context, rootOverlay: true);
    final theme = BitsTheme.of(context);
    final host = _hosts.putIfAbsent(
      overlay,
      () => _ToastOverlayHost(
        overlay: overlay,
        onEmpty: () => _hosts.remove(overlay),
      ),
    );

    final id = ++_nextId;
    final data = _ToastEntryData(
      id: id,
      title: title,
      description: description,
      variant: variant,
      duration: duration,
      position: position,
      theme: theme,
      action: action,
      dismissible: dismissible,
      showProgressBar: showProgressBar,
    );

    host.add(data);
    return BitsToastHandle._(() => host.remove(id));
  }

  /// Dismisses all currently visible toast notifications.
  static void dismissAll() {
    final hostsCopy = List<_ToastOverlayHost>.from(_hosts.values);
    for (final host in hostsCopy) {
      host.clear();
    }
    _hosts.clear();
  }
}

class _ToastOverlayHost {
  _ToastOverlayHost({
    required this.overlay,
    required this.onEmpty,
  });

  final OverlayState overlay;
  final VoidCallback onEmpty;
  final List<_ToastEntryData> _items = <_ToastEntryData>[];
  OverlayEntry? _overlayEntry;

  void add(_ToastEntryData item) {
    _items.add(item);
    if (_overlayEntry == null) {
      _overlayEntry = OverlayEntry(
        builder: (context) => _ToastStackLayer(
          items: List<_ToastEntryData>.unmodifiable(_items),
          onDismissed: remove,
        ),
      );
      overlay.insert(_overlayEntry!);
    } else {
      _overlayEntry!.markNeedsBuild();
    }
  }

  void remove(int id) {
    _items.removeWhere((e) => e.id == id);
    if (_items.isEmpty) {
      _overlayEntry?.remove();
      _overlayEntry = null;
      onEmpty();
    } else {
      _overlayEntry?.markNeedsBuild();
    }
  }

  void clear() {
    _items.clear();
    _overlayEntry?.remove();
    _overlayEntry = null;
  }
}

class _ToastStackLayer extends StatelessWidget {
  const _ToastStackLayer({
    required this.items,
    required this.onDismissed,
  });

  final List<_ToastEntryData> items;
  final ValueChanged<int> onDismissed;

  @override
  Widget build(BuildContext context) {
    final grouped = <BitsToastPosition, List<_ToastEntryData>>{};
    for (final item in items) {
      grouped.putIfAbsent(item.position, () => <_ToastEntryData>[]).add(item);
    }

    return Stack(
      children: grouped.entries.map((entry) {
        final pos = entry.key;
        final isTop = pos == BitsToastPosition.topRight ||
            pos == BitsToastPosition.topLeft;
        final isRight = pos == BitsToastPosition.topRight ||
            pos == BitsToastPosition.bottomRight;

        final ordered = isTop ? entry.value.reversed.toList() : entry.value;

        return Positioned(
          top: isTop ? 20 : null,
          bottom: isTop ? null : 20,
          right: isRight ? 20 : null,
          left: isRight ? null : 20,
          child: SafeArea(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 368),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: isRight
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: ordered.map((toast) {
                  return Padding(
                    key: ValueKey<int>(toast.id),
                    padding: EdgeInsets.only(
                      top: isTop ? 0 : 10,
                      bottom: isTop ? 10 : 0,
                    ),
                    child: _ToastCard(
                      data: toast,
                      slideFromRight: isRight,
                      onDismissed: () => onDismissed(toast.id),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _ToastCard extends StatefulWidget {
  const _ToastCard({
    required this.data,
    required this.slideFromRight,
    required this.onDismissed,
  });

  final _ToastEntryData data;
  final bool slideFromRight;
  final VoidCallback onDismissed;

  @override
  State<_ToastCard> createState() => _ToastCardState();
}

class _ToastCardState extends State<_ToastCard> with TickerProviderStateMixin {
  late final AnimationController _entryController;
  late final CurvedAnimation _entryCurve;
  late final AnimationController _progressController;
  bool _isDismissing = false;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      reverseDuration: const Duration(milliseconds: 180),
    );
    _entryCurve = CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    _progressController = AnimationController(
      vsync: this,
      duration: widget.data.duration,
    );
    _progressController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _dismiss();
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final disableAnimations =
          MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (disableAnimations) {
        _entryController.value = 1.0;
      } else {
        _entryController.forward();
      }
      if (widget.data.duration > Duration.zero) {
        _progressController.forward();
      }
    });
  }

  @override
  void dispose() {
    _entryCurve.dispose();
    _entryController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  Future<void> _dismiss() async {
    if (_isDismissing) return;
    _isDismissing = true;
    _progressController.stop();
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!disableAnimations && mounted) {
      await _entryController.reverse();
    }
    if (mounted) {
      widget.onDismissed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.data.theme;
    final accent = switch (widget.data.variant) {
      BitsToastVariant.info => theme.info,
      BitsToastVariant.success => theme.success,
      BitsToastVariant.warning => theme.warning,
      BitsToastVariant.error => theme.destructive,
    };
    final icon = switch (widget.data.variant) {
      BitsToastVariant.info => Icons.info_outline_rounded,
      BitsToastVariant.success => Icons.check_circle_outline_rounded,
      BitsToastVariant.warning => Icons.warning_amber_rounded,
      BitsToastVariant.error => Icons.error_outline_rounded,
    };

    return MouseRegion(
      onEnter: (_) {
        setState(() => _isHovered = true);
        _progressController.stop();
      },
      onExit: (_) {
        setState(() => _isHovered = false);
        if (!_isDismissing &&
            widget.data.duration > Duration.zero &&
            _progressController.value < 1.0) {
          _progressController.forward();
        }
      },
      child: FadeTransition(
        opacity: _entryCurve,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: Offset(widget.slideFromRight ? 0.16 : -0.16, 0),
            end: Offset.zero,
          ).animate(_entryCurve),
          child: Material(
            type: MaterialType.transparency,
            child: ClipRRect(
              borderRadius: theme.borderRadiusMd,
              child: Container(
                width: 356,
                decoration: BoxDecoration(
                  color: theme.surfaceElevated,
                  borderRadius: theme.borderRadiusMd,
                  border: Border.all(
                    color: accent.withValues(alpha: theme.isDark ? 0.42 : 0.35),
                  ),
                  boxShadow: theme.floatingShadow,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            alignment: Alignment.center,
                            child: Icon(icon, size: 17, color: accent),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.data.title,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: theme.foreground,
                                  ),
                                ),
                                if (widget.data.description != null) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    widget.data.description!,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      height: 1.4,
                                      color: theme.mutedForeground,
                                    ),
                                  ),
                                ],
                                if (widget.data.action != null) ...[
                                  const SizedBox(height: 8),
                                  widget.data.action!,
                                ],
                              ],
                            ),
                          ),
                          if (widget.data.dismissible) ...[
                            const SizedBox(width: 8),
                            MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: GestureDetector(
                                onTap: _dismiss,
                                child: Padding(
                                  padding: const EdgeInsets.all(2),
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 16,
                                    color: _isHovered
                                        ? theme.foreground
                                        : theme.mutedForeground,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (widget.data.showProgressBar &&
                        widget.data.duration > Duration.zero)
                      AnimatedBuilder(
                        animation: _progressController,
                        builder: (context, _) {
                          final remaining =
                              (1.0 - _progressController.value).clamp(0.0, 1.0);
                          return Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: remaining,
                              child: Container(
                                height: 2.5,
                                color: accent.withValues(alpha: 0.85),
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
