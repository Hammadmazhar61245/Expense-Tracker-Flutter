import 'package:material_ui/material_ui.dart';

import '../services/app_state.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/staggered_entrance.dart';
import 'budget_settings_screen.dart';
import 'notifications_screen.dart';

/// Screen 10: Profile — Account info, navigation to Monthly Budget & Reminders,
/// and Log out.
class ProfileScreen extends StatelessWidget {
  final AppState appState;

  const ProfileScreen({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    final user = appState.currentUser;
    final name = user?.fullName ?? 'Your Name';
    final email = user?.email ?? 'you@email.com';

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 110),
        children: [
          Text(
            'Profile',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 24),

          // Avatar + Name + Email
          StaggeredEntrance(
            index: 0,
            child: Column(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: context.surface,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: context.accent.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Icon(
                    Icons.person_outline_rounded,
                    color: context.accent,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  name,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  email,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: context.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: context.accentSoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    AuthService.instance.isFirebaseReady
                        ? 'Firebase Auth Connected'
                        : 'Local SQLite Mode · Firebase Ready',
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

          const SizedBox(height: 24),

          // Appearance: Light / Dark theme toggle
          StaggeredEntrance(
            index: 1,
            child: AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: context.accentSoft,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      appState.isDarkMode
                          ? Icons.dark_mode_outlined
                          : Icons.light_mode_outlined,
                      color: context.accent,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Text(
                      'Dark mode',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.textPrimary,
                      ),
                    ),
                  ),
                  Switch(
                    value: appState.isDarkMode,
                    onChanged: (v) => appState.setDarkMode(v),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Menu: Monthly budget
          StaggeredEntrance(
            index: 1,
            child: _ProfileMenuCard(
              icon: Icons.account_balance_wallet_outlined,
              iconBg: AppColors.mintSoft,
              iconColor: AppColors.mint,
              title: 'Monthly budget',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BudgetSettingsScreen(appState: appState),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),

          // Menu: Reminders
          StaggeredEntrance(
            index: 2,
            child: _ProfileMenuCard(
              icon: Icons.notifications_none_rounded,
              iconBg: AppColors.catTravelBg,
              iconColor: AppColors.catTravel,
              title: 'Reminders',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => NotificationsScreen(appState: appState),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),

          // Menu: Reset sample data (handy for viva demos)
          StaggeredEntrance(
            index: 3,
            child: _ProfileMenuCard(
              icon: Icons.refresh_rounded,
              iconBg: AppColors.catFoodBg,
              iconColor: AppColors.catFood,
              title: 'Reset demo expenses',
              onTap: () async {
                await appState.resetSampleData();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Sample expenses restored.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 18),

          // Log out button card
          StaggeredEntrance(
            index: 4,
            child: AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              onTap: () async {
                await appState.logout();
              },
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.logout_rounded,
                    color: AppColors.danger,
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Log out',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.danger,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileMenuCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final VoidCallback onTap;

  const _ProfileMenuCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: context.textPrimary,
              ),
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: context.textMuted,
          ),
        ],
      ),
    );
  }
}
