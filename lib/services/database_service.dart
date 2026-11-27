import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../models/finance_transaction.dart';
import 'transaction_repository.dart';

class DatabaseService implements TransactionRepository {
  DatabaseService._();

  static final DatabaseService instance = DatabaseService._();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final databasePath = await getDatabasesPath();
    _database = await openDatabase(
      path.join(databasePath, 'personal_finance_tracker.db'),
      version: 2,
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE transactions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            amount REAL NOT NULL CHECK(amount > 0),
            category TEXT NOT NULL,
            type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
            date TEXT NOT NULL,
            payment_method TEXT NOT NULL DEFAULT 'cash'
          )
        ''');
      },
      onUpgrade: (database, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await database.execute(
            "ALTER TABLE transactions ADD COLUMN payment_method TEXT NOT NULL DEFAULT 'cash'",
          );
        }
      },
    );
    return _database!;
  }

  @override
  Future<List<FinanceTransaction>> fetchAll() async {
    final db = await database;
    final rows = await db.query('transactions', orderBy: 'date DESC, id DESC');
    return rows.map(FinanceTransaction.fromMap).toList(growable: false);
  }

  @override
  Future<int> insert(FinanceTransaction transaction) async {
    final db = await database;
    return db.insert(
      'transactions',
      transaction.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  @override
  Future<void> delete(int id) async {
    final db = await database;
    await db.delete('transactions', where: 'id = ?', whereArgs: <Object>[id]);
  }

  @override
  Future<void> replaceAll(List<FinanceTransaction> transactions) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('transactions');
      final batch = txn.batch();
      for (final transaction in transactions) {
        batch.insert('transactions', transaction.toMap());
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
