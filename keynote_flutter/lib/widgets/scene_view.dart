import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:keynote_client/keynote_client.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:torch_light/torch_light.dart';

import '../core/scene_theme_spec.dart';
import '../core/sync_theme.dart';
import '../core/wifi_connect_service.dart';
import 'scene_embed.dart';
import 'wayfinding_view.dart';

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
    case 'wayfinding':
      return (icon: Icons.alt_route_rounded, label: 'WAYFINDING');
    default:
      return (icon: Icons.layers_rounded, label: type.toUpperCase());
  }
}

/// Renders the active [Scene] matching the full-bleed reference layouts.
class SceneView extends StatelessWidget {
  const SceneView({
    super.key,
    required this.scene,
    this.onSwitchRoom,
  });

  final Scene scene;
  final Future<void> Function(String roomCode)? onSwitchRoom;

  @override
  Widget build(BuildContext context) {
    if (scene.type == 'schedule') {
      return _ScheduleSceneView(
        scene: scene,
        onSwitchRoom: onSwitchRoom,
      );
    }
    if (scene.type == 'dynamic') {
      return _DynamicSceneView(scene: scene);
    }
    if (scene.type == 'wayfinding') {
      return WayfindingView(scene: scene);
    }
    return _WelcomeSceneView(scene: scene);
  }
}

/// Reusable staggered fade + upward slide animation for default text/cards.
class _AnimatedReveal extends StatelessWidget {
  const _AnimatedReveal({
    required this.child,
    this.delayMs = 0,
  });

  final Widget child;
  final int delayMs;

