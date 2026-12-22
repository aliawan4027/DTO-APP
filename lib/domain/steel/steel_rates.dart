/// Steel rates per project (merged over global defaults)
class SteelRates {
  final double weldAllowance;
  final double bolts;
  final double processing;
  final double fabricationHours;
  final double fabricationRate;
  final double coat1;
  final double coat2;
  final double coat3;
  final double galvShort;
  final double galvLong;
  final double indirect;
  final double loadSize;
  final double delivery;
  final double painterTransport;
  final double installation;
  final double profit;
  final double waste;
  final double weldingTest;
  final double weldingVisits;
  final double touchup;
  final double handling;
  final bool handlingPerTonne;
  final double cranage;
  final double storage;
  final double weldRate;
  final double offshoreFabrication;
  final bool manualExtraComponents;

  const SteelRates({
    this.weldAllowance = 1.15,
    this.bolts = 250,
    this.processing = 350,
    this.fabricationHours = 20,
    this.fabricationRate = 100,
    this.coat1 = 750,
    this.coat2 = 1550,
    this.coat3 = 3600,
    this.galvShort = 1550,
    this.galvLong = 2325,
    this.indirect = 450,
    this.loadSize = 8,
    this.delivery = 1500,
    this.painterTransport = 600,
    this.installation = 2000,
    this.profit = 15,
    this.waste = 5,
    this.weldingTest = 1250,
    this.weldingVisits = 2,
    this.touchup = 5,
    this.handling = 240,
    this.handlingPerTonne = false,
    this.cranage = 0,
    this.storage = 0,
    this.weldRate = 0,
    this.offshoreFabrication = 0,
    this.manualExtraComponents = false,
  });

  Map<String, dynamic> toMap() => {
    'weldAllowance': weldAllowance,
    'bolts': bolts,
    'processing': processing,
    'fabricationHours': fabricationHours,
    'fabricationRate': fabricationRate,
    'coat1': coat1,
    'coat2': coat2,
    'coat3': coat3,
    'galvShort': galvShort,
    'galvLong': galvLong,
    'indirect': indirect,
    'loadSize': loadSize,
    'delivery': delivery,
    'painterTransport': painterTransport,
    'installation': installation,
    'profit': profit,
    'waste': waste,
    'weldingTest': weldingTest,
    'weldingVisits': weldingVisits,
    'touchup': touchup,
    'handling': handling,
    'handlingPerTonne': handlingPerTonne,
    'cranage': cranage,
    'storage': storage,
    'weldRate': weldRate,
    'offshoreFabrication': offshoreFabrication,
    'manualExtraComponents': manualExtraComponents,
  };

  factory SteelRates.fromMap(Map<String, dynamic> map) => SteelRates(
    weldAllowance: (map['weldAllowance'] as num?)?.toDouble() ?? 1.15,
    bolts: (map['bolts'] as num?)?.toDouble() ?? 250,
    processing: (map['processing'] as num?)?.toDouble() ?? 350,
    fabricationHours: (map['fabricationHours'] as num?)?.toDouble() ?? 20,
    fabricationRate: (map['fabricationRate'] as num?)?.toDouble() ?? 100,
    coat1: (map['coat1'] as num?)?.toDouble() ?? 750,
    coat2: (map['coat2'] as num?)?.toDouble() ?? 1550,
    coat3: (map['coat3'] as num?)?.toDouble() ?? 3600,
    galvShort: (map['galvShort'] as num?)?.toDouble() ?? 1550,
    galvLong: (map['galvLong'] as num?)?.toDouble() ?? 2325,
    indirect: (map['indirect'] as num?)?.toDouble() ?? 450,
    loadSize: (map['loadSize'] as num?)?.toDouble() ?? 8,
    delivery: (map['delivery'] as num?)?.toDouble() ?? 1500,
    painterTransport: (map['painterTransport'] as num?)?.toDouble() ?? 600,
    installation: (map['installation'] as num?)?.toDouble() ?? 2000,
    profit: (map['profit'] as num?)?.toDouble() ?? 15,
    waste: (map['waste'] as num?)?.toDouble() ?? 5,
    weldingTest: (map['weldingTest'] as num?)?.toDouble() ?? 1250,
    weldingVisits: (map['weldingVisits'] as num?)?.toDouble() ?? 2,
    touchup: (map['touchup'] as num?)?.toDouble() ?? 5,
    handling: (map['handling'] as num?)?.toDouble() ?? 240,
    handlingPerTonne: map['handlingPerTonne'] as bool? ?? false,
    cranage: (map['cranage'] as num?)?.toDouble() ?? 0,
    storage: (map['storage'] as num?)?.toDouble() ?? 0,
    weldRate: (map['weldRate'] as num?)?.toDouble() ?? 0,
    offshoreFabrication: (map['offshoreFabrication'] as num?)?.toDouble() ?? 0,
    manualExtraComponents: map['manualExtraComponents'] as bool? ?? false,
  );

  SteelRates copyWith({
    double? weldAllowance,
    double? bolts,
    double? processing,
    double? fabricationHours,
    double? fabricationRate,
    double? coat1,
    double? coat2,
    double? coat3,
    double? galvShort,
    double? galvLong,
    double? indirect,
    double? loadSize,
    double? delivery,
    double? painterTransport,
    double? installation,
    double? profit,
    double? waste,
    double? weldingTest,
    double? weldingVisits,
    double? touchup,
    double? handling,
    bool? handlingPerTonne,
    double? cranage,
    double? storage,
    double? weldRate,
    double? offshoreFabrication,
    bool? manualExtraComponents,
  }) => SteelRates(
    weldAllowance: weldAllowance ?? this.weldAllowance,
    bolts: bolts ?? this.bolts,
    processing: processing ?? this.processing,
    fabricationHours: fabricationHours ?? this.fabricationHours,
    fabricationRate: fabricationRate ?? this.fabricationRate,
    coat1: coat1 ?? this.coat1,
    coat2: coat2 ?? this.coat2,
    coat3: coat3 ?? this.coat3,
    galvShort: galvShort ?? this.galvShort,
    galvLong: galvLong ?? this.galvLong,
    indirect: indirect ?? this.indirect,
    loadSize: loadSize ?? this.loadSize,
    delivery: delivery ?? this.delivery,
    painterTransport: painterTransport ?? this.painterTransport,
    installation: installation ?? this.installation,
    profit: profit ?? this.profit,
    waste: waste ?? this.waste,
    weldingTest: weldingTest ?? this.weldingTest,
    weldingVisits: weldingVisits ?? this.weldingVisits,
    touchup: touchup ?? this.touchup,
    handling: handling ?? this.handling,
    handlingPerTonne: handlingPerTonne ?? this.handlingPerTonne,
    cranage: cranage ?? this.cranage,
    storage: storage ?? this.storage,
    weldRate: weldRate ?? this.weldRate,
    offshoreFabrication: offshoreFabrication ?? this.offshoreFabrication,
    manualExtraComponents: manualExtraComponents ?? this.manualExtraComponents,
  );
}
