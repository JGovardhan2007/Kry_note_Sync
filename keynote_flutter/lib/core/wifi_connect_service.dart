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
        .where((l) => l.isNotEmpty && !l.startsWith('#sync-theme:'))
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

enum WifiRangeStatus {
  inRange,
  weakSignal,
  outOfRange,
}

class WifiSignalReading {
  const WifiSignalReading({
    required this.rssi,
    this.ssid,
    this.isSimulated = false,
  });

  final int rssi;
  final String? ssid;
  final bool isSimulated;

  WifiRangeStatus get status {
    if (rssi >= -68) return WifiRangeStatus.inRange;
    if (rssi >= -80) return WifiRangeStatus.weakSignal;
    return WifiRangeStatus.outOfRange;
  }
}

/// Platform-safe Wi-Fi connection and RSSI helper for SYNC.
///
/// On Android, delegates to `MethodChannel('sync/wifi')` when a native
/// handler (`WifiNetworkSpecifier` / `WifiManager`) is registered, and
/// gracefully falls back to OS-native Wi-Fi QR + 1-tap password copy on Web/iOS.
class WifiConnectService {
  const WifiConnectService._();

  static const MethodChannel _channel = MethodChannel('sync/wifi');

  static bool get supportsNativeAutoPrompt =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<WifiConnectOutcome> copyPasswordOrSsid({
    required String ssid,
    String? password,
  }) async {
    await Clipboard.setData(ClipboardData(text: password ?? ssid));
    return WifiConnectOutcome.copiedPassword;
  }

  static Future<WifiConnectOutcome> requestConnect({
    required String ssid,
    String? password,
  }) async {
    if (!supportsNativeAutoPrompt) {
      return WifiConnectOutcome.qrFallbackRequired;
    }
    try {
      final ok = await _channel.invokeMethod<bool>('connectToWifi', {
        'ssid': ssid,
        'password': password ?? '',
      });
      if (ok == true) return WifiConnectOutcome.connected;
    } on MissingPluginException {
      // Native Android Wi-Fi handler not registered; fall back to QR/copy.
    } catch (_) {
      // Fall back cleanly to QR/copy.
    }
    return WifiConnectOutcome.qrFallbackRequired;
  }

  static Future<WifiSignalReading?> getNativeSignalInfo() async {
    if (!supportsNativeAutoPrompt) return null;
    try {
      final map = await _channel.invokeMapMethod<String, dynamic>(
        'getSignalInfo',
      );
      if (map == null) return null;
      final rssi = map['rssi'] as int?;
      if (rssi == null) return null;
      return WifiSignalReading(
        rssi: rssi,
        ssid: map['ssid'] as String?,
      );
    } on MissingPluginException {
      return null;
    } catch (_) {
      return null;
    }
  }
}
