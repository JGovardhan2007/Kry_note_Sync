import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:keynote_client/keynote_client.dart';

import '../core/sync_theme.dart';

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

class _ScheduleSceneView extends StatelessWidget {
  const _ScheduleSceneView({required this.scene});

  final Scene scene;

  @override
  Widget build(BuildContext context) {
    final lines = scene.body
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    String? wifiName;
    String? wifiPass;
    final scheduleItems = <String>[];

    for (final line in lines) {
      final lower = line.toLowerCase();
      if (lower.startsWith('wi-fi:') || lower.startsWith('wifi:')) {
        wifiName = line.substring(line.indexOf(':') + 1).trim();
      } else if (lower.startsWith('pass:') || lower.startsWith('password:')) {
        wifiPass = line.substring(line.indexOf(':') + 1).trim();
      } else {
        scheduleItems.add(line);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (wifiName != null) ...[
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
                      color: Colors.white.withValues(alpha: 0.75),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'EVENT WI-FI',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  wifiName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        wifiPass != null
                            ? 'Pass: $wifiPass'
                            : 'Open / Guest Network',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 14,
                        ),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: wifiPass ?? wifiName!),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Copied to clipboard!')),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(Icons.copy_rounded, size: 15),
                      label: const Text(
                        'Copy',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),
        ],
        Text(
          scene.title,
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
