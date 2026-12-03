import 'package:flutter/material.dart';
import 'modal_theme.dart';
import 'modal_icon_button.dart';

class ModalHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onClose;
  final Widget? action;
  final Color iconColor;
  final Color iconBackground;
  final bool showClose;
  final bool closeEnabled;

  const ModalHeader({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onClose,
    this.action,
    this.iconColor = ModalTheme.primary,
    this.iconBackground = ModalTheme.primarySoft,
    this.showClose = true,
    this.closeEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final mobile = ModalTheme.isMobile(context);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: ModalTheme.horizontalPadding(context),
        vertical: 18,
      ),
      decoration: const BoxDecoration(
        color: ModalTheme.background,
        border: Border(bottom: BorderSide(color: ModalTheme.border)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 23),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: ModalTheme.fontFamily,
                    fontSize: mobile ? 16 : 18,
                    fontWeight: FontWeight.w600,
                    color: ModalTheme.foreground,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: ModalTheme.fontFamily,
                      fontSize: 12,
                      color: ModalTheme.secondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (action != null) ...[const SizedBox(width: 8), action!],
          if (showClose) ...[
            const SizedBox(width: 8),
            ModalIconButton.close(
              onPressed: closeEnabled
                  ? onClose ?? () => Navigator.of(context).pop()
                  : null,
            ),
          ],
        ],
      ),
    );
  }
}
