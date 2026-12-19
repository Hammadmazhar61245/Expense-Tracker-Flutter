# Smart Expense Tracker (Flutter + Dart)

Mobile Computing Semester Project — a polished, offline-first expense tracker built with Flutter, `sqflite`, camera receipt capture, GPS location tagging, local notifications, and Firebase-ready authentication.

## Project Structure (Viva-Friendly)

```text
lib/
  main.dart                         # App entry point & Firebase-ready bootstrap
  theme/app_theme.dart              # Deep navy & mint palette + Plus Jakarta Sans
  models/
    expense.dart                    # Expense model, categories, PKR formatting
    app_settings.dart               # Budget & reminder preference models
  database/
    db_helper.dart                  # sqflite CRUD + automatic Windows FFI fallback
  services/
    auth_service.dart               # Dual-mode Auth (Local SQLite + Firebase Auth ready)
    location_service.dart           # Free GPS (geolocator) + reverse geocoding
    notification_service.dart       # Daily reminders & budget alerts
    app_state.dart                  # Central ChangeNotifier state
  widgets/
    coin_mascot.dart                # Bobbing & blinking gold coin mascot
    staggered_entrance.dart         # Slide-up + fade-in animations (reduced-motion safe)
    animated_budget_bar.dart        # Smoothly filling budget progress bar
    donut_chart.dart                # Animated category donut chart
    shaking_bell.dart               # Animated bell for notification preview
    common_widgets.dart             # AppCard, back button, floating bottom nav
  screens/
    login_screen.dart               # 1. Login
    signup_screen.dart              # 2. Create account
    home_screen.dart                # 3. Home + monthly budget + category chips
    add_expense_screen.dart         # 4. Add / Edit expense + GPS + receipt
    camera_receipt_screen.dart      # 5. Dark Scan Receipt screen with scan line
    expense_detail_screen.dart      # 6. Receipt photo, GPS location, Edit/Delete
    budget_settings_screen.dart     # 7. Monthly budget & alert threshold slider
    summary_screen.dart             # 8. Week / Month / Year donut chart & totals
    notifications_screen.dart       # 9. Daily reminder, budget alert & live preview
    profile_screen.dart             # 10. Profile, settings links & Log out
    main_shell.dart                 # Floating bottom navigation shell
```

## Viva Feature Mapping

| Mobile Computing Feature | Package | Screens |
|---|---|---|
| Offline Database | `sqflite` (+ `sqflite_common_ffi` on Windows) | Home, Add/Edit, Detail, Summary |
| Camera / Receipt Capture | `image_picker` | Add Expense, Scan Receipt, Detail |
| GPS & Reverse Geocoding | `geolocator` + `geocoding` (free, no API key) | Add Expense, Detail |
| Local Notifications | `flutter_local_notifications` + `timezone` | Budget Settings, Notifications |
| Authentication | `firebase_auth` (ready) + local fallback | Login, Sign up, Profile |

## How to Run

### Android (Emulator or Physical Phone)
```bash
flutter run
```

### Windows Desktop Preview
Enable Windows Developer Mode once (`start ms-settings:developers`) so Flutter plugins can create symlinks, then run:
```bash
flutter run -d windows
```

## Enabling Firebase Auth Later (3 Steps)

All `firebase_auth` sign-in, sign-up, error handling, and sign-out code is already written in `lib/services/auth_service.dart`. To switch from local SQLite auth to Firebase Auth:

1. Run `flutterfire configure` in this folder to generate `lib/firebase_options.dart`.
2. In `lib/main.dart`, uncomment the `firebase_core` / `firebase_options.dart` imports and `await Firebase.initializeApp(...)`.
3. In `lib/services/auth_service.dart`, change `useFirebaseAuth = false;` to `useFirebaseAuth = true;`.
