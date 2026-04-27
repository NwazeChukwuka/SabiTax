import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sabi_tax/src/shared/tax_engine/data/tax_law_config_repository.dart';
import 'package:sabi_tax/src/shared/tax_engine/domain/tax_engine_models.dart';
import 'package:sabi_tax/src/shared/tax_engine/providers/tax_regime_provider.dart';

class TaxCalculatorEngine {
  TaxComputationResult computePit({
    required PitComputationInput input,
    required RegimeSelection selection,
    required List<TaxLawConfigRecord> configs,
  }) {
    final config = _resolveConfig(
      configs: configs,
      taxType: 'pit',
      assessmentYear: input.assessmentYear,
      selection: selection,
    );
    final reliefs = Map<String, dynamic>.from(
      config.configJson['reliefs'] as Map? ?? const {},
    );
    final bands = (config.configJson['bands'] as List<dynamic>? ?? const [])
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();

    final statutoryDeductions = input.pensionContribution +
        input.nhfContribution +
        input.nhisContribution;
    var taxableIncome = input.annualGrossIncome - statutoryDeductions;
    final reliefsApplied = <String, double>{
      'statutory_deductions': statutoryDeductions,
    };

    if (reliefs.containsKey('cra_percent')) {
      final craPercent = (reliefs['cra_percent'] as num).toDouble();
      final additionalPercent =
          (reliefs['cra_additional_percent'] as num?)?.toDouble() ?? 0;
      final fixedFloor = (reliefs['cra_fixed_floor'] as num?)?.toDouble() ?? 0;
      final additional = input.annualGrossIncome * additionalPercent;
      final consolidatedRelief = (input.annualGrossIncome * craPercent) +
          (additional > fixedFloor ? additional : fixedFloor);
      taxableIncome -= consolidatedRelief;
      reliefsApplied['consolidated_relief_allowance'] = consolidatedRelief;
    }

    if (reliefs.containsKey('rent_relief_percent')) {
      final rentPercent = (reliefs['rent_relief_percent'] as num).toDouble();
      final rentCap = (reliefs['rent_relief_cap'] as num?)?.toDouble();
      var rentRelief = input.annualRentPaid * rentPercent;
      if (rentCap != null && rentRelief > rentCap) {
        rentRelief = rentCap;
      }
      taxableIncome -= rentRelief;
      reliefsApplied['rent_relief'] = rentRelief;
    }

    if (taxableIncome < 0) {
      taxableIncome = 0;
    }
    final zeroTaxThreshold =
        (config.configJson['zero_tax_threshold'] as num?)?.toDouble() ??
            (config.configJson['pit_tax_free_threshold'] as num?)?.toDouble() ??
            0.0;
    final taxableForBands = zeroTaxThreshold > 0
        ? (taxableIncome - zeroTaxThreshold)
            .clamp(0, double.infinity)
            .toDouble()
        : taxableIncome;
    if (zeroTaxThreshold > 0) {
      reliefsApplied['zero_tax_threshold'] = zeroTaxThreshold;
    }
    final bracketBreakdown = _computeBands(taxableForBands, bands);
    final computedTax =
        bracketBreakdown.fold<double>(0, (sum, band) => sum + band.taxAmount);
    final minimumTaxRate =
        (config.configJson['minimum_tax_rate'] as num?)?.toDouble() ?? 0;
    final minimumTax = input.annualGrossIncome * minimumTaxRate;
    final applyMinimumTax =
        !(zeroTaxThreshold > 0 && taxableIncome <= zeroTaxThreshold);
    final totalTax = applyMinimumTax
        ? (computedTax >= minimumTax ? computedTax : minimumTax)
        : 0.0;

    return TaxComputationResult(
      totalTax: totalTax,
      taxableIncome: taxableIncome,
      regimeKey: config.regimeKey,
      brackets: bracketBreakdown,
      reliefsApplied: reliefsApplied,
      legalCitations: config.legalCitations,
      metadata: {
        'computed_tax_before_minimum': computedTax,
        'minimum_tax': minimumTax,
        'zero_tax_threshold': zeroTaxThreshold,
        'taxable_after_threshold': taxableForBands,
        'law_config_id': config.id,
        'law_published_at': config.publishedAt?.toIso8601String(),
        'law_reviewed_by': config.reviewedBy,
        'law_change_reason': config.changeReason,
      },
    );
  }

