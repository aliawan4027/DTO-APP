import 'package:flutter_test/flutter_test.dart';
import 'package:pw_tender_application/domain/steel/calculated_row.dart';
import 'package:pw_tender_application/domain/steel/steel_calculator.dart';
import 'package:pw_tender_application/domain/steel/steel_rates.dart';
import 'package:pw_tender_application/domain/steel/steel_row.dart';
import 'package:pw_tender_application/domain/steel/steel_section.dart';

void main() {
  group('SteelCalculator Tests', () {
    late SteelSection section360UB51;
    late SteelRates testRates;

    setUp(() {
      // Test fixture: 360 UB 51 (50.7 kg/m, 1.36 area, BHP, 1836 $/t)
      section360UB51 = const SteelSection(
        designation: '360 UB 51',
        kgPerM: 50.7,
        areaPerM: 1.36,
        matType: 'BHP',
        ratePerTonne: 1836,
      );

      // Test rates
      testRates = const SteelRates(
        weldAllowance: 1.15,
        bolts: 250,
        processing: 350,
        fabricationHours: 20,
        fabricationRate: 100,
        coat1: 750,
        coat2: 1550,
        coat3: 3600,
        galvShort: 1550,
        galvLong: 2325,
        indirect: 300,
        loadSize: 8,
        delivery: 2500,
        painterTransport: 600,
        installation: 2000,
        profit: 15,
        waste: 5,
        weldingTest: 1250,
        weldingVisits: 2,
        touchup: 5,
        handling: 240,
        handlingPerTonne: false,
        cranage: 0,
        storage: 0,
        weldRate: 0,
        offshoreFabrication: 0,
        manualExtraComponents: false,
      );
    });

    test('Fixture test: Section 360 UB 51, qty 2, length 14.280, treatment 1', () {
      final inputs = <String, String>{
        SteelRow.memberId: 'SC1',
        SteelRow.drgNo: 'S03.1',
        SteelRow.rev: 'B',
        SteelRow.qty: '2',
        SteelRow.unitLength: '14.280',
        SteelRow.treatment: '1', // 1 coat
        SteelRow.hPerMem: '', // Use default formula
        SteelRow.lmWelds: '',
        SteelRow.rollingCamber: '',
      };

      final result = SteelCalculator.calculate(
        inputs: inputs,
        section: section360UB51,
        rates: testRates,
      );

      // Expected values from spec
      expect(result.sLength, closeTo(28.560, 0.001));
      expect(result.mass, closeTo(1.448, 0.001));
      expect(result.massIncW, closeTo(1.665, 0.001));
      expect(result.surfaceArea, closeTo(38.842, 0.001));
      expect(result.surfaceAreaIncW, closeTo(44.668, 0.001));
      expect(result.lm, closeTo(28.560, 0.001));
      expect(result.materialCostTotal, closeTo(3057.29, 0.01));
      expect(result.boltsCost, closeTo(416.30, 0.01));
      expect(result.processingCost, closeTo(582.82, 0.01));
      expect(result.totalHours, closeTo(33.304, 0.001));
      expect(result.fabricationCost, closeTo(3330.38, 0.01));
      expect(result.coat1, closeTo(1248.89, 0.01));
      expect(result.coat2, 0); // No coat 2
      expect(result.coat3, 0); // No coat 3
      expect(result.galv, 0); // No galv
      expect(result.indirectCosts, closeTo(499.56, 0.01));
      expect(result.deliveryLoad, closeTo(0.208, 0.001));
      expect(result.delivery, 2500); // 1 load
      expect(result.costTotal, closeTo(9135.24, 0.01));
    });

    test('No section selected shows CHECK', () {
      final inputs = <String, String>{
        SteelRow.qty: '2',
        SteelRow.unitLength: '14.280',
      };

      final result = SteelCalculator.calculate(
        inputs: inputs,
        section: null,
        rates: testRates,
      );

      expect(result.matType, checkValue);
      expect(result.mass, checkValue);
      expect(result.kgPerM, checkValue);
    });

    test('Qty = 0 shows CHECK for mass-dependent fields', () {
      final inputs = <String, String>{
        SteelRow.qty: '0',
        SteelRow.unitLength: '14.280',
      };

      final result = SteelCalculator.calculate(
        inputs: inputs,
        section: section360UB51,
        rates: testRates,
      );

      expect(result.sLength, checkValue);
      expect(result.lm, checkValue);
      expect(result.mass, checkValue);
    });

    test('h/mem override works', () {
      final inputs = <String, String>{
        SteelRow.qty: '2',
        SteelRow.unitLength: '14.280',
        SteelRow.hPerMem: '10',
      };

      final result = SteelCalculator.calculate(
        inputs: inputs,
        section: section360UB51,
        rates: testRates,
      );

      // With h/mem=10, qty=2: hours should be 10*2 = 20
      expect(result.totalHours, closeTo(20, 0.001));
    });

    test('Treatment g (HDG short) adds galv cost', () {
      final inputs = <String, String>{
        SteelRow.qty: '2',
        SteelRow.unitLength: '14.280',
        SteelRow.treatment: 'g',
      };

      final result = SteelCalculator.calculate(
        inputs: inputs,
        section: section360UB51,
        rates: testRates,
      );

      // massIncW * galvShort rate
      expect(result.galv, closeTo(1.665 * 1550, 10));
      expect(result.coat1, 0); // No coating
    });

    test('Treatment d (HDG double) adds galv cost with long rate', () {
      final inputs = <String, String>{
        SteelRow.qty: '2',
        SteelRow.unitLength: '14.280',
        SteelRow.treatment: 'd',
      };

      final result = SteelCalculator.calculate(
        inputs: inputs,
        section: section360UB51,
        rates: testRates,
      );

      // massIncW * galvLong rate
      expect(result.galv, closeTo(1.665 * 2325, 10));
    });
  });
}
