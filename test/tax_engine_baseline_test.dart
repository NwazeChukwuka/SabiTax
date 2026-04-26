import 'package:flutter_test/flutter_test.dart';
import 'package:sabi_tax/src/shared/tax_engine/data/tax_law_config_repository.dart';
import 'package:sabi_tax/src/shared/tax_engine/domain/tax_engine_models.dart';
import 'package:sabi_tax/src/shared/tax_engine/engine/tax_calculator_engine.dart';
import 'package:sabi_tax/src/shared/tax_engine/providers/tax_regime_provider.dart';

void main() {
  group('TaxCalculatorEngine baseline', () {
    test('computes PIT with configured band', () {
      final engine = TaxCalculatorEngine();
      final configs = [
        TaxLawConfigRecord(
          regimeKey: 'nta_2025',
          taxType: 'pit',
          assessmentYearStart: 2026,
          configJson: {
            'bands': [
              {'label': 'Band 1', 'limit': null, 'rate': 0.1},
            ],
            'reliefs': {'cra_percent': 0.0, 'cra_fixed_floor': 0},
          },
          legalCitations: const ['PIT Act'],
          status: 'published',
        ),
      ];
      final result = engine.computePit(
        input: const PitComputationInput(
          assessmentYear: 2026,
          annualGrossIncome: 100000,
        ),
        selection: RegimeSelection.nta2025,
        configs: configs,
      );
      expect(result.totalTax, 10000);
      expect(result.regimeKey, 'nta_2025');
    });
  });
}
