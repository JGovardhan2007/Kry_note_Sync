import 'package:flutter/services.dart';

bool isNotificationSupported() => false;

Future<bool> requestNotificationPermission() async {
  try {
    final granted = await const MethodChannel(
      'sync/permissions',
    ).invokeMethod<bool>('requestNotificationPermission');
    return granted ?? true;
  } catch (_) {
    return true;
  }
}

void showSystemNotification(
  String title,
  String body, {
  void Function()? onTap,
}) {}
