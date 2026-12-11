class PaymentModel {
  final int? id;
  final DateTime date;
  final String paymentType; // 'Havale/EFT', 'Nakit', 'Çek'
  final String description;
  final double amount;

  PaymentModel({
    this.id,
    required this.date,
    required this.paymentType,
    required this.description,
    required this.amount,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'payment_type': paymentType,
      'description': description,
      'amount': amount,
    };
  }

  factory PaymentModel.fromMap(Map<String, dynamic> map) {
    return PaymentModel(
      id: map['id'] as int?,
      date: DateTime.parse(map['date'] as String),
      paymentType: map['payment_type'] as String,
      description: (map['description'] as String?) ?? '',
      amount: (map['amount'] as num).toDouble(),
    );
  }
}