import 'package:flutter/material.dart';
import 'modal_theme.dart';

class ModalFooter extends StatelessWidget {
  final List<Widget> actions;
  final Widget? leading;
  final double stackBreakpoint;

  const ModalFooter({
    super.key,
    required this.actions,
    this.leading,
    this.stackBreakpoint = 320,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(ModalTheme.horizontalPadding(context)),
      decoration: const BoxDecoration(
        color: ModalTheme.background,
        border: Border(top: BorderSide(color: ModalTheme.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (leading != null) ...[leading!, const SizedBox(height: 12)],
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < stackBreakpoint ||
                  actions.length > 2) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < actions.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      actions[i],
                    ],
                  ],
                );
              }

              return Row(
                children: [
                  for (var i = 0; i < actions.length; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(child: actions[i]),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
