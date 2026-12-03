import 'package:flutter/material.dart';
import '../modal_blur.dart';
import 'modal_theme.dart';
import 'modal_body.dart';

class AppModal extends StatelessWidget {
  final double maxWidth;
  final double maxHeightFactor;
  final Widget? header;
  final Widget? body;
  final Widget? footer;
  final Widget? child;
  final bool scrollable;
  final EdgeInsetsGeometry? bodyPadding;
  final EdgeInsets? insetPadding;
  final bool expandWidth;

  const AppModal({
    super.key,
    this.maxWidth = 600,
    this.maxHeightFactor = 0.85,
    this.header,
    this.body,
    this.footer,
    this.child,
    this.scrollable = true,
    this.bodyPadding,
    this.insetPadding,
    this.expandWidth = false,
  }) : assert(child != null || body != null),
       assert(
         child == null || (header == null && body == null && footer == null),
       );

  static Future<T?> show<T>(
    BuildContext context, {
    required WidgetBuilder builder,
    bool barrierDismissible = true,
    bool useRootNavigator = true,
  }) {
    return showBlurDialog<T>(
      context: context,
      builder: builder,
      barrierDismissible: barrierDismissible,
      useRootNavigator: useRootNavigator,
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final mobile = ModalTheme.isMobile(context);

    final content =
        child ??
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (header != null) header!,
            Flexible(
              fit: FlexFit.loose,
              child: ModalBody(
                scrollable: scrollable,
                padding: bodyPadding,
                child: body!,
              ),
            ),
            if (footer != null) footer!,
          ],
        );

    return Dialog(
      backgroundColor: ModalTheme.background,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ModalTheme.radius),
        side: const BorderSide(color: ModalTheme.border),
      ),
      insetPadding:
          insetPadding ??
          EdgeInsets.symmetric(horizontal: mobile ? 12 : 24, vertical: 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth,
          maxHeight: size.height * maxHeightFactor,
        ),
        child: expandWidth
            ? SizedBox(width: maxWidth, child: content)
            : content,
      ),
    );
  }
}
