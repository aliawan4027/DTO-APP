/// One row of steel tonnage data - immutable model
class SteelRow {
  final String id;
  final String entryId;
  final String projectKey;
  final int orderIndex;
  final String? buildingLabel; // Building label (A, B, C, etc.)
  final Map<String, String> inputs; // Raw user text
  final Map<String, dynamic>
  calculatedSnapshot; // Calculated values for export/search
  final String drawingRev; // Copy of Rev field for indexing
  final String? memberIdLower; // Lowercase Member ID for search
  final List<String> searchTokens; // Array of lowercase tokens
  final int version;
  final DateTime updatedAt;
  final String updatedBy;

  const SteelRow({
    required this.id,
    required this.entryId,
    required this.projectKey,
    required this.orderIndex,
    this.buildingLabel,
    required this.inputs,
    this.calculatedSnapshot = const {},
    this.drawingRev = '',
    this.memberIdLower,
    this.searchTokens = const [],
    this.version = 0,
    required this.updatedAt,
    required this.updatedBy,
  });

  /// Input field names (exact keys)
  static const memberId = 'Member ID';
  static const drgNo = 'Drg No.';
  static const rev = 'Rev';
  static const remark = 'Remark';
  static const steelSection = 'Steel Section & Size';
  static const treatment = 'Type of Surface Treatment';
  static const qty = 'QTY';
  static const unitLength = 'Unit Length';
  static const unitWidth = 'Unit Width';
  static const grout = 'Grout';
  static const hdBolts = 'HD Bolts';
  static const chemset = 'Chemset';
  static const turnbuckle = 'Turnbuckle';
  static const noOfPlates = 'No. of Plates';
  static const lmWelds = 'LM Welds';
  static const hPerMem = 'h/mem';
  static const rollingCamber = 'Rolling/Camber';
  static const comments = 'Comments';
  static const summaryGroup = 'Summary Group';

  /// Calculated field names (exact order for display)
  static const calculatedFields = [
    'Mat Type',
    'λ Length',
    'Kg/m',
    'Area/m',
    'Mass (T)',
    'Surface Area',
    'Mass (T) Incl W',
    'S. Area (Inc. W)',
    'S.AREA/W/CONN',
    r'MATERIAL COST $/ton',
    'MATERIAL COST Total',
    'Bolt Cost',
    'PROCESSING Cost',
    'Man Hours',
    'Feb/Cost',
    'Rolling/Precambering Cost',
    '1 COAT',
    '2 COAT',
    '3 COAT',
    'GALV',
    'In-Direct Costs',
    'Delivery Load',
    'Delivery',
    r'Cost $',
  ];

  Map<String, dynamic> toMap() => {
    'id': id,
    'entryId': entryId,
    'projectKey': projectKey,
    'orderIndex': orderIndex,
    'buildingLabel': buildingLabel,
    'inputs': inputs,
    'calculatedSnapshot': calculatedSnapshot,
    'drawingRev': drawingRev,
    'memberIdLower': memberIdLower,
    'searchTokens': searchTokens,
    'version': version,
    'updatedAt': updatedAt.toIso8601String(),
    'updatedBy': updatedBy,
  };

  factory SteelRow.fromMap(Map<String, dynamic> map) => SteelRow(
    id: map['id'] as String,
    entryId: map['entryId'] as String,
    projectKey: map['projectKey'] as String,
    orderIndex: map['orderIndex'] as int,
    buildingLabel: map['buildingLabel'] as String?,
    inputs: Map<String, String>.from(map['inputs'] as Map? ?? {}),
    calculatedSnapshot: Map<String, dynamic>.from(
      map['calculatedSnapshot'] as Map? ?? {},
    ),
    drawingRev: map['drawingRev'] as String? ?? '',
    memberIdLower: map['memberIdLower'] as String?,
    searchTokens: List<String>.from(map['searchTokens'] as List? ?? []),
    version: map['version'] as int? ?? 0,
    updatedAt: map['updatedAt'] != null
        ? DateTime.parse(map['updatedAt'] as String)
        : DateTime.now(),
    updatedBy: map['updatedBy'] as String? ?? '',
  );

  SteelRow copyWith({
    String? id,
    String? entryId,
    String? projectKey,
    int? orderIndex,
    String? buildingLabel,
    Map<String, String>? inputs,
    Map<String, dynamic>? calculatedSnapshot,
    String? drawingRev,
    String? memberIdLower,
    List<String>? searchTokens,
    int? version,
    DateTime? updatedAt,
    String? updatedBy,
  }) => SteelRow(
    id: id ?? this.id,
    entryId: entryId ?? this.entryId,
    projectKey: projectKey ?? this.projectKey,
    orderIndex: orderIndex ?? this.orderIndex,
    buildingLabel: buildingLabel ?? this.buildingLabel,
    inputs: inputs ?? this.inputs,
    calculatedSnapshot: calculatedSnapshot ?? this.calculatedSnapshot,
    drawingRev: drawingRev ?? this.drawingRev,
    memberIdLower: memberIdLower ?? this.memberIdLower,
    searchTokens: searchTokens ?? this.searchTokens,
    version: version ?? this.version,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
  );

  @override
  String toString() => 'SteelRow(id: $id, orderIndex: $orderIndex)';
}
