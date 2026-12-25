import 'package:expense_tracker/database/db_helper.dart';
import 'package:expense_tracker/models/app_settings.dart';
import 'package:expense_tracker/models/expense.dart';
import 'package:expense_tracker/services/app_state.dart';
import 'package:expense_tracker/services/auth_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Expense model', () {
    test('serializes to and from SQLite map accurately including userId', () {
      final now = DateTime(2026, 12, 17, 13, 20);
      final original = Expense(
        id: 7,
        userId: 'local-alice@example.com',
        title: 'Lunch with friends',
        amount: 1250,
        category: ExpenseCategory.food,
        date: now,
        receiptPath: '/tmp/receipt_1.jpg',
        locationName: 'Johar Town, Multan',
        latitude: 30.1575,
        longitude: 71.5249,
      );

      final restored = Expense.fromMap(original.toMap());

      expect(restored.id, 7);
      expect(restored.userId, 'local-alice@example.com');
      expect(restored.title, 'Lunch with friends');
      expect(restored.amount, 1250);
      expect(restored.category, ExpenseCategory.food);
      expect(restored.date, now);
      expect(restored.receiptPath, '/tmp/receipt_1.jpg');
      expect(restored.locationName, 'Johar Town, Multan');
      expect(restored.latitude, 30.1575);
      expect(restored.longitude, 71.5249);
      expect(restored.hasCoordinates, isTrue);
      expect(restored.formattedCoordinates, '30.1575° N, 71.5249° E');
    });

    test('formats PKR currency with comma separators', () {
      expect(formatRs(18450), 'Rs. 18,450');
      expect(formatRs(850), 'Rs. 850');
      expect(formatRs(30000), 'Rs. 30,000');
    });
  });

  group('Multi-user authentication & expense isolation', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await DatabaseHelper.instance.resetInMemoryForTesting();
    });

    test('isolates expenses and budget settings across signUp, logout, login, and restart', () async {
      final appState = AppState(skipNotificationsForTesting: true);
      await appState.initialize();
      expect(appState.isLoggedIn, isFalse);
      expect(appState.expenses, isEmpty);

      // 1. User A signs up -> starts with 0 expenses
      await appState.signUp(
        fullName: 'Alice Khan',
        email: 'alice@example.com',
        password: 'password123',
      );
      expect(appState.isLoggedIn, isTrue);
      expect(appState.currentUser?.uid, 'local-alice@example.com');
      expect(appState.expenses, isEmpty);

      // User A adds 2 expenses and sets a custom monthly budget
      await appState.addExpense(
        Expense(
          title: 'Alice Coffee',
          amount: 650,
          category: ExpenseCategory.food,
          date: DateTime(2026, 12, 20, 10, 0),
        ),
      );
      await appState.addExpense(
        Expense(
          title: 'Alice Fuel',
          amount: 4200,
          category: ExpenseCategory.travel,
          date: DateTime(2026, 12, 21, 14, 0),
        ),
      );
      await appState.saveBudgetSettings(
        const BudgetSettings(monthlyBudget: 75000),
      );
      expect(appState.expenses.length, 2);
      final aliceExpenseId = appState.expenses.first.id!;

      // 2. User A logs out -> active expenses and budget clear immediately
      await appState.logout();
      expect(appState.isLoggedIn, isFalse);
      expect(appState.expenses, isEmpty);
      expect(appState.budget.monthlyBudget, 30000);

      // 3. User B signs up -> must NOT see Alice's expenses or Alice's budget
      await appState.signUp(
        fullName: 'Bilal Ahmed',
        email: 'bilal@example.com',
        password: 'secret456',
      );
      expect(appState.currentUser?.uid, 'local-bilal@example.com');
      expect(appState.expenses, isEmpty);
      expect(appState.budget.monthlyBudget, 30000);

      // User B adds 1 expense and tries deleting Alice's expense ID
      await appState.addExpense(
        Expense(
          title: 'Bilal Groceries',
          amount: 1900,
          category: ExpenseCategory.shopping,
          date: DateTime(2026, 12, 22, 18, 0),
        ),
      );
      await appState.deleteExpense(aliceExpenseId);
      expect(appState.expenses.map((e) => e.title).toList(), ['Bilal Groceries']);

      // 4. User B logs out and User A logs back in -> Alice's 2 expenses & budget are intact
      await appState.logout();
      await appState.login(
        email: 'alice@example.com',
        password: 'password123',
      );
      expect(appState.expenses.length, 2);
      expect(
        appState.expenses.map((e) => e.title).toSet(),
        {'Alice Coffee', 'Alice Fuel'},
      );
      expect(appState.budget.monthlyBudget, 75000);

      // 5. Simulated app restart preserves Alice's exact UID and isolated expenses
      final restartedState = AppState(skipNotificationsForTesting: true);
      await restartedState.initialize();
      expect(restartedState.isLoggedIn, isTrue);
      expect(restartedState.currentUser?.uid, 'local-alice@example.com');
      expect(restartedState.expenses.length, 2);
      expect(
        restartedState.expenses.map((e) => e.title).toSet(),
        {'Alice Coffee', 'Alice Fuel'},
      );
    });

    test('rejects unregistered email login and wrong password', () async {
      final appState = AppState(skipNotificationsForTesting: true);
      await appState.initialize();

      expect(
        () => appState.login(
          email: 'nobody@example.com',
          password: 'password123',
        ),
        throwsA(isA<AuthException>()),
      );

      await appState.signUp(
        fullName: 'Sara',
        email: 'sara@example.com',
        password: 'correctPassword',
      );
      await appState.logout();

      expect(
        () => appState.login(
          email: 'sara@example.com',
          password: 'wrongPassword',
        ),
        throwsA(isA<AuthException>()),
      );
    });

    test('v1 to v2 migration assigns legacy expenses to original owner without leaking to new users', () async {
      await DatabaseHelper.instance.resetInMemoryForTesting(initialVersion: 1);
      final db = await DatabaseHelper.instance.database;

      // Simulate v1 local user and v1 unowned expense row
      await db.insert(DatabaseHelper.tableUsers, {
        'full_name': 'Original Owner',
        'email': 'owner@example.com',
        'password': 'ownerpass',
        'created_at': '2026-12-01T10:00:00.000',
      });
      await db.insert(DatabaseHelper.tableExpenses, {
        'title': 'Legacy Electricity Bill',
        'amount': 5400.0,
        'category': 'bills',
        'date': '2026-12-10T10:00:00.000',
      });

      // Run schema v1 -> v2 upgrade
      await DatabaseHelper.instance.runUpgradeToLatestForTesting();

      final appState = AppState(skipNotificationsForTesting: true);
      await appState.initialize();

      // New user signs up after upgrade -> sees 0 expenses
      await appState.signUp(
        fullName: 'New Person',
        email: 'newperson@example.com',
        password: 'newpassword',
      );
      expect(appState.expenses, isEmpty);

      // Original v1 owner logs in -> still has their legacy expense
      await appState.logout();
      await appState.login(
        email: 'owner@example.com',
        password: 'ownerpass',
      );
      expect(appState.expenses.map((e) => e.title).toList(), [
        'Legacy Electricity Bill',
      ]);
    });
  });
}
