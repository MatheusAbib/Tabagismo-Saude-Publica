import 'package:flutter/material.dart';
import '../button_states.dart';
import 'modal_theme.dart';

enum ModalButtonVariant { primary, secondary, success, danger, warning }

class ModalActionButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final ModalButtonVariant variant;
  final bool loading;
  final Color? color;

  const ModalActionButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.variant = ModalButtonVariant.primary,
    this.loading = false,
    this.color,
  });

  Color get _color {
    if (color != null) return color!;

    switch (variant) {
      case ModalButtonVariant.primary:
        return ModalTheme.primary;
      case ModalButtonVariant.secondary:
        return ModalTheme.secondary;
      case ModalButtonVariant.success:
        return ModalTheme.success;
      case ModalButtonVariant.danger:
        return ModalTheme.danger;
      case ModalButtonVariant.warning:
        return ModalTheme.warning;
    }
  }

  @override
  Widget build(BuildContext context) {
    final secondary = variant == ModalButtonVariant.secondary;
    final callback = loading ? null : onPressed;

    final content = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (loading)
          SizedBox(
            width: 17,
            height: 17,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: secondary ? _color : Colors.white,
            ),
          )
        else if (icon != null)
          Icon(icon, size: 18),
        if (loading || icon != null) const SizedBox(width: 8),
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ModalTheme.buttonRadius),
    );

    const textStyle = TextStyle(
      fontFamily: ModalTheme.fontFamily,
      fontSize: 13,
      fontWeight: FontWeight.w600,
    );

    const padding = EdgeInsets.symmetric(horizontal: 14, vertical: 13);

    if (secondary) {
      return OutlinedButton(
        onPressed: callback,
        style: OutlinedButton.styleFrom(
          foregroundColor: _color,
          disabledForegroundColor: ModalTheme.secondary.withValues(alpha: 0.4),
          minimumSize: const Size(0, ModalTheme.buttonHeight),
          padding: padding,
          shape: shape,
          textStyle: textStyle,
          side: const BorderSide(color: ModalTheme.border),
        ),
        child: content,
      );
    }

    return ElevatedButton(
      onPressed: callback,
      style: ElevatedButton.styleFrom(
        backgroundColor: _color,
        foregroundColor: Colors.white,
        disabledBackgroundColor: ButtonStates.disabledBackground,
        disabledForegroundColor: ButtonStates.disabledForeground,
        elevation: 0,
        minimumSize: const Size(0, ModalTheme.buttonHeight),
        padding: padding,
        shape: shape,
        textStyle: textStyle,
      ),
      child: content,
    );
  }
}
