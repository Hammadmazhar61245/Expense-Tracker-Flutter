import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../services/app_state.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/shaking_bell.dart';
import '../widgets/staggered_entrance.dart';

/// Screen 9: Notifications & Reminders with live preview card and shaking bell.
class NotificationsScreen extends StatefulWidget {
  final AppState appState;

  const NotificationsScreen({super.key, required this.appState});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late bool _dailyEnabled;
  late TimeOfDay _reminderTime;
  late bool _budgetAlertEnabled;

  @override
  void initState() {
    super.initState();
    final current = widget.appState.reminders;
    _dailyEnabled = current.dailyReminderEnabled;
    _reminderTime = current.reminderTime;
    _budgetAlertEnabled = current.budgetAlertEnabled;
  }

  String get _formattedTime {
    final hour12 = _reminderTime.hour % 12 == 0 ? 12 : _reminderTime.hour % 12;
    final minuteStr = _reminderTime.minute.toString().padLeft(2, '0');
    final period = _reminderTime.hour >= 12 ? 'PM' : 'AM';
    return '$hour12:$minuteStr $period';
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
    );
    if (picked != null && mounted) {
      setState(() => _reminderTime = picked);
    }
  }

  Future<void> _saveReminders() async {
    await widget.appState.saveReminderSettings(
      ReminderSettings(
        dailyReminderEnabled: _dailyEnabled,
        reminderHour: _reminderTime.hour,
        reminderMinute: _reminderTime.minute,
        budgetAlertEnabled: _budgetAlertEnabled,
      ),
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _dailyEnabled
              ? 'Daily reminder scheduled for $_formattedTime'
              : 'Reminder settings saved',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.of(context).pop();
  }

  Future<void> _sendTestNotification() async {
    final alertPct = widget.appState.budget.alertThresholdPercent;
    if (NotificationService.instance.isSupported) {
      await NotificationService.instance.showBudgetAlert(
        percentUsed: alertPct,
        exceeded: false,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Test notification sent! Check your notification tray.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Preview alert: You have used $alertPct% of your monthly budget. '
            '(Native tray notifications fire on Android.)',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final alertPercent = widget.appState.budget.alertThresholdPercent;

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
                    'Notifications',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Daily reminder toggle
              StaggeredEntrance(
                index: 0,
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
                          'Daily: log your expenses',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Switch(
                        value: _dailyEnabled,
                        onChanged: (v) => setState(() => _dailyEnabled = v),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Reminder time picker
              StaggeredEntrance(
                index: 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Reminder time',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 15,
                      ),
                      onTap: _dailyEnabled ? _pickTime : null,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formattedTime,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _dailyEnabled
                                  ? AppColors.textPrimary
                                  : AppColors.textMuted,
                            ),
                          ),
                          Icon(
                            Icons.access_time_rounded,
                            size: 19,
                            color: _dailyEnabled
                                ? AppColors.mint
                                : AppColors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Budget limit alert toggle
              StaggeredEntrance(
                index: 2,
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
                          'Budget limit alert',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Switch(
                        value: _budgetAlertEnabled,
                        onChanged: (v) =>
                            setState(() => _budgetAlertEnabled = v),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 22),

              // Live push notification preview with shaking bell
              StaggeredEntrance(
                index: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Preview',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        TextButton(
                          onPressed: _sendTestNotification,
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'Send test alert',
                            style: TextStyle(
                              color: AppColors.mint,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          ShakingBellBadge(
                            active: _dailyEnabled || _budgetAlertEnabled,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Expense Tracker',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'You have used $alertPercent% of your monthly budget.',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              StaggeredEntrance(
                index: 4,
                child: ElevatedButton(
                  onPressed: _saveReminders,
                  child: const Text('Save reminders'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
