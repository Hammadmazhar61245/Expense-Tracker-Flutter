import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/expense.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/donut_chart.dart';
import '../widgets/editorial_charts.dart';
import '../widgets/staggered_entrance.dart';

/// Screen 8: Month-End Forecast & Category Breakdown (Phone 3 in studio).
class SummaryScreen extends StatefulWidget {
  final AppState appState;

  const SummaryScreen({super.key, required this.appState});

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  bool _showForecast = true;
  SummaryPeriod _period = SummaryPeriod.month;
  double _dailyCap = 750;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monthShort = DateFormat('MMM').format(now);
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final daysLeft = (daysInMonth - now.day).clamp(1, 31);
    final dayProgress = now.day / daysInMonth;

    final spentSoFar = widget.appState.currentMonthTotal;
    final budgetLimit = widget.appState.budget.monthlyBudget;
    final projectedTotal = spentSoFar + (_dailyCap * daysLeft);
    final surplus = budgetLimit - projectedTotal;
    final isUnderBudget = surplus >= 0;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 112),
        children: [
          // Header: Runway · Month-End Forecast + Status pill
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _showForecast ? 'Runway' : 'Analytics',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    _showForecast ? 'Month-End Forecast' : 'Category Breakdown',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: isUnderBudget
                      ? AppColors.mintSoft
                      : AppColors.dangerSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isUnderBudget ? 'Under budget' : 'Over limit',
                  style: TextStyle(
                    color: isUnderBudget ? AppColors.mint : AppColors.danger,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Sleek Forecast | Breakdown segmented toggle
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: context.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.borderColor),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _ModeTab(
                    label: 'Forecast',
                    selected: _showForecast,
                    onTap: () => setState(() => _showForecast = true),
                  ),
                ),
                Expanded(
                  child: _ModeTab(
                    label: 'Breakdown',
                    selected: !_showForecast,
                    onTap: () => setState(() => _showForecast = false),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          if (_showForecast) ...[
            // Projected Month-End Bezier Curve Card
            StaggeredEntrance(
              index: 0,
              child: AppCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Projected $monthShort $daysInMonth',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              formatRs(projectedTotal),
                              style: TextStyle(
                                color: context.textPrimary,
                                fontSize: 22,
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              isUnderBudget ? 'Surplus' : 'Over by',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${isUnderBudget ? '+' : '-'}${formatRs(surplus.abs())}',
                              style: TextStyle(
                                color: isUnderBudget
                                    ? AppColors.mint
                                    : AppColors.danger,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ForecastBezierChart(
                      spentSoFar: spentSoFar,
                      projectedTotal: projectedTotal,
                      budgetLimit: budgetLimit,
                      dayProgress: dayProgress,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$monthShort 1',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                        const Text(
                          'Today',
                          style: TextStyle(
                            color: AppColors.mint,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '$monthShort $daysInMonth',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Interactive What-If Daily Spend Cap Slider Card
            StaggeredEntrance(
              index: 1,
              child: AppCard(
                padding: const EdgeInsets.all(15),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Daily spend cap',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          '${formatRs(_dailyCap)} / day',
                          style: TextStyle(
                            color: context.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: AppColors.mint,
                        inactiveTrackColor: Colors.white.withValues(alpha: 0.10),
                        thumbColor: AppColors.mint,
                        overlayColor: AppColors.mint.withValues(alpha: 0.18),
                        trackHeight: 3,
                      ),
                      child: Slider(
                        value: _dailyCap,
                        min: 200,
                        max: 3000,
                        divisions: 56,
                        onChanged: (v) => setState(() => _dailyCap = v),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$daysLeft days left',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                        Text(
                          'Limit ${formatRs(budgetLimit)}',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // Lock Daily Cap CTA
            StaggeredEntrance(
              index: 2,
              child: ElevatedButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Daily cap target set to ${formatRs(_dailyCap)}/day '
                        '(projected ${formatRs(projectedTotal)} by $monthShort $daysInMonth).',
                      ),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                child: const Text('Lock Daily Cap Alert'),
              ),
            ),
          ] else ...[
            _buildBreakdownSection(),
          ],
        ],
      ),
    );
  }

  Widget _buildBreakdownSection() {
    final periodExpenses = widget.appState.expensesForPeriod(_period);
    final total = periodExpenses.fold<double>(0, (sum, e) => sum + e.amount);

    final Map<ExpenseCategory, double> totalsByCategory = {
      for (final c in ExpenseCategory.values) c: 0.0,
    };
    for (final e in periodExpenses) {
      totalsByCategory[e.category] =
          (totalsByCategory[e.category] ?? 0.0) + e.amount;
    }

    final sortedEntries = totalsByCategory.entries
        .where((e) => e.value > 0)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final slices = sortedEntries
        .map((e) => DonutSlice(category: e.key, amount: e.value))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _PeriodChip(
              label: 'Week',
              selected: _period == SummaryPeriod.week,
              onTap: () => setState(() => _period = SummaryPeriod.week),
            ),
            const SizedBox(width: 8),
            _PeriodChip(
              label: 'Month',
              selected: _period == SummaryPeriod.month,
              onTap: () => setState(() => _period = SummaryPeriod.month),
            ),
            const SizedBox(width: 8),
            _PeriodChip(
              label: 'Year',
              selected: _period == SummaryPeriod.year,
              onTap: () => setState(() => _period = SummaryPeriod.year),
            ),
          ],
        ),
        const SizedBox(height: 14),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
          child: Center(
            child: AnimatedDonutChart(
              slices: slices,
              total: total,
              size: 176,
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (sortedEntries.isEmpty)
          const AppCard(
            padding: EdgeInsets.all(20),
            child: Text(
              'No expenses recorded for this period yet.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
            ),
          )
        else
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                for (int i = 0; i < sortedEntries.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: context.dividerColor,
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: sortedEntries[i].key.color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                sortedEntries[i].key.label,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: context.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${total > 0 ? ((sortedEntries[i].value / total) * 100).round() : 0}% of spending',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: context.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          formatRs(sortedEntries[i].value),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: context.textPrimary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _ModeTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected ? context.surfaceElevated : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: selected ? context.accent : context.textMuted,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _PeriodChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PeriodChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.mint : context.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.mint : context.borderColor,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppColors.navyDark : context.textSecondary,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
