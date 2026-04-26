import 'package:sabi_tax/src/shared/tax_engine/domain/cit_rule_set.dart';
import 'package:sabi_tax/src/shared/tax_engine/domain/pit_rule_set.dart';
import 'package:sabi_tax/src/shared/tax_engine/domain/tax_engine_models.dart';
import 'package:sabi_tax/src/shared/tax_engine/domain/vat_rule_set.dart';

abstract class TaxRegime {
  String get key;
  String get displayName;
  int get effectiveFromYear;
  int? get effectiveToYear;

  PitRuleSet get pit;
  CitRuleSet get cit;
  VatRuleSet get vat;

  bool supportsYear(int assessmentYear) {
    if (assessmentYear < effectiveFromYear) {
      return false;
    }
    if (effectiveToYear == null) {
      return true;
    }
    return assessmentYear <= effectiveToYear!;
  }

  Map<String, dynamic> prepareFilingData({
    required String taxType,
    required Map<String, dynamic> rawInputs,
    required TaxComputationResult computation,
  });
}
