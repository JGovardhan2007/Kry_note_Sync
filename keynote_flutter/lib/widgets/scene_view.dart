import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:keynote_client/keynote_client.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/sync_theme.dart';
import '../core/wifi_connect_service.dart';

/// Returns an icon and label pair for a [Scene.type].
({IconData icon, String label}) sceneMeta(String type) {
  switch (type) {
    case 'welcome':
      return (icon: Icons.place_rounded, label: 'ARRIVAL');
    case 'schedule':
      return (icon: Icons.schedule_rounded, label: 'WI-FI & SCHEDULE');
    case 'poll':
      return (icon: Icons.poll_rounded, label: 'LIVE POLL');
    case 'qa':
      return (icon: Icons.mic_rounded, label: 'Q&A');
    case 'alert':
      return (icon: Icons.campaign_rounded, label: 'NOTICE');
    case 'dynamic':
      return (icon: Icons.widgets_rounded, label: 'INTERACTIVE');
    default:
      return (icon: Icons.layers_rounded, label: type.toUpperCase());
  }
}

/// Renders the active [Scene] matching the full-bleed reference layouts.
class SceneView extends StatelessWidget {
  const SceneView({super.key, required this.scene});

  final Scene scene;

  @override
  Widget build(BuildContext context) {
    if (scene.type == 'schedule') {
      return _ScheduleSceneView(scene: scene);
    }
    if (scene.type == 'dynamic') {
      return _DynamicSceneView(scene: scene);
    }
    return _WelcomeSceneView(scene: scene);
  }
}

class _DynamicSceneView extends StatelessWidget {
  const _DynamicSceneView({required this.scene});

  final Scene scene;

