import 'package:material_ui/material_ui.dart';

import '../models/expense.dart';
import '../theme/app_theme.dart';

/// Sleek charcoal card with a subtle hairline border matching the studio UI.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final BorderRadius? borderRadius;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.onTap,
    this.color,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(16);
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? context.surface,
        borderRadius: radius,
        border: Border.all(color: context.borderColor),
      ),
      child: child,
    );

    if (onTap == null) return content;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: content,
      ),
    );
  }
}

/// Circular hairline back button matching the editorial studio header.
class WireframeBackButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool darkSurface;
  final bool lightSurface;

  const WireframeBackButton({
    super.key,
    this.onPressed,
    this.darkSurface = false,
    this.lightSurface = false,
  });

  @override
  Widget build(BuildContext context) {
    final useLight = lightSurface || (!darkSurface && !context.isDark);
    final bg = useLight ? Colors.white : AppColors.navyMid;
    final border = useLight ? AppColors.lightBorder : AppColors.darkBorder;
    final fg = useLight ? AppColors.lightText : AppColors.textPrimary;

    return InkWell(
      onTap: onPressed ?? () => Navigator.of(context).maybePop(),
      borderRadius: BorderRadius.circular(999),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: bg,
          shape: BoxShape.circle,
          border: Border.all(color: border),
        ),
        child: Icon(
          Icons.chevron_left_rounded,
          color: fg,
          size: 20,
        ),
      ),
    );
  }
}

/// Subtle tinted category icon badge.
class CategoryIconBadge extends StatelessWidget {
  final ExpenseCategory category;
  final double size;

  const CategoryIconBadge({
    super.key,
    required this.category,
    this.size = 38,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: category.softBackground,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: category.color.withValues(alpha: 0.22)),
      ),
      child: Icon(
        category.icon,
        color: category.color,
        size: size * 0.48,
      ),
    );
  }
}

/// Floating dark glass pill dock from the studio mockup:
/// Pulse · Map · [Circular Lavender +] · Stats · Me
class FloatingBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onAddPressed;
  final VoidCallback onMapPressed;

  const FloatingBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
    required this.onAddPressed,
    required this.onMapPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: context.surface.withValues(alpha: 0.97),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: context.borderColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: context.isDark ? 0.42 : 0.10),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _DockTextTab(
                label: 'Pulse',
                selected: currentIndex == 0,
                onTap: () => onTabSelected(0),
              ),
              _DockTextTab(
                label: 'Map',
                selected: false,
                onTap: onMapPressed,
              ),
              // Center circular Soft Lavender '+' button
              GestureDetector(
                onTap: onAddPressed,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.mint,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.mint.withValues(alpha: 0.30),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: AppColors.navyDark,
                    size: 22,
                  ),
                ),
              ),
              _DockTextTab(
                label: 'Stats',
                selected: currentIndex == 1,
                onTap: () => onTabSelected(1),
              ),
              _DockTextTab(
                label: 'Me',
                selected: currentIndex == 2,
                onTap: () => onTabSelected(2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DockTextTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DockTextTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? context.accent : context.textMuted,
            letterSpacing: 0.1,
          ),
        ),
      ),
    );
  }
}
