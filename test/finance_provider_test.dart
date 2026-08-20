import 'package:flutter_test/flutter_test.dart';
import 'package:personal_finance_tracker/models/finance_transaction.dart';
import 'package:personal_finance_tracker/providers/finance_provider.dart';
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
    provider = FinanceProvider(repository);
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
  Future<int> insert(FinanceTransaction transaction) async {
    final id = _nextId++;
    _transactions.add(transaction.copyWith(id: id));
    return id;
  }
}
