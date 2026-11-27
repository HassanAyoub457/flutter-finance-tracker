import 'package:flutter/foundation.dart';

import '../models/finance_transaction.dart';
import '../services/transaction_repository.dart';

class FinanceProvider extends ChangeNotifier {
  FinanceProvider(this._repository);

  static const String savingsCategory = 'Savings';

  final TransactionRepository _repository;
  final List<FinanceTransaction> _transactions = <FinanceTransaction>[];

  bool _isLoading = false;
  String? _errorMessage;
  DateTime _selectedMonth = _monthOf(DateTime.now());

  /// First day of the month currently shown on the home screen.
  DateTime get selectedMonth => _selectedMonth;

  void selectMonth(DateTime month) {
    final normalized = _monthOf(month);
    if (normalized == _selectedMonth) return;
    _selectedMonth = normalized;
    notifyListeners();
  }

  List<FinanceTransaction> get transactions =>
      List<FinanceTransaction>.unmodifiable(_transactions);

  /// Transactions that fall inside the selected month (newest first).
  List<FinanceTransaction> get monthTransactions => _transactions
      .where((transaction) =>
          transaction.date.year == _selectedMonth.year &&
          transaction.date.month == _selectedMonth.month)
      .toList(growable: false);

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  double get totalIncome => monthTransactions
      .where((transaction) => transaction.type == TransactionType.income)
      .fold(0, (total, transaction) => total + transaction.amount);

  double get totalExpenses => monthTransactions
      .where((transaction) => transaction.type == TransactionType.expense)
      .fold(0, (total, transaction) => total + transaction.amount);

  double get balance => totalIncome - totalExpenses;

  /// Total of the expenses categorized as "Savings" for any given month.
  double savingsForMonth(DateTime month) {
    return _transactions
        .where((transaction) =>
            transaction.type == TransactionType.expense &&
            transaction.category.toLowerCase() == savingsCategory.toLowerCase() &&
            transaction.date.year == month.year &&
            transaction.date.month == month.month)
        .fold<double>(0, (total, transaction) => total + transaction.amount);
  }

  /// Running Whish Money balance: all-time income received through Whish minus
  /// all-time expenses paid through Whish.
  double get whishBalance => _transactions
      .where((transaction) => transaction.paymentMethod == PaymentMethod.whish)
      .fold<double>(
        0,
        (total, transaction) => transaction.type == TransactionType.income
            ? total + transaction.amount
            : total - transaction.amount,
      );

  /// Expenses of the selected month grouped by category, largest first.
  Map<String, double> get monthExpensesByCategory {
    final totals = <String, double>{};
    for (final transaction in monthTransactions) {
      if (transaction.type != TransactionType.expense) continue;
      totals.update(
        transaction.category,
        (value) => value + transaction.amount,
        ifAbsent: () => transaction.amount,
      );
    }
    final entries = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return <String, double>{for (final entry in entries) entry.key: entry.value};
  }

  Future<void> loadTransactions() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final loaded = await _repository.fetchAll();
      _transactions
        ..clear()
        ..addAll(loaded)
        ..sort(_newestFirst);
    } catch (error) {
      _errorMessage = 'Could not load transactions. Please try again.';
      debugPrint('Failed to load transactions: $error');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addTransaction(FinanceTransaction transaction) async {
    _errorMessage = null;
    try {
      final id = await _repository.insert(transaction);
      _transactions
        ..add(transaction.copyWith(id: id))
        ..sort(_newestFirst);
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = 'Could not save the transaction.';
      debugPrint('Failed to insert transaction: $error');
      notifyListeners();
      return false;
    }
  }

  Future<bool> replaceAllTransactions(
    List<FinanceTransaction> transactions,
  ) async {
    _errorMessage = null;
    try {
      await _repository.replaceAll(transactions);
      final loaded = await _repository.fetchAll();
      _transactions
        ..clear()
        ..addAll(loaded)
        ..sort(_newestFirst);
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = 'Could not restore the backup.';
      debugPrint('Failed to restore backup: $error');
      notifyListeners();
      return false;
    }
  }

  Future<bool> removeTransaction(FinanceTransaction transaction) async {
    if (transaction.id == null) return false;
    _errorMessage = null;
    try {
      await _repository.delete(transaction.id!);
      _transactions.removeWhere((item) => item.id == transaction.id);
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = 'Could not delete the transaction.';
      debugPrint('Failed to delete transaction: $error');
      notifyListeners();
      return false;
    }
  }

  static DateTime _monthOf(DateTime date) => DateTime(date.year, date.month);

  static int _newestFirst(
    FinanceTransaction left,
    FinanceTransaction right,
  ) {
    final dateComparison = right.date.compareTo(left.date);
    if (dateComparison != 0) return dateComparison;
    return (right.id ?? 0).compareTo(left.id ?? 0);
  }
}
