import 'package:flutter/material.dart';
import 'modal_theme.dart';

class ModalIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color color;
  final Color background;
  final Color borderColor;

  const ModalIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color = ModalTheme.secondary,
    this.background = Colors.transparent,
    this.borderColor = ModalTheme.border,
  });

  const ModalIconButton.close({super.key, required this.onPressed})
    : icon = Icons.close,
      tooltip = 'Fechar',
      color = ModalTheme.secondary,
      background = Colors.transparent,
      borderColor = ModalTheme.border;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ModalTheme.buttonRadius),
          side: BorderSide(color: borderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: ModalTheme.iconButtonSize,
            height: ModalTheme.iconButtonSize,
            child: Icon(
              icon,
              size: 19,
              color: onPressed == null ? color.withValues(alpha: 0.4) : color,
            ),
          ),
        ),
      ),
    );
  }
}
