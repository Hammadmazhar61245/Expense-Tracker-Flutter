import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/expense.dart';
import '../theme/app_theme.dart';

/// Minimalist cubic Bezier spend-pace sparkline for the Spend Pulse hero card.
class SpendPulseSparkline extends StatelessWidget {
  final List<double> points;
  final Color lineColor;
  final double height;

  const SpendPulseSparkline({
    super.key,
    required this.points,
    this.lineColor = AppColors.mint,
    this.height = 46,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) {
        return SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
            painter: _SparklinePainter(
              points: points,
              color: lineColor,
              progress: progress,
            ),
          ),
        );
      },
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final List<double> points;
  final Color color;
  final double progress;

  const _SparklinePainter({
    required this.points,
    required this.color,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Dashed subtle baseline
    final dashPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..strokeWidth = 1;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, size.height * 0.28),
        Offset(math.min(x + 4, size.width), size.height * 0.28),
        dashPaint,
      );
      x += 8;
    }

    final data = points.length >= 2 ? points : [0.2, 0.35, 0.3, 0.55, 0.48, 0.72, 0.65];
    final maxVal = data.reduce(math.max);
    final minVal = data.reduce(math.min);
    final span = (maxVal - minVal).abs() < 0.001 ? 1.0 : (maxVal - minVal);

    final offsets = <Offset>[];
    for (int i = 0; i < data.length; i++) {
      final px = (i / (data.length - 1)) * size.width;
      final norm = (data[i] - minVal) / span;
      final py = size.height - 8 - (norm * (size.height - 16));
      offsets.add(Offset(px, py));
    }

    final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (int i = 0; i < offsets.length - 1; i++) {
      final p0 = offsets[i];
      final p1 = offsets[i + 1];
      final cx = (p0.dx + p1.dx) / 2;
      path.cubicTo(cx, p0.dy, cx, p1.dy, p1.dx, p1.dy);
    }

    // Clip horizontally for smooth reveal
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * progress + 6, size.height));

    // Soft gradient fill under curve
    final fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color.withValues(alpha: 0.24), color.withValues(alpha: 0.0)],
      ).createShader(Offset.zero & size);
    canvas.drawPath(fillPath, fillPaint);

    // Crisp stroke
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, strokePaint);

    // Endpoint dot
    if (progress > 0.92) {
      final last = offsets.last;
      canvas.drawCircle(
        last,
        5,
        Paint()..color = color.withValues(alpha: 0.25),
      );
      canvas.drawCircle(last, 3.2, Paint()..color = color);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.points != points;
}

/// Compact dark category ring card (matching the 4-ring row in the studio).
class CategoryRingCard extends StatelessWidget {
  final ExpenseCategory category;
  final double ratio;
  final bool selected;
  final VoidCallback onTap;

