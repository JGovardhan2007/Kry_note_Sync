import 'package:flutter/foundation.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'notification_service.dart';
import 'startup_permissions_stub.dart'
    if (dart.library.js_interop) 'startup_permissions_web.dart'
    as platform;

/// Requests notification, microphone, and location permissions when the app
/// opens so Q&A, sound-key join, room alerts, and Wi-Fi range handoff work
/// seamlessly without mid-event prompts.
class StartupPermissions {
  const StartupPermissions._();

  static const _prefKey = 'sync_startup_permissions_requested';

  static Future<void> requestAllOnLaunch() async {
    try {
      if (!kIsWeb) {
        final handledNatively = await platform.requestAllPlatformPermissions();
        if (handledNatively) return;
      }

      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_prefKey) == true) return;
      await prefs.setBool(_prefKey, true);

      await NotificationService.requestPermission();

      final recorder = AudioRecorder();
      try {
        await recorder.hasPermission();
      } finally {
        await recorder.dispose();
      }

      await platform.requestPlatformLocationPermission();
    } catch (_) {
      // Never block app startup if a platform denies or lacks a permission API.
    }
  }
}
