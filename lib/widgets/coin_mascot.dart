import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

/// Animated smiling gold coin mascot from the Login & Home wireframes.
/// Smoothly bobs up and down and blinks periodically, while respecting
/// system reduced-motion preferences (`MediaQuery.disableAnimations`).
class CoinMascot extends StatefulWidget {
  final double size;

  const CoinMascot({super.key, this.size = 56});

  @override
  State<CoinMascot> createState() => _CoinMascotState();
}

class _CoinMascotState extends State<CoinMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    if (reduceMotion) {
      return SizedBox(
        width: widget.size,
        height: widget.size,
        child: CustomPaint(
          painter: _CoinPainter(eyeOpenness: 1.0),
        ),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        // Gentle vertical bob
        final bobOffset = math.sin(t * 2 * math.pi) * (widget.size * 0.06);

        // Quick natural blink near the end of each cycle (0.86..0.94)
        double eyeOpenness = 1.0;
        if (t > 0.86 && t < 0.90) {
          eyeOpenness = 1.0 - ((t - 0.86) / 0.04);
        } else if (t >= 0.90 && t < 0.94) {
          eyeOpenness = (t - 0.90) / 0.04;
        }

        return Transform.translate(
          offset: Offset(0, bobOffset),
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: CustomPaint(
              painter: _CoinPainter(eyeOpenness: eyeOpenness.clamp(0.08, 1.0)),
            ),
          ),
        );
      },
    );
  }
}

class _CoinPainter extends CustomPainter {
  final double eyeOpenness;

  const _CoinPainter({required this.eyeOpenness});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Subtle glow behind coin
    final glowPaint = Paint()
      ..color = AppColors.coinGold.withValues(alpha: 0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(center, radius * 0.96, glowPaint);

    // Outer gold gradient disc
    final outerPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.coinGoldLight, AppColors.coinGold, AppColors.coinGoldDark],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, outerPaint);

    // Inner recessed coin ring
    final innerPaint = Paint()
      ..color = AppColors.coinGold
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius * 0.82, innerPaint);

    final ringStroke = Paint()
      ..color = AppColors.coinGoldDark.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.06;
    canvas.drawCircle(center, radius * 0.82, ringStroke);

    // Highlight arc at top-left
    final highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.07
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * 0.68),
      -math.pi * 0.85,
      math.pi * 0.42,
      false,
      highlightPaint,
    );

    // Eyes (with animated blink)
    final eyePaint = Paint()..color = AppColors.navyDark;
    final eyeWidth = radius * 0.16;
    final eyeHeight = radius * 0.20 * eyeOpenness;
    final eyeY = center.dy - radius * 0.10;
    final eyeDx = radius * 0.26;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx - eyeDx, eyeY),
        width: eyeWidth,
        height: eyeHeight,
      ),
      eyePaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx + eyeDx, eyeY),
        width: eyeWidth,
        height: eyeHeight,
      ),
      eyePaint,
    );

    // Cute rosy cheeks
    final cheekPaint = Paint()
      ..color = const Color(0xFFF97316).withValues(alpha: 0.30);
    canvas.drawCircle(
      Offset(center.dx - radius * 0.40, center.dy + radius * 0.08),
      radius * 0.10,
      cheekPaint,
    );
    canvas.drawCircle(
      Offset(center.dx + radius * 0.40, center.dy + radius * 0.08),
      radius * 0.10,
      cheekPaint,
    );

    // Happy smile curve
    final smilePaint = Paint()
      ..color = AppColors.navyDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.09
      ..strokeCap = StrokeCap.round;
    final smileRect = Rect.fromCenter(
      center: Offset(center.dx, center.dy + radius * 0.08),
      width: radius * 0.54,
      height: radius * 0.42,
    );
    canvas.drawArc(smileRect, 0.18 * math.pi, 0.64 * math.pi, false, smilePaint);
  }

  @override
  bool shouldRepaint(covariant _CoinPainter oldDelegate) =>
      oldDelegate.eyeOpenness != eyeOpenness;
}
