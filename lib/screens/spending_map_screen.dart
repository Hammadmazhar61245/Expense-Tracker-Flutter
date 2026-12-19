import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../models/expense.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/expense_map_card.dart';
import 'expense_detail_screen.dart';

/// Full-screen interactive Spending Map displaying colored category pins
/// for all geocoded expenses, with category filters and pin preview cards.
class SpendingMapScreen extends StatefulWidget {
  final AppState appState;
  final Expense? focusedExpense;

  const SpendingMapScreen({
    super.key,
    required this.appState,
    this.focusedExpense,
  });

  @override
  State<SpendingMapScreen> createState() => _SpendingMapScreenState();
}

class _SpendingMapScreenState extends State<SpendingMapScreen> {
  final MapController _mapController = MapController();
  ExpenseCategory? _selectedCategory;
  Expense? _selectedExpense;

  @override
  void initState() {
    super.initState();
    _selectedExpense = widget.focusedExpense;
  }

  List<Expense> get _locatedExpenses {
    final base = widget.appState.expenses.where((e) => e.hasCoordinates);
    if (_selectedCategory == null) return base.toList();
    return base.where((e) => e.category == _selectedCategory).toList();
  }

  LatLng get _initialCenter {
    if (widget.focusedExpense != null && widget.focusedExpense!.hasCoordinates) {
      return LatLng(
        widget.focusedExpense!.latitude!,
        widget.focusedExpense!.longitude!,
      );
    }
    return computeCenterForExpenses(_locatedExpenses);
  }

  void _recenter(List<Expense> expenses) {
    final target = _selectedExpense != null && _selectedExpense!.hasCoordinates
        ? LatLng(_selectedExpense!.latitude!, _selectedExpense!.longitude!)
        : computeCenterForExpenses(expenses);
    _mapController.move(target, 13.0);
  }

  void _zoomBy(double delta) {
    final camera = _mapController.camera;
    final nextZoom = (camera.zoom + delta).clamp(3.0, 18.5);
    _mapController.move(camera.center, nextZoom);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.appState,
      builder: (context, _) {
        final expenses = _locatedExpenses;
        final markers = expenses.map((expense) {
          final isSelected = _selectedExpense?.id == expense.id;
          return Marker(
            point: LatLng(expense.latitude!, expense.longitude!),
            width: isSelected ? 48 : 38,
            height: isSelected ? 48 : 38,
            child: ExpensePinWidget(
              category: expense.category,
              selected: isSelected,
              onTap: () {
                setState(() => _selectedExpense = expense);
                _mapController.move(
                  LatLng(expense.latitude!, expense.longitude!),
                  _mapController.camera.zoom < 14
                      ? 14.5
                      : _mapController.camera.zoom,
                );
              },
            ),
          );
        }).toList();

        return Scaffold(
          backgroundColor: context.bg,
          body: Stack(
            children: [
              // Interactive OpenStreetMap canvas (free OSM tiles, dark-styled in Dark Mode)
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _initialCenter,
                  initialZoom: widget.focusedExpense != null ? 15.0 : 12.6,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                  onTap: (_, _) {
                    if (_selectedExpense != null) {
                      setState(() => _selectedExpense = null);
                    }
                  },
                ),
                children: [
                  buildOsmTileLayer(darkMode: context.isDark),
                  MarkerLayer(markers: markers),
                ],
              ),

              // Floating top bar + category filter chips
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const WireframeBackButton(),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: context.surface.withValues(alpha: 0.94),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: context.borderColor),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Spend Radar',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: context.textPrimary,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: context.accentSoft,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '${expenses.length} pins',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: context.accent,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _MapFilterPill(
                              label: 'All',
                              selected: _selectedCategory == null,
                              onTap: () => setState(() {
                                _selectedCategory = null;
                                _selectedExpense = null;
                              }),
                            ),
                            for (final cat in ExpenseCategory.values) ...[
                              const SizedBox(width: 8),
                              _MapFilterPill(
                                label: cat.label,
                                dotColor: cat.color,
                                selected: _selectedCategory == cat,
                                onTap: () => setState(() {
                                  _selectedCategory = cat;
                                  _selectedExpense = null;
                                }),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Floating zoom & recenter controls on the right
              Positioned(
                right: 16,
                bottom: _selectedExpense != null ? 168 : 34,
                child: Column(
                  children: [
                    _MapControlButton(
                      icon: Icons.add_rounded,
                      onTap: () => _zoomBy(1.0),
                    ),
                    const SizedBox(height: 8),
                    _MapControlButton(
                      icon: Icons.remove_rounded,
                      onTap: () => _zoomBy(-1.0),
                    ),
                    const SizedBox(height: 8),
                    _MapControlButton(
                      icon: Icons.my_location_rounded,
                      onTap: () => _recenter(expenses),
                    ),
                  ],
                ),
              ),

              // Selected pin preview card at bottom
              if (_selectedExpense != null)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 20,
                  child: SafeArea(
                    top: false,
                    child: AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              CategoryIconBadge(
                                category: _selectedExpense!.category,
                                size: 44,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _selectedExpense!.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _selectedExpense!.locationName ??
                                          _selectedExpense!
                                              .formattedCoordinates,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                formatRs(_selectedExpense!.amount),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: context.textPrimary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(double.infinity, 44),
                              ),
                              onPressed: () {
                                final exp = _selectedExpense!;
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => ExpenseDetailScreen(
                                      appState: widget.appState,
                                      expense: exp,
                                    ),
                                  ),
                                );
                              },
                              child: const Text('View expense details'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else if (expenses.isEmpty)
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: 30,
                  child: SafeArea(
                    top: false,
                    child: AppCard(
                      padding: const EdgeInsets.all(16),
                      child: const Text(
                        'No expenses with GPS locations in this category yet. '
                        'Tap "Use GPS" when adding an expense to pin it here!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _MapFilterPill extends StatelessWidget {
  final String label;
  final Color? dotColor;
  final bool selected;
  final VoidCallback onTap;

  const _MapFilterPill({
    required this.label,
    this.dotColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.mint : context.surface.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.mint : context.borderColor,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null) ...[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.navyDark : context.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapControlButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _MapControlButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.surface.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(12),
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: 0.22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, color: context.textPrimary, size: 19),
        ),
      ),
    );
  }
}
