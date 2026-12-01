import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

/// Edge from which a [showBitsSheet] drawer slides in.
enum BitsSheetSide {
  left,
  right,
  bottom,
}

/// Presents a slide-in glass-edged drawer/sheet with backdrop blur and Esc dismissal.
Future<T?> showBitsSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  BitsSheetSide side = BitsSheetSide.right,
  double? size,
  bool barrierDismissible = true,
  double blurSigma = 10,
  Color? barrierColor,
  Duration transitionDuration = const Duration(milliseconds: 280),
  String barrierLabel = 'Dismiss sheet',
  bool useRootNavigator = true,
}) {
  final capturedTheme = BitsTheme.of(context);
  final disableAnimations =
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  final alignment = switch (side) {
    BitsSheetSide.left => Alignment.centerLeft,
    BitsSheetSide.right => Alignment.centerRight,
    BitsSheetSide.bottom => Alignment.bottomCenter,
  };

  final beginOffset = switch (side) {
    BitsSheetSide.left => const Offset(-1, 0),
    BitsSheetSide.right => const Offset(1, 0),
    BitsSheetSide.bottom => const Offset(0, 1),
  };

  final borderRadius = switch (side) {
    BitsSheetSide.left => BorderRadius.horizontal(
        right: Radius.circular(capturedTheme.radiusLg),
      ),
    BitsSheetSide.right => BorderRadius.horizontal(
        left: Radius.circular(capturedTheme.radiusLg),
      ),
    BitsSheetSide.bottom => BorderRadius.vertical(
        top: Radius.circular(capturedTheme.radiusLg),
      ),
  };

  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: barrierLabel,
    barrierColor: Colors.transparent,
    useRootNavigator: useRootNavigator,
    transitionDuration: disableAnimations ? Duration.zero : transitionDuration,
    pageBuilder: (sheetContext, animation, secondaryAnimation) {
      final mediaSize = MediaQuery.sizeOf(sheetContext);
      final effectiveWidth = side == BitsSheetSide.bottom
          ? mediaSize.width
          : (size ?? 400).clamp(260.0, mediaSize.width * 0.92);
      final effectiveHeight = side == BitsSheetSide.bottom
          ? (size ?? mediaSize.height * 0.52).clamp(200.0, mediaSize.height * 0.92)
          : mediaSize.height;

      return BitsTheme(
        data: capturedTheme,
        child: CallbackShortcuts(
          bindings: barrierDismissible
              ? {
                  const SingleActivator(LogicalKeyboardKey.escape): () {
                    Navigator.of(sheetContext).maybePop();
                  },
                }
              : const {},
          child: FocusScope(
            autofocus: true,
            child: Align(
              alignment: alignment,
              child: Material(
                type: MaterialType.transparency,
                child: ClipRRect(
                  borderRadius: borderRadius,
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                    child: Container(
                      width: effectiveWidth,
                      height: effectiveHeight,
                      decoration: BoxDecoration(
                        color: capturedTheme.surfaceElevated.withValues(
                          alpha: capturedTheme.isDark ? 0.94 : 0.96,
                        ),
                        borderRadius: borderRadius,
                        border: Border.all(
                          color: capturedTheme.borderStrong.withValues(
                            alpha: 0.75,
                          ),
                        ),
                        boxShadow: capturedTheme.floatingShadow,
                      ),
                      child: SafeArea(
                        top: side != BitsSheetSide.bottom,
                        bottom: true,
                        left: side == BitsSheetSide.left,
                        right: side == BitsSheetSide.right,
                        child: builder(sheetContext),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (sheetContext, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      final tint = barrierColor ??
          (capturedTheme.isDark
              ? const Color(0xFF04000A).withValues(alpha: 0.62)
              : const Color(0xFF0F0A1E).withValues(alpha: 0.32));

      return Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: barrierDismissible
                    ? () => Navigator.of(sheetContext).maybePop()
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
          SlideTransition(
            position: Tween<Offset>(
              begin: beginOffset,
              end: Offset.zero,
            ).animate(curved),
            child: RepaintBoundary(child: child),
          ),
        ],
      );
    },
  );
}

/// Structured content container designed to be used inside [showBitsSheet].
class BitsSheetContent extends StatelessWidget {
  const BitsSheetContent({
    super.key,
    this.title,
    this.description,
    required this.child,
    this.footer,
    this.showCloseButton = true,
    this.showDragHandle = false,
    this.padding = const EdgeInsets.all(20),
  });

  final String? title;
  final String? description;
  final Widget child;
  final Widget? footer;
  final bool showCloseButton;
  final bool showDragHandle;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final hasHeader = title != null || description != null || showCloseButton;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showDragHandle)
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 2),
            child: Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.borderStrong,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
        if (hasHeader)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 16, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                          ),
                        ),
                      if (description != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          description!,
                          style: TextStyle(
                            fontSize: 13,
                            color: theme.mutedForeground,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (showCloseButton)
                  _SheetCloseButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
              ],
            ),
          ),
        if (hasHeader) Divider(height: 1, thickness: 1, color: theme.border),
        Expanded(
          child: SingleChildScrollView(
            padding: padding,
            child: child,
          ),
        ),
        if (footer != null) ...[
          Divider(height: 1, thickness: 1, color: theme.border),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: footer!,
          ),
        ],
      ],
    );
  }
}

class _SheetCloseButton extends StatefulWidget {
  const _SheetCloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<_SheetCloseButton> createState() => _SheetCloseButtonState();
}

class _SheetCloseButtonState extends State<_SheetCloseButton> {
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
