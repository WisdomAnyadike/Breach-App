import 'package:flash/flash.dart';
import 'package:flutter/material.dart';
import 'package:my_breach_app/core/theme/theme.dart';

class GlobalFlash {
  GlobalFlash._();

  static const EdgeInsets _margin = EdgeInsets.symmetric(horizontal: 16, vertical: 10);
  static const BorderRadius _radius = BorderRadius.all(Radius.circular(12));
  static const Duration _defaultDuration = Duration(seconds: 4);

  static void showError(BuildContext context, String message, {Duration? duration}) {
    _show(
      context,
      message,
      backgroundColor: AppColors.error,
      icon: Icons.error_outline,
      duration: duration ?? _defaultDuration,
    );
  }

  static void showSuccess(BuildContext context, String message, {Duration? duration}) {
    _show(
      context,
      message,
      backgroundColor: AppColors.success,
      icon: Icons.check_circle_outline,
      duration: duration ?? _defaultDuration,
    );
  }

  static void showInfo(BuildContext context, String message, {Duration? duration}) {
    _show(
      context,
      message,
      backgroundColor: AppColors.primary.withOpacity(0.95),
      icon: Icons.info_outline,
      duration: duration ?? _defaultDuration,
    );
  }

  static void _show(
    BuildContext context,
    String message, {
    required Color backgroundColor,
    required IconData icon,
    required Duration duration,
  }) {
    showFlash(
      context: context,
      duration: duration,
      builder: (context, controller) => Flash(
        controller: controller,
        margin: _margin,
        borderRadius: _radius,
        behavior: FlashBehavior.floating,
        position: FlashPosition.top,
        horizontalDismissDirection: HorizontalDismissDirection.horizontal,
        onTap: () => controller.dismiss(), 
        child: FlashBar(
          indicatorColor: backgroundColor,
          icon: Icon(icon, color: Colors.white),
          content: DefaultTextStyle(
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            child: Text(message),
          ),
      
          showProgressIndicator: false,
        ),
      ),
    );
  }
}
