/// A row from one of the cost type tables in the admin cost matrix.
///
/// Tonnage bands, category names and matrix factors are fixed. Admins edit
/// only the local and offshore prices. Net rate is derived from the local
/// price and the matrix factor; margin rows are percentages and have no net
/// dollar rate in the source sheet.
class CostMatrixBand {
  final double fromTons;
  final double toTons;
  final String category;
  final int tonnageBand;
  final double matrixFactor;
  final Map<String, double> localPrices;
  final Map<String, double> offshorePrices;

  const CostMatrixBand({
    required this.fromTons,
    required this.toTons,
    required this.category,
    required this.tonnageBand,
    required this.matrixFactor,
    required this.localPrices,
    required this.offshorePrices,
  });

  double localPrice(String key) => localPrices[key] ?? 0;

  double netRate(String key) {
    if (CostMatrix.percentageKeys.contains(key)) return 0;
    return (localPrice(key) * (1 + matrixFactor)).roundToDouble();
  }

  /// Effective value passed to the calculator: net rate for costs, percentage
  /// for installation and overall profit margins.
  double rate(String key) =>
      CostMatrix.percentageKeys.contains(key) ? localPrice(key) : netRate(key);

  double offshorePrice(String key) => offshorePrices[key] ?? 0;

  Map<String, dynamic> toMap() => {
    'fromTons': fromTons,
    'toTons': toTons,
    'category': category,
    'tonnageBand': tonnageBand,
    'matrixFactor': matrixFactor,
    'localPrices': localPrices,
    'offshorePrices': offshorePrices,
    // Keep calculated net rates in the document for older readers and export.
    'rates': {for (final key in CostMatrix.rateKeys) key: rate(key)},
  };

  factory CostMatrixBand.fromMap(
    Map<String, dynamic> map, {
    required CostMatrixBand fallback,
  }) {
    final oldRates =
        map['rates'] as Map? ?? map['netRates'] as Map? ?? const {};
    final rawLocalPrices = map['localPrices'] as Map?;
    final rawOffshorePrices = map['offshorePrices'] as Map?;
    final localPrices = <String, double>{};
    final offshorePrices = <String, double>{};

    for (final key in CostMatrix.rateKeys) {
      final localValue = rawLocalPrices?[key];
      if (localValue is num) {
        localPrices[key] = localValue.toDouble();
      } else if (CostMatrix.percentageKeys.contains(key)) {
        final oldRate = oldRates[key];
        localPrices[key] = oldRate is num
            ? oldRate.toDouble()
            : fallback.localPrice(key);
      } else {
        final oldNetRate = oldRates[key];
        localPrices[key] = oldNetRate is num
            ? (oldNetRate.toDouble() / (1 + fallback.matrixFactor))
                  .roundToDouble()
            : fallback.localPrice(key);
      }

      final offshoreValue = rawOffshorePrices?[key];
      offshorePrices[key] = offshoreValue is num
          ? offshoreValue.toDouble()
          : fallback.offshorePrice(key);
    }

    return CostMatrixBand(
      // These fields are deliberately read from the fixed source layout.
      fromTons: fallback.fromTons,
      toTons: fallback.toTons,
      category: fallback.category,
      tonnageBand: fallback.tonnageBand,
      matrixFactor: fallback.matrixFactor,
      localPrices: localPrices,
      offshorePrices: offshorePrices,
    );
  }
}

class CostMatrix {
  final List<CostMatrixBand> bands;

  const CostMatrix(this.bands);

  static const rateKeys = [
    'hrsRate',
    'processingCost',
    'fabricationCost',
    'indirectCost',
    'zp',
    'hdg',
    'threeCoat',
    'fireRating',
    'installationCost',
    'installationMargins',
    'overallProfitMargins',
    'offShoreHrs',
  ];

  static const rateLabels = {
    'hrsRate': 'HRS RATE',
    'processingCost': 'PROCESSING COST',
    'fabricationCost': 'FABRICATION COST',
    'indirectCost': 'INDIRECT COST',
    'zp': 'SURFACE TREATMENT (ZP)',
    'hdg': 'SURFACE TREATMENT (HDG)',
    'threeCoat': 'SURFACE TREATMENT (THREE COAT SYSTEM)',
    'fireRating': 'SURFACE TREATMENT (FIRE RATING)',
    'installationCost': 'INSTALLATION COST',
    'installationMargins': 'INSTALLATION MARGINS',
    'overallProfitMargins': 'OVERALL PROFIT MARGINS',
    'offShoreHrs': 'OFF SHORE HRS',
  };

  static const percentageKeys = {'installationMargins', 'overallProfitMargins'};

