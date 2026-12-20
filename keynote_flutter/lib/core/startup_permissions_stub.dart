import 'package:flutter/services.dart';

const _permissionsChannel = MethodChannel('sync/permissions');
const _wifiChannel = MethodChannel('sync/wifi');

/// Requests Microphone, Location, and Notification permissions natively on
/// mobile. Returns `true` if handled by the native channel.
Future<bool> requestAllPlatformPermissions() async {
  try {
    await _permissionsChannel.invokeMethod<bool>('requestAll');
    return true;
  } on MissingPluginException {
    return false;
  } catch (_) {
    return false;
  }
}

Future<void> requestPlatformLocationPermission() async {
  try {
    await _wifiChannel.invokeMethod<bool>('requestLocationPermission');
  } catch (_) {}
}
