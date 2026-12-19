import 'package:flutter/material.dart';

/// Shared visual system for Sync — full-bleed atmospheric gradients,
/// translucent glass cards, and crisp status pills.
class SyncTheme {
  static const Color obsidian = Color(0xFF07070A);
  static const Color violetDeep = Color(0xFF09080E);
  static const Color violetBright = Color(0xFF7B16C9);
  static const Color blueDeep = Color(0xFF060B16);
  static const Color blueBright = Color(0xFF0C53CA);
  static const Color crimsonDeep = Color(0xFF160409);
  static const Color crimsonBright = Color(0xFF9E0F38);
  static const Color emeraldDeep = Color(0xFF041008);
  static const Color emeraldBright = Color(0xFF0A7D32);

  static LinearGradient sceneGradient(String? sceneType) {
    switch (sceneType) {
      case 'schedule':
        return const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [blueDeep, Color(0xFF082D6E), blueBright],
          stops: [0.0, 0.52, 1.0],
        );
      case 'poll':
        return const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [emeraldDeep, Color(0xFF063D1A), emeraldBright],
          stops: [0.0, 0.52, 1.0],
        );
      case 'alert':
        return const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [crimsonBright, Color(0xFF5C0820), crimsonDeep],
          stops: [0.0, 0.55, 1.0],
        );
      case 'wayfinding':
        return const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF041418), Color(0xFF0A3A40), Color(0xFF0D6E6E)],
          stops: [0.0, 0.52, 1.0],
        );
      case 'welcome':
      case 'qa':
      default:
        return const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [violetDeep, Color(0xFF3E0A69), violetBright],
          stops: [0.0, 0.5, 1.0],
        );
    }
  }
}

/// Small frosted pill badge (e.g. `• Live`, `• Starting soon`, `• LIVE POLL`).
class SyncStatusPill extends StatelessWidget {
  const SyncStatusPill({
    super.key,
    required this.label,
    this.showDot = false,
    this.dotColor = Colors.white,
    this.backgroundColor,
  });

  final String label;
  final bool showDot;
  final Color dotColor;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 7),
          ],
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

/// Translucent glassmorphic card used across Attendee & Host screens.
class SyncGlassCard extends StatelessWidget {
  const SyncGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 14,
    this.borderColor,
    this.backgroundColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? borderColor;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: borderColor ?? Colors.white.withValues(alpha: 0.14),
        ),
      ),
      child: child,
    );
  }
}

/// Top room header bar matching the reference (`Title` / `Code ####` + `• Live`).
class SyncRoomHeader extends StatelessWidget {
  const SyncRoomHeader({
    super.key,
    required this.title,
    required this.joinCode,
    required this.isLive,
    this.trailing,
  });

  final String title;
  final String joinCode;
  final bool isLive;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Code $joinCode',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.65),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        SyncStatusPill(
          label: isLive ? 'Live' : 'Waiting',
          showDot: true,
          dotColor: isLive ? const Color(0xFF4ADE80) : Colors.amberAccent,
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing!,
        ],
      ],
    );
  }
}
