import '../../domain/steel/steel_section.dart';

/// Bulk import helper - Parse copied Excel data and import to database
class SteelSectionsBulkImport {
  /// Parse tab-separated data from Excel paste
  static List<SteelSection> parseFromExcelPaste(String pastedData) {
    final sections = <SteelSection>[];

    // Split by newlines
    final lines = pastedData.split('\n');

    for (final line in lines) {
      if (line.trim().isEmpty) continue;

      try {
        // Split by multiple spaces or tabs
        final parts = line.split(RegExp(r'\s{2,}|\t'));

        if (parts.length < 11) continue; // Need at least 11 columns

        // Parse: Col0=Designation, Col1=Mass, Col2=Area, Col9=Rate, Col10=MatType
        final designation = parts[0].trim();
        final mass = double.tryParse(parts[1].trim());
        final area = double.tryParse(parts[2].trim());
        final rate = parts.length > 9 ? double.tryParse(parts[9].trim()) : null;
        final matType = parts.length > 10 ? parts[10].trim() : 'BHP';

        if (designation.isEmpty || mass == null || area == null) continue;

        sections.add(
          SteelSection(
            designation: designation,
            kgPerM: mass,
            areaPerM: area,
            matType: matType.isNotEmpty ? matType : 'BHP',
            ratePerTonne: rate ?? 1836.0,
          ),
        );
      } catch (e) {
        print('⚠️  Skipping line: $line - Error: $e');
        continue;
      }
    }

    return sections;
  }

  /// Sample data for testing (first few entries)
  static const String sampleData = '''
150 UB 14   14.00   0.576   41.14   9, 10.5, 12, 13.5, 15, 16.5, 18   1700   1836   8.0%   147   1836.00   BHP
150 UB 18   18.00   0.584   32.44   9, 10.5, 12, 13.5, 15, 16.5, 18   1700   1836   8.0%   147   1836.00   BHP
180 UB 16   16.10   0.682   42.36   9, 10.5, 12, 13.5, 15, 16.5, 18   1700   1836   8.0%   147   1836.00   BHP
''';
}
