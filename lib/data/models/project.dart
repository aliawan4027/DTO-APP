enum ProjectStatus {
  open,
  rfq,
  live,
  successful,
  unsuccessful,
  postTenderRevision,
  onHold;

  String get displayName {
    switch (this) {
      case ProjectStatus.open:
        return 'Open';
      case ProjectStatus.rfq:
        return 'RFQ / Under Process';
      case ProjectStatus.live:
        return 'Live';
      case ProjectStatus.successful:
        return 'Successful';
      case ProjectStatus.unsuccessful:
        return 'Unsuccessful';
      case ProjectStatus.postTenderRevision:
        return 'Post Tender Revision';
      case ProjectStatus.onHold:
        return 'On Hold';
    }
  }

  /// Background color with 8% opacity for Project Details cards
  int get cardBackgroundColor {
    switch (this) {
      case ProjectStatus.open:
        return 0x1464748B; // #64748B at 8%
      case ProjectStatus.rfq:
        return 0x147C3AED; // #7C3AED at 8%
      case ProjectStatus.live:
        return 0x142563EB; // #2563EB at 8%
      case ProjectStatus.successful:
        return 0x1415803D; // #15803D at 8%
      case ProjectStatus.unsuccessful:
        return 0x14D97706; // #D97706 at 8%
      case ProjectStatus.postTenderRevision:
        return 0x14EA580C; // #EA580C at 8%
      case ProjectStatus.onHold:
        return 0x140F766E; // #0F766E at 8%
    }
  }

  /// Border color (solid, left border)
  int get borderColor {
    switch (this) {
      case ProjectStatus.open:
        return 0xFF64748B;
      case ProjectStatus.rfq:
        return 0xFF7C3AED;
      case ProjectStatus.live:
        return 0xFF2563EB;
      case ProjectStatus.successful:
        return 0xFF15803D;
      case ProjectStatus.unsuccessful:
        return 0xFFD97706;
      case ProjectStatus.postTenderRevision:
        return 0xFFEA580C;
      case ProjectStatus.onHold:
        return 0xFF0F766E;
    }
  }
}

enum LiveStage {
  fresh,
  initialCE,
  dwgAwaited,
  dwgReceived,
  uProcess,
  bafo,
  firmUp;

  String get displayName {
    switch (this) {
      case LiveStage.fresh:
        return 'Fresh';
      case LiveStage.initialCE:
        return 'Initial CE';
      case LiveStage.dwgAwaited:
        return 'DWG Awaited';
      case LiveStage.dwgReceived:
        return 'DWG Received';
      case LiveStage.uProcess:
        return 'U/Process';
      case LiveStage.bafo:
        return 'BAFO';
      case LiveStage.firmUp:
        return 'Firm Up';
    }
  }
}

/// RFI milestone status
enum RfiStatus {
  notStarted,
  inProgress,
  completed,
  na;

  String get displayName {
    switch (this) {
      case RfiStatus.notStarted:
        return 'Not Started';
      case RfiStatus.inProgress:
        return 'In Progress';
      case RfiStatus.completed:
        return 'Completed';
      case RfiStatus.na:
        return 'N/A';
    }
  }
}

/// RFI milestone
class RfiMilestone {
  final RfiStatus status;
  final DateTime? date;

  const RfiMilestone({required this.status, this.date});

  Map<String, dynamic> toJson() => {
    'status': status.name,
    'date': date?.toIso8601String(),
  };

  factory RfiMilestone.fromJson(Map<String, dynamic> json) => RfiMilestone(
    status: RfiStatus.values.byName(json['status'] as String? ?? 'notStarted'),
    date: json['date'] != null ? DateTime.parse(json['date'] as String) : null,
  );

  RfiMilestone copyWith({RfiStatus? status, DateTime? date}) =>
      RfiMilestone(status: status ?? this.status, date: date ?? this.date);
}

/// Six RFI milestones
class RfiData {
  final RfiMilestone rfiReceived;
  final RfiMilestone rfiInProcess;
  final RfiMilestone stage1Rev;
  final RfiMilestone stage2Rev;
  final RfiMilestone revByUnit3;
  final RfiMilestone jkToDispatch;

