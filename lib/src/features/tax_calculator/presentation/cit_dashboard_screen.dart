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

class CitDashboardScreen extends ConsumerStatefulWidget {
  const CitDashboardScreen({super.key});

  @override
  ConsumerState<CitDashboardScreen> createState() => _CitDashboardScreenState();
}

class _CitDashboardScreenState extends ConsumerState<CitDashboardScreen> {
  final _formKey = GlobalKey<FormState>();
  final _turnoverController = TextEditingController();
  final _profitController = TextEditingController();
  final _fixedAssetsController = TextEditingController();
  TaxComputationResult? _result;
  TaxComputationResult? _legacyComparison;
  TaxComputationResult? _ntaComparison;
  String? _backendMessage;
  String? _errorMessage;
  bool _loading = false;

  @override
  void dispose() {
    _turnoverController.dispose();
    _profitController.dispose();
    _fixedAssetsController.dispose();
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
      return 'CIT rules are not available for this year yet. Update rule setup.';
    }
    return 'Could not compute CIT right now. Please review your entries.';
  }

  Future<void> _runCalculation() async {
    if (!_formKey.currentState!.validate()) return;
    final regimeState = ref.read(taxRegimeProvider);
    final configs = await ref.read(publishedTaxLawConfigsProvider.future);
    final input = CitComputationInput(
      assessmentYear: regimeState.assessmentYear,
      turnover: _parse(_turnoverController.text),
      assessableProfit: _parse(_profitController.text),
    );
    setState(() => _loading = true);
    try {
      final result = ref.read(taxCalculatorEngineProvider).computeCit(
            input: input,
            selection: regimeState.regimeSelection,
            configs: configs,
          );
      setState(() {
        _result = result;
        _errorMessage = null;
        _backendMessage = null;
        _loading = false;
      });
      try {
        await Supabase.instance.client.functions.invoke(
          'calculate-cit',
          body: {
            'assessment_year': regimeState.assessmentYear,
            'regime_key': result.regimeKey,
            'turnover': input.turnover,
            'assessableProfit': input.assessableProfit,
            'fixedAssetsTotal': _parse(_fixedAssetsController.text),
            'isMne': false,
          },
        );
        setState(() =>
            _backendMessage = 'Backend parity payload sent successfully.');
      } catch (_) {
        setState(() => _backendMessage =
            'Could not sync in the background. Your result is still ready.');
      }
    } catch (e) {
      setState(() {
        _result = null;
        _errorMessage = _friendlyError(e);
        _loading = false;
      });
    }
  }

  Future<void> _compareRegimes() async {
    if (!_formKey.currentState!.validate()) return;
    final regimeState = ref.read(taxRegimeProvider);
    final configs = await ref.read(publishedTaxLawConfigsProvider.future);
    final input = CitComputationInput(
      assessmentYear: regimeState.assessmentYear,
      turnover: _parse(_turnoverController.text),
      assessableProfit: _parse(_profitController.text),
    );
    final engine = ref.read(taxCalculatorEngineProvider);
    try {
      final legacy = engine.computeCit(
        input: input,
        selection: RegimeSelection.legacy,
        configs: configs,
      );
      final nta = engine.computeCit(
        input: input,
        selection: RegimeSelection.nta2025,
        configs: configs,
      );
      setState(() {
        _legacyComparison = legacy;
        _ntaComparison = nta;
      });
    } catch (e) {
      setState(() => _errorMessage = _friendlyError(e));
    }
  }

  Future<void> _saveScenario() async {
    if (_result == null) return;
    final regimeState = ref.read(taxRegimeProvider);
    await ref.read(taxScenarioStoreProvider.notifier).saveScenario(
          TaxScenarioRecord(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            taxType: 'cit',
            title:
                'CIT ${regimeState.assessmentYear} ${DateTime.now().toIso8601String().substring(0, 16)}',
            assessmentYear: regimeState.assessmentYear,
            regimeKey: _result!.regimeKey,
            totalTax: _result!.totalTax,
            payload: {
              'turnover': _parse(_turnoverController.text),
              'assessable_profit': _parse(_profitController.text),
              'fixed_assets_total': _parse(_fixedAssetsController.text),
            },
            createdAt: DateTime.now(),
          ),
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('CIT scenario saved successfully.')),
    );
  }

  Future<void> _exportResultCsv() async {
    final result = _result;
    if (result == null) return;
    final rows = <List<String>>[
      ['field', 'value'],
      ['tax_type', 'cit'],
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
      'tax_type': 'cit',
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
      'tax_type': 'CIT',
      'period': '$year',
      'amount_due': result.totalTax,
      'status': 'unpaid',
      'due_date': dueDate,
      'metadata': {
        'source': 'cit_dashboard',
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
    return Scaffold(
      appBar: AppBar(title: const Text('Company Income Tax')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            Card(
              child: ListTile(
                title: Text('Tax Year: ${regimeState.assessmentYear}'),
                subtitle: Text('Rule Version: ${regimeState.regimeKey}'),
              ),
            ),
            const SizedBox(height: 16),
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _turnoverController,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Annual Turnover (₦)'),
                    validator: (value) => _validateMoney(value),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _profitController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Assessable Profit (₦)'),
                    validator: (value) => _validateMoney(value),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _fixedAssetsController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Fixed Assets Total (₦)'),
                    validator: (value) =>
                        _validateMoney(value, required: false),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: _loading ? null : _runCalculation,
                  icon: const Icon(Icons.calculate_outlined),
                  label: Text(_loading ? 'Calculating...' : 'Calculate CIT'),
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
            const SizedBox(height: 16),
            if (_backendMessage != null) Text(_backendMessage!),
            if (_result != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CitSummaryTiles(result: _result!),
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
                    title: 'CIT Breakdown',
                    result: _result!,
                  ),
                ],
              ),
            if (_legacyComparison != null && _ntaComparison != null) ...[
              const SizedBox(height: 12),
              _CitComparisonCard(
                  legacy: _legacyComparison!, nta: _ntaComparison!),
            ],
            if (_errorMessage != null)
              Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.red),
              ),
          ],
        ),
      ),
    );
  }
}

String _escapeCsv(String value) {
  final escaped = value.replaceAll('"', '""');
  return '"$escaped"';
}

class _CitSummaryTiles extends StatelessWidget {
  const _CitSummaryTiles({required this.result});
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
        _CitTile(
            label: 'Total Tax',
            value: '₦${result.totalTax.toStringAsFixed(2)}'),
        _CitTile(
            label: 'Assessable Profit',
            value: '₦${result.taxableIncome.toStringAsFixed(2)}'),
        _CitTile(
            label: 'Effective Rate',
            value: '${effectiveRate.toStringAsFixed(2)}%'),
      ],
    );
  }
}

class _CitTile extends StatelessWidget {
  const _CitTile({required this.label, required this.value});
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

class _CitComparisonCard extends StatelessWidget {
  const _CitComparisonCard({required this.legacy, required this.nta});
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