  @override
  Widget build(BuildContext context) {
    final totalMs = 360 + delayMs;
    final startFraction = delayMs / totalMs;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: totalMs),
      curve: Interval(
        startFraction.clamp(0.0, 0.8),
        1.0,
        curve: Curves.easeOutCubic,
      ),
      builder: (context, t, child) {
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 14 * (1 - t)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

class _DynamicSceneView extends StatefulWidget {
  const _DynamicSceneView({required this.scene});

  final Scene scene;

  @override
  State<_DynamicSceneView> createState() => _DynamicSceneViewState();
}

class _DynamicSceneViewState extends State<_DynamicSceneView> {
  bool _torchOn = false;

  Future<void> _handleAction(String actionType) async {
    if (actionType == 'vibrate_pulse') {
      await HapticFeedback.heavyImpact();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 1),
            content: Text('Crowd pulse sent!'),
          ),
        );
      }
      return;
    }

    if (actionType == 'toggle_flashlight') {
      final isMobile =
          !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS);
      if (isMobile) {
        try {
          if (_torchOn) {
            await TorchLight.disableTorch();
          } else {
            await TorchLight.enableTorch();
          }
          if (mounted) setState(() => _torchOn = !_torchOn);
          return;
        } catch (_) {
          // Fall through to full-screen bright white torch overlay.
        }
      }
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierColor: Colors.white,
        builder: (dialogContext) => GestureDetector(
          onTap: () => Navigator.pop(dialogContext),
          child: const Material(
            color: Colors.white,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.flash_on_rounded, size: 64, color: Colors.black),
                  SizedBox(height: 12),
                  Text(
                    'CONCERT TORCH ON',
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Tap anywhere to turn off',
                    style: TextStyle(color: Colors.black54, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    String kind = 'mini_app';
    String url = '';
    String model3dUrl = '';
    String html = '';
    String description = widget.scene.body;
    String? customBadge;
    String? actionType;
    String? actionLabel;

    final themeSpec = SceneThemeSpec.tryParseFromSceneBody(widget.scene.body);
    final fgColor = themeSpec?.foreground ?? Colors.white;
    final accentColor = themeSpec?.accent ?? Colors.white;

    try {
      final decoded = jsonDecode(widget.scene.body);
      if (decoded is Map<String, dynamic>) {
        kind = (decoded['kind'] ?? 'mini_app').toString();
        url = (decoded['url'] ?? '').toString().trim();
        model3dUrl = (decoded['model3dUrl'] ?? '').toString().trim();
        html = (decoded['html'] ?? '').toString().trim();
        description = (decoded['description'] ?? '').toString().trim();
        customBadge = decoded['badge']?.toString().trim();
        if (kind == 'model3d' && model3dUrl.isEmpty && url.isNotEmpty) {
          model3dUrl = url;
        }
        final action = decoded['action'];
        if (action is Map) {
          actionType = action['type']?.toString();
          actionLabel = action['label']?.toString();
        }
      }
    } catch (_) {
      // Fallback to raw body text if not JSON.
    }

    final (icon, defaultBadge) = switch (kind) {
      'model3d' => (Icons.view_in_ar_rounded, '3D MODEL'),
      'video' => (Icons.play_circle_fill_rounded, 'VIDEO STREAM'),
      'custom' => (Icons.auto_awesome_rounded, 'CUSTOM SCENE'),
      _ => (Icons.extension_rounded, 'INTERACTIVE MINI-APP'),
    };
    final badge = (customBadge != null && customBadge.isNotEmpty)
        ? customBadge
        : defaultBadge;

    final has3d = model3dUrl.isNotEmpty;
    final hasHtml = html.isNotEmpty;
    final hasEmbedUrl = !has3d && !hasHtml && url.isNotEmpty;

    if (hasHtml && !has3d) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final hasAction = actionType != null && actionType != 'none';
          final maxHeight = constraints.hasBoundedHeight
              ? constraints.maxHeight
              : (MediaQuery.sizeOf(context).height - 150).clamp(420.0, 960.0);
          final embedHeight = hasAction
              ? (maxHeight - 72).clamp(320.0, maxHeight)
              : maxHeight;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              SandboxedSceneEmbed(
                html: html,
                height: embedHeight,
                borderRadius: 16,
              ),
              if (hasAction) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => _handleAction(actionType!),
                  style: FilledButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: accentColor.computeLuminance() > 0.5
                        ? Colors.black
                        : Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: Icon(
                    actionType == 'toggle_flashlight'
                        ? (_torchOn
                              ? Icons.flash_off_rounded
                              : Icons.flash_on_rounded)
                        : Icons.vibration_rounded,
                  ),
                  label: Text(
                    actionType == 'toggle_flashlight'
                        ? (_torchOn
                              ? 'Turn Off Flashlight'
                              : (actionLabel ?? 'Turn On Flashlight'))
                        : (actionLabel ?? 'Send Crowd Pulse'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ],
          );
        },
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _AnimatedReveal(
          delayMs: 0,
          child: Align(
            alignment: Alignment.centerLeft,
            child: SyncStatusPill(
              label: badge,
              showDot: true,
              dotColor: accentColor,
            ),
          ),
        ),
        const SizedBox(height: 14),
        _AnimatedReveal(
          delayMs: 80,
          child: Text(
            widget.scene.title,
            style: (themeSpec?.applyFont ?? _identityStyle)(
              TextStyle(
                color: fgColor,
                fontSize: 30,
                fontWeight: FontWeight.w800,
                height: 1.18,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        _AnimatedReveal(
          delayMs: 160,
          child: SyncGlassCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (has3d) ...[
                  SandboxedSceneEmbed(
                    html: buildModelViewerHtml(model3dUrl),
                    height: 260,
                  ),
                  const SizedBox(height: 14),
                ] else if (hasHtml) ...[
                  SandboxedSceneEmbed(html: html, height: 260),
                  const SizedBox(height: 14),
                ] else if (hasEmbedUrl) ...[
                  SandboxedSceneEmbed(url: url, height: 240),
                  const SizedBox(height: 14),
                ] else
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: accentColor.withValues(alpha: 0.2),
                        foregroundColor: accentColor,
                        child: Icon(icon),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          badge,
                          style: TextStyle(
                            color: fgColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                if (description.isNotEmpty) ...[
                  if (!has3d && !hasHtml && !hasEmbedUrl)
                    const SizedBox(height: 12),
                  Text(
                    description,
                    style: (themeSpec?.applyFont ?? _identityStyle)(
                      TextStyle(
                        color: fgColor.withValues(alpha: 0.85),
                        fontSize: 15,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
                if (actionType != null && actionType.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _handleAction(actionType!),
                      style: FilledButton.styleFrom(
                        backgroundColor: accentColor,
                        foregroundColor: accentColor.computeLuminance() > 0.5
                            ? Colors.black
                            : Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: Icon(
                        actionType == 'toggle_flashlight'
                            ? (_torchOn
                                  ? Icons.flashlight_off_rounded
                                  : Icons.flash_on_rounded)
                            : Icons.vibration_rounded,
                      ),
                      label: Text(
                        actionType == 'toggle_flashlight' && _torchOn
                            ? 'Turn Off Flashlight'
                            : (actionLabel ?? 'Activate'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
                if (url.isNotEmpty && !has3d) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: url));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Resource link copied!'),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: fgColor,
                        side: BorderSide(color: fgColor.withValues(alpha: 0.3)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.open_in_new_rounded, size: 17),
                      label: const Text('Copy Resource Link'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

TextStyle _identityStyle(TextStyle s) => s;

class _WelcomeSceneView extends StatelessWidget {
  const _WelcomeSceneView({required this.scene});

  final Scene scene;

  @override
  Widget build(BuildContext context) {
    final themeSpec = SceneThemeSpec.tryParseFromSceneBody(scene.body);
    final fgColor = themeSpec?.foreground ?? Colors.white;
    final lines = SceneThemeSpec.stripThemeHeader(
      scene.body,
    ).split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _AnimatedReveal(
          delayMs: 0,
          child: Text(
            sceneMeta(scene.type).label,
            style: (themeSpec?.applyFont ?? _identityStyle)(
              TextStyle(
                color: fgColor.withValues(alpha: 0.7),
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _AnimatedReveal(
          delayMs: 80,
          child: Text(
            scene.title,
            style: (themeSpec?.applyFont ?? _identityStyle)(
              TextStyle(
                color: fgColor,
                fontSize: 30,
                fontWeight: FontWeight.w700,
                height: 1.18,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        if (lines.isEmpty)
          const SizedBox.shrink()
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
  const _ScheduleSceneView({
    required this.scene,
    this.onSwitchRoom,
  });

  final Scene scene;
  final Future<void> Function(String roomCode)? onSwitchRoom;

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
              password != null && password.isNotEmpty
                  ? 'Copy Pass'
                  : 'Copy SSID',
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
                        onPressed:
                            (wifi.nextWifiSsid == null &&
                                wifi.nextRoomCode == null)
                            ? null
                            : () async {
                                if (wifi.nextRoomCode != null &&
                                    widget.onSwitchRoom != null) {
                                  await widget.onSwitchRoom!(
                                    wifi.nextRoomCode!,
                                  );
                                }
                                if (wifi.nextWifiSsid != null &&
                                    context.mounted) {
                                  final outcome =
                                      await WifiConnectService.requestConnect(
                                        ssid: wifi.nextWifiSsid!,
                                        password: wifi.nextWifiPassword,
                                      );
                                  if (outcome != WifiConnectOutcome.connected &&
                                      context.mounted) {
                                    _showWifiConnectDialog(
                                      context,
                                      title:
                                          'Switch to ${wifi.nextRoomName ?? 'Next Room'}',
                                      ssid: wifi.nextWifiSsid!,
                                      password: wifi.nextWifiPassword,
                                      roomCode: wifi.nextRoomCode,
                                      isHandoff: true,
                                    );
                                  }
                                }
                              },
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
