import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sabi_tax/src/shared/tax_engine/data/tax_law_config_repository.dart';
import 'package:sabi_tax/src/shared/tax_engine/domain/tax_engine_models.dart';
import 'package:sabi_tax/src/shared/tax_engine/engine/tax_calculator_engine.dart';
import 'package:sabi_tax/src/shared/tax_engine/providers/tax_regime_provider.dart';
import 'package:sabi_tax/src/shared/tax_engine/widgets/tax_explanation_layer.dart';

class PitWizardScreen extends ConsumerStatefulWidget {
  const PitWizardScreen({super.key});

  @override
  ConsumerState<PitWizardScreen> createState() => _PitWizardScreenState();
}

class _PitWizardScreenState extends ConsumerState<PitWizardScreen> {
  int _currentStep = 0;
  final _grossController = TextEditingController();
  final _rentController = TextEditingController();
  TaxComputationResult? _result;
  String? _backendMessage;
  String? _errorMessage;

  @override
  void dispose() {
    _grossController.dispose();
    _rentController.dispose();
    super.dispose();
  }

  double _parse(String value) => double.tryParse(value.replaceAll(',', '')) ?? 0;

  Future<void> _calculateTax() async {
    final regimeState = ref.read(taxRegimeProvider);
    final configs = await ref.read(publishedTaxLawConfigsProvider.future);
    final input = PitComputationInput(
      assessmentYear: regimeState.assessmentYear,
      annualGrossIncome: _parse(_grossController.text),
      annualRentPaid: _parse(_rentController.text),
    );

    final engine = ref.read(taxCalculatorEngineProvider);
    TaxComputationResult result;
    try {
      result = engine.computePit(
        input: input,
        selection: regimeState.regimeSelection,
        configs: configs,
      );
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _result = null;
      });
      return;
    }

    setState(() {
      _result = result;
      _backendMessage = null;
      _errorMessage = null;
    });

    try {
      final supabase = Supabase.instance.client;
      await supabase.functions.invoke(
        'pit-calculator',
        body: {
          'assessment_year': regimeState.assessmentYear,
          'regime_key': result.regimeKey,
          'gross_income': input.annualGrossIncome,
          'annual_rent_paid': input.annualRentPaid,
        },
      );
      setState(() {
        _backendMessage = 'Backend parity payload sent successfully.';
      });
    } catch (_) {
      setState(() {
        _backendMessage = 'Could not sync parity payload to backend yet.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final regimeState = ref.watch(taxRegimeProvider);
    final regimeNotifier = ref.read(taxRegimeProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('PIT Wizard')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Regime Control', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  TextFormField(
                    initialValue: regimeState.assessmentYear.toString(),
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Assessment Year'),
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
                      DropdownMenuItem(value: RegimeSelection.auto, child: Text('Auto')),
                      DropdownMenuItem(value: RegimeSelection.legacy, child: Text('Legacy')),
                      DropdownMenuItem(value: RegimeSelection.nta2025, child: Text('NTA 2025')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        regimeNotifier.setRegimeSelection(value);
                      }
                    },
                    decoration: const InputDecoration(labelText: 'Regime Selection'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Stepper(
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
                  decoration: const InputDecoration(labelText: 'Annual Gross Income (₦)'),
                  keyboardType: TextInputType.number,
                ),
              ),
              Step(
                title: const Text('Reliefs'),
                content: TextFormField(
                  controller: _rentController,
                  decoration: const InputDecoration(labelText: 'Annual Rent Paid (₦)'),
                  keyboardType: TextInputType.number,
                ),
              ),
              Step(
                title: const Text('Review'),
                content: const Text('Review entries and run computation.'),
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
          if (_result != null)
            TaxExplanationLayer(
              title: 'PIT Explanation Layer',
              result: _result!,
            ),
        ],
      ),
    );
  }
}
