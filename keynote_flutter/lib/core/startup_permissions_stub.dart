import 'package:flutter/services.dart';

Future<void> requestPlatformLocationPermission() async {
  try {
    const MethodChannel('sync/wifi').invokeMethod<bool>(
      'requestLocationPermission',
    );
  } catch (_) {}
}
