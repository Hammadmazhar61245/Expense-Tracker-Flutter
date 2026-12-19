import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Local notifications service for daily reminders and budget threshold alerts.
///
/// Uses `flutter_local_notifications` natively on Android and safely degrades
/// on Windows desktop preview so the UI stays 100% testable everywhere.
class NotificationService {
  NotificationService._internal();
  static final NotificationService instance = NotificationService._internal();

  static const int _dailyReminderId = 1001;
  static const int _budgetAlertId = 2001;

  static const String _reminderChannelId = 'expense_daily_reminders';
  static const String _budgetChannelId = 'expense_budget_alerts';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  bool get isSupported => !kIsWeb && Platform.isAndroid;

  Future<void> init() async {
    if (_initialized || !isSupported) return;

    tz_data.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(settings: settings);

    // Request Android 13+ notification permission if needed.
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    _initialized = true;
  }

  /// Schedule (or cancel) the daily expense logging reminder at [hour]:[minute].
  Future<void> scheduleDailyReminder({
    required bool enabled,
    required int hour,
    required int minute,
  }) async {
    if (!isSupported) return;
    await init();

    if (!enabled) {
      await _plugin.cancel(id: _dailyReminderId);
      return;
    }

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _reminderChannelId,
        'Daily Expense Reminders',
        channelDescription: 'Reminds you each day to log your expenses.',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );

    await _plugin.zonedSchedule(
      id: _dailyReminderId,
      title: 'Smart Expense Tracker',
      body: 'Take a moment to log today\'s expenses and stay on budget!',
      scheduledDate: scheduled,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  /// Trigger an immediate budget alert notification when spending crosses the
  /// configured percentage or exceeds the monthly limit.
  Future<void> showBudgetAlert({
    required int percentUsed,
    required bool exceeded,
  }) async {
    if (!isSupported) return;
    await init();

    final title = exceeded ? 'Monthly Budget Exceeded!' : 'Budget Alert';
    final body = exceeded
        ? 'You have passed 100% ($percentUsed%) of your monthly budget.'
        : 'You have used $percentUsed% of your monthly budget.';

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _budgetChannelId,
        'Budget Alerts',
        channelDescription: 'Alerts when spending crosses your budget limit.',
        importance: Importance.max,
        priority: Priority.high,
      ),
    );

    await _plugin.show(
      id: _budgetAlertId,
      title: title,
      body: body,
      notificationDetails: details,
    );
  }
}