  const RfiData({
    required this.rfiReceived,
    required this.rfiInProcess,
    required this.stage1Rev,
    required this.stage2Rev,
    required this.revByUnit3,
    required this.jkToDispatch,
  });

  factory RfiData.empty() => const RfiData(
    rfiReceived: RfiMilestone(status: RfiStatus.notStarted),
    rfiInProcess: RfiMilestone(status: RfiStatus.notStarted),
    stage1Rev: RfiMilestone(status: RfiStatus.notStarted),
    stage2Rev: RfiMilestone(status: RfiStatus.notStarted),
    revByUnit3: RfiMilestone(status: RfiStatus.notStarted),
    jkToDispatch: RfiMilestone(status: RfiStatus.notStarted),
  );

  Map<String, dynamic> toJson() => {
    'rfiReceived': rfiReceived.toJson(),
    'rfiInProcess': rfiInProcess.toJson(),
    'stage1Rev': stage1Rev.toJson(),
    'stage2Rev': stage2Rev.toJson(),
    'revByUnit3': revByUnit3.toJson(),
    'jkToDispatch': jkToDispatch.toJson(),
  };

  factory RfiData.fromJson(Map<String, dynamic>? json) {
    if (json == null) return RfiData.empty();
    return RfiData(
      rfiReceived: RfiMilestone.fromJson(
        json['rfiReceived'] as Map<String, dynamic>? ?? {},
      ),
      rfiInProcess: RfiMilestone.fromJson(
        json['rfiInProcess'] as Map<String, dynamic>? ?? {},
      ),
      stage1Rev: RfiMilestone.fromJson(
        json['stage1Rev'] as Map<String, dynamic>? ?? {},
      ),
      stage2Rev: RfiMilestone.fromJson(
        json['stage2Rev'] as Map<String, dynamic>? ?? {},
      ),
      revByUnit3: RfiMilestone.fromJson(
        json['revByUnit3'] as Map<String, dynamic>? ?? {},
      ),
      jkToDispatch: RfiMilestone.fromJson(
        json['jkToDispatch'] as Map<String, dynamic>? ?? {},
      ),
    );
  }

  RfiData copyWith({
    RfiMilestone? rfiReceived,
    RfiMilestone? rfiInProcess,
    RfiMilestone? stage1Rev,
    RfiMilestone? stage2Rev,
    RfiMilestone? revByUnit3,
    RfiMilestone? jkToDispatch,
  }) => RfiData(
    rfiReceived: rfiReceived ?? this.rfiReceived,
    rfiInProcess: rfiInProcess ?? this.rfiInProcess,
    stage1Rev: stage1Rev ?? this.stage1Rev,
    stage2Rev: stage2Rev ?? this.stage2Rev,
    revByUnit3: revByUnit3 ?? this.revByUnit3,
    jkToDispatch: jkToDispatch ?? this.jkToDispatch,
  );
}

enum ProjectSize {
  veryLow,
  low,
  medium,
  large,
  significant,
  bumper;

  String get displayName {
    switch (this) {
      case ProjectSize.veryLow:
        return 'Very Low';
      case ProjectSize.low:
        return 'Low';
      case ProjectSize.medium:
        return 'Medium';
      case ProjectSize.large:
        return 'Large';
      case ProjectSize.significant:
        return 'Significant';
      case ProjectSize.bumper:
        return 'Bumper';
    }
  }

  int get sortOrder => index;

  /// Chip color for Project Details
  int get chipColor {
    switch (this) {
      case ProjectSize.veryLow:
        return 0xFFF5A623; // Orange
      case ProjectSize.low:
        return 0xFFFDD835; // Yellow (needs dark text)
      case ProjectSize.medium:
        return 0xFF1E5BD7; // Blue
      case ProjectSize.large:
        return 0xFFF36CAE; // Pink
      case ProjectSize.significant:
        return 0xFFE53935; // Red
      case ProjectSize.bumper:
        return 0xFF2DBE60; // Green
    }
  }

  /// Whether this size needs dark text (for contrast)
  bool get needsDarkText => this == ProjectSize.low;
}

/// Cost fields that trigger revision creation when changed
const kCostFields = [
  'localPrice',
  'osPrice',
  'hrs',
  'crs',
  'ratePerTon',
  'zp',
  'hdg',
];

