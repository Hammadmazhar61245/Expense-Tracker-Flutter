import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/expense.dart';

/// Singleton SQLite helper using `sqflite` on Android/iOS
/// and `sqflite_common_ffi` automatically on Windows/desktop.
class DatabaseHelper {
  DatabaseHelper._internal();
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static const String _dbName = 'smart_expense_tracker.db';
  static const int _dbVersion = 1;
  static const String tableExpenses = 'expenses';
  static const String tableUsers = 'local_users';

  Database? _database;
  bool _ffiInitialized = false;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    if (!_ffiInitialized &&
        (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      _ffiInitialized = true;
    }

    String dbPath;
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      final supportDir = await getApplicationSupportDirectory();
      dbPath = p.join(supportDir.path, _dbName);
    } else {
      final databasesPath = await getDatabasesPath();
      dbPath = p.join(databasesPath, _dbName);
    }

    return openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableExpenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        category TEXT NOT NULL,
        date TEXT NOT NULL,
        receipt_path TEXT,
        location_name TEXT,
        latitude REAL,
        longitude REAL
      )
    ''');

    // Local user credentials table used while Firebase Auth is disabled.
    await db.execute('''
      CREATE TABLE $tableUsers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        full_name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
  }

  // ---------------------------------------------------------------------------
  // EXPENSE CRUD
  // ---------------------------------------------------------------------------

  Future<int> insertExpense(Expense expense) async {
    final db = await database;
    return db.insert(
      tableExpenses,
      expense.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Expense>> getAllExpenses() async {
    final db = await database;
    final rows = await db.query(
      tableExpenses,
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(Expense.fromMap).toList();
  }

  Future<int> updateExpense(Expense expense) async {
    final db = await database;
    return db.update(
      tableExpenses,
      expense.toMap(),
      where: 'id = ?',
      whereArgs: [expense.id],
    );
  }

  Future<int> deleteExpense(int id) async {
    final db = await database;
    return db.delete(
      tableExpenses,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> clearAllExpenses() async {
    final db = await database;
    await db.delete(tableExpenses);
  }

  /// Seed realistic PKR expenses matching the wireframe on first launch.
  Future<void> seedSampleExpenses() async {
    final now = DateTime.now();
    final samples = [
      Expense(
        title: 'Lunch',
        amount: 850,
        category: ExpenseCategory.food,
        date: DateTime(now.year, now.month, now.day, 13, 20),
        locationName: 'Johar Town, Multan',
        latitude: 30.1575,
        longitude: 71.5249,
      ),
      Expense(
        title: 'Fuel',
        amount: 3200,
        category: ExpenseCategory.travel,
        date: now.subtract(const Duration(days: 1)),
        locationName: 'Multan Cantt',
        latitude: 30.1984,
        longitude: 71.4493,
      ),
      Expense(
        title: 'Electricity bill',
        amount: 6400,
        category: ExpenseCategory.bills,
        date: now.subtract(const Duration(days: 3)),
        locationName: 'Home',
        latitude: 30.1815,
        longitude: 71.4922,
      ),
      Expense(
        title: 'Groceries',
        amount: 2100,
        category: ExpenseCategory.shopping,
        date: now.subtract(const Duration(days: 5)),
        locationName: 'Hussain Agahi',
        latitude: 30.1968,
        longitude: 71.4753,
      ),
      Expense(
        title: 'Dinner with friends',
        amount: 5900,
        category: ExpenseCategory.food,
        date: now.subtract(const Duration(days: 2)),
        locationName: 'Gulgasht Colony',
        latitude: 30.2280,
        longitude: 71.4712,
      ),
    ];

    for (final expense in samples) {
      await insertExpense(expense);
    }
  }

  // ---------------------------------------------------------------------------
  // LOCAL AUTH HELPERS (used until Firebase Auth is enabled)
  // ---------------------------------------------------------------------------

  Future<Map<String, Object?>?> findLocalUserByEmail(String email) async {
    final db = await database;
    final rows = await db.query(
      tableUsers,
      where: 'LOWER(email) = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> createLocalUser({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final db = await database;
    return db.insert(tableUsers, {
      'full_name': fullName.trim(),
      'email': email.trim().toLowerCase(),
      'password': password,
      'created_at': DateTime.now().toIso8601String(),
    });
  }
}
