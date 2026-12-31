const expenseCategories = [
  'Food',
  'Transport',
  'Education',
  'Entertainment',
  'Shopping',
  'Utility',
  'Transfer',
  'Other',
];

class Expense {
  final int id;
  String title;
  double amount;
  String category;
  DateTime date;

  Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.date,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'category': category,
      'date': date.toIso8601String(),
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'] as int,
      title: map['title'] as String,
      amount: (map['amount'] as num).toDouble(),
      category: _currentCategory(map['category'] as String),
      date: DateTime.parse(map['date'] as String),
    );
  }

  /// "Bills" was renamed to "Utility" in an earlier release.
  static String _currentCategory(String saved) =>
      saved == 'Bills' ? 'Utility' : saved;
}
