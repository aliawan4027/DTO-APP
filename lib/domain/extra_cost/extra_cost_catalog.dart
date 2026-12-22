/// Fixed extra cost schedule supplied for project calculations.
class ExtraCostCatalogItem {
  final String category;
  final int serial;
  final String name;
  final String uom;
  final double rate;

  const ExtraCostCatalogItem({
    required this.category,
    required this.serial,
    required this.name,
    required this.uom,
    required this.rate,
  });

  String get id =>
      '${ExtraCostCatalog.categories.indexOf(category) + 1}.$serial';

  static const markupMultiplier = 1.08;

  static const items = <ExtraCostCatalogItem>[
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.transport,
      serial: 1,
      name: 'As Built Servey (Per Day)',
      uom: 'Nos',
      rate: 3000,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.transport,
      serial: 2,
      name: 'Prelimineray Cost (Certification/Pre Qualification/Etc)',
      uom: 'Nos',
      rate: 3000,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.transport,
      serial: 3,
      name: 'Cost Per Ton - Distance (1-100 Km)',
      uom: 'Per (T)',
      rate: 1500,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.transport,
      serial: 4,
      name: 'Cost Per Ton - Distance (100-200 Km)',
      uom: 'Per (T)',
      rate: 1750,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.transport,
      serial: 5,
      name: 'Cost Per Ton - Distance (200-300 Km)',
      uom: 'Per (T)',
      rate: 2000,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.transport,
      serial: 6,
      name: 'Cost Per Ton - Distance (300-600 Km)',
      uom: 'Per (T)',
      rate: 2500,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.transport,
      serial: 7,
      name: 'Cost Per Ton - Distance (>600 Km) Get Quote',
      uom: 'Per (T)',
      rate: 0,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.transport,
      serial: 8,
      name: 'Transportation To/From Galvanizer (Per Load) - Upto 8T',
      uom: 'Per (T)',
      rate: 600,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.transport,
      serial: 9,
      name: 'Transportation To/From Galvanizer (Pre Assembled Load)',
      uom: 'Per (T)',
      rate: 1200,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.transport,
      serial: 10,
      name: 'Handling within the Plant Area (1 Hr Per Ton/Per Two Person)',
      uom: 'Per (T)',
      rate: 240,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.transport,
      serial: 11,
      name: 'Wide Bed Load (Per Loads)',
      uom: 'Nos',
      rate: 2000,
    ),

    ExtraCostCatalogItem(
      category: ExtraCostCatalog.thirdParty,
      serial: 1,
      name: 'Bending / Pressing',
      uom: 'Per (T)',
      rate: 1000,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.thirdParty,
      serial: 2,
      name: 'Machining',
      uom: 'Per (T)',
      rate: 2000,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.thirdParty,
      serial: 3,
      name: 'Precamberiing / Rolling',
      uom: 'Per (T)',
      rate: 2000,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.thirdParty,
      serial: 4,
      name: 'Removal of Temp Steel (Same As Installation Cost)-Simple',
      uom: 'Per (T)',
      rate: 2000,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.thirdParty,
      serial: 5,
      name: 'Removal of Temp Steel (Same As Installation Cost)-Moderate',
      uom: 'Per (T)',
      rate: 2300,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.thirdParty,
      serial: 6,
      name: 'Removal of Temp Steel (Same As Installation Cost)-Intense',
      uom: 'Per (T)',
      rate: 2600,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.thirdParty,
      serial: 7,
      name: 'Removal of Temp Steel (Same As Installation Cost)-Complexed',
      uom: 'Per (T)',
      rate: 3000,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.thirdParty,
      serial: 8,
      name: 'Frieght',
      uom: 'Each',
      rate: 400,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.thirdParty,
      serial: 9,
      name: 'Site Welds (\$140/Hour)',
      uom: 'Nos',
      rate: 140,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.thirdParty,
      serial: 10,
      name: 'Edgeform',
      uom: 'Each',
      rate: 0,
    ),