  TaxComputationResult computeCit({
    required CitComputationInput input,
    required RegimeSelection selection,
    required List<TaxLawConfigRecord> configs,
  }) {
    final config = _resolveConfig(
      configs: configs,
      taxType: 'cit',
      assessmentYear: input.assessmentYear,
      selection: selection,
    );
    final turnover = input.turnover;
    final profit = input.assessableProfit < 0 ? 0.0 : input.assessableProfit;
    final rates = Map<String, dynamic>.from(
      config.configJson['rates'] as Map? ?? const {},
    );

    double baseRate;
    String classification;
    if (rates.containsKey('medium') &&
        config.configJson.containsKey('small_company_turnover_max') &&
        config.configJson.containsKey('medium_company_turnover_max')) {
      final smallMax =
          (config.configJson['small_company_turnover_max'] as num).toDouble();
      final mediumMax =
          (config.configJson['medium_company_turnover_max'] as num).toDouble();
      if (turnover <= smallMax) {
        classification = 'Small';
        baseRate = (rates['small'] as num).toDouble();
      } else if (turnover < mediumMax) {
        classification = 'Medium';
        baseRate = (rates['medium'] as num).toDouble();
      } else {
        classification = 'Large';
        baseRate = (rates['large'] as num).toDouble();
      }
    } else {
      final smallMax =
          (config.configJson['small_company_turnover_max'] as num).toDouble();
      if (turnover <= smallMax) {
        classification = 'Small';
        baseRate = (rates['small'] as num?)?.toDouble() ?? 0;
      } else {
        classification = 'Standard';
        baseRate = (config.configJson['rate_standard'] as num).toDouble();
      }
    }

    final baseTax = profit * baseRate;
    final developmentLevyRate =
        (config.configJson['development_levy_rate'] as num?)?.toDouble() ?? 0;
    final developmentLevy =
        classification == 'Small' ? 0.0 : profit * developmentLevyRate;
    final minimumTaxRate =
        (config.configJson['minimum_tax_rate'] as num?)?.toDouble() ?? 0;
    final minimumTax =
        classification == 'Small' ? 0.0 : turnover * minimumTaxRate;
    final minimumEtrRate =
        (config.configJson['minimum_etr_rate'] as num?)?.toDouble() ?? 0;
    final minimumEtrThreshold =
        (config.configJson['minimum_etr_turnover_threshold'] as num?)
                ?.toDouble() ??
            0;
    final topUpTax = turnover >= minimumEtrThreshold && minimumEtrRate > 0
        ? ((profit * minimumEtrRate) - baseTax)
            .clamp(0, double.infinity)
            .toDouble()
        : 0.0;
    final totalBeforeMinimum = baseTax + developmentLevy + topUpTax;
    final totalTax =
        totalBeforeMinimum >= minimumTax ? totalBeforeMinimum : minimumTax;

    return TaxComputationResult(
      totalTax: totalTax,
      taxableIncome: profit,
      regimeKey: config.regimeKey,
      brackets: [
        TaxBracketBreakdown(
          label: 'CIT (${(baseRate * 100).toStringAsFixed(2)}%)',
          taxableAmount: profit,
          rate: baseRate,
          taxAmount: baseTax,
        ),
      ],
      legalCitations: config.legalCitations,
      metadata: {
        'classification': classification,
        'development_levy': developmentLevy,
        'minimum_tax': minimumTax,
        'top_up_tax': topUpTax,
        'law_config_id': config.id,
        'law_published_at': config.publishedAt?.toIso8601String(),
        'law_reviewed_by': config.reviewedBy,
        'law_change_reason': config.changeReason,
      },
    );
  }

