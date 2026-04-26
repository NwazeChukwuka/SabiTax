import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sabi_tax/src/shared/tax_engine/data/tax_law_config_repository.dart';
import 'package:sabi_tax/src/shared/tax_engine/domain/tax_engine_models.dart';
import 'package:sabi_tax/src/shared/tax_engine/engine/tax_calculator_engine.dart';
import 'package:sabi_tax/src/shared/tax_engine/providers/tax_regime_provider.dart';
import 'package:sabi_tax/src/shared/tax_engine/widgets/tax_explanation_layer.dart';

class CitDashboardScreen extends ConsumerStatefulWidget {
  const CitDashboardScreen({super.key});

  @override
  ConsumerState<CitDashboardScreen> createState() => _CitDashboardScreenState();
}

class _CitDashboardScreenState extends ConsumerState<CitDashboardScreen> {
  final _turnoverController = TextEditingController();
  final _profitController = TextEditingController();
  TaxComputationResult? _result;
  String? _errorMessage;

  @override
  void dispose() {
    _turnoverController.dispose();
    _profitController.dispose();
    super.dispose();
  }

  double _parse(String value) => double.tryParse(value.replaceAll(',', '')) ?? 0;

  Future<void> _runCalculation() async {
    final regimeState = ref.read(taxRegimeProvider);
    final configs = await ref.read(publishedTaxLawConfigsProvider.future);
    final input = CitComputationInput(
      assessmentYear: regimeState.assessmentYear,
      turnover: _parse(_turnoverController.text),
      assessableProfit: _parse(_profitController.text),
    );
    try {
      final result = ref.read(taxCalculatorEngineProvider).computeCit(
            input: input,
            selection: regimeState.regimeSelection,
            configs: configs,
          );
      setState(() {
        _result = result;
        _errorMessage = null;
      });
    } catch (e) {
      setState(() {
        _result = null;
        _errorMessage = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final regimeState = ref.watch(taxRegimeProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('CIT Management')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            Card(
              child: ListTile(
                title: Text('Assessment Year: ${regimeState.assessmentYear}'),
                subtitle: Text('Regime: ${regimeState.regimeKey}'),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _turnoverController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Annual Turnover (₦)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _profitController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Assessable Profit (₦)'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _runCalculation,
              child: const Text('Run CIT Calculation'),
            ),
            const SizedBox(height: 16),
            if (_result != null)
              TaxExplanationLayer(
                title: 'CIT Explanation Layer',
                result: _result!,
              ),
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
