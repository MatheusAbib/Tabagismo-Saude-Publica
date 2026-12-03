import 'package:flutter/material.dart';
import 'modal_theme.dart';

class ModalBody extends StatelessWidget {
  final Widget child;
  final bool scrollable;
  final EdgeInsetsGeometry? padding;
  final ScrollController? controller;

  const ModalBody({
    super.key,
    required this.child,
    this.scrollable = true,
    this.padding,
    this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final spacing =
        padding ?? EdgeInsets.all(ModalTheme.horizontalPadding(context));

    if (!scrollable) {
      return Padding(padding: spacing, child: child);
    }

    return SingleChildScrollView(
      controller: controller,
      physics: const ClampingScrollPhysics(),
      padding: spacing,
      child: child,
    );
  }
}
