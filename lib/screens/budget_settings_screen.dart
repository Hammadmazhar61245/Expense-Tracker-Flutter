import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/app_settings.dart';
import '../models/expense.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_budget_bar.dart';
import '../widgets/common_widgets.dart';
import '../widgets/staggered_entrance.dart';

/// Screen 7: Monthly budget settings.
class BudgetSettingsScreen extends StatefulWidget {
  final AppState appState;

  const BudgetSettingsScreen({super.key, required this.appState});

  @override
  State<BudgetSettingsScreen> createState() => _BudgetSettingsScreenState();
}

class _BudgetSettingsScreenState extends State<BudgetSettingsScreen> {
  late final TextEditingController _budgetController;
  late double _budgetValue;
  late int _alertPercent;
  late bool _warnOverLimit;
  late bool _showProgressOnHome;

  @override
  void initState() {
    super.initState();
    final current = widget.appState.budget;
    _budgetValue = current.monthlyBudget;
    _budgetController = TextEditingController(
      text: current.monthlyBudget.round().toString(),
    );
    _alertPercent = current.alertThresholdPercent;
    _warnOverLimit = current.warnOverLimit;
    _showProgressOnHome = current.showProgressOnHome;
  }

  @override
  void dispose() {
    _budgetController.dispose();
    super.dispose();
  }

  Future<void> _saveBudget() async {
    final parsed = double.tryParse(_budgetController.text.trim());
    if (parsed == null || parsed <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid monthly budget.')),
      );
      return;
    }

    await widget.appState.saveBudgetSettings(
      BudgetSettings(
        monthlyBudget: parsed,
        alertThresholdPercent: _alertPercent,
        warnOverLimit: _warnOverLimit,
        showProgressOnHome: _showProgressOnHome,
      ),
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Monthly budget saved: ${formatRs(parsed)}'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final spent = widget.appState.currentMonthTotal;
    final ratio = _budgetValue > 0 ? (spent / _budgetValue).clamp(0.0, 1.0) : 0.0;

    return Scaffold(
      backgroundColor: context.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                children: [
                  const WireframeBackButton(),
                  const SizedBox(width: 14),
                  Text(
                    'Monthly budget',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Dark navy hero card showing live limit preview
              StaggeredEntrance(
                index: 0,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: AppColors.heroGradient,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your limit',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.72),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatRs(_budgetValue),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 23,
                          fontWeight: FontWeight.w700,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 16),
                      AnimatedBudgetBar(
                        progress: ratio,
                        isWarning: (ratio * 100) >= _alertPercent,
                        isOverLimit: spent >= _budgetValue && _budgetValue > 0,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 22),

              // Set budget numeric input
              StaggeredEntrance(
                index: 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Set budget',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _budgetController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        prefixText: 'Rs. ',
                        hintText: '30000',
                      ),
                      onChanged: (value) {
                        final parsed = double.tryParse(value);
                        if (parsed != null && parsed > 0) {
                          setState(() => _budgetValue = parsed);
                        }
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Alert threshold slider ("Alert me at 80%")
              StaggeredEntrance(
                index: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Alert me at $_alertPercent%',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: AppColors.mint,
                        inactiveTrackColor: AppColors.navyLight,
                        thumbColor: AppColors.mint,
                        overlayColor: AppColors.mint.withValues(alpha: 0.2),
                      ),
                      child: Slider(
                        value: _alertPercent.toDouble(),
                        min: 50,
                        max: 100,
                        divisions: 10,
                        label: '$_alertPercent%',
                        onChanged: (v) =>
                            setState(() => _alertPercent = v.round()),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 6),

              // Toggle cards
              StaggeredEntrance(
                index: 3,
                child: AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Warn when I pass the limit',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Switch(
                        value: _warnOverLimit,
                        onChanged: (v) => setState(() => _warnOverLimit = v),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              StaggeredEntrance(
                index: 4,
                child: AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Show progress on home',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Switch(
                        value: _showProgressOnHome,
                        onChanged: (v) =>
                            setState(() => _showProgressOnHome = v),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 26),

              StaggeredEntrance(
                index: 5,
                child: ElevatedButton(
                  onPressed: _saveBudget,
                  child: const Text('Save budget'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
