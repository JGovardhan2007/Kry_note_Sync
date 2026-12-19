import 'package:flutter/material.dart';

/// Atmospheric dark-to-warm-amber animated gradient background inspired by
/// minimal editorial launch screens.
class AnimatedSyncBackground extends StatefulWidget {
  const AnimatedSyncBackground({
    super.key,
    required this.child,
    this.baseColor = const Color(0xFF070606),
    this.primaryGlow = const Color(0xFFE85A1B),
    this.secondaryGlow = const Color(0xFFFFA149),
    this.showHairlines = true,
  });

  final Widget child;
  final Color baseColor;
  final Color primaryGlow;
  final Color secondaryGlow;
  final bool showHairlines;

  @override
  State<AnimatedSyncBackground> createState() => _AnimatedSyncBackgroundState();
}

class _AnimatedSyncBackgroundState extends State<AnimatedSyncBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_controller.value);
        final primaryCenter = Alignment(0.55 - 0.25 * t, 0.78 - 0.14 * t);
        final secondaryCenter = Alignment(-0.35 + 0.3 * t, 0.95 - 0.1 * t);

        return Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: widget.baseColor),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: primaryCenter,
                  radius: 1.15 + 0.12 * t,
                  colors: [
                    widget.primaryGlow,
                    widget.primaryGlow.withValues(alpha: 0.45),
                    widget.primaryGlow.withValues(alpha: 0.12),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.36, 0.68, 1.0],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: secondaryCenter,
                  radius: 0.95,
                  colors: [
                    widget.secondaryGlow.withValues(alpha: 0.38 + 0.12 * t),
                    widget.primaryGlow.withValues(alpha: 0.18),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
            if (widget.showHairlines)
              IgnorePointer(
                child: CustomPaint(
                  painter: _SubtleHairlinePainter(),
                ),
              ),
            ?child,
          ],
        );
      },
      child: widget.child,
    );
  }
}

class _SubtleHairlinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.055)
      ..strokeWidth = 1;

    final cx = size.width * 0.5;
    final cy = size.height * 0.34;
    canvas.drawLine(Offset(cx, 0), Offset(cx, size.height * 0.68), paint);
    canvas.drawLine(Offset(0, cy), Offset(size.width, cy), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
