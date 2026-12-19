import 'dart:math';

import 'package:flutter/material.dart';

/// Halftone dotted infinity mark for Sync, rendered with a warm gold-to-coral
/// gradient on a transparent canvas.
class SyncLogo extends StatelessWidget {
  const SyncLogo({super.key, this.width = 148, this.height = 76});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(painter: _SyncLogoPainter()),
    );
  }
}

class _SyncLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final scaleX = size.width * 0.37;
    final scaleY = size.height * 0.39;

    const steps = 46;
    const bands = [-2.0, -1.0, 0.0, 1.0, 2.0];
    final bandSpacing = size.height * 0.056;

    const gold = Color(0xFFF6A95C);
    const coral = Color(0xFFE55B2D);
    const crimson = Color(0xFFC83728);

    for (var i = 0; i < steps; i++) {
      final t = (i / steps) * 2 * pi;
      final sinT = sin(t);
      final cosT = cos(t);
      final denom = 1 + sinT * sinT;

      // Lemniscate of Bernoulli parametric point & tangent normal.
      final x = (cosT / denom) * scaleX;
      final y = (sinT * cosT / denom) * scaleY * 2.05;

      const dt = 0.01;
      final sinT2 = sin(t + dt);
      final cosT2 = cos(t + dt);
      final denom2 = 1 + sinT2 * sinT2;
      final x2 = (cosT2 / denom2) * scaleX;
      final y2 = (sinT2 * cosT2 / denom2) * scaleY * 2.05;

      final dx = x2 - x;
      final dy = y2 - y;
      final len = sqrt(dx * dx + dy * dy);
      final nx = len > 0 ? -dy / len : 0.0;
      final ny = len > 0 ? dx / len : 1.0;

      for (final band in bands) {
        final px = cx + x + nx * band * bandSpacing;
        final py = cy + y + ny * band * bandSpacing;

        final colorMix = (0.5 + 0.5 * sin(t + band * 0.35)).clamp(0.0, 1.0);
        final dotColor = colorMix < 0.5
            ? Color.lerp(crimson, coral, colorMix * 2)!
            : Color.lerp(coral, gold, (colorMix - 0.5) * 2)!;

        // Larger dots on outer bands, slightly finer on inner edge.
        final radius = size.height * (0.022 + 0.004 * (2.0 - band.abs()));
        canvas.drawCircle(
          Offset(px, py),
          radius,
          Paint()..color = dotColor,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
