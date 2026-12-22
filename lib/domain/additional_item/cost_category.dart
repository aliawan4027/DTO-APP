import 'cost_item.dart';

/// Represents a category of costs (e.g., Indirect Costs, Hot Rolled Steel Supply)
class CostCategory {
  final String id;
  final int categoryNumber; // 1, 2, 3, 4, 5
  final String
  categoryName; // "Indirect Costs", "Hot Rolled Steel Supply", etc.
  final String categoryColor; // Hex color for card header
  final List<CostItem> items;
  final double margin; // Margin percentage
  final DateTime createdAt;
  final DateTime updatedAt;

  const CostCategory({
    required this.id,
    required this.categoryNumber,
    required this.categoryName,
    required this.categoryColor,
    required this.items,
    required this.margin,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Calculate total for this category (sum of all item costs)
  double get subtotal => items.fold(0, (sum, item) => sum + item.cost);

  /// Calculate total with margin
  double get totalWithMargin => subtotal * (1 + margin / 100);

  /// Check if any item is user-defined
  bool get hasUserDefinedItems => items.any((item) => item.isUserDefined);

  /// Get system-defined items
  List<CostItem> get systemDefinedItems =>
      items.where((item) => !item.isUserDefined).toList();

  /// Get user-defined items
  List<CostItem> get userDefinedItems =>
      items.where((item) => item.isUserDefined).toList();

  /// Create a copy with optional field updates
  CostCategory copyWith({
    String? id,
    int? categoryNumber,
    String? categoryName,
    String? categoryColor,
    List<CostItem>? items,
    double? margin,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CostCategory(
      id: id ?? this.id,
      categoryNumber: categoryNumber ?? this.categoryNumber,
      categoryName: categoryName ?? this.categoryName,
      categoryColor: categoryColor ?? this.categoryColor,
      items: items ?? this.items,
      margin: margin ?? this.margin,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Convert to map for Firebase
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'categoryNumber': categoryNumber,
      'categoryName': categoryName,
      'categoryColor': categoryColor,
      'items': items.map((item) => item.toMap()).toList(),
      'margin': margin,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// Create from map (Firebase)
  factory CostCategory.fromMap(Map<String, dynamic> map) {
    final itemsList =
        (map['items'] as List?)?.map((item) {
          return CostItem.fromMap(item);
        }).toList() ??
        [];

    return CostCategory(
      id: map['id'] ?? '',
      categoryNumber: map['categoryNumber'] ?? 0,
      categoryName: map['categoryName'] ?? '',
      categoryColor: map['categoryColor'] ?? '#1e3a8a',
      items: itemsList,
      margin: (map['margin'] ?? 0).toDouble(),
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'])
          : DateTime.now(),
      updatedAt: map['updatedAt'] != null
          ? DateTime.parse(map['updatedAt'])
          : DateTime.now(),
    );
  }

  /// Get default items for this category
  static List<CostItem> getDefaultItems(int categoryNumber) {
    switch (categoryNumber) {
      case 1: // Indirect Costs
        return [
          CostItem(
            id: '1_01',
            code: '1.01',
            name: 'Transport',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '1_02',
            code: '1.02',
            name: 'As Built Survey (Per Day)',
            rate: 3000,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '1_03',
            code: '1.03',
            name: 'Preliminary Cost (Certification/Pre Qualification/Etc)',
            rate: 3000,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        ];

      case 2: // Hot Rolled Steel Supply
        return [
          CostItem(
            id: '2_01',
            code: '2.01',
            name: 'Cost Per Ton - Distance (1-100 Km)',
            rate: 1500,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '2_02',
            code: '2.02',
            name: 'Cost Per Ton - Distance (100-300 Km)',
            rate: 2000,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '2_03',
            code: '2.03',
            name: 'Cost Per Ton - Distance (300-600 Km)',
            rate: 2500,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '2_04',
            code: '2.04',
            name: 'Cost Per Ton - Distance (>600 Km)',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '2_05',
            code: '2.05',
            name: 'Transportation To/From Galvanizer (Per Load) - Upto 8T',
            rate: 600,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '2_06',
            code: '2.06',
            name: 'Transportation To/From Galvanizer (Pre Assembled Load)',
            rate: 1200,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '2_07',
            code: '2.07',
            name:
                'Handling within the Plant Area (1 Hr Per Ton/Per Two Person)',
            rate: 240,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '2_08',
            code: '2.08',
            name: 'Bending / Pressing',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '2_09',
            code: '2.09',
            name: 'Machining',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '2_10',
            code: '2.10',
            name: 'Precambering / Rolling',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '2_11',
            code: '2.11',
            name: 'Welding Test (For CC2 Allow 1 Test per say 30T)',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '2_12',
            code: '2.12',
            name: 'Welding Test - Site Welds (If Required)',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '2_13',
            code: '2.13',
            name: 'Galvanising - QA Certificate (Per Batch)',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '2_14',
            code: '2.14',
            name:
                'Double Dipping Surcharge (Manually Calculate if not done in STEP 1)',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        ];

      case 3: // Additional Scope Items
        return [
          CostItem(
            id: '3_01',
            code: '3.01',
            name: 'Chemset Anchors',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '3_02',
            code: '3.02',
            name: 'Timber Struts 90x45',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '3_03',
            code: '3.03',
            name: 'Grating A30-253MG-2B',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '3_04',
            code: '3.04',
            name: 'Grating A30-325MG-3B',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '3_05',
            code: '3.05',
            name: 'Fire-Rating',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '3_06',
            code: '3.06',
            name: 'Handrail GFABBT-2',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '3_07',
            code: '3.07',
            name: 'Turnbuckles',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '3_08',
            code: '3.08',
            name: 'HD Bolts',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '3_09',
            code: '3.09',
            name: 'Site Welds',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '3_10',
            code: '3.10',
            name: 'Freight',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '3_11',
            code: '3.11',
            name: '150mm Bollard',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '3_12',
            code: '3.12',
            name: '165mm Bollard',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '3_13',
            code: '3.13',
            name: 'Clipsets CLSET-MG-S',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '3_14',
            code: '3.14',
            name: 'Shear Studs',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '3_15',
            code: '3.15',
            name: 'Removal of Temp Steel',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '3_16',
            code: '3.16',
            name: 'Bondek',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '3_17',
            code: '3.17',
            name: 'Edgeform',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '3_18',
            code: '3.18',
            name: 'Rolling/Cambering',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '3_19',
            code: '3.19',
            name: 'Wide Load',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '3_20',
            code: '3.20',
            name: 'Transport AS per distance',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '3_21',
            code: '3.21',
            name: 'Temporary Steel',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '3_22',
            code: '3.22',
            name: 'Bearing Pads',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '3_23',
            code: '3.23',
            name: 'Handrail (Monowills)',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '3_24',
            code: '3.24',
            name: 'Shear Studs',
            rate: 18,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        ];

      case 4: // Site Installation
        return [
          CostItem(
            id: '4_01',
            code: '4.01',
            name: 'Chemset Anchors',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '4_02',
            code: '4.02',
            name: 'Timber Struts 90x45',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        ];

      case 5: // Cold Rolled Steel Supply
        return [
          CostItem(
            id: '5_01',
            code: '5.01',
            name: 'Chemset Anchors',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '5_02',
            code: '5.02',
            name: 'Timber Struts 90x45',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '5_03',
            code: '5.03',
            name: 'Galvanizing Single Dip (For members <4 x 4 Ms) (Per T)',
            rate: 750,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '5_04',
            code: '5.04',
            name: 'Galvanizing Double Dip (For members >4 x 4 Ms) (Per T)',
            rate: 1550,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          CostItem(
            id: '5_05',
            code: '5.05',
            name: 'Fire Rated Intumescent coating (Firetex M70)',
            rate: 0,
            quantity: 0,
            isUserDefined: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        ];

      default:
        return [];
    }
  }
}
