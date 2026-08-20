import 'package:flutter_test/flutter_test.dart';
import 'package:personal_finance_tracker/models/finance_transaction.dart';

void main() {
  test('converts a transaction to and from a database map', () {
    final transaction = FinanceTransaction(
      id: 7,
      title: 'Freelance work',
      amount: 450,
      category: 'Work',
      type: TransactionType.income,
      date: DateTime(2026, 8, 20),
    );

    final restored = FinanceTransaction.fromMap(transaction.toMap());

    expect(restored.id, 7);
    expect(restored.title, 'Freelance work');
    expect(restored.amount, 450);
    expect(restored.category, 'Work');
    expect(restored.type, TransactionType.income);
    expect(restored.date, DateTime(2026, 8, 20));
  });
}
