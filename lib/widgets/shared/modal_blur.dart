import 'dart:ui' as ui;
import 'package:flutter/material.dart';

class ModalBlur {
  static const Color surfaceColor = Color(0xFFFFFDF9);
  static const double intensity = 4.0;
  static const Color barrierColor = Color(0x33000000);

  static Widget themedContent(BuildContext context, Widget child) {
    final theme = Theme.of(context);

    return Theme(
      data: theme.copyWith(
        canvasColor: surfaceColor,
        colorScheme: theme.colorScheme.copyWith(
          surface: surfaceColor,
          surfaceTint: Colors.transparent,
        ),
        dialogTheme: theme.dialogTheme.copyWith(
          backgroundColor: surfaceColor,
          surfaceTintColor: Colors.transparent,
        ),
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          fillColor: surfaceColor,
        ),
        bottomSheetTheme: theme.bottomSheetTheme.copyWith(
          backgroundColor: surfaceColor,
          surfaceTintColor: Colors.transparent,
        ),
      ),
      child: child,
    );
  }

  static Widget buildBarrier(Widget barrier) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: ClipRect(
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(
                  sigmaX: intensity,
                  sigmaY: intensity,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
        barrier,
      ],
    );
  }
}

class _BlurDialogRoute<T> extends DialogRoute<T> {
  _BlurDialogRoute({
    required super.context,
    required super.builder,
    super.themes,
    super.barrierColor = ModalBlur.barrierColor,
    super.barrierDismissible = true,
    super.barrierLabel,
    super.useSafeArea = true,
    super.settings,
    super.anchorPoint,
  });

  @override
  Widget buildModalBarrier() {
    return ModalBlur.buildBarrier(super.buildModalBarrier());
  }
}

class _BlurGeneralDialogRoute<T> extends RawDialogRoute<T> {
  _BlurGeneralDialogRoute({
    required super.pageBuilder,
    super.barrierDismissible = false,
    super.barrierLabel,
    super.barrierColor = ModalBlur.barrierColor,
    super.transitionDuration = const Duration(milliseconds: 200),
    super.transitionBuilder,
    super.settings,
    super.anchorPoint,
  });

  @override
  Widget buildModalBarrier() {
    return ModalBlur.buildBarrier(super.buildModalBarrier());
  }
}

Future<T?> showBlurDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  Color? barrierColor,
  String? barrierLabel,
  bool useSafeArea = true,
  bool useRootNavigator = true,
  RouteSettings? routeSettings,
  Offset? anchorPoint,
}) {
  final navigator = Navigator.of(context, rootNavigator: useRootNavigator);

  final themes = InheritedTheme.capture(from: context, to: navigator.context);

  return navigator.push<T>(
    _BlurDialogRoute<T>(
      context: context,
      builder: (context) =>
          ModalBlur.themedContent(context, Builder(builder: builder)),
      themes: themes,
      barrierColor: barrierColor ?? ModalBlur.barrierColor,
      barrierDismissible: barrierDismissible,
      barrierLabel: barrierLabel,
      useSafeArea: useSafeArea,
      settings: routeSettings,
      anchorPoint: anchorPoint,
    ),
  );
}

Future<T?> showBlurGeneralDialog<T>({
  required BuildContext context,
  required RoutePageBuilder pageBuilder,
  bool barrierDismissible = false,
  String? barrierLabel,
  Color barrierColor = ModalBlur.barrierColor,
  Duration transitionDuration = const Duration(milliseconds: 200),
  RouteTransitionsBuilder? transitionBuilder,
  bool useRootNavigator = true,
  RouteSettings? routeSettings,
  Offset? anchorPoint,
}) {
  assert(!barrierDismissible || barrierLabel != null);

  return Navigator.of(context, rootNavigator: useRootNavigator).push<T>(
    _BlurGeneralDialogRoute<T>(
      pageBuilder: (context, animation, secondaryAnimation) =>
          ModalBlur.themedContent(
            context,
            Builder(
              builder: (context) =>
                  pageBuilder(context, animation, secondaryAnimation),
            ),
          ),
      barrierDismissible: barrierDismissible,
      barrierLabel: barrierLabel,
      barrierColor: barrierColor,
      transitionDuration: transitionDuration,
      transitionBuilder: transitionBuilder,
      settings: routeSettings,
      anchorPoint: anchorPoint,
    ),
  );
}
