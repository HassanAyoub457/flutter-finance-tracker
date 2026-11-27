import 'package:flutter/foundation.dart';

import '../models/finance_transaction.dart';
import '../services/transaction_repository.dart';

class FinanceProvider extends ChangeNotifier {
  FinanceProvider(this._repository);

  final TransactionRepository _repository;
  final List<FinanceTransaction> _transactions = <FinanceTransaction>[];

  bool _isLoading = false;
  String? _errorMessage;

  List<FinanceTransaction> get transactions =>
      List<FinanceTransaction>.unmodifiable(_transactions);

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  double get totalIncome => _transactions
      .where((transaction) => transaction.type == TransactionType.income)
      .fold(0, (total, transaction) => total + transaction.amount);

  double get totalExpenses => _transactions
      .where((transaction) => transaction.type == TransactionType.expense)
      .fold(0, (total, transaction) => total + transaction.amount);

  double get balance => totalIncome - totalExpenses;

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

  static int _newestFirst(
    FinanceTransaction left,
    FinanceTransaction right,
  ) {
    final dateComparison = right.date.compareTo(left.date);
    if (dateComparison != 0) return dateComparison;
    return (right.id ?? 0).compareTo(left.id ?? 0);
  }
}