class Project {
  // EXISTING FIELDS (from Create Project)
  final String id;
  final String name;
  final String source;
  final ProjectStatus status;
  final LiveStage? liveStage;
  final List<String> tenderers;
  final String category;
  final String department;
  final String estimator;
  final DateTime dueOn;
  final DateTime assignedOn;
  final String scope;
  final List<String> contacts;
  final String comments;
  final String state;
  final String address;
  final double? latitude;
  final double? longitude;
  final double distanceKm;
  final ProjectSize? size;
  final DateTime createdAt;

  // NEW OPTIONAL FIELDS (for Project Details only - Create Project doesn't collect these)
  final String? projectKey; // UUID, immutable identifier for relations
  final String? rfqCategory; // "Open" or "Live", required when status=RFQ
  final String? pwStatus; // PW Status dropdown
  final String? basedOn; // Based on field
  final String? reviewer1; // 1st Reviewer
  final String? reviewer2; // 2nd Reviewer
  final double? localPrice; // Cost field
  final double? osPrice; // Cost field
  final double? hrs; // Cost field
  final double? crs; // Cost field
  final double? ratePerTon; // Cost field
  final double? zp; // Cost field
  final double? hdg; // Cost field
  final DateTime? completedOn;
  final DateTime? submittedOn;
  final DateTime? awardDate;
  final RfiData? rfi; // Six RFI milestones
  final String? revision; // Current revision letter (A-Z)
  final String? acceptedRevision; // Which revision is accepted as current
  final int? version; // For optimistic concurrency
  final String? updatedBy; // Who last updated
  final DateTime? updatedAt; // Last update timestamp

  // Steel calculation rates (project-specific multipliers)
  final double?
  weldAllowanceMultiplier; // Default: 1.15 for Weld Connection calculation
  final double?
  massIncludingWMultiplier; // Default: 1.15 for Mass(T) including W calculation
  final double?
  processingRate; // Default: 350 (Simple complexity) for Processing Cost calculation (per tonne)
  final double?
  fabricationComplexity; // Default: 100.0 (Simple) for Feb/Cost: 100=Simple, 125=Moderate, 150=Intense, 200=Complex
  final double?
  totalHrsMultiplier; // Default: 20 for Total Hrs calculation (per tonne)
  final double?
  indirectCostRate; // Default: 450 for Indirect Cost calculation (per tonne)
  final Map<String, double>?
  additionalItemRateOverrides; // Project-wide rates for Additional Costs items
  final Map<String, double>? tenderSummaryInputs;
  final double? purlinInstallRate;
  final double? purlinFactor;
  final double?
  installationCostRate; // Default: 0 for Installation Cost (per tonne of Mass(T) 1.15)
  final String?
  installationCategory; // Default: CC2 (no margin), CC3 (15% margin on installation)

  // Building labels (for steel calculator)
  final List<String>?
  buildingLabels; // List of building labels (e.g., ["A", "B", "C"])

  const Project({
    required this.id,
    required this.name,
    required this.source,
    required this.status,
    this.liveStage,
    required this.tenderers,
    required this.category,
    required this.department,
    required this.estimator,
    required this.dueOn,
    required this.assignedOn,
    required this.scope,
    required this.contacts,
    required this.comments,
    required this.state,
    required this.address,
    this.latitude,
    this.longitude,
    required this.distanceKm,
    this.size,
    required this.createdAt,
    // New optional fields with defaults
    this.projectKey,
    this.rfqCategory,
    this.pwStatus,
    this.basedOn,
    this.reviewer1,
    this.reviewer2,
    this.localPrice,
    this.osPrice,
    this.hrs,
    this.crs,
    this.ratePerTon,
    this.zp,
    this.hdg,
    this.completedOn,
    this.submittedOn,
    this.awardDate,
    this.rfi,
    this.revision,
    this.acceptedRevision,
    this.version,
    this.updatedBy,
    this.updatedAt,
    // Steel calculation rates
    this.weldAllowanceMultiplier,
    this.massIncludingWMultiplier,
    this.processingRate,
    this.fabricationComplexity,
    this.totalHrsMultiplier,
    this.indirectCostRate,
    this.additionalItemRateOverrides,
    this.tenderSummaryInputs,
    this.purlinInstallRate,
    this.purlinFactor,
    this.installationCostRate,
    this.installationCategory,
    // Building labels
    this.buildingLabels,
  });