    ExtraCostCatalogItem(
      category: ExtraCostCatalog.testing,
      serial: 1,
      name: 'Welding Test (For CC2 Allow 1 Test per say 30T)',
      uom: 'Nos',
      rate: 500,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.testing,
      serial: 2,
      name: 'Welding Test - Site Welds (If Required)',
      uom: 'Per (T)',
      rate: 500,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.testing,
      serial: 3,
      name: 'Galvanising - QA Certificate (Per Batch)',
      uom: 'Nos',
      rate: 500,
    ),

    ExtraCostCatalogItem(
      category: ExtraCostCatalog.surfaceCoating,
      serial: 1,
      name: 'Galvanizing Single Dip (For members <4 x 4 Ms) (Per T)',
      uom: '',
      rate: 750,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.surfaceCoating,
      serial: 2,
      name: 'Galvanizing Double Dip (For members >4 x 4 Ms) (Per T)',
      uom: '',
      rate: 1550,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.surfaceCoating,
      serial: 3,
      name: 'Fire Rated Intumescent coating (Firetex M70) Simple',
      uom: 'M²',
      rate: 800,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.surfaceCoating,
      serial: 4,
      name: 'Fire Rated Intumescent coating (Firetex M70) Moderate',
      uom: 'M²',
      rate: 1100,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.surfaceCoating,
      serial: 5,
      name: 'Fire Rated Intumescent coating (Firetex M70) Intense',
      uom: 'M²',
      rate: 1300,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.surfaceCoating,
      serial: 6,
      name: 'Fire Rated Intumescent coating (Firetex M70) Complexed',
      uom: 'M²',
      rate: 1500,
    ),

    ExtraCostCatalogItem(
      category: ExtraCostCatalog.surfaceCoatingContinued,
      serial: 1,
      name: 'Blast Clean',
      uom: 'M2',
      rate: 25,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.surfaceCoatingContinued,
      serial: 2,
      name: 'Inorganic Zinc Prime Finsh Single Coat 75 Microns',
      uom: 'M2',
      rate: 17,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.surfaceCoatingContinued,
      serial: 3,
      name: 'Inorganic Zinc Prime Finsh 2 Coats 100 Microns',
      uom: 'M2',
      rate: 19,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.surfaceCoatingContinued,
      serial: 4,
      name: 'Inorganic Zinc Prime Finsh Single Coat 125 Microns',
      uom: 'M2',
      rate: 22,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.surfaceCoatingContinued,
      serial: 5,
      name: 'Inorganic Zinc Prime Finsh Single Coat 75 Microns',
      uom: 'T',
      rate: 750,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.surfaceCoatingContinued,
      serial: 6,
      name: 'Inorganic Zinc Prime Finsh 2 Coats 100 Microns',
      uom: 'T',
      rate: 1200,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.surfaceCoatingContinued,
      serial: 7,
      name: 'Inorganic Zinc Prime Finsh Single Coat 125 Microns',
      uom: 'T',
      rate: 500,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.surfaceCoatingContinued,
      serial: 8,
      name: 'Hot Dip Galvanise',
      uom: 'T',
      rate: 1650,
    ),
    ExtraCostCatalogItem(
      category: ExtraCostCatalog.surfaceCoatingContinued,
      serial: 9,
      name: 'Powder Coat',
      uom: 'T',
      rate: 3000,
    ),
  ];
}

class ExtraCostCatalog {
  static const transport = 'IN-DIRECT Costs-Transport';
  static const thirdParty = 'HRS - THIRD PARTY ADDITIONAL WORK';
  static const testing = 'HRS - TESTING / QA';
  static const surfaceCoating = 'HRS - SURFACE COATING';
  static const surfaceCoatingContinued = 'HRS - SURFACE COATING (continued)';

  static const categories = [
    transport,
    thirdParty,
    testing,
    surfaceCoating,
    surfaceCoatingContinued,
  ];
}
