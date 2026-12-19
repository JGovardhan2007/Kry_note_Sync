import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Parsed Wi-Fi + optional next-room handoff metadata extracted from a
/// `schedule` scene body (zero DB migration required).
///
/// Supported scene body lines (case-insensitive):
/// ```text
/// Wi-Fi: MainAudi_5G
/// Pass: Sync2026!
/// Next Room: Quiz Lab
/// Next Code: 7312
/// Next Wi-Fi: QuizRoom_Local
/// Next Pass: Quiz2026!
/// 10:00 — Opening Keynote
/// ```
class RoomWifiConfig {
  const RoomWifiConfig({
    required this.ssid,
    this.password,
    this.nextRoomName,
    this.nextRoomCode,
    this.nextWifiSsid,
    this.nextWifiPassword,
  });

  final String ssid;
  final String? password;
  final String? nextRoomName;
  final String? nextRoomCode;
  final String? nextWifiSsid;
  final String? nextWifiPassword;

  bool get hasNextRoomHandoff =>
      (nextRoomName != null && nextRoomName!.isNotEmpty) ||
      (nextWifiSsid != null && nextWifiSsid!.isNotEmpty);

  /// OS-native Wi-Fi QR code payload recognized by Android and iOS cameras.
  static String buildWifiQrPayload({
    required String ssid,
    String? password,
  }) {
    final escapedSsid = _escapeQrValue(ssid);
    if (password == null || password.isEmpty) {
      return 'WIFI:T:nopass;S:$escapedSsid;;';
    }
    final escapedPass = _escapeQrValue(password);
    return 'WIFI:T:WPA;S:$escapedSsid;P:$escapedPass;;';
  }

  String get qrPayload => buildWifiQrPayload(ssid: ssid, password: password);

  String? get nextWifiQrPayload {
    if (nextWifiSsid == null || nextWifiSsid!.isEmpty) return null;
    return buildWifiQrPayload(
      ssid: nextWifiSsid!,
      password: nextWifiPassword,
    );
  }

  static String _escapeQrValue(String value) {
    return value
        .replaceAll('\\', '\\\\')
        .replaceAll(';', r'\;')
        .replaceAll(',', r'\,')
        .replaceAll(':', r'\:');
  }

  /// Parses Wi-Fi, optional Next Room handoff fields, and remaining schedule
  /// lines from a raw [Scene.body].
  static ({RoomWifiConfig? wifi, List<String> scheduleLines}) parseSceneBody(
    String body,
  ) {
    final lines = body
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    String? wifiName;
    String? wifiPass;
    String? nextRoomName;
    String? nextRoomCode;
    String? nextWifiSsid;
    String? nextWifiPass;
    final scheduleItems = <String>[];

    for (final line in lines) {
      final colonIdx = line.indexOf(':');
      if (colonIdx <= 0) {
        scheduleItems.add(line);
        continue;
      }

      final key = line.substring(0, colonIdx).trim().toLowerCase();
      final value = line.substring(colonIdx + 1).trim();

      switch (key) {
        case 'wi-fi':
        case 'wifi':
        case 'ssid':
          if (value.isNotEmpty) wifiName = value;
        case 'pass':
        case 'password':
        case 'passcode':
          if (value.isNotEmpty) wifiPass = value;
        case 'next room':
        case 'nextroom':
          if (value.isNotEmpty) nextRoomName = value;
        case 'next code':
        case 'nextcode':
          if (value.isNotEmpty) nextRoomCode = value;
        case 'next wi-fi':
        case 'next wifi':
        case 'nextwifi':
          if (value.isNotEmpty) nextWifiSsid = value;
        case 'next pass':
        case 'next password':
        case 'nextpass':
          if (value.isNotEmpty) nextWifiPass = value;
        default:
          scheduleItems.add(line);
      }
    }

    final wifi = wifiName == null
        ? null
        : RoomWifiConfig(
            ssid: wifiName,
            password: wifiPass,
            nextRoomName: nextRoomName,
            nextRoomCode: nextRoomCode,
            nextWifiSsid: nextWifiSsid,
            nextWifiPassword: nextWifiPass,
          );

    return (wifi: wifi, scheduleLines: scheduleItems);
  }
}

enum WifiConnectOutcome {
  qrFallbackRequired,
  copiedPassword,
  connected,
}

/// Platform-safe Wi-Fi connection helper for SYNC.
///
/// Android native 1-tap connect can be wired to `wifi_iot`
/// (`WifiNetworkSpecifier`) without changing any calling UI widgets.
/// On iOS and Web, SYNC gracefully presents the OS-native Wi-Fi QR code
/// and 1-tap password copy.
class WifiConnectService {
  const WifiConnectService._();

  static bool get supportsNativeAutoPrompt =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<WifiConnectOutcome> copyPasswordOrSsid({
    required String ssid,
    String? password,
  }) async {
    await Clipboard.setData(ClipboardData(text: password ?? ssid));
    return WifiConnectOutcome.copiedPassword;
  }

  /// Placeholder hook ready for Android `wifi_iot` (`WiFiForIoTPlugin.connect`).
  /// Returns [WifiConnectOutcome.qrFallbackRequired] until the native plugin
  /// is added to `pubspec.yaml` and tested on a physical Android device.
  static Future<WifiConnectOutcome> requestConnect({
    required String ssid,
    String? password,
  }) async {
    return WifiConnectOutcome.qrFallbackRequired;
  }
}
