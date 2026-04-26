import 'package:sabi_tax/src/shared/tax_engine/domain/tax_engine_models.dart';

abstract class CitRuleSet {
  String get regimeKey;
  TaxComputationResult compute(CitComputationInput input);
}
