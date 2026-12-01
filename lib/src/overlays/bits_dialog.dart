import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

/// Displays a modal [BitsDialog] (or custom widget) with backdrop blur,
/// scale+fade entrance animation, and Escape key dismissal.
Future<T?> showBitsDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  double blurSigma = 10,
  Color? barrierColor,
  Duration transitionDuration = const Duration(milliseconds: 220),
  String barrierLabel = 'Dismiss dialog',
  bool useRootNavigator = true,
}) {
  final capturedTheme = BitsTheme.of(context);
  final disableAnimations =
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: barrierLabel,
    barrierColor: Colors.transparent,
    useRootNavigator: useRootNavigator,
    transitionDuration: disableAnimations ? Duration.zero : transitionDuration,
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return BitsTheme(
        data: capturedTheme,
        child: CallbackShortcuts(
          bindings: barrierDismissible
              ? {
                  const SingleActivator(LogicalKeyboardKey.escape): () {
                    Navigator.of(dialogContext).maybePop();
                  },
                }
              : const {},
          child: FocusScope(
            autofocus: true,
            child: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Material(
                    type: MaterialType.transparency,
                    child: builder(dialogContext),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      final tint = barrierColor ??
          (capturedTheme.isDark
              ? const Color(0xFF04000A).withValues(alpha: 0.68)
              : const Color(0xFF0F0A1E).withValues(alpha: 0.36));

      return Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: barrierDismissible
                    ? () => Navigator.of(dialogContext).maybePop()
                    : null,
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: blurSigma * curved.value,
                    sigmaY: blurSigma * curved.value,
                  ),
                  child: ColoredBox(
                    color: tint.withValues(alpha: tint.a * curved.value),
                  ),
                ),
              ),
            ),
          ),
          FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.025),
                  end: Offset.zero,
                ).animate(curved),
                child: RepaintBoundary(child: child),
              ),
            ),
          ),
        ],
      );
    },
  );
}

/// Polished modal dialog surface with header, body, and footer actions.
class BitsDialog extends StatelessWidget {
  const BitsDialog({
    super.key,
    this.title,
    this.description,
    this.icon,
    this.content,
    this.actions = const <Widget>[],
    this.showCloseButton = true,
    this.maxWidth = 460,
    this.padding = const EdgeInsets.all(22),
    this.onClose,
  });

  final String? title;
  final String? description;
  final Widget? icon;
  final Widget? content;
  final List<Widget> actions;
  final bool showCloseButton;
  final double maxWidth;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final hasHeader =
        title != null || description != null || icon != null || showCloseButton;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.surfaceElevated,
          borderRadius: theme.borderRadiusLg,
          border: Border.all(
            color: theme.borderStrong.withValues(alpha: 0.85),
          ),
          boxShadow: theme.floatingShadow,
        ),
        child: Padding(
          padding: padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hasHeader)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (icon != null) ...[
                      icon!,
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (title != null)
                            Text(
                              title!,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: theme.foreground,
                                letterSpacing: -0.2,
                              ),
                            ),
                          if (description != null) ...[
                            if (title != null) const SizedBox(height: 5),
                            Text(
                              description!,
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.45,
                                color: theme.mutedForeground,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (showCloseButton) ...[
                      const SizedBox(width: 12),
                      _DialogCloseButton(
                        onPressed:
                            onClose ?? () => Navigator.of(context).maybePop(),
                      ),
                    ],
                  ],
                ),
              if (content != null) ...[
                if (hasHeader) const SizedBox(height: 18),
                Flexible(
                  child: SingleChildScrollView(
                    child: DefaultTextStyle(
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: theme.foreground,
                      ),
                      child: content!,
                    ),
                  ),
                ),
              ],
              if (actions.isNotEmpty) ...[
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    for (var i = 0; i < actions.length; i++) ...[
                      if (i > 0) const SizedBox(width: 10),
                      actions[i],
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DialogCloseButton extends StatefulWidget {
  const _DialogCloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<_DialogCloseButton> createState() => _DialogCloseButtonState();
}

class _DialogCloseButtonState extends State<_DialogCloseButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(theme.radiusSm),
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.close_rounded,
            size: 16,
            color: _hovered ? theme.foreground : theme.mutedForeground,
          ),
        ),
      ),
    );
  }
}
