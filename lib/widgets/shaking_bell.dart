import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

/// Shaking notification bell used in Screen 9 (Notifications preview).
class ShakingBellBadge extends StatefulWidget {
  final bool active;

  const ShakingBellBadge({super.key, this.active = true});

  @override
  State<ShakingBellBadge> createState() => _ShakingBellBadgeState();
}

class _ShakingBellBadgeState extends State<ShakingBellBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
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

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.mint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          double angle = 0;
          if (widget.active && !reduceMotion) {
            final t = _controller.value;
            // Ring briskly during the first 35% of each loop, then rest
            if (t < 0.35) {
              angle = math.sin((t / 0.35) * 4 * math.pi) * 0.24;
            }
          }
          return Transform.rotate(angle: angle, child: child);
        },
        child: const Icon(
          Icons.notifications_active_rounded,
          color: AppColors.navyDark,
          size: 20,
        ),
      ),
    );
  }
}