  TaxComputationResult computeVat({
    required VatComputationInput input,
    required RegimeSelection selection,
    required List<TaxLawConfigRecord> configs,
  }) {
    final config = _resolveConfig(
      configs: configs,
      taxType: 'vat',
      assessmentYear: input.assessmentYear,
      selection: selection,
    );
    final standardRate =
        (config.configJson['standard_rate'] as num?)?.toDouble() ?? 0.0;
    final outputVat = input.taxableSupplies * standardRate;
    final netVat = (outputVat - input.inputVat).clamp(0, double.infinity);

    return TaxComputationResult(
      totalTax: netVat.toDouble(),
      taxableIncome: input.taxableSupplies,
      regimeKey: config.regimeKey,
      brackets: [
        TaxBracketBreakdown(
          label: 'VAT (${(standardRate * 100).toStringAsFixed(2)}%)',
          taxableAmount: input.taxableSupplies,
          rate: standardRate,
          taxAmount: outputVat,
        ),
      ],
      reliefsApplied: {'input_vat_credit': input.inputVat},
      legalCitations: config.legalCitations,
      metadata: {
        'output_vat': outputVat,
        'net_vat_due': netVat,
        'fiscalization_required':
            config.configJson['fiscalization_required'] == true,
        'law_config_id': config.id,
        'law_published_at': config.publishedAt?.toIso8601String(),
        'law_reviewed_by': config.reviewedBy,
        'law_change_reason': config.changeReason,
      },
    );
  }

  TaxComputationResult computeCgt({
    required CgtComputationInput input,
    required RegimeSelection selection,
    required List<TaxLawConfigRecord> configs,
  }) {
    final config = _resolveConfig(
      configs: configs,
      taxType: 'cgt',
      assessmentYear: input.assessmentYear,
      selection: selection,
    );
    final gain = input.chargeableGain < 0 ? 0.0 : input.chargeableGain;

    final directRate = (config.configJson['rate'] as num?)?.toDouble();
    double effectiveRate = directRate ?? 0.0;
    if (directRate == null) {
      final linkedToPit = config.configJson['individual_linked_to_pit'] == true;
      final linkedToCit = config.configJson['corporate_linked_to_cit'] == true;
      if (!input.isCorporate && linkedToPit) {
        effectiveRate =
            (config.configJson['pit_linked_rate'] as num?)?.toDouble() ?? 0.10;
      } else if (input.isCorporate && linkedToCit) {
        effectiveRate =
            (config.configJson['cit_linked_rate'] as num?)?.toDouble() ?? 0.10;
      }
    }
    final tax = gain * effectiveRate;

    return TaxComputationResult(
      totalTax: tax,
      taxableIncome: gain,
      regimeKey: config.regimeKey,
      brackets: [
        TaxBracketBreakdown(
          label: 'CGT (${(effectiveRate * 100).toStringAsFixed(2)}%)',
          taxableAmount: gain,
          rate: effectiveRate,
          taxAmount: tax,
        ),
      ],
      legalCitations: config.legalCitations,
      metadata: {
        'is_corporate': input.isCorporate,
        'law_config_id': config.id,
        'law_published_at': config.publishedAt?.toIso8601String(),
        'law_reviewed_by': config.reviewedBy,
        'law_change_reason': config.changeReason,
      },
    );
  }

