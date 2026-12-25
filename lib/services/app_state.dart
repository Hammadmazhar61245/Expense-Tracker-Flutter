import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/db_helper.dart';
import '../models/app_settings.dart';
import '../models/expense.dart';
import 'auth_service.dart';
import 'notification_service.dart';

/// Central application state using Flutter's built-in `ChangeNotifier`.
/// Strictly isolates expenses, budget settings, and reminder preferences
/// per authenticated user (`AppUser.uid`).
class AppState extends ChangeNotifier {
  static const _prefSeededPrefix = 'db_seeded_v2';
  static const _prefBudget = 'budget_monthly';
  static const _prefAlertThreshold = 'budget_alert_threshold';
  static const _prefWarnOver = 'budget_warn_over';
  static const _prefShowProgress = 'budget_show_progress';
  static const _prefDailyEnabled = 'reminder_daily_enabled';
  static const _prefReminderHour = 'reminder_hour';
  static const _prefReminderMinute = 'reminder_minute';
  static const _prefBudgetAlertEnabled = 'reminder_budget_alert';
  static const _prefDarkMode = 'ui_dark_mode';

  final bool skipNotificationsForTesting;

  AppState({this.skipNotificationsForTesting = false});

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

  String _userKey(String baseKey, String uid) => '${baseKey}_$uid';

  /// Initialize theme, restore any active user session, and load ONLY that
  /// user's expenses and settings.
  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _isDarkMode = prefs.getBool(_prefDarkMode) ?? true;

    _currentUser = await AuthService.instance.getCurrentUser();
    if (_currentUser != null) {
      await _loadUserSessionData(_currentUser!, prefs: prefs);
    } else {
      _expenses = [];
      _budget = const BudgetSettings();
      _reminders = const ReminderSettings();
    }

    if (!skipNotificationsForTesting) {
      await NotificationService.instance.init();
    }

