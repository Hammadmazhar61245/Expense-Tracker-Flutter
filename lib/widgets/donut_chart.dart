import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

import '../models/expense.dart';
import '../theme/app_theme.dart';

class DonutSlice {
  final ExpenseCategory category;
  final double amount;

  const DonutSlice({required this.category, required this.amount});
}

/// Animated Donut chart matching Screen 8 (Summary) in the wireframe.
class AnimatedDonutChart extends StatelessWidget {
  final List<DonutSlice> slices;
  final double total;
  final double size;

  const AnimatedDonutChart({
    super.key,
    required this.slices,
    required this.total,
    this.size = 190,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return TweenAnimationBuilder<double>(
      key: ValueKey('${total}_${slices.length}'),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 800),
      curve: Curves.easeOutBack,
      builder: (context, animValue, _) {
        final sweepProgress = animValue.clamp(0.0, 1.0);
        final scale = reduceMotion ? 1.0 : (0.88 + 0.12 * sweepProgress);

        return Transform.scale(
          scale: scale,
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: Size.square(size),
                  painter: _DonutPainter(
                    slices: slices,
                    total: total,
                    progress: sweepProgress,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Total',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatRs(total),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: context.textPrimary,
                          ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<DonutSlice> slices;
  final double total;
  final double progress;

  const _DonutPainter({
    required this.slices,
    required this.total,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = size.width * 0.16;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: (size.width - strokeWidth) / 2,
    );

    if (total <= 0 || slices.isEmpty) {
      final emptyPaint = Paint()
        ..color = AppColors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth;
      canvas.drawArc(rect, 0, 2 * math.pi, false, emptyPaint);
      return;
    }

    double startAngle = -math.pi / 2;
    const gap = 0.035;

    for (final slice in slices) {
      if (slice.amount <= 0) continue;
      final fullSweep = (slice.amount / total) * 2 * math.pi;
      final drawSweep = math.max(0.0, (fullSweep * progress) - gap);

      final paint = Paint()
        ..color = slice.category.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(rect, startAngle, drawSweep, false, paint);
      startAngle += fullSweep * progress;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.total != total ||
      oldDelegate.slices != slices;
}
