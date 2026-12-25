import 'package:material_ui/material_ui.dart';
// Uncomment the two imports below after running `flutterfire configure`:
// import 'package:firebase_core/firebase_core.dart';
// import 'firebase_options.dart';

import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'services/app_state.dart';
import 'theme/app_theme.dart';
import 'widgets/coin_mascot.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // When you are ready to enable Firebase Auth:
  // 1. Run `flutterfire configure` in this project folder.
  // 2. Uncomment the Firebase.initializeApp call below.
  // 3. Set `AuthService.useFirebaseAuth = true` in lib/services/auth_service.dart.
  //
  // await Firebase.initializeApp(
  //   options: DefaultFirebaseOptions.currentPlatform,
  // );

  final appState = AppState();
  await appState.initialize();

  runApp(SmartExpenseTrackerApp(appState: appState));
}

class SmartExpenseTrackerApp extends StatelessWidget {
  final AppState appState;

  const SmartExpenseTrackerApp({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        return MaterialApp(
          title: 'Smart Expense Tracker',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: appState.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          home: !appState.isInitialized
              ? const Scaffold(
                  backgroundColor: AppColors.navyDark,
                  body: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CoinMascot(size: 64),
                        SizedBox(height: 16),
                        CircularProgressIndicator(color: AppColors.mint),
                      ],
                    ),
                  ),
                )
              : (appState.isLoggedIn
                  ? MainShell(
                      key: ValueKey(appState.currentUser?.uid),
                      appState: appState,
                    )
                  : LoginScreen(appState: appState)),
        );
      },
    );
  }
}