  TaxComputationResult computePayeWht({
    required PayeWhtComputationInput input,
    required RegimeSelection selection,
    required List<TaxLawConfigRecord> configs,
  }) {
    final config = _resolveConfig(
      configs: configs,
      taxType: 'pit',
      assessmentYear: input.assessmentYear,
      selection: selection,
    );
    final withholding = Map<String, dynamic>.from(
        config.configJson['withholding'] as Map? ?? {});
    final payeRate = (withholding['paye_rate'] as num?)?.toDouble() ?? 0.10;
    final whtRate = (withholding['wht_rate'] as num?)?.toDouble() ?? 0.05;
    final developmentLevyRate =
        (withholding['development_levy_rate'] as num?)?.toDouble() ?? 0.01;
    final fuelSurchargeRatePerLitre =
        (withholding['fuel_surcharge_rate_per_litre'] as num?)?.toDouble() ??
            0.0;
    final minimumEtrRate =
        (withholding['minimum_etr_rate'] as num?)?.toDouble() ?? 0.0;
    final minimumEtrTurnoverThreshold =
        (withholding['minimum_etr_turnover_threshold'] as num?)?.toDouble() ??
            0.0;

    final payeDue = input.payrollBase * payeRate;
    final whtDue = input.vendorPaymentBase * whtRate;
    final developmentLevy = input.assessableProfit <= 0
        ? 0.0
        : input.assessableProfit * developmentLevyRate;
    final fuelSurcharge = input.fuelLitres <= 0
        ? 0.0
        : input.fuelLitres * fuelSurchargeRatePerLitre;
    final baseTotal = payeDue + whtDue + developmentLevy + fuelSurcharge;
    final minimumEtrTax =
        input.turnover >= minimumEtrTurnoverThreshold && minimumEtrRate > 0
            ? input.assessableProfit * minimumEtrRate
            : 0.0;
    final etrTopUp =
        minimumEtrTax > baseTotal ? minimumEtrTax - baseTotal : 0.0;
    final total = baseTotal + etrTopUp;

    return TaxComputationResult(
      totalTax: total,
      taxableIncome:
          input.payrollBase + input.vendorPaymentBase + input.assessableProfit,
      regimeKey: config.regimeKey,
      brackets: [
        TaxBracketBreakdown(
          label: 'PAYE (${(payeRate * 100).toStringAsFixed(2)}%)',
          taxableAmount: input.payrollBase,
          rate: payeRate,
          taxAmount: payeDue,
        ),
        TaxBracketBreakdown(
          label: 'WHT (${(whtRate * 100).toStringAsFixed(2)}%)',
          taxableAmount: input.vendorPaymentBase,
          rate: whtRate,
          taxAmount: whtDue,
        ),
        TaxBracketBreakdown(
          label:
              'Development Levy (${(developmentLevyRate * 100).toStringAsFixed(2)}%)',
          taxableAmount: input.assessableProfit,
          rate: developmentLevyRate,
          taxAmount: developmentLevy,
        ),
        TaxBracketBreakdown(
          label: 'Fuel Surcharge (flat)',
          taxableAmount: input.fuelLitres,
          rate: fuelSurchargeRatePerLitre,
          taxAmount: fuelSurcharge,
        ),
        if (etrTopUp > 0)
          TaxBracketBreakdown(
            label: 'ETR Top-up',
            taxableAmount: input.assessableProfit,
            rate: minimumEtrRate,
            taxAmount: etrTopUp,
          ),
      ],
      legalCitations: config.legalCitations,
      metadata: {
        'paye_due': payeDue,
        'wht_due': whtDue,
        'development_levy': developmentLevy,
        'fuel_surcharge': fuelSurcharge,
        'etr_top_up': etrTopUp,
        'minimum_etr_tax': minimumEtrTax,
        'law_config_id': config.id,
        'law_published_at': config.publishedAt?.toIso8601String(),
        'law_reviewed_by': config.reviewedBy,
        'law_change_reason': config.changeReason,
      },
    );
  }
}

TaxLawConfigRecord _resolveConfig({
  required List<TaxLawConfigRecord> configs,
  required String taxType,
  required int assessmentYear,
  required RegimeSelection selection,
}) {
  String? forcedRegime;
  if (selection == RegimeSelection.legacy) {
    forcedRegime = 'legacy';
  } else if (selection == RegimeSelection.nta2025) {
    forcedRegime = 'nta_2025';
  }

  final eligible = configs.where((config) {
    if (config.taxType != taxType) return false;
    if (forcedRegime != null && config.regimeKey != forcedRegime) return false;
    if (assessmentYear < config.assessmentYearStart) return false;
    if (config.assessmentYearEnd != null &&
        assessmentYear > config.assessmentYearEnd!) return false;
    return true;
  }).toList();

  if (eligible.isEmpty) {
    throw StateError(
        'No law config found for $taxType in year $assessmentYear.');
  }
  eligible
      .sort((a, b) => b.assessmentYearStart.compareTo(a.assessmentYearStart));
  return eligible.first;
}

List<TaxBracketBreakdown> _computeBands(
  double taxableIncome,
  List<Map<String, dynamic>> bands,
) {
  final output = <TaxBracketBreakdown>[];
  var remaining = taxableIncome;
  for (final band in bands) {
    if (remaining <= 0) break;
    final limit = (band['limit'] as num?)?.toDouble();
    final rate = (band['rate'] as num).toDouble();
    final label = (band['label'] ?? 'Band').toString();
    final taxableAtBand =
        limit == null ? remaining : (remaining < limit ? remaining : limit);
    final taxAmount = taxableAtBand * rate;
    output.add(
      TaxBracketBreakdown(
        label: label,
        taxableAmount: taxableAtBand,
        rate: rate,
        taxAmount: taxAmount,
      ),
    );
    remaining -= taxableAtBand;
  }
  return output;
}

final taxCalculatorEngineProvider = Provider<TaxCalculatorEngine>((ref) {
  return TaxCalculatorEngine();
});
