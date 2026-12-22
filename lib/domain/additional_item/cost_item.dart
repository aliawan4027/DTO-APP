/// Represents a single cost item within a category (Indirect Costs, Hot Rolled Steel, etc.)
class CostItem {
  final String id;
  final String code; // e.g., "1.01", "2.05"
  final String name;
  final double rate; // System-defined rate
  final double quantity; // User input
  final bool isUserDefined; // True if user added this item
  final DateTime createdAt;
  final DateTime updatedAt;

  const CostItem({
    required this.id,
    required this.code,
    required this.name,
    required this.rate,
    required this.quantity,
    required this.isUserDefined,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Calculate cost (quantity × rate)
  double get cost => quantity * rate;

  /// Create a copy with optional field updates
  CostItem copyWith({
    String? id,
    String? code,
    String? name,
    double? rate,
    double? quantity,
    bool? isUserDefined,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CostItem(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      rate: rate ?? this.rate,
      quantity: quantity ?? this.quantity,
      isUserDefined: isUserDefined ?? this.isUserDefined,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Convert to map for Firebase
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'code': code,
      'name': name,
      'rate': rate,
      'quantity': quantity,
      'isUserDefined': isUserDefined,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// Create from map (Firebase)
  factory CostItem.fromMap(Map<String, dynamic> map) {
    return CostItem(
      id: map['id'] ?? '',
      code: map['code'] ?? '',
      name: map['name'] ?? '',
      rate: (map['rate'] ?? 0).toDouble(),
      quantity: (map['quantity'] ?? 0).toDouble(),
      isUserDefined: map['isUserDefined'] ?? false,
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'])
          : DateTime.now(),
      updatedAt: map['updatedAt'] != null
          ? DateTime.parse(map['updatedAt'])
          : DateTime.now(),
    );
  }
}
