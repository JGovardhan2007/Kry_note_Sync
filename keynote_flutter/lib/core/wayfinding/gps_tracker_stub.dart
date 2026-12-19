import 'gps_tracker.dart';

bool isGpsSupported() => false;

Stream<GpsPosition> watchGpsPosition() => const Stream.empty();
