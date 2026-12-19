import 'package:material_ui/material_ui.dart';

/// Monthly budget preferences stored locally in SharedPreferences.
class BudgetSettings {
  final double monthlyBudget;
  final int alertThresholdPercent;
  final bool warnOverLimit;
  final bool showProgressOnHome;

  const BudgetSettings({
    this.monthlyBudget = 30000,
    this.alertThresholdPercent = 80,
    this.warnOverLimit = true,
    this.showProgressOnHome = true,
  });

  BudgetSettings copyWith({
    double? monthlyBudget,
    int? alertThresholdPercent,
    bool? warnOverLimit,
    bool? showProgressOnHome,
  }) {
    return BudgetSettings(
      monthlyBudget: monthlyBudget ?? this.monthlyBudget,
      alertThresholdPercent:
          alertThresholdPercent ?? this.alertThresholdPercent,
      warnOverLimit: warnOverLimit ?? this.warnOverLimit,
      showProgressOnHome: showProgressOnHome ?? this.showProgressOnHome,
    );
  }
}

/// Notification & reminder preferences stored locally in SharedPreferences.
class ReminderSettings {
  final bool dailyReminderEnabled;
  final int reminderHour;
  final int reminderMinute;
  final bool budgetAlertEnabled;

  const ReminderSettings({
    this.dailyReminderEnabled = true,
    this.reminderHour = 20, // 8:00 PM
    this.reminderMinute = 0,
    this.budgetAlertEnabled = true,
  });

  TimeOfDay get reminderTime =>
      TimeOfDay(hour: reminderHour, minute: reminderMinute);

  String get formattedTime {
    final hour12 = reminderHour % 12 == 0 ? 12 : reminderHour % 12;
    final minuteStr = reminderMinute.toString().padLeft(2, '0');
    final period = reminderHour >= 12 ? 'PM' : 'AM';
    return '$hour12:$minuteStr $period';
  }

  ReminderSettings copyWith({
    bool? dailyReminderEnabled,
    int? reminderHour,
    int? reminderMinute,
    bool? budgetAlertEnabled,
  }) {
    return ReminderSettings(
      dailyReminderEnabled: dailyReminderEnabled ?? this.dailyReminderEnabled,
      reminderHour: reminderHour ?? this.reminderHour,
      reminderMinute: reminderMinute ?? this.reminderMinute,
      budgetAlertEnabled: budgetAlertEnabled ?? this.budgetAlertEnabled,
    );
  }
}
