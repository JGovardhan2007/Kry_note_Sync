import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'gps_tracker.dart';

bool isGpsSupported() {
  try {
    web.window.navigator.geolocation;
    return true;
  } catch (_) {
    return false;
  }
}

Stream<GpsPosition> watchGpsPosition() {
  final controller = StreamController<GpsPosition>.broadcast();
  int? watchId;

  controller.onListen = () {
    try {
      final geo = web.window.navigator.geolocation;
      final options = web.PositionOptions(
        enableHighAccuracy: true,
        maximumAge: 3000,
        timeout: 10000,
      );
      watchId = geo.watchPosition(
        ((web.GeolocationPosition pos) {
          final coords = pos.coords;
          controller.add(
            GpsPosition(
              lat: coords.latitude.toDouble(),
              lng: coords.longitude.toDouble(),
              accuracyMeters: coords.accuracy.toDouble(),
            ),
          );
        }).toJS,
        ((web.GeolocationPositionError err) {
          // Keep stream alive; UI falls back to manual/simulated mode.
        }).toJS,
        options,
      );
    } catch (_) {}
  };

  controller.onCancel = () {
    if (watchId != null) {
      try {
        web.window.navigator.geolocation.clearWatch(watchId!);
      } catch (_) {}
      watchId = null;
    }
  };

  return controller.stream;
}
