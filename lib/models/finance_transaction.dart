enum TransactionType { income, expense }

class FinanceTransaction {
  const FinanceTransaction({
    this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.type,
    required this.date,
  });

  final int? id;
  final String title;
  final double amount;
  final String category;
  final TransactionType type;
  final DateTime date;

  bool get isIncome => type == TransactionType.income;

  FinanceTransaction copyWith({
    int? id,
    String? title,
    double? amount,
    String? category,
    TransactionType? type,
    DateTime? date,
  }) {
    return FinanceTransaction(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      type: type ?? this.type,
      date: date ?? this.date,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'title': title,
      'amount': amount,
      'category': category,
      'type': type.name,
      'date': date.toIso8601String(),
    };
  }

  factory FinanceTransaction.fromMap(Map<String, Object?> map) {
    final typeName = map['type'] as String;
    return FinanceTransaction(
      id: map['id'] as int?,
      title: map['title'] as String,
      amount: (map['amount'] as num).toDouble(),
      category: map['category'] as String,
      type: TransactionType.values.byName(typeName),
      date: DateTime.parse(map['date'] as String),
    );
  }
}
