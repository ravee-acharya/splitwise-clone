enum SplitType { equal, exact, percent }

SplitType splitTypeFromString(String value) {
  switch (value) {
    case 'EXACT':
      return SplitType.exact;
    case 'PERCENT':
      return SplitType.percent;
    default:
      return SplitType.equal;
  }
}

String splitTypeToString(SplitType type) {
  switch (type) {
    case SplitType.exact:
      return 'EXACT';
    case SplitType.percent:
      return 'PERCENT';
    case SplitType.equal:
      return 'EQUAL';
  }
}

class ExpenseSplit {
  final String userId;
  final double amountOwed;

  ExpenseSplit({required this.userId, required this.amountOwed});

  factory ExpenseSplit.fromJson(Map<String, dynamic> json) => ExpenseSplit(
        userId: json['userId'] as String,
        amountOwed: (json['amountOwed'] as num).toDouble(),
      );
}

class Expense {
  final String id;
  final String groupId;
  final String description;
  final double amount;
  final String currency;
  final String category;
  final SplitType splitType;
  final String paidById;
  final DateTime date;
  final List<ExpenseSplit> splits;

  Expense({
    required this.id,
    required this.groupId,
    required this.description,
    required this.amount,
    required this.currency,
    required this.category,
    required this.splitType,
    required this.paidById,
    required this.date,
    required this.splits,
  });

  factory Expense.fromJson(Map<String, dynamic> json) => Expense(
        id: json['id'] as String,
        groupId: json['groupId'] as String,
        description: json['description'] as String,
        amount: (json['amount'] as num).toDouble(),
        currency: json['currency'] as String? ?? 'USD',
        category: json['category'] as String? ?? 'General',
        splitType: splitTypeFromString(json['splitType'] as String? ?? 'EQUAL'),
        paidById: json['paidById'] as String,
        date: DateTime.parse(json['date'] as String),
        splits: (json['splits'] as List<dynamic>? ?? [])
            .map((s) => ExpenseSplit.fromJson(s as Map<String, dynamic>))
            .toList(),
      );
}
