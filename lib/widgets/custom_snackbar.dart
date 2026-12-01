import 'package:flutter/material.dart';
import 'package:tabagismo_app/services/toast_service.dart';

class CustomSnackBar {
  static void showSuccess(BuildContext context, String message) {
    ToastService.showSuccess(context, message);
  }

  static void showError(BuildContext context, String message) {
    ToastService.showError(context, message);
  }

  static void showWarning(BuildContext context, String message) {
    ToastService.showWarning(context, message);
  }

  static void showInfo(BuildContext context, String message) {
    ToastService.showInfo(context, message);
  }
}
