import 'gps_tracker_stub.dart'
    if (dart.library.js_interop) 'gps_tracker_web.dart'
    as impl;

/// A single GPS position reading.
class GpsPosition {
  const GpsPosition({
    required this.lat,
    required this.lng,
    this.accuracyMeters,
    this.isSimulated = false,
  });

  final double lat;
  final double lng;
  final double? accuracyMeters;
  final bool isSimulated;
}

/// Cross-platform GPS helper (live browser Geolocation on Web; stub/fallback elsewhere).
class GpsTracker {
  static bool get isSupported => impl.isGpsSupported();

  static Stream<GpsPosition> watchPosition() => impl.watchGpsPosition();
}
