import '../models/finance_transaction.dart';

abstract interface class TransactionRepository {
  Future<List<FinanceTransaction>> fetchAll();

  Future<int> insert(FinanceTransaction transaction);

  Future<void> delete(int id);
}
