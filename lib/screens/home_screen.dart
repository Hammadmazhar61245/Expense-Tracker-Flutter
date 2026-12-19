import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../models/expense.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/coin_mascot.dart';
import '../widgets/editorial_charts.dart';
import '../widgets/expense_map_card.dart';
import '../widgets/staggered_entrance.dart';
import 'expense_detail_screen.dart';
import 'spending_map_screen.dart';

/// Screen 3: Spend Pulse Home — Dark Slate editorial surface with live burn
/// sparkline, 4 circular category progress rings, compact Spending Map, and
/// clean hairline-divider transactions.
class HomeScreen extends StatefulWidget {
  final AppState appState;

  const HomeScreen({super.key, required this.appState});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  ExpenseCategory? _selectedCategory;
  bool _showSearch = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<double> _buildSparklinePoints(List<Expense> monthExpenses) {
    final now = DateTime.now();
    final days = now.day.clamp(5, 31);
    final dailyTotals = List<double>.filled(days, 0);
    for (final e in monthExpenses) {
      final idx = (e.date.day - 1).clamp(0, days - 1);
      dailyTotals[idx] += e.amount;
    }
    // Build smooth cumulative burn curve across 7 evenly spaced checkpoints
    double running = 0;
    final cumulative = <double>[];
    for (final v in dailyTotals) {
      running += v;
      cumulative.add(running);
    }
    if (cumulative.every((v) => v == 0)) {
      return [0.0, 0.1, 0.2, 0.25, 0.3, 0.35, 0.4];
    }
    return cumulative;
  }

  @override
  Widget build(BuildContext context) {
    final allExpenses = widget.appState.expenses;
    final monthExpenses = widget.appState.currentMonthExpenses;
    final monthTotal = widget.appState.currentMonthTotal;
    final budget = widget.appState.budget;
    final percent = widget.appState.monthlyBudgetPercent;
    final isOverLimit = percent >= 100;

    final now = DateTime.now();
    final monthLabel = DateFormat('MMM yyyy').format(now);
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final daysLeft = (daysInMonth - now.day).clamp(1, 31);
    final remaining = (budget.monthlyBudget - monthTotal).clamp(0.0, double.infinity);
    final dailyAllowance = remaining / daysLeft;

    // Category totals for the 4 ring cards
    final Map<ExpenseCategory, double> catTotals = {
      for (final c in ExpenseCategory.values) c: 0.0,
    };
    for (final e in monthExpenses) {
      catTotals[e.category] = (catTotals[e.category] ?? 0.0) + e.amount;
    }

    // Filtered list (category + optional search query)
    final filtered = allExpenses.where((e) {
      if (_selectedCategory != null && e.category != _selectedCategory) {
        return false;
      }
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.trim().toLowerCase();
        return e.title.toLowerCase().contains(q) ||
            (e.locationName?.toLowerCase().contains(q) ?? false) ||
            e.category.label.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: context.accent,
        backgroundColor: context.surface,
        onRefresh: widget.appState.refreshExpenses,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 112),
          children: [
            // Minimal editorial header: Month pill + circular Search & Sun/Moon theme toggle
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: context.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        monthLabel,
                        style: TextStyle(
                          color: context.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 15,
                        color: context.textSecondary,
                      ),
                    ],
                  ),
                ),
                Row(
                  children: [
                    _CircleIconButton(
                      icon: _showSearch
                          ? Icons.close_rounded
                          : Icons.search_rounded,
                      active: _showSearch,
                      onTap: () {
                        setState(() {
                          _showSearch = !_showSearch;
                          if (!_showSearch) {
                            _searchController.clear();
                            _searchQuery = '';
                          }
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    _CircleIconButton(
                      icon: widget.appState.isDarkMode
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                      iconColor: context.accent,
                      onTap: widget.appState.toggleTheme,
                    ),
                  ],
                ),
              ],
            ),

            // Optional slide-in search bar
            if (_showSearch) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(fontSize: 13),
                decoration: const InputDecoration(
                  hintText: 'Search lunch, Multan, fuel...',
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _searchQuery = v),
              ),
            ],

            const SizedBox(height: 14),

