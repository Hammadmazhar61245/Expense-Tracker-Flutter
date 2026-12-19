import 'package:material_ui/material_ui.dart';

import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'add_expense_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'spending_map_screen.dart';
import 'summary_screen.dart';

/// Main authenticated shell hosting Home, Summary, and Profile tabs
/// with the wireframe's floating pill bottom navigation bar.
class MainShell extends StatefulWidget {
  final AppState appState;

  const MainShell({super.key, required this.appState});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tabIndex = 0;

  Future<void> _openAddExpense() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddExpenseScreen(appState: widget.appState),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(appState: widget.appState),
      SummaryScreen(appState: widget.appState),
      ProfileScreen(appState: widget.appState),
    ];

    return Scaffold(
      backgroundColor: context.bg,
      extendBody: true,
      body: IndexedStack(
        index: _tabIndex,
        children: screens,
      ),
      bottomNavigationBar: FloatingBottomNav(
        currentIndex: _tabIndex,
        onTabSelected: (index) => setState(() => _tabIndex = index),
        onAddPressed: _openAddExpense,
        onMapPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => SpendingMapScreen(appState: widget.appState),
            ),
          );
        },
      ),
    );
  }
}
