class ProductionModel {
  final int? id;
  final DateTime date;
  final String modelCode;
  final int quantity;
  final double minutes;
  final double minutePrice;
  final double yarnKg;

  ProductionModel({
    this.id,
    required this.date,
    required this.modelCode,
    required this.quantity,
    required this.minutes,
    required this.minutePrice,
    required this.yarnKg,
  });

  double get totalAmount => quantity * minutes * minutePrice;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'model_code': modelCode,
      'quantity': quantity,
      'minutes': minutes,
      'minute_price': minutePrice,
      'yarn_kg': yarnKg,
    };
  }

  factory ProductionModel.fromMap(Map<String, dynamic> map) {
    return ProductionModel(
      id: map['id'] as int?,
      date: DateTime.parse(map['date'] as String),
      modelCode: map['model_code'] as String,
      quantity: map['quantity'] as int,
      minutes: (map['minutes'] as num).toDouble(),
      minutePrice: (map['minute_price'] as num).toDouble(),
      yarnKg: (map['yarn_kg'] as num).toDouble(),
    );
  }
}