    _isInitialized = true;
    notifyListeners();
  }

  /// Loads per-user budget, reminders, and SQLite expenses for `user.uid`.
  /// Only auto-seeds sample demo expenses for the built-in `you@email.com`
  /// demo account; newly registered accounts start cleanly with zero expenses.
  Future<void> _loadUserSessionData(
    AppUser user, {
    SharedPreferences? prefs,
  }) async {
    final store = prefs ?? await SharedPreferences.getInstance();
    final uid = user.uid;

    _budget = BudgetSettings(
      monthlyBudget: store.getDouble(_userKey(_prefBudget, uid)) ?? 30000,
      alertThresholdPercent:
          store.getInt(_userKey(_prefAlertThreshold, uid)) ?? 80,
      warnOverLimit: store.getBool(_userKey(_prefWarnOver, uid)) ?? true,
      showProgressOnHome:
          store.getBool(_userKey(_prefShowProgress, uid)) ?? true,
    );

    _reminders = ReminderSettings(
      dailyReminderEnabled:
          store.getBool(_userKey(_prefDailyEnabled, uid)) ?? true,
      reminderHour: store.getInt(_userKey(_prefReminderHour, uid)) ?? 20,
      reminderMinute: store.getInt(_userKey(_prefReminderMinute, uid)) ?? 0,
      budgetAlertEnabled:
          store.getBool(_userKey(_prefBudgetAlertEnabled, uid)) ?? true,
    );

    var userExpenses = await DatabaseHelper.instance.getExpensesForUser(uid);

    // Seed sample PKR expenses automatically only once for the demo account.
    if (user.email == AuthService.demoEmail && userExpenses.isEmpty) {
      final seededKey = _userKey(_prefSeededPrefix, uid);
      final alreadySeeded = store.getBool(seededKey) ?? false;
      if (!alreadySeeded) {
        await DatabaseHelper.instance.seedSampleExpenses(userId: uid);
        await store.setBool(seededKey, true);
        userExpenses = await DatabaseHelper.instance.getExpensesForUser(uid);
      }
    }

    _expenses = userExpenses;
  }

  // ---------------------------------------------------------------------------
  // AUTH ACTIONS
  // ---------------------------------------------------------------------------

  Future<void> login({
    required String email,
    required String password,
  }) async {
    final user = await AuthService.instance.signIn(
      email: email,
      password: password,
    );
    _currentUser = user;
    await _loadUserSessionData(user);
    notifyListeners();
  }

  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final user = await AuthService.instance.signUp(
      fullName: fullName,
      email: email,
      password: password,
    );
    _currentUser = user;
    await _loadUserSessionData(user);
    notifyListeners();
  }

  Future<void> logout() async {
    await AuthService.instance.signOut();
    _currentUser = null;
    _expenses = [];
    _budget = const BudgetSettings();
    _reminders = const ReminderSettings();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // EXPENSE CRUD + BUDGET CHECKS (Scoped strictly to _currentUser.uid)
  // ---------------------------------------------------------------------------

  Future<void> refreshExpenses() async {
    final uid = _currentUser?.uid;
    if (uid == null) {
      _expenses = [];
      notifyListeners();
      return;
    }
    _expenses = await DatabaseHelper.instance.getExpensesForUser(uid);
    notifyListeners();
  }

  /// Adds an expense for the active user and returns an optional alert message
  /// if the monthly budget threshold or limit was crossed.
  Future<String?> addExpense(Expense expense) async {
    final uid = _currentUser?.uid;
    if (uid == null) return null;

    final previousPercent = monthlyBudgetPercent;
    await DatabaseHelper.instance.insertExpense(expense, userId: uid);
    _expenses = await DatabaseHelper.instance.getExpensesForUser(uid);
    notifyListeners();

    return _checkAndTriggerBudgetAlert(previousPercent);
  }

  Future<String?> updateExpense(Expense expense) async {
    final uid = _currentUser?.uid;
    if (uid == null) return null;

    final previousPercent = monthlyBudgetPercent;
    await DatabaseHelper.instance.updateExpense(expense, userId: uid);
    _expenses = await DatabaseHelper.instance.getExpensesForUser(uid);
    notifyListeners();

    return _checkAndTriggerBudgetAlert(previousPercent);
  }

  Future<void> deleteExpense(int id) async {
    final uid = _currentUser?.uid;
    if (uid == null) return;

    await DatabaseHelper.instance.deleteExpense(id, userId: uid);
    _expenses = await DatabaseHelper.instance.getExpensesForUser(uid);
    notifyListeners();
  }

  Future<void> resetSampleData() async {
    final uid = _currentUser?.uid;
    if (uid == null) return;

    await DatabaseHelper.instance.clearExpensesForUser(uid);
    await DatabaseHelper.instance.seedSampleExpenses(userId: uid);
    _expenses = await DatabaseHelper.instance.getExpensesForUser(uid);
    notifyListeners();
  }

  Future<void> clearAllExpenses() async {
    final uid = _currentUser?.uid;
    if (uid == null) return;

    await DatabaseHelper.instance.clearExpensesForUser(uid);
    _expenses = [];
    notifyListeners();
  }

  Future<String?> _checkAndTriggerBudgetAlert(int previousPercent) async {
    if (!_reminders.budgetAlertEnabled || _budget.monthlyBudget <= 0) {
      return null;
    }

    final currentPercent = monthlyBudgetPercent;
    if (_budget.warnOverLimit && currentPercent >= 100 && previousPercent < 100) {
      if (!skipNotificationsForTesting) {
        await NotificationService.instance.showBudgetAlert(
          percentUsed: currentPercent,
          exceeded: true,
        );
      }
      return 'Heads up! You have passed 100% of your monthly budget.';
    }

    if (currentPercent >= _budget.alertThresholdPercent &&
        previousPercent < _budget.alertThresholdPercent) {
      if (!skipNotificationsForTesting) {
        await NotificationService.instance.showBudgetAlert(
          percentUsed: currentPercent,
          exceeded: false,
        );
      }
      return 'Budget alert: You have used $currentPercent% of your monthly budget.';
    }

    return null;
  }

  // ---------------------------------------------------------------------------
  // PER-USER SETTINGS PERSISTENCE
  // ---------------------------------------------------------------------------

  Future<void> saveBudgetSettings(BudgetSettings updated) async {
    _budget = updated;
    final uid = _currentUser?.uid;
    if (uid != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_userKey(_prefBudget, uid), updated.monthlyBudget);
      await prefs.setInt(
        _userKey(_prefAlertThreshold, uid),
        updated.alertThresholdPercent,
      );
      await prefs.setBool(_userKey(_prefWarnOver, uid), updated.warnOverLimit);
      await prefs.setBool(
        _userKey(_prefShowProgress, uid),
        updated.showProgressOnHome,
      );
    }
    notifyListeners();
  }

  Future<void> saveReminderSettings(ReminderSettings updated) async {
    _reminders = updated;
    final uid = _currentUser?.uid;
    if (uid != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(
        _userKey(_prefDailyEnabled, uid),
        updated.dailyReminderEnabled,
      );
      await prefs.setInt(
        _userKey(_prefReminderHour, uid),
        updated.reminderHour,
      );
      await prefs.setInt(
        _userKey(_prefReminderMinute, uid),
        updated.reminderMinute,
      );
      await prefs.setBool(
        _userKey(_prefBudgetAlertEnabled, uid),
        updated.budgetAlertEnabled,
      );
    }

    if (!skipNotificationsForTesting) {
      await NotificationService.instance.scheduleDailyReminder(
        enabled: updated.dailyReminderEnabled,
        hour: updated.reminderHour,
        minute: updated.reminderMinute,
      );
    }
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
