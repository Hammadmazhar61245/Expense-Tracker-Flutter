import 'dart:io';

import 'package:flutter/foundation.dart';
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
  static const int _dbVersion = 2;
  static const String tableExpenses = 'expenses';
  static const String tableUsers = 'local_users';

  Database? _database;
  bool _ffiInitialized = false;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  void _ensureDesktopFfi() {
    if (!_ffiInitialized &&
        (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      _ffiInitialized = true;
    }
  }

  Future<Database> _initDatabase() async {
    _ensureDesktopFfi();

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
      onUpgrade: _onUpgrade,
    );
  }

  /// Opens a clean in-memory SQLite database for automated unit/widget tests.
  @visibleForTesting
  Future<void> resetInMemoryForTesting({int initialVersion = _dbVersion}) async {
    _ensureDesktopFfi();
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
    _database = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: initialVersion,
        onCreate: initialVersion == 1 ? _onCreateV1ForTesting : _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  Future<void> _onCreateV1ForTesting(Database db, int version) async {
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

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableExpenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL DEFAULT '',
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
    await db.execute(
      'CREATE INDEX idx_expenses_user_id ON $tableExpenses(user_id)',
    );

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

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      final columns = await db.rawQuery('PRAGMA table_info($tableExpenses)');
      final hasUserId = columns.any((col) => col['name'] == 'user_id');
      if (!hasUserId) {
        await db.execute(
          "ALTER TABLE $tableExpenses ADD COLUMN user_id TEXT NOT NULL DEFAULT ''",
        );
      }
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_expenses_user_id ON $tableExpenses(user_id)',
      );

      // Assign pre-existing v1 rows strictly to the original first local account
      // (or the built-in demo account if none existed) so newly signed-up users
      // never see someone else's legacy expenses.
      final firstUsers = await db.query(
        tableUsers,
        columns: ['email'],
        orderBy: 'id ASC',
        limit: 1,
      );
      String ownerUid = 'local-you@email.com';
      if (firstUsers.isNotEmpty) {
        final rawEmail = (firstUsers.first['email'] as String?)?.trim().toLowerCase() ?? '';
        if (rawEmail.isNotEmpty) {
          ownerUid = 'local-$rawEmail';
        }
      }
      await db.update(
        tableExpenses,
        {'user_id': ownerUid},
        where: "user_id = '' OR user_id IS NULL",
      );
    }
  }

  /// Simulates upgrading an already-populated v1 database to v2 in tests.
  @visibleForTesting
  Future<void> runUpgradeToLatestForTesting() async {
    final db = await database;
    await _onUpgrade(db, 1, _dbVersion);
  }

  // ---------------------------------------------------------------------------
  // PER-USER EXPENSE CRUD
  // ---------------------------------------------------------------------------

  Future<int> insertExpense(
    Expense expense, {
    required String userId,
  }) async {
    final cleanUid = userId.trim();
    if (cleanUid.isEmpty) {
      throw ArgumentError('Cannot insert expense without a valid userId');
    }
    final db = await database;
    final data = {
      ...expense.toMap(),
      'user_id': cleanUid,
    };
    return db.insert(
      tableExpenses,
      data,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Expense>> getExpensesForUser(String userId) async {
    final cleanUid = userId.trim();
    if (cleanUid.isEmpty) return [];
    final db = await database;
    final rows = await db.query(
      tableExpenses,
      where: 'user_id = ?',
      whereArgs: [cleanUid],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(Expense.fromMap).toList();
  }

  Future<int> updateExpense(
    Expense expense, {
    required String userId,
  }) async {
    final cleanUid = userId.trim();
    if (cleanUid.isEmpty || expense.id == null) return 0;
    final db = await database;
    final data = {
      ...expense.toMap(),
      'user_id': cleanUid,
    };
    return db.update(
      tableExpenses,
      data,
      where: 'id = ? AND user_id = ?',
      whereArgs: [expense.id, cleanUid],
    );
  }

  Future<int> deleteExpense(
    int id, {
    required String userId,
  }) async {
    final cleanUid = userId.trim();
    if (cleanUid.isEmpty) return 0;
    final db = await database;
    return db.delete(
      tableExpenses,
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, cleanUid],
    );
  }

  Future<void> clearExpensesForUser(String userId) async {
    final cleanUid = userId.trim();
    if (cleanUid.isEmpty) return;
    final db = await database;
    await db.delete(
      tableExpenses,
      where: 'user_id = ?',
      whereArgs: [cleanUid],
    );
  }

  /// Seed realistic PKR sample expenses strictly for the given `userId`.
  Future<void> seedSampleExpenses({required String userId}) async {
    final cleanUid = userId.trim();
    if (cleanUid.isEmpty) return;

    final now = DateTime.now();
    final samples = [
      Expense(
        userId: cleanUid,
        title: 'Lunch',
        amount: 850,
        category: ExpenseCategory.food,
        date: DateTime(now.year, now.month, now.day, 13, 20),
        locationName: 'Johar Town, Multan',
        latitude: 30.1575,
        longitude: 71.5249,
      ),
      Expense(
        userId: cleanUid,
        title: 'Fuel',
        amount: 3200,
        category: ExpenseCategory.travel,
        date: now.subtract(const Duration(days: 1)),
        locationName: 'Multan Cantt',
        latitude: 30.1984,
        longitude: 71.4493,
      ),
      Expense(
        userId: cleanUid,
        title: 'Electricity bill',
        amount: 6400,
        category: ExpenseCategory.bills,
        date: now.subtract(const Duration(days: 3)),
        locationName: 'Home',
        latitude: 30.1815,
        longitude: 71.4922,
      ),
      Expense(
        userId: cleanUid,
        title: 'Groceries',
        amount: 2100,
        category: ExpenseCategory.shopping,
        date: now.subtract(const Duration(days: 5)),
        locationName: 'Hussain Agahi',
        latitude: 30.1968,
        longitude: 71.4753,
      ),
      Expense(
        userId: cleanUid,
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
      await insertExpense(expense, userId: cleanUid);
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
