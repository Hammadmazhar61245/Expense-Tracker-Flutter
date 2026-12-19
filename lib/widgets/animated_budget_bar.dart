import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

/// Animated progress bar that smoothly fills from 0% to [progress].
class AnimatedBudgetBar extends StatelessWidget {
  final double progress;
  final double height;
  final bool isWarning;
  final bool isOverLimit;

  const AnimatedBudgetBar({
    super.key,
    required this.progress,
    this.height = 8,
    this.isWarning = false,
    this.isOverLimit = false,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final clamped = progress.clamp(0.0, 1.0);

    final fillColor = isOverLimit
        ? const Color(0xFFF87171)
        : isWarning
            ? AppColors.warning
            : AppColors.mint;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: clamped),
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 750),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(height),
          child: Container(
            height: height,
            width: double.infinity,
            color: Colors.white.withValues(alpha: 0.16),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: value,
              child: Container(
                decoration: BoxDecoration(
                  color: fillColor,
                  borderRadius: BorderRadius.circular(height),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
