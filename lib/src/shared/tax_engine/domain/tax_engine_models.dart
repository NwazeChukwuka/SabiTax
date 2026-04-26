class TaxBracketBreakdown {
  final String label;
  final double taxableAmount;
  final double rate;
  final double taxAmount;

  const TaxBracketBreakdown({
    required this.label,
    required this.taxableAmount,
    required this.rate,
    required this.taxAmount,
  });
}

class TaxComputationResult {
  final double totalTax;
  final double taxableIncome;
  final String regimeKey;
  final List<TaxBracketBreakdown> brackets;
  final Map<String, double> reliefsApplied;
  final List<String> legalCitations;
  final Map<String, dynamic> metadata;

  const TaxComputationResult({
    required this.totalTax,
    required this.taxableIncome,
    required this.regimeKey,
    this.brackets = const [],
    this.reliefsApplied = const {},
    this.legalCitations = const [],
    this.metadata = const {},
  });
}

class PitComputationInput {
  final int assessmentYear;
  final double annualGrossIncome;
  final double annualRentPaid;
  final double pensionContribution;
  final double nhfContribution;
  final double nhisContribution;

  const PitComputationInput({
    required this.assessmentYear,
    required this.annualGrossIncome,
    this.annualRentPaid = 0,
    this.pensionContribution = 0,
    this.nhfContribution = 0,
    this.nhisContribution = 0,
  });
}

class CitComputationInput {
  final int assessmentYear;
  final double turnover;
  final double assessableProfit;

  const CitComputationInput({
    required this.assessmentYear,
    required this.turnover,
    required this.assessableProfit,
  });
}

class VatComputationInput {
  final int assessmentYear;
  final double taxableSupplies;
  final double inputVat;

  const VatComputationInput({
    required this.assessmentYear,
    required this.taxableSupplies,
    this.inputVat = 0,
  });
}

class CgtComputationInput {
  final int assessmentYear;
  final double chargeableGain;
  final bool isCorporate;

  const CgtComputationInput({
    required this.assessmentYear,
    required this.chargeableGain,
    this.isCorporate = false,
  });
}

class PayeWhtComputationInput {
  final int assessmentYear;
  final double payrollBase;
  final double vendorPaymentBase;
  final double assessableProfit;
  final double turnover;
  final double fuelLitres;

  const PayeWhtComputationInput({
    required this.assessmentYear,
    required this.payrollBase,
    required this.vendorPaymentBase,
    this.assessableProfit = 0,
    this.turnover = 0,
    this.fuelLitres = 0,
  });
}
