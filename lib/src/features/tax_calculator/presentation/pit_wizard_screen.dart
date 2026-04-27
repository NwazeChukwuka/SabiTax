import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sabi_tax/src/features/auth/application/auth_providers.dart';
import 'package:sabi_tax/src/features/financials/application/financial_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sabi_tax/src/shared/tax_engine/data/tax_law_config_repository.dart';
import 'package:sabi_tax/src/shared/tax_engine/domain/tax_engine_models.dart';
import 'package:sabi_tax/src/shared/tax_engine/engine/tax_calculator_engine.dart';
import 'package:sabi_tax/src/shared/tax_engine/providers/tax_regime_provider.dart';
import 'package:sabi_tax/src/shared/tax_engine/providers/tax_scenarios_provider.dart';
import 'package:sabi_tax/src/shared/tax_engine/widgets/tax_explanation_layer.dart';

class PitWizardScreen extends ConsumerStatefulWidget {
  const PitWizardScreen({super.key});

  @override
  ConsumerState<PitWizardScreen> createState() => _PitWizardScreenState();
}

class _PitWizardScreenState extends ConsumerState<PitWizardScreen> {
  final _formKey = GlobalKey<FormState>();
  int _currentStep = 0;
  final _grossController = TextEditingController();
  final _rentController = TextEditingController();
  TaxComputationResult? _result;
  TaxComputationResult? _legacyComparison;
  TaxComputationResult? _ntaComparison;
  String? _backendMessage;
  String? _errorMessage;
  bool _loading = false;

  @override
  void dispose() {
    _grossController.dispose();
    _rentController.dispose();
    super.dispose();
  }

  double _parse(String value) =>
      double.tryParse(value.replaceAll(',', '')) ?? 0;
  String? _validateMoney(String? value, {bool required = true}) {
    final raw = (value ?? '').trim();
    if (required && raw.isEmpty) return 'Enter a valid amount.';
    if (raw.isEmpty) return null;
    final parsed = _parse(raw);
    if (parsed < 0) return 'Amount cannot be negative.';
    return null;
  }

  String _friendlyError(Object error) {
    final raw = error.toString();
    if (raw.contains('No law config found')) {
      return 'Tax rules are not available for this year yet. Update rule setup.';
    }
    return 'Could not complete calculation right now. Please review your inputs and try again.';
  }

  Future<void> _calculateTax() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final regimeState = ref.read(taxRegimeProvider);
    final configs = await ref.read(publishedTaxLawConfigsProvider.future);
    final input = PitComputationInput(
      assessmentYear: regimeState.assessmentYear,
      annualGrossIncome: _parse(_grossController.text),
      annualRentPaid: _parse(_rentController.text),
    );

    final engine = ref.read(taxCalculatorEngineProvider);
    TaxComputationResult result;
    setState(() => _loading = true);
    try {
      result = engine.computePit(
        input: input,
        selection: regimeState.regimeSelection,
        configs: configs,
      );
    } catch (e) {
      setState(() {
        _errorMessage = _friendlyError(e);
        _result = null;
        _loading = false;
      });
      return;
    }

    setState(() {
      _result = result;
      _backendMessage = null;
      _errorMessage = null;
      _loading = false;
    });