  factory CostMatrix.defaults() {
    // Exact quarter-step factors produce the source sheet's rounded display
    // values (.40, .38, .35, .33, ...), and its Net Rate values.
    const factors = [
      .400,
      .375,
      .350,
      .325,
      .300,
      .275,
      .250,
      .225,
      .200,
      .175,
      .150,
      .125,
      .100,
      .075,
      .050,
      .025,
    ];
    const from = [
      1,
      10,
      15,
      25,
      30,
      40,
      50,
      60,
      75,
      85,
      100,
      115,
      130,
      150,
      175,
      200,
    ];
    const to = [
      10,
      15,
      25,
      30,
      40,
      50,
      60,
      75,
      85,
      100,
      115,
      130,
      150,
      175,
      200,
      1000,
    ];
    const categories = [
      'V-LOW',
      'LOW',
      'LOW',
      'LOW',
      'MEDIUM',
      'MEDIUM',
      'MEDIUM',
      'LARGE',
      'LARGE',
      'LARGE',
      'SIGNIFICANT',
      'SIGNIFICANT',
      'SIGNIFICANT',
      'BUMPER',
      'BUMPER',
      'BUMPER',
    ];
    const bandNumbers = [1, 1, 2, 3, 1, 2, 3, 1, 2, 3, 1, 2, 3, 1, 2, 3];

    const basePrices = <String, double>{
      'hrsRate': 1900,
      'processingCost': 350,
      'fabricationCost': 1500,
      'indirectCost': 400,
      'zp': 750,
      'hdg': 1550,
      'threeCoat': 3600,
      'fireRating': 4000,
      'installationCost': 2200,
      'installationMargins': 15,
      'overallProfitMargins': 20,
      'offShoreHrs': 4200,
    };

    // Offshore prices are transcribed from the attached source sheet.
    const offshoreValues = <String, List<double>>{
      'hrsRate': [
        1330,
        1306,
        1283,
        1259,
        1235,
        1211,
        200,
        175,
        175,
        175,
        1093,
        1069,
        1045,
        1021,
        998,
        974,
      ],
      'processingCost': [
        245,
        241,
        236,
        232,
        228,
        223,
        200,
        175,
        175,
        175,
        201,
        197,
        193,
        188,
        184,
        179,
      ],
      'fabricationCost': [
        1050,
        1031,
        1013,
        994,
        975,
        956,
        200,
        175,
        175,
        175,
        863,
        844,
        825,
        806,
        788,
        769,
      ],
      'indirectCost': [
        280,
        275,
        270,
        265,
        260,
        255,
        200,
        175,
        175,
        175,
        230,
        225,
        220,
        215,
        210,
        205,
      ],
      'zp': [
        350,
        344,
        338,
        331,
        325,
        319,
        313,
        306,
        300,
        294,
        288,
        281,
        275,
        269,
        263,
        256,
      ],
      'hdg': [
        723,
        710,
        698,
        685,
        672,
        659,
        646,
        633,
        620,
        607,
        594,
        581,
        568,
        555,
        543,
        530,
      ],
      'threeCoat': [
        1680,
        1650,
        1620,
        1590,
        1560,
        1530,
        1500,
        1470,
        1440,
        1410,
        1380,
        1350,
        1320,
        1290,
        1260,
        1230,
      ],
      'fireRating': [
        1867,
        1833,
        1800,
        1767,
        1733,
        1700,
        1667,
        1633,
        1600,
        1567,
        1533,
        1500,
        1467,
        1433,
        1400,
        1367,
      ],
      'installationCost': [
        1027,
        1008,
        990,
        972,
        953,
        935,
        917,
        898,
        880,
        862,
        843,
        825,
        807,
        788,
        770,
        752,
      ],
      'installationMargins': [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
      'overallProfitMargins': [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
      'offShoreHrs': [
        0,
        0,
        0,
        0,
        1820,
        1785,
        1750,
        1715,
        1680,
        1645,
        1610,
        1575,
        1540,
        1505,
        1470,
        1435,
      ],
    };

    return CostMatrix([
      for (var i = 0; i < from.length; i++)
        CostMatrixBand(
          fromTons: from[i].toDouble(),
          toTons: to[i].toDouble(),
          category: categories[i],
          tonnageBand: bandNumbers[i],
          matrixFactor: factors[i],
          localPrices: {
            for (final key in rateKeys)
              key: key == 'offShoreHrs' && from[i] < 30 ? 0 : basePrices[key]!,
          },
          offshorePrices: {
            for (final key in rateKeys) key: offshoreValues[key]![i],
          },
        ),
    ]);
  }

  CostMatrixBand bandFor(double tonnage) {
    if (bands.isEmpty) return CostMatrix.defaults().bands.first;
    for (final band in bands) {
      if (tonnage >= band.fromTons && tonnage < band.toTons) return band;
    }
    return tonnage < bands.first.fromTons ? bands.first : bands.last;
  }

  Map<String, dynamic> toMap() => {
    'bands': bands.map((band) => band.toMap()).toList(),
  };

  factory CostMatrix.fromMap(Map<String, dynamic> map) {
    final raw = map['bands'];
    if (raw is! List || raw.isEmpty) return CostMatrix.defaults();
    final defaults = CostMatrix.defaults().bands;
    return CostMatrix([
      for (var i = 0; i < defaults.length; i++)
        i < raw.length
            ? CostMatrixBand.fromMap(
                Map<String, dynamic>.from(raw[i] as Map),
                fallback: defaults[i],
              )
            : defaults[i],
    ]);
  }
}
