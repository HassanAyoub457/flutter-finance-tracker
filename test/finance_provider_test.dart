import 'package:flutter_test/flutter_test.dart';
import 'package:personal_finance_tracker/models/finance_transaction.dart';
import 'package:personal_finance_tracker/providers/finance_provider.dart';
import 'package:personal_finance_tracker/services/backup_service.dart';
import 'package:personal_finance_tracker/services/transaction_repository.dart';

void main() {
  late MemoryTransactionRepository repository;
  late FinanceProvider provider;

  setUp(() {
    repository = MemoryTransactionRepository(<FinanceTransaction>[
      FinanceTransaction(
        id: 1,
        title: 'Salary',
        amount: 1200,
        category: 'Work',
        type: TransactionType.income,
        date: DateTime(2026, 8, 1),
      ),
      FinanceTransaction(
        id: 2,
        title: 'Groceries',
        amount: 125,
        category: 'Food',
        type: TransactionType.expense,
        date: DateTime(2026, 8, 2),
      ),
    ]);
    provider = FinanceProvider(repository)..selectMonth(DateTime(2026, 8));
  });

  test('loads transactions and calculates the summary', () async {
    await provider.loadTransactions();

    expect(provider.transactions, hasLength(2));
    expect(provider.transactions.first.title, 'Groceries');
    expect(provider.totalIncome, 1200);
    expect(provider.totalExpenses, 125);
    expect(provider.balance, 1075);
  });

  test('adds and removes a transaction', () async {
    await provider.loadTransactions();
    final rent = FinanceTransaction(
      title: 'Rent',
      amount: 500,
      category: 'Housing',
      type: TransactionType.expense,
      date: DateTime(2026, 8, 3),
    );

    expect(await provider.addTransaction(rent), isTrue);
    final savedRent = provider.transactions.first;
    expect(savedRent.id, isNotNull);
    expect(provider.totalExpenses, 625);

    expect(await provider.removeTransaction(savedRent), isTrue);
    expect(provider.transactions, hasLength(2));
    expect(provider.totalExpenses, 125);
  });

  test('backup round-trips and replaces all transactions', () async {
    await provider.loadTransactions();
    final json = BackupService.encode(provider.transactions);
    final restored = BackupService.decode(json);
    expect(restored, hasLength(2));
    expect(restored.map((t) => t.title), containsAll(<String>['Salary', 'Groceries']));

    await provider.removeTransaction(provider.transactions.first);
    expect(provider.transactions, hasLength(1));

    expect(await provider.replaceAllTransactions(restored), isTrue);
    expect(provider.transactions, hasLength(2));
    expect(provider.balance, 1075);
  });

  test('rejects files that are not backups', () {
    expect(() => BackupService.decode('not json'), throwsFormatException);
    expect(() => BackupService.decode('{"foo": 1}'), throwsFormatException);
  });
}

class MemoryTransactionRepository implements TransactionRepository {
  MemoryTransactionRepository(List<FinanceTransaction> seed)
      : _transactions = List<FinanceTransaction>.of(seed);

  final List<FinanceTransaction> _transactions;
  int _nextId = 100;

  @override
  Future<void> delete(int id) async {
    _transactions.removeWhere((transaction) => transaction.id == id);
  }

  @override
  Future<List<FinanceTransaction>> fetchAll() async =>
      List<FinanceTransaction>.of(_transactions);

  @override
  Future<void> replaceAll(List<FinanceTransaction> transactions) async {
    _transactions
      ..clear()
      ..addAll(transactions.map((transaction) => transaction.copyWith(id: _nextId++)));
  }

  @override
  Future<int> insert(FinanceTransaction transaction) async {
    final id = _nextId++;
    _transactions.add(transaction.copyWith(id: id));
    return id;
  }
}