            // Sculpted Hero Card with radial lavender glow + live Sparkline
            StaggeredEntrance(
              index: 0,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                  gradient: RadialGradient(
                    center: const Alignment(0.85, -0.85),
                    radius: 1.25,
                    colors: [
                      AppColors.mint.withValues(alpha: 0.14),
                      AppColors.surface,
                    ],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Monthly spend',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3.5,
                              ),
                              decoration: BoxDecoration(
                                color: isOverLimit
                                    ? AppColors.dangerSoft
                                    : AppColors.mintSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 5.5,
                                    height: 5.5,
                                    decoration: BoxDecoration(
                                      color: isOverLimit
                                          ? AppColors.danger
                                          : AppColors.mint,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    isOverLimit ? 'Over limit' : 'Safe pace',
                                    style: TextStyle(
                                      color: isOverLimit
                                          ? AppColors.danger
                                          : AppColors.mint,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            const CoinMascot(size: 28),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        const Text(
                          'Rs. ',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          NumberFormat('#,##0', 'en_US').format(monthTotal.round()),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.6,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    if (budget.showProgressOnHome) ...[
                      const SizedBox(height: 3),
                      Text(
                        isOverLimit
                            ? '$percent% of ${formatRs(budget.monthlyBudget)} limit'
                            : '${formatRs(remaining)} left · ${formatRs(dailyAllowance)} / day',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11.5,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    SpendPulseSparkline(
                      points: _buildSparklinePoints(monthExpenses),
                      lineColor: isOverLimit ? AppColors.danger : AppColors.mint,
                      height: 44,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // 4 Thin Circular Category Progress Rings (tappable filter!)
            StaggeredEntrance(
              index: 1,
              child: Row(
                children: [
                  for (int i = 0; i < ExpenseCategory.values.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: CategoryRingCard(
                        category: ExpenseCategory.values[i],
                        ratio: monthTotal > 0
                            ? (catTotals[ExpenseCategory.values[i]] ?? 0) /
                                monthTotal
                            : 0.08,
                        selected:
                            _selectedCategory == ExpenseCategory.values[i],
                        onTap: () {
                          final tapped = ExpenseCategory.values[i];
                          setState(() {
                            _selectedCategory =
                                _selectedCategory == tapped ? null : tapped;
                          });
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Compact dark-framed Spending Map card
            StaggeredEntrance(
              index: 2,
              child: _HomeSpendingMapCard(
                expenses: filtered,
                onOpenFullMap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SpendingMapScreen(
                        appState: widget.appState,
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 16),

            // Section header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _selectedCategory == null
                      ? 'Recent activity'
                      : '${_selectedCategory!.label} activity',
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
                ),
                if (_selectedCategory != null)
                  GestureDetector(
                    onTap: () => setState(() => _selectedCategory = null),
                    child: Text(
                      'Show all',
                      style: TextStyle(
                        color: context.accent,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),

            // Ultra-clean hairline-divider transaction list (no bulky boxes!)
            if (filtered.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 28,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  color: context.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.borderColor),
                ),
                child: Column(
                  children: [
                    const CoinMascot(size: 40),
                    const SizedBox(height: 10),
                    Text(
                      _selectedCategory == null
                          ? 'No expenses logged yet'
                          : 'No ${_selectedCategory!.label.toLowerCase()} expenses',
                      style: TextStyle(
                        color: context.textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Tap + in the dock below to log your first entry.',
                      style: TextStyle(
                        color: context.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  color: context.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: context.borderColor),
                ),
                child: Column(
                  children: [
                    for (int i = 0; i < filtered.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: context.dividerColor,
                        ),
                      _EditorialTransactionRow(
                        expense: filtered[i],
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ExpenseDetailScreen(
                                appState: widget.appState,
                                expense: filtered[i],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final bool active;
  final VoidCallback onTap;

  const _CircleIconButton({
    required this.icon,
    this.iconColor,
    this.active = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: active ? context.accentSoft : context.surface,
          shape: BoxShape.circle,
          border: Border.all(
            color: active
                ? context.accent.withValues(alpha: 0.5)
                : context.borderColor,
          ),
        ),
        child: Icon(
          icon,
          size: 16,
          color: active ? context.accent : (iconColor ?? context.textSecondary),
        ),
      ),
    );
  }
}

class _EditorialTransactionRow extends StatelessWidget {
  final Expense expense;
  final VoidCallback onTap;

  const _EditorialTransactionRow({
    required this.expense,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Hero(
              tag: 'expense_icon_${expense.id}',
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: expense.category.color,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          expense.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: context.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (expense.receiptPath != null) ...[
                        const SizedBox(width: 6),
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 13,
                          color: context.accent,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    expense.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.textMuted,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '-${NumberFormat('#,##0', 'en_US').format(expense.amount.round())}',
              style: TextStyle(
                color: context.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeSpendingMapCard extends StatelessWidget {
  final List<Expense> expenses;
  final VoidCallback onOpenFullMap;

  const _HomeSpendingMapCard({
    required this.expenses,
    required this.onOpenFullMap,
  });

  @override
  Widget build(BuildContext context) {
    final located = expenses.where((e) => e.hasCoordinates).toList();
    final center = computeCenterForExpenses(located);
    final markers = located
        .map(
          (e) => Marker(
            point: LatLng(e.latitude!, e.longitude!),
            width: 30,
            height: 30,
            child: ExpensePinWidget(
              category: e.category,
              onTap: onOpenFullMap,
            ),
          ),
        )
        .toList();

    return GestureDetector(
      onTap: onOpenFullMap,
      child: ExpenseMiniMap(
        center: center,
        zoom: 12.2,
        height: 132,
        interactive: false,
        markers: markers,
        topLeftBadge: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.navyDark.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.location_on_outlined,
                color: AppColors.mint,
                size: 13,
              ),
              const SizedBox(width: 4),
              Text(
                'Spend Radar · ${located.length} pins',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        topRightAction: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.mint,
            borderRadius: BorderRadius.circular(999),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Full map',
                style: TextStyle(
                  color: AppColors.navyDark,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(width: 3),
              Icon(
                Icons.open_in_full_rounded,
                color: AppColors.navyDark,
                size: 12,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
