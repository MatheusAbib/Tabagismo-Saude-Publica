import 'package:flutter/material.dart';

abstract final class ModalTheme {
  static const background = Color(0xFFFFFDF9);
  static const foreground = Color(0xFF333333);
  static const secondary = Color(0xFF667078);
  static const border = Color(0xFFE6E5DF);
  static const primary = Color(0xFF426E8C);
  static const primarySoft = Color(0xFFE1EDF6);
  static const success = Color(0xFF2E8B6A);
  static const danger = Color(0xFFC65D47);
  static const dangerSoft = Color(0xFFF8ECEA);
  static const warning = Color(0xFFD97706);

  static const radius = 20.0;
  static const buttonRadius = 10.0;
  static const buttonHeight = 46.0;
  static const iconButtonSize = 36.0;
  static const breakpoint = 600.0;
  static const fontFamily = 'Inter';

  static bool isMobile(BuildContext context) {
    return MediaQuery.sizeOf(context).width < breakpoint;
  }

  static double horizontalPadding(BuildContext context) {
    return isMobile(context) ? 16 : 22;
  }
}