  /// Split the ID into baseId and revision letter
  /// Example: "PW26999-A" -> baseId="PW26999", revision="A"
  String get baseId {
    if (id.contains('-')) {
      return id.split('-').first;
    }
    return id;
  }

  /// Get revision letter from ID
  String get revisionLetter {
    if (revision != null) return revision!;
    if (id.contains('-')) {
      return id.split('-').last;
    }
    return 'A';
  }

  /// Display ID (baseId + revision)
  String get displayId => id;

  Project copyWith({
    String? id,
    String? name,
    String? source,
    ProjectStatus? status,
    LiveStage? liveStage,
    List<String>? tenderers,
    String? category,
    String? department,
    String? estimator,
    DateTime? dueOn,
    DateTime? assignedOn,
    String? scope,
    List<String>? contacts,
    String? comments,
    String? state,
    String? address,
    double? latitude,
    double? longitude,
    double? distanceKm,
    ProjectSize? size,
    DateTime? createdAt,
    // New fields
    String? projectKey,
    String? rfqCategory,
    String? pwStatus,
    String? basedOn,
    String? reviewer1,
    String? reviewer2,
    double? localPrice,
    double? osPrice,
    double? hrs,
    double? crs,
    double? ratePerTon,
    double? zp,
    double? hdg,
    DateTime? completedOn,
    DateTime? submittedOn,
    DateTime? awardDate,
    RfiData? rfi,
    String? revision,
    String? acceptedRevision,
    int? version,
    String? updatedBy,
    DateTime? updatedAt,
    bool clearLiveStage = false,
    bool clearRfqCategory = false,
    bool clearSize = false,
    // Steel rates
    double? weldAllowanceMultiplier,
    double? massIncludingWMultiplier,
    double? processingRate,
    double? fabricationComplexity,
    double? totalHrsMultiplier,
    double? indirectCostRate,
    Map<String, double>? additionalItemRateOverrides,
    Map<String, double>? tenderSummaryInputs,
    double? purlinInstallRate,
    double? purlinFactor,
    double? installationCostRate,
    String? installationCategory,
    // Building labels
    List<String>? buildingLabels,
  }) {
    return Project(
      id: id ?? this.id,
      name: name ?? this.name,
      source: source ?? this.source,
      status: status ?? this.status,
      liveStage: clearLiveStage ? null : (liveStage ?? this.liveStage),
      tenderers: tenderers ?? this.tenderers,
      category: category ?? this.category,
      department: department ?? this.department,
      estimator: estimator ?? this.estimator,
      dueOn: dueOn ?? this.dueOn,
      assignedOn: assignedOn ?? this.assignedOn,
      scope: scope ?? this.scope,
      contacts: contacts ?? this.contacts,
      comments: comments ?? this.comments,
      state: state ?? this.state,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      distanceKm: distanceKm ?? this.distanceKm,
      size: clearSize ? null : (size ?? this.size),
      createdAt: createdAt ?? this.createdAt,
      projectKey: projectKey ?? this.projectKey,
      rfqCategory: clearRfqCategory ? null : (rfqCategory ?? this.rfqCategory),
      pwStatus: pwStatus ?? this.pwStatus,
      basedOn: basedOn ?? this.basedOn,
      reviewer1: reviewer1 ?? this.reviewer1,
      reviewer2: reviewer2 ?? this.reviewer2,
      localPrice: localPrice ?? this.localPrice,
      osPrice: osPrice ?? this.osPrice,
      hrs: hrs ?? this.hrs,
      crs: crs ?? this.crs,
      ratePerTon: ratePerTon ?? this.ratePerTon,
      zp: zp ?? this.zp,
      hdg: hdg ?? this.hdg,
      completedOn: completedOn ?? this.completedOn,
      submittedOn: submittedOn ?? this.submittedOn,
      awardDate: awardDate ?? this.awardDate,
      rfi: rfi ?? this.rfi,
      revision: revision ?? this.revision,
      acceptedRevision: acceptedRevision ?? this.acceptedRevision,
      version: version ?? this.version,
      updatedBy: updatedBy ?? this.updatedBy,
      updatedAt: updatedAt ?? this.updatedAt,
      weldAllowanceMultiplier:
          weldAllowanceMultiplier ?? this.weldAllowanceMultiplier,
      massIncludingWMultiplier:
          massIncludingWMultiplier ?? this.massIncludingWMultiplier,
      processingRate: processingRate ?? this.processingRate,
      fabricationComplexity:
          fabricationComplexity ?? this.fabricationComplexity,
      totalHrsMultiplier: totalHrsMultiplier ?? this.totalHrsMultiplier,
      indirectCostRate: indirectCostRate ?? this.indirectCostRate,
      additionalItemRateOverrides:
          additionalItemRateOverrides ?? this.additionalItemRateOverrides,
      tenderSummaryInputs: tenderSummaryInputs ?? this.tenderSummaryInputs,
      purlinInstallRate: purlinInstallRate ?? this.purlinInstallRate,
      purlinFactor: purlinFactor ?? this.purlinFactor,
      installationCostRate: installationCostRate ?? this.installationCostRate,
      installationCategory: installationCategory ?? this.installationCategory,
      buildingLabels: buildingLabels ?? this.buildingLabels,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'source': source,
      'status': status.name,
      'liveStage': liveStage?.name,
      'tenderers': tenderers,
      'category': category,
      'department': department,
      'estimator': estimator,
      'dueOn': dueOn.toIso8601String(),
      'assignedOn': assignedOn.toIso8601String(),
      'scope': scope,
      'contacts': contacts,
      'comments': comments,
      'state': state,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'distanceKm': distanceKm,
      'size': size?.name,
      'createdAt': createdAt.toIso8601String(),
      // New fields
      'projectKey': projectKey,
      'rfqCategory': rfqCategory,
      'pwStatus': pwStatus,
      'basedOn': basedOn,
      'reviewer1': reviewer1,
      'reviewer2': reviewer2,
      'localPrice': localPrice,
      'osPrice': osPrice,
      'hrs': hrs,
      'crs': crs,
      'ratePerTon': ratePerTon,
      'zp': zp,
      'hdg': hdg,
      'completedOn': completedOn?.toIso8601String(),
      'submittedOn': submittedOn?.toIso8601String(),
      'awardDate': awardDate?.toIso8601String(),
      'rfi': rfi?.toJson(),
      'revision': revision,
      'acceptedRevision': acceptedRevision,
      'version': version,
      'updatedBy': updatedBy,
      'updatedAt': updatedAt?.toIso8601String(),
      // Steel rates
      'weldAllowanceMultiplier': weldAllowanceMultiplier,
      'massIncludingWMultiplier': massIncludingWMultiplier,
      'processingRate': processingRate,
      'fabricationComplexity': fabricationComplexity,
      'totalHrsMultiplier': totalHrsMultiplier,
      'indirectCostRate': indirectCostRate,
      'additionalItemRateOverrides': additionalItemRateOverrides,
      'tenderSummaryInputs': tenderSummaryInputs,
      'purlinInstallRate': purlinInstallRate,
      'purlinFactor': purlinFactor,
      'installationCostRate': installationCostRate,
      'installationCategory': installationCategory,
      // Building labels
      'buildingLabels': buildingLabels,
    };
  }

