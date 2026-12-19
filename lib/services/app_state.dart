import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/db_helper.dart';
import '../models/app_settings.dart';
import '../models/expense.dart';
import 'auth_service.dart';
import 'notification_service.dart';

/// Central application state using Flutter's built-in `ChangeNotifier`.
/// Keeps expenses, budget settings, reminder preferences, and user session
/// synchronized across all 10 screens.
class AppState extends ChangeNotifier {
  static const _prefSeeded = 'db_seeded_v1';
  static const _prefBudget = 'budget_monthly';
  static const _prefAlertThreshold = 'budget_alert_threshold';
  static const _prefWarnOver = 'budget_warn_over';
  static const _prefShowProgress = 'budget_show_progress';
  static const _prefDailyEnabled = 'reminder_daily_enabled';
  static const _prefReminderHour = 'reminder_hour';
  static const _prefReminderMinute = 'reminder_minute';
  static const _prefBudgetAlertEnabled = 'reminder_budget_alert';
  static const _prefDarkMode = 'ui_dark_mode';

  AppUser? _currentUser;
  List<Expense> _expenses = [];
  BudgetSettings _budget = const BudgetSettings();
  ReminderSettings _reminders = const ReminderSettings();
  bool _isDarkMode = true;
  bool _isInitialized = false;

  AppUser? get currentUser => _currentUser;
  List<Expense> get expenses => List.unmodifiable(_expenses);
  BudgetSettings get budget => _budget;
  ReminderSettings get reminders => _reminders;
  bool get isDarkMode => _isDarkMode;
  bool get isInitialized => _isInitialized;
  bool get isLoggedIn => _currentUser != null;

  /// Initialize database, seed sample expenses on first launch, and load saved
  /// settings + auth session.
  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();

    // Seed sample PKR expenses once on first launch so Home & Summary charts
    // look rich immediately for demos.
    final alreadySeeded = prefs.getBool(_prefSeeded) ?? false;
    if (!alreadySeeded) {
      await DatabaseHelper.instance.seedSampleExpenses();
      await prefs.setBool(_prefSeeded, true);
    }

    _budget = BudgetSettings(
      monthlyBudget: prefs.getDouble(_prefBudget) ?? 30000,
      alertThresholdPercent: prefs.getInt(_prefAlertThreshold) ?? 80,
      warnOverLimit: prefs.getBool(_prefWarnOver) ?? true,
      showProgressOnHome: prefs.getBool(_prefShowProgress) ?? true,
    );

    _reminders = ReminderSettings(
      dailyReminderEnabled: prefs.getBool(_prefDailyEnabled) ?? true,
      reminderHour: prefs.getInt(_prefReminderHour) ?? 20,
      reminderMinute: prefs.getInt(_prefReminderMinute) ?? 0,
      budgetAlertEnabled: prefs.getBool(_prefBudgetAlertEnabled) ?? true,
    );

    _isDarkMode = prefs.getBool(_prefDarkMode) ?? true;

    _currentUser = await AuthService.instance.getCurrentUser();
    _expenses = await DatabaseHelper.instance.getAllExpenses();
    await NotificationService.instance.init();

    _isInitialized = true;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // AUTH ACTIONS
  // ---------------------------------------------------------------------------

