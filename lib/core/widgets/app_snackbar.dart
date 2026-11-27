import 'package:flutter/material.dart';

/// Uygulama kökündeki ScaffoldMessenger; widget dışından (interceptor, controller) Snackbar için.
final rootMessengerKey = GlobalKey<ScaffoldMessengerState>();

/// Snackbar yardımcısı. Tasarım: koyu kahve şerit, latte renkli eylem.
abstract final class AppSnack {
  static void show(
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 4),
  }) {
    final messenger = rootMessengerKey.currentState;
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: duration,
          action: actionLabel == null ? null : SnackBarAction(label: actionLabel, onPressed: onAction ?? () {}),
        ),
      );
  }

  static void hide() => rootMessengerKey.currentState?.hideCurrentSnackBar();
}
