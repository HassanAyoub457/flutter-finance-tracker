enum TransactionType { income, expense }

/// How the money was paid or received.
enum PaymentMethod {
  cash('Cash'),
  whish('Whish');

  const PaymentMethod(this.label);

  final String label;
}

class FinanceTransaction {
  const FinanceTransaction({
    this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.type,
    required this.date,
    this.paymentMethod = PaymentMethod.cash,
  });

  final int? id;
  final String title;
  final double amount;
  final String category;
  final TransactionType type;
  final DateTime date;
  final PaymentMethod paymentMethod;

  bool get isIncome => type == TransactionType.income;

  FinanceTransaction copyWith({
    int? id,
    String? title,
    double? amount,
    String? category,
    TransactionType? type,
    DateTime? date,
    PaymentMethod? paymentMethod,
  }) {
    return FinanceTransaction(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      type: type ?? this.type,
      date: date ?? this.date,
      paymentMethod: paymentMethod ?? this.paymentMethod,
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
      'payment_method': paymentMethod.name,
    };
  }

  factory FinanceTransaction.fromMap(Map<String, Object?> map) {
    final typeName = map['type'] as String;
    final methodName = map['payment_method'] as String?;
    return FinanceTransaction(
      id: map['id'] as int?,
      title: map['title'] as String,
      amount: (map['amount'] as num).toDouble(),
      category: map['category'] as String,
      type: TransactionType.values.byName(typeName),
      date: DateTime.parse(map['date'] as String),
      paymentMethod: methodName == null
          ? PaymentMethod.cash
          : PaymentMethod.values.byName(methodName),
    );
  }
}