  Future<void> login({
    required String email,
    required String password,
  }) async {
    _currentUser = await AuthService.instance.signIn(
      email: email,
      password: password,
    );
    notifyListeners();
  }

  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _currentUser = await AuthService.instance.signUp(
      fullName: fullName,
      email: email,
      password: password,
    );
    notifyListeners();
  }

  Future<void> logout() async {
    await AuthService.instance.signOut();
    _currentUser = null;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // EXPENSE CRUD + BUDGET CHECKS
  // ---------------------------------------------------------------------------

  Future<void> refreshExpenses() async {
    _expenses = await DatabaseHelper.instance.getAllExpenses();
    notifyListeners();
  }

  /// Adds an expense and returns an optional alert message if the monthly
  /// budget threshold or limit was crossed.
  Future<String?> addExpense(Expense expense) async {
    final previousPercent = monthlyBudgetPercent;
    await DatabaseHelper.instance.insertExpense(expense);
    _expenses = await DatabaseHelper.instance.getAllExpenses();
    notifyListeners();

    return _checkAndTriggerBudgetAlert(previousPercent);
  }

  Future<String?> updateExpense(Expense expense) async {
    final previousPercent = monthlyBudgetPercent;
    await DatabaseHelper.instance.updateExpense(expense);
    _expenses = await DatabaseHelper.instance.getAllExpenses();
    notifyListeners();

    return _checkAndTriggerBudgetAlert(previousPercent);
  }

  Future<void> deleteExpense(int id) async {
    await DatabaseHelper.instance.deleteExpense(id);
    _expenses = await DatabaseHelper.instance.getAllExpenses();
    notifyListeners();
  }

  Future<void> resetSampleData() async {
    await DatabaseHelper.instance.clearAllExpenses();
    await DatabaseHelper.instance.seedSampleExpenses();
    _expenses = await DatabaseHelper.instance.getAllExpenses();
    notifyListeners();
  }

  Future<void> clearAllExpenses() async {
    await DatabaseHelper.instance.clearAllExpenses();
    _expenses = [];
    notifyListeners();
  }

  Future<String?> _checkAndTriggerBudgetAlert(int previousPercent) async {
    if (!_reminders.budgetAlertEnabled || _budget.monthlyBudget <= 0) {
      return null;
    }

    final currentPercent = monthlyBudgetPercent;
    if (_budget.warnOverLimit && currentPercent >= 100 && previousPercent < 100) {
      await NotificationService.instance.showBudgetAlert(
        percentUsed: currentPercent,
        exceeded: true,
      );
      return 'Heads up! You have passed 100% of your monthly budget.';
    }

    if (currentPercent >= _budget.alertThresholdPercent &&
        previousPercent < _budget.alertThresholdPercent) {
      await NotificationService.instance.showBudgetAlert(
        percentUsed: currentPercent,
        exceeded: false,
      );
      return 'Budget alert: You have used $currentPercent% of your monthly budget.';
    }

    return null;
  }

  // ---------------------------------------------------------------------------
  // SETTINGS PERSISTENCE
  // ---------------------------------------------------------------------------

  Future<void> saveBudgetSettings(BudgetSettings updated) async {
    _budget = updated;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_prefBudget, updated.monthlyBudget);
    await prefs.setInt(_prefAlertThreshold, updated.alertThresholdPercent);
    await prefs.setBool(_prefWarnOver, updated.warnOverLimit);
    await prefs.setBool(_prefShowProgress, updated.showProgressOnHome);
    notifyListeners();
  }

  Future<void> saveReminderSettings(ReminderSettings updated) async {
    _reminders = updated;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefDailyEnabled, updated.dailyReminderEnabled);
    await prefs.setInt(_prefReminderHour, updated.reminderHour);
    await prefs.setInt(_prefReminderMinute, updated.reminderMinute);
    await prefs.setBool(_prefBudgetAlertEnabled, updated.budgetAlertEnabled);

    await NotificationService.instance.scheduleDailyReminder(
      enabled: updated.dailyReminderEnabled,
      hour: updated.reminderHour,
      minute: updated.reminderMinute,
    );
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _isDarkMode = !_isDarkMode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefDarkMode, _isDarkMode);
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    if (_isDarkMode == value) return;
    _isDarkMode = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefDarkMode, _isDarkMode);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // AGGREGATIONS FOR HOME & SUMMARY
  // ---------------------------------------------------------------------------

  List<Expense> get currentMonthExpenses {
    final now = DateTime.now();
    return _expenses
        .where((e) => e.date.year == now.year && e.date.month == now.month)
        .toList();
  }

  double get currentMonthTotal =>
      currentMonthExpenses.fold(0.0, (sum, e) => sum + e.amount);

  double get monthlyBudgetRatio {
    if (_budget.monthlyBudget <= 0) return 0;
    return (currentMonthTotal / _budget.monthlyBudget).clamp(0.0, 1.0);
  }

  int get monthlyBudgetPercent {
    if (_budget.monthlyBudget <= 0) return 0;
    return ((currentMonthTotal / _budget.monthlyBudget) * 100).round();
  }

  List<Expense> expensesForPeriod(SummaryPeriod period) {
    final now = DateTime.now();
    switch (period) {
      case SummaryPeriod.week:
        final weekAgo = now.subtract(const Duration(days: 7));
        return _expenses.where((e) => !e.date.isBefore(weekAgo)).toList();
      case SummaryPeriod.month:
        return currentMonthExpenses;
      case SummaryPeriod.year:
        return _expenses.where((e) => e.date.year == now.year).toList();
    }
  }
}

enum SummaryPeriod { week, month, year }
