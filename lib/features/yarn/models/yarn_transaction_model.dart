enum YarnTransactionType {
  incoming, // Gelen İplik
  returned, // İade İplik
}

class YarnTransactionModel {
  final int? id;
  final DateTime date;
  final YarnTransactionType type;
  final String color;
  final double kg;

  YarnTransactionModel({
    this.id,
    required this.date,
    required this.type,
    required this.color,
    required this.kg,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'date': date.toIso8601String(),
      'type': type == YarnTransactionType.incoming ? 'incoming' : 'returned',
      'color': color,
      'kg': kg,
    };
  }

  factory YarnTransactionModel.fromMap(Map<String, dynamic> map) {
    return YarnTransactionModel(
      id: map['id'] as int?,
      date: DateTime.parse(map['date'] as String),
      type: map['type'] == 'incoming'
          ? YarnTransactionType.incoming
          : YarnTransactionType.returned,
      color: (map['color'] as String?) ?? '',
      kg: (map['kg'] as num).toDouble(),
    );
  }

  YarnTransactionModel copyWith({
    int? id,
    DateTime? date,
    YarnTransactionType? type,
    String? color,
    double? kg,
  }) {
    return YarnTransactionModel(
      id: id ?? this.id,
      date: date ?? this.date,
      type: type ?? this.type,
      color: color ?? this.color,
      kg: kg ?? this.kg,
    );
  }
}