  @override
  Widget build(BuildContext context) {
    String kind = 'mini_app';
    String url = '';
    String description = scene.body;

    try {
      final decoded = jsonDecode(scene.body);
      if (decoded is Map<String, dynamic>) {
        kind = (decoded['kind'] ?? 'mini_app').toString();
        url = (decoded['url'] ?? '').toString();
        description = (decoded['description'] ?? '').toString();
      }
    } catch (_) {
      // Fallback to raw body text if not JSON.
    }

    final (icon, badge) = switch (kind) {
      'model3d' => (Icons.view_in_ar_rounded, '3D FLOOR PLAN / MODEL'),
      'video' => (Icons.play_circle_fill_rounded, 'VIDEO STREAM'),
      _ => (Icons.extension_rounded, 'INTERACTIVE MINI-APP'),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: SyncStatusPill(label: badge, showDot: true),
        ),
        const SizedBox(height: 14),
        Text(
          scene.title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 30,
            fontWeight: FontWeight.w700,
            height: 1.18,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 20),
        SyncGlassCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.white.withValues(alpha: 0.14),
                    foregroundColor: Colors.white,
                    child: Icon(icon),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      url.isNotEmpty ? url : 'Interactive Experience',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  description,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 15,
                    height: 1.45,
                  ),
                ),
              ],
              if (url.isNotEmpty) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: url));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Resource link copied!'),
                        ),
                      );
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: const Text(
                      'Copy / Open Link',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _WelcomeSceneView extends StatelessWidget {
  const _WelcomeSceneView({required this.scene});

  final Scene scene;

  @override
  Widget build(BuildContext context) {
    final lines = scene.body
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          sceneMeta(scene.type).label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          scene.title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 30,
            fontWeight: FontWeight.w700,
            height: 1.18,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 24),
        if (lines.isEmpty)
          SyncGlassCard(
            child: Text(
              scene.body,
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
          )
        else
          ...List.generate(lines.length, (i) {
            final line = lines[i];
            final colonIdx = line.indexOf(':');
            final hasLabel = colonIdx > 0 && colonIdx < 24;
            final label = hasLabel ? line.substring(0, colonIdx).trim() : null;
            final value = hasLabel ? line.substring(colonIdx + 1).trim() : line;
            final icons = [
              Icons.login_rounded,
              Icons.chair_outlined,
              Icons.schedule_rounded,
              Icons.info_outline_rounded,
            ];

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SyncGlassCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                child: Row(
                  children: [
                    Icon(
                      icons[i % icons.length],
                      color: Colors.white.withValues(alpha: 0.8),
                      size: 20,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (label != null) ...[
                            Text(
                              label,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.65),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                          ],
                          Text(
                            value,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _ScheduleSceneView extends StatefulWidget {
  const _ScheduleSceneView({required this.scene});

  final Scene scene;

  @override
  State<_ScheduleSceneView> createState() => _ScheduleSceneViewState();
}

class _ScheduleSceneViewState extends State<_ScheduleSceneView> {
  bool _softHandoffVisible = false;

  void _showWifiConnectDialog(
    BuildContext context, {
    required String title,
    required String ssid,
    String? password,
    String? roomCode,
    bool isHandoff = false,
  }) {
    final qrPayload = RoomWifiConfig.buildWifiQrPayload(
      ssid: ssid,
      password: password,
    );

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF121622),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 19,
          ),
        ),
        content: SizedBox(
          width: 280,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SizedBox.square(
                  dimension: 184,
                  child: QrImageView(
                    data: qrPayload,
                    version: QrVersions.auto,
                    backgroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                ssid,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                password != null && password.isNotEmpty
                    ? 'Password: $password'
                    : 'Open / Guest Network',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.78),
                  fontSize: 13.5,
                ),
              ),
              if (roomCode != null && roomCode.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Next Room Code: $roomCode',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                isHandoff
                    ? 'Scan this Wi-Fi QR or copy the password to switch rooms. If your phone asks about "No internet", tap Keep.'
                    : 'Scan with any phone camera to join instantly with zero typing. Native Android 1-tap connect can be enabled via wifi_iot.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.65),
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await WifiConnectService.copyPasswordOrSsid(
                ssid: ssid,
                password: password,
              );
              if (dialogContext.mounted) {
                Navigator.pop(dialogContext);
              }
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      password != null && password.isNotEmpty
                          ? 'Wi-Fi password copied for $ssid!'
                          : 'Wi-Fi name copied: $ssid',
                    ),
                  ),
                );
              }
            },
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: Text(
              password != null && password.isNotEmpty ? 'Copy Pass' : 'Copy SSID',
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
            ),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final parsed = RoomWifiConfig.parseSceneBody(widget.scene.body);
    final wifi = parsed.wifi;
    final scheduleItems = parsed.scheduleLines;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (wifi != null) ...[
          SyncGlassCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.wifi_rounded,
                      size: 16,
                      color: Colors.white.withValues(alpha: 0.78),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'EVENT WI-FI',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.78),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const Spacer(),
                    if (wifi.hasNextRoomHandoff)
                      GestureDetector(
                        onTap: () => setState(
                          () => _softHandoffVisible = !_softHandoffVisible,
                        ),
                        child: Text(
                          _softHandoffVisible ? 'Hide Handoff' : 'Test Handoff',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.68),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  wifi.ssid,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  wifi.password != null && wifi.password!.isNotEmpty
                      ? 'Pass: ${wifi.password}'
                      : 'Open / Guest Network',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: () async {
                        final outcome = await WifiConnectService.requestConnect(
                          ssid: wifi.ssid,
                          password: wifi.password,
                        );
                        if (!context.mounted) return;
                        if (outcome == WifiConnectOutcome.qrFallbackRequired) {
                          _showWifiConnectDialog(
                            context,
                            title: 'Connect to Room Wi-Fi',
                            ssid: wifi.ssid,
                            password: wifi.password,
                          );
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(Icons.qr_code_2_rounded, size: 17),
                      label: const Text(
                        'Connect Wi-Fi',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await WifiConnectService.copyPasswordOrSsid(
                          ssid: wifi.ssid,
                          password: wifi.password,
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Copied to clipboard!'),
                            ),
                          );
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.35),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(Icons.copy_rounded, size: 15),
                      label: const Text(
                        'Copy',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (wifi.hasNextRoomHandoff && _softHandoffVisible) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF141126).withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.25),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.swap_horiz_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'SMART ROOM HANDOFF',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Weak signal? Ready to move to ${wifi.nextRoomName ?? 'the next room'}?',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (wifi.nextWifiSsid != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Pre-cached Wi-Fi: ${wifi.nextWifiSsid}'
                      '${wifi.nextRoomCode != null ? ' • Code ${wifi.nextRoomCode}' : ''}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      FilledButton(
                        onPressed: wifi.nextWifiSsid == null
                            ? null
                            : () => _showWifiConnectDialog(
                                  context,
                                  title:
                                      'Switch to ${wifi.nextRoomName ?? 'Next Room'}',
                                  ssid: wifi.nextWifiSsid!,
                                  password: wifi.nextWifiPassword,
                                  roomCode: wifi.nextRoomCode,
                                  isHandoff: true,
                                ),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                          shape: const StadiumBorder(),
                        ),
                        child: Text(
                          'Switch to ${wifi.nextRoomName ?? 'Next Room'}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            setState(() => _softHandoffVisible = false),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white70,
                        ),
                        child: const Text('Stay Here'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 26),
        ],
        Text(
          widget.scene.title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 16),
        ...List.generate(scheduleItems.length, (i) {
          final isFirst = i == 0;
          final isLast = i == scheduleItems.length - 1;
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 24,
                  child: Column(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        margin: const EdgeInsets.only(top: 5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isFirst
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.4),
                        ),
                      ),
                      if (!isLast)
                        Expanded(
                          child: Container(
                            width: 1.5,
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Text(
                      scheduleItems[i],
                      style: TextStyle(
                        color: isFirst
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.82),
                        fontSize: 15,
                        fontWeight: isFirst ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}
