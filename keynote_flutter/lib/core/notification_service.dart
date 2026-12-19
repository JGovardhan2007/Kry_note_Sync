import 'package:flutter/material.dart';

import 'notification_stub.dart'
    if (dart.library.js_interop) 'notification_web.dart'
    as platform;

/// Cross-platform notification helper (Web Notification API + in-app banners).
class NotificationService {
  static bool get isSupported => platform.isNotificationSupported();

  static Future<bool> requestPermission() async {
    return await platform.requestNotificationPermission();
  }

  static void notify({
    BuildContext? context,
    required String title,
    required String body,
  }) {
    platform.showSystemNotification(title, body);
    if (context != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF1A1822),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                body,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      );
    }
  }
}