  const CategoryRingCard({
    super.key,
    required this.category,
    required this.ratio,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final shortLabel = category == ExpenseCategory.shopping ? 'Shop' : category.label;
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? context.surfaceElevated : context.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? category.color.withValues(alpha: 0.75)
                : context.borderColor,
          ),
        ),
        child: Column(
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: ratio.clamp(0.05, 1.0)),
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return SizedBox(
                  width: 34,
                  height: 34,
                  child: CustomPaint(
                    painter: _RingArcPainter(
                      progress: value,
                      color: category.color,
                      trackColor: context.isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : AppColors.lightBorder,
                    ),
                    child: Center(
                      child: Icon(
                        category.icon,
                        size: 14,
                        color: selected
                            ? category.color
                            : context.textSecondary,
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 6),
            Text(
              shortLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? context.textPrimary : context.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RingArcPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color trackColor;

  const _RingArcPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 2.4;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: (size.width - stroke) / 2,
    );

    canvas.drawArc(
      rect,
      0,
      2 * math.pi,
      false,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _RingArcPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// Solid actual + dashed month-end projection Bezier chart for the Forecast screen.
class ForecastBezierChart extends StatelessWidget {
  final double spentSoFar;
  final double projectedTotal;
  final double budgetLimit;
  final double dayProgress; // 0..1 through the month

  const ForecastBezierChart({
    super.key,
    required this.spentSoFar,
    required this.projectedTotal,
    required this.budgetLimit,
    required this.dayProgress,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 88,
      width: double.infinity,
      child: CustomPaint(
        painter: _ForecastPainter(
          spentSoFar: spentSoFar,
          projectedTotal: projectedTotal,
          budgetLimit: budgetLimit,
          dayProgress: dayProgress.clamp(0.15, 0.90),
          isDark: context.isDark,
        ),
      ),
    );
  }
}

class _ForecastPainter extends CustomPainter {
  final double spentSoFar;
  final double projectedTotal;
  final double budgetLimit;
  final double dayProgress;
  final bool isDark;

  const _ForecastPainter({
    required this.spentSoFar,
    required this.projectedTotal,
    required this.budgetLimit,
    required this.dayProgress,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final maxYVal = math.max(
      budgetLimit * 1.15,
      math.max(projectedTotal * 1.12, 1000.0),
    );

    double yFor(double val) {
      final norm = (val / maxYVal).clamp(0.0, 1.0);
      return size.height - 10 - (norm * (size.height - 20));
    }

    // Dashed budget ceiling line
    final limitY = yFor(budgetLimit);
    final ceilingPaint = Paint()
      ..color = AppColors.danger.withValues(alpha: 0.45)
      ..strokeWidth = 1;
    double cx = 0;
    while (cx < size.width) {
      canvas.drawLine(
        Offset(cx, limitY),
        Offset(math.min(cx + 5, size.width), limitY),
        ceilingPaint,
      );
      cx += 9;
    }

    final todayX = size.width * dayProgress;
    final startY = yFor(0);
    final todayY = yFor(spentSoFar);
    final endY = yFor(projectedTotal);

    // Actual curve (Day 1 -> Today)
    final actualPath = Path()
      ..moveTo(0, startY)
      ..cubicTo(
        todayX * 0.35,
        startY - (startY - todayY) * 0.30,
        todayX * 0.70,
        todayY + (startY - todayY) * 0.15,
        todayX,
        todayY,
      );

    canvas.drawPath(
      actualPath,
      Paint()
        ..color = AppColors.mint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    // Dashed projection curve (Today -> Month End)
    final projPath = Path()
      ..moveTo(todayX, todayY)
      ..quadraticBezierTo(
        (todayX + size.width) / 2,
        (todayY + endY) / 2,
        size.width,
        endY,
      );

    final isOver = projectedTotal > budgetLimit;
    final lineColor = isDark ? AppColors.mint : AppColors.mintDark;
    final projPaint = Paint()
      ..color = isOver
          ? AppColors.danger.withValues(alpha: 0.85)
          : (isDark
              ? Colors.white.withValues(alpha: 0.45)
              : AppColors.lightMuted.withValues(alpha: 0.55))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    for (final metric in projPath.computeMetrics()) {
      double dist = 0;
      while (dist < metric.length) {
        canvas.drawPath(metric.extractPath(dist, dist + 5), projPaint);
        dist += 9;
      }
    }

    // Dots at Today and Month-End
    canvas.drawCircle(
      Offset(todayX, todayY),
      3.5,
      Paint()..color = lineColor,
    );
    canvas.drawCircle(
      Offset(size.width - 2, endY),
      3.2,
      Paint()
        ..color = isOver
            ? AppColors.danger
            : (isDark ? Colors.white : AppColors.lightText),
    );
  }

  @override
  bool shouldRepaint(covariant _ForecastPainter oldDelegate) =>
      oldDelegate.spentSoFar != spentSoFar ||
      oldDelegate.projectedTotal != projectedTotal ||
      oldDelegate.budgetLimit != budgetLimit;
}
