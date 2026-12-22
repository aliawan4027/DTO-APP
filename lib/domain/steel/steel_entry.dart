/// One saved entry of steel tonnage (meta + snapshot)
class SteelEntry {
  final String id;
  final String projectKey;
  final DateTime savedAt;
  final String savedBy;
  final int rowCount;
  final Map<String, dynamic> totalsSnapshot; // Summary totals for export

  const SteelEntry({
    required this.id,
    required this.projectKey,
    required this.savedAt,
    required this.savedBy,
    required this.rowCount,
    this.totalsSnapshot = const {},
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'projectKey': projectKey,
    'savedAt': savedAt.toIso8601String(),
    'savedBy': savedBy,
    'rowCount': rowCount,
    'totalsSnapshot': totalsSnapshot,
  };

  factory SteelEntry.fromMap(Map<String, dynamic> map) => SteelEntry(
    id: map['id'] as String,
    projectKey: map['projectKey'] as String,
    savedAt: map['savedAt'] != null
        ? DateTime.parse(map['savedAt'] as String)
        : DateTime.now(),
    savedBy: map['savedBy'] as String? ?? '',
    rowCount: map['rowCount'] as int? ?? 0,
    totalsSnapshot: Map<String, dynamic>.from(
      map['totalsSnapshot'] as Map? ?? {},
    ),
  );

  SteelEntry copyWith({
    String? id,
    String? projectKey,
    DateTime? savedAt,
    String? savedBy,
    int? rowCount,
    Map<String, dynamic>? totalsSnapshot,
  }) => SteelEntry(
    id: id ?? this.id,
    projectKey: projectKey ?? this.projectKey,
    savedAt: savedAt ?? this.savedAt,
    savedBy: savedBy ?? this.savedBy,
    rowCount: rowCount ?? this.rowCount,
    totalsSnapshot: totalsSnapshot ?? this.totalsSnapshot,
  );

  @override
  String toString() => 'SteelEntry(id: $id, rowCount: $rowCount)';
}
