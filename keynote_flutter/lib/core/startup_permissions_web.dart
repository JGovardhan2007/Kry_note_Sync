import 'dart:js_interop';

import 'package:web/web.dart' as web;

Future<bool> requestAllPlatformPermissions() async => false;

Future<void> requestPlatformLocationPermission() async {
  try {
    web.window.navigator.geolocation.getCurrentPosition(
      ((web.GeolocationPosition _) {}).toJS,
      ((web.GeolocationPositionError _) {}).toJS,
    );
  } catch (_) {}
}
