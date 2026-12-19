import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../models/expense.dart';
import '../theme/app_theme.dart';

/// Default fallback center (Multan, Pakistan) when no coordinates exist yet.
const LatLng kDefaultMapCenter = LatLng(30.1815, 71.4922);

/// 100% free OpenStreetMap tile layer (zero API keys required).
/// In Dark Mode, applies a local dark-slate ColorFilter matrix so the map
/// blends into the Quiet Luxury dark UI without needing a paid tile provider.
TileLayer buildOsmTileLayer({bool darkMode = false}) {
  const darkSlateMatrix = ColorFilter.matrix(<double>[
    -0.82, 0, 0, 0, 220,
    0, -0.82, 0, 0, 224,
    0, 0, -0.78, 0, 232,
    0, 0, 0, 1, 0,
  ]);

  return TileLayer(
    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    userAgentPackageName: 'com.hammad.expensetracker.expense_tracker',
    maxZoom: 19,
    tileBuilder: darkMode
        ? (context, tileWidget, tile) =>
            ColorFiltered(colorFilter: darkSlateMatrix, child: tileWidget)
        : null,
  );
}

/// Computes a smart center point for a list of expenses with coordinates.
LatLng computeCenterForExpenses(List<Expense> expenses) {
  final located = expenses.where((e) => e.hasCoordinates).toList();
  if (located.isEmpty) return kDefaultMapCenter;
  if (located.length == 1) {
    return LatLng(located.first.latitude!, located.first.longitude!);
  }
  double latSum = 0;
  double lngSum = 0;
  for (final e in located) {
    latSum += e.latitude!;
    lngSum += e.longitude!;
  }
  return LatLng(latSum / located.length, lngSum / located.length);
}

/// Styled circular category map pin matching the navy & mint design system.
class ExpensePinWidget extends StatelessWidget {
  final ExpenseCategory category;
  final bool selected;
  final VoidCallback? onTap;

  const ExpensePinWidget({
    super.key,
    required this.category,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final size = selected ? 44.0 : 34.0;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: category.color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? AppColors.navyDark : Colors.white,
            width: selected ? 3 : 2.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.navyDark.withValues(alpha: selected ? 0.35 : 0.22),
              blurRadius: selected ? 10 : 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Icon(
          category.icon,
          color: Colors.white,
          size: selected ? 21 : 17,
        ),
      ),
    );
  }
}

/// Reusable rounded OpenStreetMap card used on Home, Add Expense, and Expense Detail.
class ExpenseMiniMap extends StatelessWidget {
  final LatLng center;
  final double zoom;
  final double height;
  final List<Marker> markers;
  final bool interactive;
  final MapController? mapController;
  final void Function(LatLng latLng)? onTapLocation;
  final Widget? topLeftBadge;
  final Widget? topRightAction;
  final Widget? bottomOverlay;

  const ExpenseMiniMap({
    super.key,
    required this.center,
    required this.markers,
    this.zoom = 13.0,
    this.height = 175,
    this.interactive = true,
    this.mapController,
    this.onTapLocation,
    this.topLeftBadge,
    this.topRightAction,
    this.bottomOverlay,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          FlutterMap(
            mapController: mapController,
            options: MapOptions(
              initialCenter: center,
              initialZoom: zoom,
              interactionOptions: InteractionOptions(
                flags: interactive
                    ? InteractiveFlag.all & ~InteractiveFlag.rotate
                    : InteractiveFlag.none,
              ),
              onTap: onTapLocation != null
                  ? (_, latLng) => onTapLocation!(latLng)
                  : null,
            ),
            children: [
              buildOsmTileLayer(darkMode: isDark),
              MarkerLayer(markers: markers),
            ],
          ),
          if (topLeftBadge != null)
            Positioned(
              top: 10,
              left: 10,
              child: topLeftBadge!,
            ),
          if (topRightAction != null)
            Positioned(
              top: 10,
              right: 10,
              child: topRightAction!,
            ),
          if (bottomOverlay != null)
            Positioned(
              left: 10,
              right: 10,
              bottom: 10,
              child: bottomOverlay!,
            ),
        ],
      ),
    );
  }
}
