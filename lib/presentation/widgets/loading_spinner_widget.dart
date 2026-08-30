import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Standard Neon Loading Spinner Widget for page and data loading
class AppLoadingSpinner extends StatelessWidget {
  final String? message;
  final double size;
  final Color color;

  const AppLoadingSpinner({
    super.key,
    this.message,
    this.size = 42.0,
    this.color = AppColors.neonCyanDark,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        decoration: BoxDecoration(
          color: AppColors.bgCard.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.neonCyan.withValues(alpha: 0.6),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.neonCyan.withValues(alpha: 0.15),
              blurRadius: 16,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: size,
              height: size,
              child: CircularProgressIndicator(
                strokeWidth: 3.5,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
            if (message != null && message!.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                message!,
                style: const TextStyle(
                  color: AppColors.textMain,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.3,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Helper utility for showing full-screen loading overlay during network requests
class LoadingOverlay {
  static BuildContext? _overlayContext;

  static void show(BuildContext context, {String message = 'Yükleniyor...'}) {
    if (_overlayContext != null) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (ctx) {
        _overlayContext = ctx;
        return PopScope(
          canPop: false,
          child: AppLoadingSpinner(message: message),
        );
      },
    );
  }

  static void hide(BuildContext context) {
    if (_overlayContext != null) {
      Navigator.of(_overlayContext!, rootNavigator: true).pop();
      _overlayContext = null;
    }
  }
}