  factory Project.fromJson(Map<String, dynamic> json) {
    return Project(
      id: json['id'] as String,
      name: json['name'] as String,
      source: json['source'] as String,
      status: ProjectStatus.values.byName(json['status'] as String),
      liveStage: json['liveStage'] != null
          ? LiveStage.values.byName(json['liveStage'] as String)
          : null,
      tenderers: List<String>.from(json['tenderers'] as List),
      category: json['category'] as String,
      department: json['department'] as String,
      estimator: json['estimator'] as String,
      dueOn: DateTime.parse(json['dueOn'] as String),
      assignedOn: DateTime.parse(json['assignedOn'] as String),
      scope: json['scope'] as String,
      contacts: List<String>.from(json['contacts'] as List),
      comments: json['comments'] as String,
      state: json['state'] as String,
      address: json['address'] as String,
      latitude: json['latitude'] as double?,
      longitude: json['longitude'] as double?,
      distanceKm: (json['distanceKm'] as num).toDouble(),
      size: json['size'] != null
          ? ProjectSize.values.byName(json['size'] as String)
          : null,
      createdAt: DateTime.parse(json['createdAt'] as String),
      // New fields - backfill for old records
      projectKey: json['projectKey'] as String?,
      rfqCategory: json['rfqCategory'] as String?,
      pwStatus: json['pwStatus'] as String?,
      basedOn: json['basedOn'] as String?,
      reviewer1: json['reviewer1'] as String?,
      reviewer2: json['reviewer2'] as String?,
      localPrice: json['localPrice'] != null
          ? (json['localPrice'] as num).toDouble()
          : null,
      osPrice: json['osPrice'] != null
          ? (json['osPrice'] as num).toDouble()
          : null,
      hrs: json['hrs'] != null ? (json['hrs'] as num).toDouble() : null,
      crs: json['crs'] != null ? (json['crs'] as num).toDouble() : null,
      ratePerTon: json['ratePerTon'] != null
          ? (json['ratePerTon'] as num).toDouble()
          : null,
      zp: json['zp'] != null ? (json['zp'] as num).toDouble() : null,
      hdg: json['hdg'] != null ? (json['hdg'] as num).toDouble() : null,
      completedOn: json['completedOn'] != null
          ? DateTime.parse(json['completedOn'] as String)
          : null,
      submittedOn: json['submittedOn'] != null
          ? DateTime.parse(json['submittedOn'] as String)
          : null,
      awardDate: json['awardDate'] != null
          ? DateTime.parse(json['awardDate'] as String)
          : null,
      rfi: json['rfi'] != null
          ? RfiData.fromJson(json['rfi'] as Map<String, dynamic>)
          : null,
      revision: json['revision'] as String?,
      acceptedRevision: json['acceptedRevision'] as String?,
      version: json['version'] as int?,
      updatedBy: json['updatedBy'] as String?,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : null,
      // Steel rates - defaults for backward compatibility
      weldAllowanceMultiplier: json['weldAllowanceMultiplier'] != null
          ? (json['weldAllowanceMultiplier'] as num).toDouble()
          : 1.15,
      massIncludingWMultiplier: json['massIncludingWMultiplier'] != null
          ? (json['massIncludingWMultiplier'] as num).toDouble()
          : 1.15,
      processingRate: json['processingRate'] != null
          ? (json['processingRate'] as num).toDouble()
          : 350.0, // Default to Simple complexity
      fabricationComplexity: json['fabricationComplexity'] != null
          ? (json['fabricationComplexity'] as num).toDouble()
          : 100.0, // Default: Simple (100)
      totalHrsMultiplier: json['totalHrsMultiplier'] != null
          ? (json['totalHrsMultiplier'] as num).toDouble()
          : 20.0,
      indirectCostRate: json['indirectCostRate'] != null
          ? (json['indirectCostRate'] as num).toDouble()
          : 450.0,
      additionalItemRateOverrides: (json['additionalItemRateOverrides'] as Map?)
          ?.map(
            (key, value) => MapEntry(key.toString(), (value as num).toDouble()),
          ),
      tenderSummaryInputs: (json['tenderSummaryInputs'] as Map?)?.map(
        (key, value) => MapEntry(key.toString(), (value as num).toDouble()),
      ),
      purlinInstallRate: (json['purlinInstallRate'] as num?)?.toDouble(),
      purlinFactor: (json['purlinFactor'] as num?)?.toDouble(),
      installationCostRate: json['installationCostRate'] != null
          ? (json['installationCostRate'] as num).toDouble()
          : 0.0,
      installationCategory:
          json['installationCategory'] as String? ??
          'CC2', // Default: CC2 (no margin)
      // Building labels - defaults to A-Z if not set
      buildingLabels: json['buildingLabels'] != null
          ? List<String>.from(json['buildingLabels'] as List)
          : List.generate(26, (i) => String.fromCharCode(65 + i)), // A-Z
    );
  }
}