    try {
      final supabase = Supabase.instance.client;
      await supabase.functions.invoke(
        'pit-calculator',
        body: {
          'financial_year': regimeState.assessmentYear,
          'assessment_year': regimeState.assessmentYear,
          'regime_key': result.regimeKey,
          'grossAnnualIncome': input.annualGrossIncome,
          'gross_income': input.annualGrossIncome,
          'rentPaid': input.annualRentPaid,
          'annual_rent_paid': input.annualRentPaid,
        },
      );
      setState(() {
        _backendMessage = 'Backend parity payload sent successfully.';
      });
    } catch (_) {
      setState(() {
        _backendMessage =
            'Could not sync in the background. Your result is still ready.';
      });
    }
  }

  Future<void> _compareRegimes() async {
    if (!_formKey.currentState!.validate()) return;
    final regimeState = ref.read(taxRegimeProvider);
    final configs = await ref.read(publishedTaxLawConfigsProvider.future);
    final input = PitComputationInput(
      assessmentYear: regimeState.assessmentYear,
      annualGrossIncome: _parse(_grossController.text),
      annualRentPaid: _parse(_rentController.text),
    );
    final engine = ref.read(taxCalculatorEngineProvider);
    try {
      final legacy = engine.computePit(
        input: input,
        selection: RegimeSelection.legacy,
        configs: configs,
      );
      final nta = engine.computePit(
        input: input,
        selection: RegimeSelection.nta2025,
        configs: configs,
      );
      setState(() {
        _legacyComparison = legacy;
        _ntaComparison = nta;
        _errorMessage = null;
      });
    } catch (e) {
      setState(() => _errorMessage = _friendlyError(e));
    }
  }

  Future<void> _saveScenario() async {
    if (_result == null) return;
    final regimeState = ref.read(taxRegimeProvider);
    final title =
        'PIT ${regimeState.assessmentYear} ${DateTime.now().toLocal().toIso8601String().substring(0, 16)}';
    await ref.read(taxScenarioStoreProvider.notifier).saveScenario(
          TaxScenarioRecord(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            taxType: 'pit',
            title: title,
            assessmentYear: regimeState.assessmentYear,
            regimeKey: _result!.regimeKey,
            totalTax: _result!.totalTax,
            payload: {
              'gross_income': _parse(_grossController.text),
              'annual_rent_paid': _parse(_rentController.text),
            },
            createdAt: DateTime.now(),
          ),
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Scenario saved successfully.')),
    );
  }

  Future<void> _exportResultCsv() async {
    final result = _result;
    if (result == null) return;
    final rows = <List<String>>[
      ['field', 'value'],
      ['tax_type', 'pit'],
      ['regime_key', result.regimeKey],
      ['taxable_income', result.taxableIncome.toStringAsFixed(2)],
      ['total_tax', result.totalTax.toStringAsFixed(2)],
    ];
    for (final band in result.brackets) {
      rows.add([
        'band:${band.label}',
        '${band.taxableAmount.toStringAsFixed(2)} x ${(band.rate * 100).toStringAsFixed(2)}% = ${band.taxAmount.toStringAsFixed(2)}',
      ]);
    }
    final csv = rows.map((row) => row.map(_escapeCsv).join(',')).join('\n');
    await Clipboard.setData(ClipboardData(text: csv));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Computation CSV copied to clipboard.')),
    );
  }

  Future<void> _copyResultJson() async {
    final result = _result;
    if (result == null) return;
    final payload = {
      'tax_type': 'pit',
      'regime_key': result.regimeKey,
      'taxable_income': result.taxableIncome,
      'total_tax': result.totalTax,
      'metadata': result.metadata,
    };
    await Clipboard.setData(
      ClipboardData(text: const JsonEncoder.withIndent('  ').convert(payload)),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Computation JSON copied to clipboard.')),
    );
  }

  Future<void> _createTaxLiabilityFromResult() async {
    final result = _result;
    if (result == null) return;
    final orgId = await ref.read(currentOrgIdProvider.future);
    if (orgId == null) return;
    final year = ref.read(taxRegimeProvider).assessmentYear;
    final dueDate = DateTime.now()
        .add(const Duration(days: 30))
        .toIso8601String()
        .split('T')
        .first;
    await Supabase.instance.client.from('tax_liabilities').insert({
      'org_id': orgId,
      'tax_type': 'PIT',
      'period': '$year',
      'amount_due': result.totalTax,
      'status': 'unpaid',
      'due_date': dueDate,
      'metadata': {
        'source': 'pit_wizard',
        'regime_key': result.regimeKey,
      },
    });
    ref.read(filingRefreshProvider.notifier).state++;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Tax liability created successfully.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final regimeState = ref.watch(taxRegimeProvider);
    final regimeNotifier = ref.read(taxRegimeProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Personal Income Tax')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tax Rule Setup',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  TextFormField(
                    initialValue: regimeState.assessmentYear.toString(),
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Tax Year'),
                    onChanged: (value) {
                      final year = int.tryParse(value);
                      if (year != null) {
                        regimeNotifier.setAssessmentYear(year);
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<RegimeSelection>(
                    initialValue: regimeState.regimeSelection,
                    items: const [
                      DropdownMenuItem(
                          value: RegimeSelection.auto, child: Text('Auto')),
                      DropdownMenuItem(
                          value: RegimeSelection.legacy, child: Text('Legacy')),
                      DropdownMenuItem(
                          value: RegimeSelection.nta2025,
                          child: Text('NTA 2025')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        regimeNotifier.setRegimeSelection(value);
                      }
                    },
                    decoration:
                        const InputDecoration(labelText: 'Rule Version'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Form(
            key: _formKey,
            child: Stepper(
              currentStep: _currentStep,
              onStepContinue: () {
                if (_currentStep < 2) {
                  setState(() => _currentStep++);
                } else {
                  _calculateTax();
                }
              },
              onStepCancel: () {
                if (_currentStep > 0) {
                  setState(() => _currentStep--);
                }
              },
              steps: [
                Step(
                  title: const Text('Income'),
                  content: TextFormField(
                    controller: _grossController,
                    decoration: const InputDecoration(
                        labelText: 'Annual Gross Income (₦)'),
                    keyboardType: TextInputType.number,
                    validator: (value) => _validateMoney(value),
                  ),
                ),
                Step(
                  title: const Text('Reliefs'),
                  content: TextFormField(
                    controller: _rentController,
                    decoration: const InputDecoration(
                        labelText: 'Annual Rent Paid (₦)'),
                    keyboardType: TextInputType.number,
                    validator: (value) =>
                        _validateMoney(value, required: false),
                  ),
                ),
                Step(
                  title: const Text('Review'),
                  content: const Text('Check your entries, then calculate.'),
                ),
              ],
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _loading ? null : _calculateTax,
                icon: const Icon(Icons.calculate_outlined),
                label: Text(_loading ? 'Calculating...' : 'Calculate'),
              ),
              OutlinedButton.icon(
                onPressed: _compareRegimes,
                icon: const Icon(Icons.compare_arrows_outlined),
                label: const Text('Compare Legacy vs NTA'),
              ),
              OutlinedButton.icon(
                onPressed: _result == null ? null : _saveScenario,
                icon: const Icon(Icons.bookmark_add_outlined),
                label: const Text('Save Scenario'),
              ),
            ],
          ),
          if (_backendMessage != null) ...[
            const SizedBox(height: 8),
            Text(_backendMessage!),
          ],
          if (_errorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              style: const TextStyle(color: Colors.red),
            ),
          ],
          const SizedBox(height: 12),
          if (_result != null) ...[
            _PitSummaryTiles(result: _result!),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _exportResultCsv,
                  icon: const Icon(Icons.table_chart_outlined),
                  label: const Text('Export CSV'),
                ),
                OutlinedButton.icon(
                  onPressed: _copyResultJson,
                  icon: const Icon(Icons.data_object_outlined),
                  label: const Text('Copy JSON'),
                ),
                FilledButton.icon(
                  onPressed: _createTaxLiabilityFromResult,
                  icon: const Icon(Icons.receipt_long_outlined),
                  label: const Text('Create Tax Liability'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TaxExplanationLayer(
              title: 'PIT Breakdown',
              result: _result!,
            ),
          ],
          if (_legacyComparison != null && _ntaComparison != null) ...[
            const SizedBox(height: 12),
            _ComparisonCard(
              legacy: _legacyComparison!,
              nta: _ntaComparison!,
            ),
          ],
        ],
      ),
    );
  }
}

String _escapeCsv(String value) {
  final escaped = value.replaceAll('"', '""');
  return '"$escaped"';
}

class _PitSummaryTiles extends StatelessWidget {
  const _PitSummaryTiles({required this.result});
  final TaxComputationResult result;

  @override
  Widget build(BuildContext context) {
    final effectiveRate = result.taxableIncome > 0
        ? (result.totalTax / result.taxableIncome) * 100
        : 0.0;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _MiniTile(
            label: 'Total Tax',
            value: '₦${result.totalTax.toStringAsFixed(2)}'),
        _MiniTile(
            label: 'Taxable Income',
            value: '₦${result.taxableIncome.toStringAsFixed(2)}'),
        _MiniTile(
            label: 'Effective Rate',
            value: '${effectiveRate.toStringAsFixed(2)}%'),
      ],
    );
  }
}

class _MiniTile extends StatelessWidget {
  const _MiniTile({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(value, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}

class _ComparisonCard extends StatelessWidget {
  const _ComparisonCard({required this.legacy, required this.nta});
  final TaxComputationResult legacy;
  final TaxComputationResult nta;

  @override
  Widget build(BuildContext context) {
    final delta = nta.totalTax - legacy.totalTax;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Regime Comparison',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text('Legacy: ₦${legacy.totalTax.toStringAsFixed(2)}'),
            Text('NTA 2025: ₦${nta.totalTax.toStringAsFixed(2)}'),
            Text(
              'Difference: ${delta >= 0 ? '+' : ''}₦${delta.toStringAsFixed(2)}',
              style: TextStyle(
                color: delta > 0 ? Colors.red : Colors.green,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
