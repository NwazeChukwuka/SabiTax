import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'package:sabi_tax/src/features/auth/application/auth_providers.dart';
import 'package:sabi_tax/src/features/auth/application/settings_security_service.dart';
import 'package:sabi_tax/src/features/ai/application/ai_assistant_providers.dart';
import 'package:sabi_tax/src/features/billing/application/billing_providers.dart';
import 'package:sabi_tax/src/features/compliance/application/compliance_providers.dart';
import 'package:sabi_tax/src/features/documents/application/document_providers.dart';
import 'package:sabi_tax/src/features/home/application/landing_content_providers.dart';
import 'package:sabi_tax/src/features/improvements/application/workflow_providers.dart';
import 'package:sabi_tax/src/features/improvements/application/reconciliation_tenant_providers.dart';
import 'package:sabi_tax/src/features/improvements/application/import_evidence_providers.dart';
import 'package:sabi_tax/src/features/marketplace/application/marketplace_providers.dart';
import 'package:sabi_tax/src/features/financials/application/financial_providers.dart';
import 'package:sabi_tax/src/features/financials/presentation/create_invoice_screen.dart';
import 'package:sabi_tax/src/features/financials/presentation/request_invoice_screen.dart';
import 'package:sabi_tax/src/features/payroll/application/payroll_providers.dart';
import 'package:sabi_tax/src/features/tax_calculator/presentation/cit_dashboard_screen.dart';
import 'package:sabi_tax/src/features/tax_calculator/presentation/pit_wizard_screen.dart';
import 'package:sabi_tax/src/features/dashboard/presentation/sabitax_shell.dart';
import 'package:sabi_tax/src/shared/tax_engine/data/tax_law_config_repository.dart';
import 'package:sabi_tax/src/shared/tax_engine/domain/tax_engine_models.dart';
import 'package:sabi_tax/src/shared/tax_engine/engine/tax_calculator_engine.dart';
import 'package:sabi_tax/src/shared/tax_engine/providers/tax_regime_provider.dart';
import 'package:sabi_tax/src/shared/tax_engine/providers/tax_scenarios_provider.dart';
import 'package:sabi_tax/src/shared/tax_engine/widgets/tax_explanation_layer.dart';
import 'package:sabi_tax/src/shared/theme/theme_mode_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class GenericModuleScreen extends StatelessWidget {
  const GenericModuleScreen({
    super.key,
    required this.title,
    required this.menuKey,
    required this.body,
  });

  final String title;
  final String menuKey;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    return SabiTaxShell(
      pageTitle: title,
      activeMenuKey: menuKey,
      child: body,
    );
  }
}

class TaxCalculatorModuleScreen extends ConsumerStatefulWidget {
  const TaxCalculatorModuleScreen({super.key});

  @override
  ConsumerState<TaxCalculatorModuleScreen> createState() =>
      _TaxCalculatorModuleScreenState();
}

class _TaxCalculatorModuleScreenState
    extends ConsumerState<TaxCalculatorModuleScreen> {
  final _vatSuppliesController = TextEditingController();
  final _vatInputController = TextEditingController();
  final _cgtGainController = TextEditingController();
  final _payePayrollController = TextEditingController();
  final _whtVendorController = TextEditingController();
  final _levyProfitController = TextEditingController();
  final _etrTurnoverController = TextEditingController();
  final _fuelLitresController = TextEditingController();
  TaxComputationResult? _result;
  String? _error;
  String? _parityMessage;
  String? _lastComputedTaxType;

  @override
  void dispose() {
    _vatSuppliesController.dispose();
    _vatInputController.dispose();
    _cgtGainController.dispose();
    _payePayrollController.dispose();
    _whtVendorController.dispose();
    _levyProfitController.dispose();
    _etrTurnoverController.dispose();
    _fuelLitresController.dispose();
    super.dispose();
  }

  double _parse(String value) =>
      double.tryParse(value.replaceAll(',', '')) ?? 0.0;

  Future<void> _runVat() async {
    await _runComputation(
      taxType: 'vat',
      parityPayload: (regime, result) => {
        'assessment_year': regime.assessmentYear,
        'regime_key': result.regimeKey,
        'taxable_supplies': _parse(_vatSuppliesController.text),
        'input_vat': _parse(_vatInputController.text),
      },
      executor: (engine, configs, regime) => engine.computeVat(
        input: VatComputationInput(
          assessmentYear: regime.assessmentYear,
          taxableSupplies: _parse(_vatSuppliesController.text),
          inputVat: _parse(_vatInputController.text),
        ),
        selection: regime.regimeSelection,
        configs: configs,
      ),
    );
  }

  Future<void> _runCgt() async {
    await _runComputation(
      taxType: 'cgt',
      parityPayload: (regime, result) => {
        'assessment_year': regime.assessmentYear,
        'regime_key': result.regimeKey,
        'chargeable_gain': _parse(_cgtGainController.text),
      },
      executor: (engine, configs, regime) => engine.computeCgt(
        input: CgtComputationInput(
          assessmentYear: regime.assessmentYear,
          chargeableGain: _parse(_cgtGainController.text),
        ),
        selection: regime.regimeSelection,
        configs: configs,
      ),
    );
  }

  Future<void> _runPayeWht() async {
    await _runComputation(
      taxType: 'paye_wht',
      parityPayload: (regime, result) => {
        'assessment_year': regime.assessmentYear,
        'regime_key': result.regimeKey,
        'payroll_base': _parse(_payePayrollController.text),
        'vendor_payment_base': _parse(_whtVendorController.text),
        'assessable_profit': _parse(_levyProfitController.text),
        'turnover': _parse(_etrTurnoverController.text),
        'fuel_litres': _parse(_fuelLitresController.text),
      },
      executor: (engine, configs, regime) => engine.computePayeWht(
        input: PayeWhtComputationInput(
          assessmentYear: regime.assessmentYear,
          payrollBase: _parse(_payePayrollController.text),
          vendorPaymentBase: _parse(_whtVendorController.text),
          assessableProfit: _parse(_levyProfitController.text),
          turnover: _parse(_etrTurnoverController.text),
          fuelLitres: _parse(_fuelLitresController.text),
        ),
        selection: regime.regimeSelection,
        configs: configs,
      ),
    );
  }

  Future<void> _runComputation({
    required String taxType,
    required Map<String, dynamic> Function(
      TaxRegimeState regime,
      TaxComputationResult result,
    ) parityPayload,
    required TaxComputationResult Function(
      TaxCalculatorEngine engine,
      List<TaxLawConfigRecord> configs,
      TaxRegimeState regime,
    ) executor,
  }) async {
    try {
      final configs = await ref.read(publishedTaxLawConfigsProvider.future);
      final regime = ref.read(taxRegimeProvider);
      final engine = ref.read(taxCalculatorEngineProvider);
      final result = executor(engine, configs, regime);
      await _sendParityPayload(
          taxType: taxType, payload: parityPayload(regime, result));
      setState(() {
        _result = result;
        _error = null;
        _lastComputedTaxType = taxType;
      });
    } catch (e) {
      setState(() {
        _result = null;
        _error = e.toString();
      });
    }
  }

  Future<void> _sendParityPayload({
    required String taxType,
    required Map<String, dynamic> payload,
  }) async {
    try {
      await Supabase.instance.client.functions.invoke(
        'calculate-tax-health',
        body: {
          'tax_type': taxType,
          ...payload,
        },
      );
      setState(
          () => _parityMessage = 'Backend parity payload sent successfully.');
    } catch (_) {
      setState(() => _parityMessage =
          'Could not sync in the background. Your result is still ready.');
    }
  }

  Future<void> _exportResultCsv() async {
    final result = _result;
    if (result == null) return;
    final rows = <List<String>>[
      ['field', 'value'],
      ['tax_type', _lastComputedTaxType ?? 'unknown'],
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

  Future<void> _exportResultJson() async {
    final result = _result;
    if (result == null) return;
    final payload = {
      'tax_type': _lastComputedTaxType,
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
    final taxType = _lastComputedTaxType;
    if (result == null || taxType == null) return;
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
      'tax_type': taxType.toUpperCase(),
      'period': '$year',
      'amount_due': result.totalTax,
      'status': 'unpaid',
      'due_date': dueDate,
      'metadata': {
        'source': 'tax_calculator',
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
    final regime = ref.watch(taxRegimeProvider);
    final scenarios = ref.watch(taxScenarioStoreProvider);
    return GenericModuleScreen(
      title: 'Tax Calculator',
      menuKey: 'tax',
      body: ListView(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Assessment Year: ${regime.assessmentYear} • Regime: ${regime.regimeKey}',
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const PitWizardScreen()),
                    ),
                    child: const Text('Open PIT Wizard'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const CitDashboardScreen()),
                    ),
                    child: const Text('Open CIT Dashboard'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Saved Tax Scenarios',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  if (scenarios.isEmpty)
                    const Text(
                        'No saved scenarios yet. Save one from PIT or CIT.')
                  else
                    ...scenarios.take(6).map(
                          (item) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(item.title),
                            subtitle: Text(
                                '${item.taxType.toUpperCase()} • Year ${item.assessmentYear} • Regime ${item.regimeKey}'),
                            trailing:
                                Text('₦${item.totalTax.toStringAsFixed(2)}'),
                          ),
                        ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'VAT Calculator',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _vatSuppliesController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Taxable Supplies (₦)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _vatInputController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Input VAT Credit (₦)'),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: _runVat,
                    child: const Text('Compute VAT'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CGT Calculator',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _cgtGainController,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Chargeable Gain (₦)'),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: _runCgt,
                    child: const Text('Compute CGT'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PAYE, WHT, Development Levy, Fuel Surcharge, ETR Top-up',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _payePayrollController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Payroll Base for PAYE (₦)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _whtVendorController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Vendor Payment Base for WHT (₦)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _levyProfitController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Assessable Profit for Levy/ETR (₦)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _etrTurnoverController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Turnover for ETR Threshold Check (₦)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _fuelLitresController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Fuel Volume Subject to Surcharge (Litres)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: _runPayeWht,
                    child: const Text('Compute Full PAYE/WHT + Levies'),
                  ),
                ],
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
          if (_parityMessage != null) ...[
            const SizedBox(height: 8),
            Text(_parityMessage!),
          ],
          if (_result != null) ...[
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
                  onPressed: _exportResultJson,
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
              title: 'Computation Explanation',
              result: _result!,
            ),
          ],
        ],
      ),
    );
  }
}

class PayrollModuleScreen extends ConsumerStatefulWidget {
  const PayrollModuleScreen({super.key});

  @override
  ConsumerState<PayrollModuleScreen> createState() =>
      _PayrollModuleScreenState();
}

class _PayrollModuleScreenState extends ConsumerState<PayrollModuleScreen> {
  final _employeeNameController = TextEditingController();
  final _employeeEmailController = TextEditingController();
  final _salaryController = TextEditingController();
  final _taxIdController = TextEditingController();
  final _stateCodeController = TextEditingController();
  final _employmentTypeController = TextEditingController(text: 'full_time');
  final _pensionPercentController = TextEditingController(text: '0.08');
  DateTime _periodStart =
      DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _periodEnd = DateTime.now();
  bool _runningPayroll = false;
  String? _busyRunId;
  String? _busyRemittanceId;
  String _activePayrollSection = 'overview';

  @override
  void dispose() {
    _employeeNameController.dispose();
    _employeeEmailController.dispose();
    _salaryController.dispose();
    _taxIdController.dispose();
    _stateCodeController.dispose();
    _employmentTypeController.dispose();
    _pensionPercentController.dispose();
    super.dispose();
  }

  Future<void> _addEmployee() async {
    final name = _employeeNameController.text.trim();
    final salary = double.tryParse(_salaryController.text.trim()) ?? 0;
    if (name.isEmpty || salary <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter valid employee name and salary.')),
      );
      return;
    }

    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      final actorUserId = ref.read(currentUserProvider)?.id;
      if (orgId == null) throw Exception('No organization linked to user.');
      await ref.read(payrollServiceProvider).createEmployee(
            orgId: orgId,
            fullName: name,
            email: _employeeEmailController.text.trim().isEmpty
                ? null
                : _employeeEmailController.text.trim(),
            salaryMonthly: salary,
            taxId: _taxIdController.text.trim().isEmpty
                ? null
                : _taxIdController.text.trim(),
            stateCode: _stateCodeController.text.trim().isEmpty
                ? null
                : _stateCodeController.text.trim(),
            employmentType: _employmentTypeController.text.trim().isEmpty
                ? null
                : _employmentTypeController.text.trim(),
            pensionPercent:
                double.tryParse(_pensionPercentController.text.trim()) ?? 0.08,
            actorUserId: actorUserId,
          );
      _employeeNameController.clear();
      _employeeEmailController.clear();
      _salaryController.clear();
      _taxIdController.clear();
      _stateCodeController.clear();
      ref.read(payrollRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Employee added.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not add employee. Please try again.')),
      );
    }
  }

  Future<void> _runPayroll() async {
    setState(() => _runningPayroll = true);
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      final employees = await ref.read(employeesProvider.future);
      final taxConfigs = await ref.read(publishedTaxLawConfigsProvider.future);
      final regimeState = ref.read(taxRegimeProvider);
      final actorUserId = ref.read(currentUserProvider)?.id;
      if (orgId == null) throw Exception('No organization linked to user.');
      if (employees.isEmpty) {
        throw Exception('Add employees before running payroll.');
      }

      await ref.read(payrollServiceProvider).runPayroll(
            orgId: orgId,
            periodStart: _periodStart,
            periodEnd: _periodEnd,
            employees: employees.where((e) => e.status == 'active').toList(),
            assessmentYear: regimeState.assessmentYear,
            regimeSelection: regimeState.regimeSelection,
            taxConfigs: taxConfigs,
            actorUserId: actorUserId,
          );
      ref.read(payrollRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Payroll calculated. Review, approve, and post the run.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not run payroll. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _runningPayroll = false);
    }
  }

  Future<void> _exportPayslipsCsv(String runId) async {
    setState(() => _busyRunId = runId);
    try {
      final slips = await ref.read(payrollPayslipsByRunProvider(runId).future);
      if (slips.isEmpty) {
        throw Exception('No payslips found for selected run.');
      }

      final lines = <List<String>>[
        ['employee', 'gross_pay', 'paye_tax', 'net_pay'],
      ];
      for (final slip in slips) {
        lines.add([
          slip.employeeName ?? slip.employeeId,
          slip.grossPay.toStringAsFixed(2),
          slip.payeTax.toStringAsFixed(2),
          slip.netPay.toStringAsFixed(2),
        ]);
      }
      final csv = lines.map((row) => row.map(_escapeCsv).join(',')).join('\n');
      await Clipboard.setData(ClipboardData(text: csv));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payslip CSV copied to clipboard.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not export payslips. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _busyRunId = null);
    }
  }

  Future<void> _generatePayslipsPdf(PayrollRunRecord run) async {
    setState(() => _busyRunId = run.id);
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      if (orgId == null) throw Exception('No organization linked to user.');
      final path =
          await ref.read(payrollServiceProvider).generateAndUploadPayslipPack(
                orgId: orgId,
                run: run,
              );
      ref.read(payrollRefreshProvider.notifier).state++;
      ref.read(documentsRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Payslip PDF uploaded to Documents: $path')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not create payslip file. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _busyRunId = null);
    }
  }

  Future<void> _scheduleRemittance(PayrollRunRecord run) async {
    setState(() => _busyRunId = run.id);
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      if (orgId == null) throw Exception('No organization linked to user.');
      await ref.read(payrollServiceProvider).scheduleRemittanceForRun(
            orgId: orgId,
            run: run,
            actorUserId: ref.read(currentUserProvider)?.id,
          );
      ref.read(payrollRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Remittance scheduled.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not schedule remittance. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _busyRunId = null);
    }
  }

  Future<void> _markRemittanceSubmitted(String remittanceId) async {
    setState(() => _busyRemittanceId = remittanceId);
    try {
      await ref.read(payrollServiceProvider).markRemittanceSubmitted(
            remittanceId: remittanceId,
            actorUserId: ref.read(currentUserProvider)?.id,
          );
      ref.read(payrollRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Remittance marked as submitted.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not update remittance. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _busyRemittanceId = null);
    }
  }

  Future<void> _setRemittanceStatus({
    required String remittanceId,
    required String status,
  }) async {
    setState(() => _busyRemittanceId = remittanceId);
    try {
      await ref.read(payrollServiceProvider).setRemittanceStatus(
            remittanceId: remittanceId,
            status: status,
            actorUserId: ref.read(currentUserProvider)?.id,
          );
      ref.read(payrollRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Remittance status updated to $status.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not update remittance. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _busyRemittanceId = null);
    }
  }

  Future<bool> _confirmPayrollAction({
    required String title,
    required String message,
    required String actionLabel,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Widget _runStatusChip(String status) {
    Color? bg;
    IconData icon;
    switch (status) {
      case 'posted':
        bg = Colors.green.withValues(alpha: 0.15);
        icon = Icons.check_circle_outline;
        break;
      case 'approved':
        bg = Colors.blue.withValues(alpha: 0.15);
        icon = Icons.verified_outlined;
        break;
      default:
        bg = Colors.orange.withValues(alpha: 0.15);
        icon = Icons.hourglass_top_outlined;
    }
    return Chip(
      avatar: Icon(icon, size: 16),
      backgroundColor: bg,
      label: Text(status),
    );
  }

  Widget _remittanceStatusChip(String status) {
    Color? bg;
    IconData icon;
    switch (status) {
      case 'paid':
        bg = Colors.green.withValues(alpha: 0.15);
        icon = Icons.paid_outlined;
        break;
      case 'failed':
        bg = Colors.red.withValues(alpha: 0.15);
        icon = Icons.error_outline;
        break;
      case 'submitted':
        bg = Colors.blue.withValues(alpha: 0.15);
        icon = Icons.outbox_outlined;
        break;
      default:
        bg = Colors.orange.withValues(alpha: 0.15);
        icon = Icons.schedule_outlined;
    }
    return Chip(
      avatar: Icon(icon, size: 16),
      backgroundColor: bg,
      label: Text(status),
    );
  }

  Future<void> _setRunStatus({
    required String runId,
    required String status,
  }) async {
    setState(() => _busyRunId = runId);
    try {
      await ref.read(payrollServiceProvider).setPayrollRunStatus(
            runId: runId,
            status: status,
            actorUserId: ref.read(currentUserProvider)?.id,
          );
      ref.read(payrollRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Payroll run updated to $status.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not update payroll run. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _busyRunId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(payrollSummaryProvider);
    final runsAsync = ref.watch(payrollRunsProvider);
    final employeesAsync = ref.watch(employeesProvider);
    final remittancesAsync = ref.watch(payrollRemittancesProvider);
    final remittanceAlertAsync = ref.watch(payrollRemittanceAlertProvider);
    final payrollAuditAsync = ref.watch(payrollAuditLogsProvider);

    return GenericModuleScreen(
      title: 'Payroll',
      menuKey: 'payroll',
      body: ListView(
        children: [
          summaryAsync.when(
            data: (summary) => Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _MiniCard(
                    title: 'Total Employees',
                    value: '${summary.totalEmployees}'),
                _MiniCard(
                    title: 'Total Payroll',
                    value: _money(summary.totalPayroll)),
                _MiniCard(title: 'PAYE Due', value: _money(summary.payeDue)),
                _MiniCard(
                  title: 'Next Remittance',
                  value: summary.nextRemittanceDate ?? '-',
                ),
              ],
            ),
            loading: () => const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
            error: (error, _) => Card(
              child: const ListTile(
                  title: Text('Could not load payroll summary right now.')),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Overview'),
                    selected: _activePayrollSection == 'overview',
                    onSelected: (_) =>
                        setState(() => _activePayrollSection = 'overview'),
                  ),
                  ChoiceChip(
                    label: const Text('People'),
                    selected: _activePayrollSection == 'people',
                    onSelected: (_) =>
                        setState(() => _activePayrollSection = 'people'),
                  ),
                  ChoiceChip(
                    label: const Text('Runs'),
                    selected: _activePayrollSection == 'runs',
                    onSelected: (_) =>
                        setState(() => _activePayrollSection = 'runs'),
                  ),
                  ChoiceChip(
                    label: const Text('Remittances'),
                    selected: _activePayrollSection == 'remit',
                    onSelected: (_) =>
                        setState(() => _activePayrollSection = 'remit'),
                  ),
                  ChoiceChip(
                    label: const Text('Audit'),
                    selected: _activePayrollSection == 'audit',
                    onSelected: (_) =>
                        setState(() => _activePayrollSection = 'audit'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          remittanceAlertAsync.when(
            data: (alert) {
              if (alert.overdueCount == 0) {
                return const SizedBox.shrink();
              }
              return Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: ListTile(
                  leading: Icon(
                    Icons.warning_amber_outlined,
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                  title: Text(
                    '${alert.overdueCount} overdue remittance(s) • ${_money(alert.overdueAmount)} outstanding',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onErrorContainer,
                    ),
                  ),
                  subtitle: Text(
                    'Nearest missed due date: ${alert.nearestDueDate ?? '-'}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onErrorContainer,
                    ),
                  ),
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          remittanceAlertAsync.when(
            data: (alert) {
              if (alert.dueSoonCount == 0) return const SizedBox.shrink();
              return Card(
                color: Theme.of(context).colorScheme.secondaryContainer,
                child: ListTile(
                  leading: Icon(
                    Icons.schedule_outlined,
                    color: Theme.of(context).colorScheme.onSecondaryContainer,
                  ),
                  title: Text(
                    '${alert.dueSoonCount} remittance(s) due in 7 days • ${_money(alert.dueSoonAmount)}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          const SizedBox(height: 12),
          if (_activePayrollSection == 'overview' ||
              _activePayrollSection == 'people')
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('Employee Master',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        const Spacer(),
                        FilledButton(
                          onPressed: _addEmployee,
                          child: const Text('Add Employee'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _employeeNameController,
                            decoration:
                                const InputDecoration(labelText: 'Full Name'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _employeeEmailController,
                            decoration:
                                const InputDecoration(labelText: 'Email'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 170,
                          child: TextField(
                            controller: _salaryController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Monthly Salary'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 140,
                          child: TextField(
                            controller: _taxIdController,
                            decoration:
                                const InputDecoration(labelText: 'Tax ID'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        SizedBox(
                          width: 140,
                          child: TextField(
                            controller: _stateCodeController,
                            decoration:
                                const InputDecoration(labelText: 'State Code'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 170,
                          child: TextField(
                            controller: _employmentTypeController,
                            decoration: const InputDecoration(
                                labelText: 'Employment Type'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 170,
                          child: TextField(
                            controller: _pensionPercentController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Pension % (decimal)'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    employeesAsync.when(
                      data: (employees) {
                        if (employees.isEmpty) {
                          return const Text('No employees yet.');
                        }
                        return Column(
                          children: employees
                              .take(6)
                              .map(
                                (e) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(Icons.person_outline),
                                  title: Text(e.fullName),
                                  subtitle: Text(
                                      '${e.email ?? 'No email'} • ${e.employmentType ?? 'type n/a'} • ${e.stateCode ?? 'state n/a'}'),
                                  trailing: Text(_money(e.salaryMonthly)),
                                ),
                              )
                              .toList(),
                        );
                      },
                      loading: () => const SizedBox(
                        height: 60,
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (error, _) =>
                          const Text('Could not load employees right now.'),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          if (_activePayrollSection == 'overview' ||
              _activePayrollSection == 'runs')
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Payroll Audit Trail',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    payrollAuditAsync.when(
                      data: (rows) {
                        if (rows.isEmpty)
                          return const Text('No payroll actions logged yet.');
                        return Column(
                          children: rows.take(10).map((row) {
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(row.actionType),
                              subtitle: Text(
                                  '${row.targetEntity ?? '-'} ${row.targetId?.substring(0, 8) ?? ''} • ${row.createdAt.split('T').first}'),
                            );
                          }).toList(),
                        );
                      },
                      loading: () => const SizedBox(
                        height: 60,
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (_, __) => const Text(
                          'Could not load payroll audit logs right now.'),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('Payroll Runs',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      const Spacer(),
                      OutlinedButton(
                        onPressed: () async {
                          final start = await showDatePicker(
                            context: context,
                            initialDate: _periodStart,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                          );
                          if (start != null)
                            setState(() => _periodStart = start);
                        },
                        child: Text('Start: ${_date(_periodStart)}'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () async {
                          final end = await showDatePicker(
                            context: context,
                            initialDate: _periodEnd,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                          );
                          if (end != null) setState(() => _periodEnd = end);
                        },
                        child: Text('End: ${_date(_periodEnd)}'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: _runningPayroll ? null : _runPayroll,
                        child: Text(
                            _runningPayroll ? 'Running...' : 'Run Payroll'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  runsAsync.when(
                    data: (rows) {
                      if (rows.isEmpty) {
                        return const Text('No payroll runs yet.');
                      }
                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('Period')),
                            DataColumn(label: Text('Run Date')),
                            DataColumn(label: Text('Gross Payroll')),
                            DataColumn(label: Text('PAYE')),
                            DataColumn(label: Text('Net Pay')),
                            DataColumn(label: Text('Status')),
                            DataColumn(label: Text('Actions')),
                          ],
                          rows: rows
                              .map(
                                (row) => DataRow(cells: [
                                  DataCell(Text(
                                      '${row.periodStart} - ${row.periodEnd}')),
                                  DataCell(Text(
                                      row.executedAt?.split('T').first ?? '-')),
                                  DataCell(Text(_money(row.grossPay))),
                                  DataCell(Text(_money(row.totalTax))),
                                  DataCell(Text(_money(row.netPay))),
                                  DataCell(_runStatusChip(row.status)),
                                  DataCell(
                                    Row(
                                      children: [
                                        if (row.status == 'calculated')
                                          TextButton(
                                            onPressed: _busyRunId == row.id
                                                ? null
                                                : () async {
                                                    final ok =
                                                        await _confirmPayrollAction(
                                                      title:
                                                          'Approve Payroll Run?',
                                                      message:
                                                          'This confirms review is complete and prepares the run for posting.',
                                                      actionLabel: 'Approve',
                                                    );
                                                    if (!ok) return;
                                                    await _setRunStatus(
                                                      runId: row.id,
                                                      status: 'approved',
                                                    );
                                                  },
                                            child: const Text('Approve'),
                                          ),
                                        if (row.status == 'approved')
                                          TextButton(
                                            onPressed: _busyRunId == row.id
                                                ? null
                                                : () async {
                                                    final ok =
                                                        await _confirmPayrollAction(
                                                      title:
                                                          'Post Payroll Run?',
                                                      message:
                                                          'Posting creates accounting entries and locks this run.',
                                                      actionLabel: 'Post',
                                                    );
                                                    if (!ok) return;
                                                    await _setRunStatus(
                                                      runId: row.id,
                                                      status: 'posted',
                                                    );
                                                  },
                                            child: const Text('Post'),
                                          ),
                                        TextButton(
                                          onPressed: _busyRunId == row.id
                                              ? null
                                              : () =>
                                                  _exportPayslipsCsv(row.id),
                                          child: const Text('CSV'),
                                        ),
                                        TextButton(
                                          onPressed: _busyRunId == row.id
                                              ? null
                                              : () => _generatePayslipsPdf(row),
                                          child: Text(
                                            _busyRunId == row.id
                                                ? 'Working...'
                                                : 'PDF',
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: _busyRunId == row.id ||
                                                  row.status != 'posted'
                                              ? null
                                              : () => _scheduleRemittance(row),
                                          child: const Text('Remit'),
                                        ),
                                      ],
                                    ),
                                  ),
                                ]),
                              )
                              .toList(),
                        ),
                      );
                    },
                    loading: () => const SizedBox(
                      height: 80,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) =>
                        const Text('Could not load payroll runs right now.'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_activePayrollSection == 'overview' ||
              _activePayrollSection == 'remit')
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Remittance Schedule',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    remittancesAsync.when(
                      data: (rows) {
                        if (rows.isEmpty) {
                          return const Text(
                              'No remittances scheduled yet. Use "Remit" from a payroll run.');
                        }
                        return Column(
                          children: rows
                              .take(8)
                              .map(
                                (row) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    'Ref: ${row.reference ?? row.id.substring(0, 8).toUpperCase()}',
                                  ),
                                  subtitle: Text(
                                    'Due ${row.dueDate} • ${_money(row.amountDue)}',
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _remittanceStatusChip(row.status),
                                      const SizedBox(width: 8),
                                      if (row.status == 'pending')
                                        OutlinedButton(
                                          onPressed: _busyRemittanceId == row.id
                                              ? null
                                              : () async {
                                                  final ok =
                                                      await _confirmPayrollAction(
                                                    title:
                                                        'Mark Remittance Submitted?',
                                                    message:
                                                        'This indicates remittance has been submitted to the authority.',
                                                    actionLabel:
                                                        'Mark Submitted',
                                                  );
                                                  if (!ok) return;
                                                  await _markRemittanceSubmitted(
                                                      row.id);
                                                },
                                          child: Text(
                                            _busyRemittanceId == row.id
                                                ? '...'
                                                : 'Mark Submitted',
                                          ),
                                        ),
                                      if (row.status == 'submitted') ...[
                                        const SizedBox(width: 6),
                                        OutlinedButton(
                                          onPressed: _busyRemittanceId == row.id
                                              ? null
                                              : () async {
                                                  final ok =
                                                      await _confirmPayrollAction(
                                                    title:
                                                        'Mark Remittance Paid?',
                                                    message:
                                                        'Use this only after payment confirmation.',
                                                    actionLabel: 'Mark Paid',
                                                  );
                                                  if (!ok) return;
                                                  await _setRemittanceStatus(
                                                    remittanceId: row.id,
                                                    status: 'paid',
                                                  );
                                                },
                                          child: const Text('Mark Paid'),
                                        ),
                                      ],
                                      if (row.status == 'pending' ||
                                          row.status == 'submitted') ...[
                                        const SizedBox(width: 6),
                                        TextButton(
                                          onPressed: _busyRemittanceId == row.id
                                              ? null
                                              : () async {
                                                  final ok =
                                                      await _confirmPayrollAction(
                                                    title:
                                                        'Mark Remittance Failed?',
                                                    message:
                                                        'This flags the remittance as failed and requires follow-up.',
                                                    actionLabel: 'Mark Failed',
                                                  );
                                                  if (!ok) return;
                                                  await _setRemittanceStatus(
                                                    remittanceId: row.id,
                                                    status: 'failed',
                                                  );
                                                },
                                          child: const Text('Mark Failed'),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              )
                              .toList(),
                        );
                      },
                      loading: () => const SizedBox(
                        height: 60,
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (error, _) =>
                          const Text('Could not load remittances right now.'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class FilingsModuleScreen extends ConsumerStatefulWidget {
  const FilingsModuleScreen({super.key});

  @override
  ConsumerState<FilingsModuleScreen> createState() =>
      _FilingsModuleScreenState();
}

class _FilingsModuleScreenState extends ConsumerState<FilingsModuleScreen> {
  final Set<String> _selectedLiabilityIds = <String>{};
  String _bulkStatusTarget = 'ready';
  String _bulkEscalationTarget = 'normal';
  int _calendarMonthOffset = 0;
  bool _automationRunning = false;
  String _runModeFilter = 'all';
  String _runStatusFilter = 'all';
  int _historyLimit = 5;

  @override
  Widget build(BuildContext context) {
    final liabilitiesAsync = ref.watch(taxLiabilitiesProvider);
    final teamMembersAsync = ref.watch(teamMembersProvider);
    final automationRunsAsync = ref.watch(filingAutomationRunsProvider);
    Color filingStatusColor(String status) {
      switch (status) {
        case 'paid':
          return Colors.green;
        case 'submitted':
        case 'acknowledged':
          return Colors.blue;
        case 'rejected':
          return Colors.red;
        case 'ready':
          return Colors.deepPurple;
        default:
          return Colors.orange;
      }
    }

    Future<void> openFilingDrawer(TaxLiabilityRecord liability) async {
      final refController =
          TextEditingController(text: liability.filingReference ?? '');
      final noteController = TextEditingController();
      String nextStatus = liability.status;
      String evidenceType = 'receipt';
      String? evidenceReference;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.78,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${liability.taxType.toUpperCase()} Filing',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text('Period: ${liability.period} • Due: ${liability.dueDate}'),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: nextStatus,
                  decoration: const InputDecoration(labelText: 'Filing status'),
                  items: const [
                    DropdownMenuItem(value: 'draft', child: Text('Draft')),
                    DropdownMenuItem(value: 'ready', child: Text('Ready')),
                    DropdownMenuItem(
                        value: 'submitted', child: Text('Submitted')),
                    DropdownMenuItem(
                        value: 'acknowledged', child: Text('Acknowledged')),
                    DropdownMenuItem(value: 'paid', child: Text('Paid')),
                    DropdownMenuItem(
                        value: 'rejected', child: Text('Rejected')),
                  ],
                  onChanged: (value) => nextStatus = value ?? liability.status,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: refController,
                  decoration: const InputDecoration(
                      labelText: 'Portal Reference (optional)'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: evidenceType,
                        decoration:
                            const InputDecoration(labelText: 'Evidence Type'),
                        items: const [
                          DropdownMenuItem(
                              value: 'receipt', child: Text('Receipt')),
                          DropdownMenuItem(
                              value: 'ack_letter',
                              child: Text('Acknowledgement Letter')),
                          DropdownMenuItem(
                              value: 'portal_screenshot',
                              child: Text('Portal Screenshot')),
                        ],
                        onChanged: (value) => evidenceType = value ?? 'receipt',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        decoration: const InputDecoration(
                            labelText: 'Evidence Reference'),
                        onChanged: (value) => evidenceReference = value.trim(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ref.watch(teamMembersProvider).when(
                      data: (members) {
                        final selected = liability.assignedTo;
                        return DropdownButtonFormField<String>(
                          initialValue: members
                                  .any((m) => m['id']?.toString() == selected)
                              ? selected
                              : null,
                          decoration: const InputDecoration(
                              labelText: 'Assigned Owner'),
                          items: members
                              .map(
                                (member) => DropdownMenuItem<String>(
                                  value: member['id']?.toString(),
                                  child: Text(
                                    (member['full_name'] ??
                                            member['email'] ??
                                            member['id'])
                                        .toString(),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) async {
                            if (value == null || value.isEmpty) return;
                            await ref
                                .read(financialsServiceProvider)
                                .bulkAssignFilings(
                              liabilityIds: [liability.id],
                              assigneeUserId: value,
                            );
                            ref.read(filingRefreshProvider.notifier).state++;
                          },
                        );
                      },
                      loading: () => const SizedBox(
                        height: 40,
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (_, __) => const Text(
                          'Could not load team members for assignment.'),
                    ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteController,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                      labelText: 'Action note (saved in activity log)'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    FilledButton(
                      onPressed: () async {
                        await ref
                            .read(financialsServiceProvider)
                            .updateFilingStatus(
                              liabilityId: liability.id,
                              status: nextStatus,
                              filingReference: refController.text.trim().isEmpty
                                  ? null
                                  : refController.text.trim(),
                            );
                        if ((evidenceReference ?? '').isNotEmpty ||
                            noteController.text.trim().isNotEmpty) {
                          await ref
                              .read(financialsServiceProvider)
                              .addFilingEvidence(
                                liabilityId: liability.id,
                                evidenceType: evidenceType,
                                referenceNo: evidenceReference,
                                note: noteController.text.trim().isEmpty
                                    ? null
                                    : noteController.text.trim(),
                              );
                        }
                        ref.read(filingRefreshProvider.notifier).state++;
                        if (!context.mounted) return;
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Filing workflow updated.')),
                        );
                      },
                      child: const Text('Save Workflow Update'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Evidence',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ref.watch(filingEvidenceProvider(liability.id)).when(
                        data: (items) => items.isEmpty
                            ? const Text('No filing evidence attached yet.')
                            : ListView.builder(
                                itemCount: items.length,
                                itemBuilder: (_, index) {
                                  final item = items[index];
                                  return ListTile(
                                    dense: true,
                                    title: Text(
                                        item.evidenceType.replaceAll('_', ' ')),
                                    subtitle: Text(
                                        '${item.referenceNo ?? '-'} • ${item.createdAt}'),
                                  );
                                },
                              ),
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (_, __) =>
                            const Text('Could not load filing evidence.'),
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Activity Timeline',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ref
                      .watch(filingActivityLogsProvider(liability.id))
                      .when(
                        data: (items) => items.isEmpty
                            ? const Text('No filing activity logged yet.')
                            : ListView.builder(
                                itemCount: items.length,
                                itemBuilder: (_, index) {
                                  final item = items[index];
                                  return ListTile(
                                    dense: true,
                                    title: Text(item.message),
                                    subtitle: Text(
                                        '${item.eventType.replaceAll('_', ' ')} • ${item.createdAt}'),
                                  );
                                },
                              ),
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (_, __) =>
                            const Text('Could not load filing timeline.'),
                      ),
                ),
              ],
            ),
          ),
        ),
      );
      refController.dispose();
      noteController.dispose();
    }

    return GenericModuleScreen(
      title: 'Filings',
      menuKey: 'filings',
      body: ListView(
        children: [
          liabilitiesAsync.when(
            data: (rows) {
              final now = DateTime.now();
              final today = DateTime(now.year, now.month, now.day);
              final pending = rows
                  .where((row) =>
                      row.status != 'paid' && row.status != 'submitted')
                  .length;
              final submittedThisMonth = rows.where((row) {
                final due = DateTime.tryParse(row.dueDate);
                if (due == null) return false;
                return (row.status == 'submitted' || row.status == 'paid') &&
                    due.year == now.year &&
                    due.month == now.month;
              }).length;
              final atRisk = rows.where((row) {
                final due = DateTime.tryParse(row.dueDate);
                if (due == null) return false;
                final normalized = DateTime(due.year, due.month, due.day);
                final diff = normalized.difference(today).inDays;
                return row.status != 'paid' &&
                    row.status != 'submitted' &&
                    diff >= 0 &&
                    diff <= 7;
              }).length;
              final compliantCount = rows
                  .where((row) =>
                      row.status == 'paid' || row.status == 'submitted')
                  .length;
              final complianceRate = rows.isEmpty
                  ? 0
                  : ((compliantCount / rows.length) * 100).round();
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _MiniCard(title: 'Pending Filings', value: '$pending'),
                  _MiniCard(
                      title: 'Submitted This Month',
                      value: '$submittedThisMonth'),
                  _MiniCard(title: 'At-Risk Deadlines', value: '$atRisk'),
                  _MiniCard(
                      title: 'Compliance Rate', value: '$complianceRate%'),
                ],
              );
            },
            loading: () => Wrap(
              spacing: 10,
              runSpacing: 10,
              children: const [
                _MiniCard(title: 'Pending Filings', value: '...'),
                _MiniCard(title: 'Submitted This Month', value: '...'),
                _MiniCard(title: 'At-Risk Deadlines', value: '...'),
                _MiniCard(title: 'Compliance Rate', value: '...'),
              ],
            ),
            error: (_, __) => Wrap(
              spacing: 10,
              runSpacing: 10,
              children: const [
                _MiniCard(title: 'Pending Filings', value: '-'),
                _MiniCard(title: 'Submitted This Month', value: '-'),
                _MiniCard(title: 'At-Risk Deadlines', value: '-'),
                _MiniCard(title: 'Compliance Rate', value: '-'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: liabilitiesAsync.when(
                      data: (rows) {
                        final pending = rows
                            .where((row) =>
                                row.status != 'paid' &&
                                row.status != 'submitted')
                            .toList()
                          ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
                        if (pending.isEmpty) {
                          return const ListTile(
                            title: Text('No pending filing tasks'),
                            subtitle: Text(
                                'Upcoming filing milestones will be generated from liabilities and due dates.'),
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Filing Queue',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 8),
                            ...pending.take(4).map(
                                  (item) => ListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    leading: const Icon(Icons.schedule),
                                    title: Text(
                                        '${item.taxType.toUpperCase()} - ${item.period}'),
                                    subtitle: Text('Due ${item.dueDate}'),
                                    trailing: Text(
                                        '₦${item.amountDue.toStringAsFixed(2)}'),
                                  ),
                                ),
                          ],
                        );
                      },
                      loading: () => const SizedBox(
                        height: 80,
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (_, __) =>
                          const Text('Could not load filing queue right now.'),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest
                            .withValues(alpha: 0.35),
                      ),
                      child: liabilitiesAsync.when(
                        data: (rows) {
                          final upcoming = rows
                              .where((row) =>
                                  row.status != 'paid' &&
                                  row.status != 'submitted')
                              .toList()
                            ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'What\'s Next',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 8),
                              if (upcoming.isEmpty)
                                const Text(
                                    'No pending liabilities found. New filings will appear here automatically.')
                              else
                                ...upcoming.take(4).map(
                                      (item) => Text(
                                        '${item.taxType.toUpperCase()} for ${item.period} due ${item.dueDate}',
                                      ),
                                    ),
                            ],
                          );
                        },
                        loading: () => const Text('Loading filing actions...'),
                        error: (_, __) => const Text(
                            'Could not load filing action priorities.'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: liabilitiesAsync.when(
                data: (rows) {
                  final now = DateTime.now();
                  final activeMonth =
                      DateTime(now.year, now.month + _calendarMonthOffset, 1);
                  final firstDay =
                      DateTime(activeMonth.year, activeMonth.month, 1);
                  final startWeekdayOffset = firstDay.weekday % 7;
                  final daysInMonth =
                      DateTime(activeMonth.year, activeMonth.month + 1, 0).day;
                  final monthDueCounts = <int, int>{};
                  for (final item in rows) {
                    final due = DateTime.tryParse(item.dueDate);
                    if (due == null ||
                        due.year != activeMonth.year ||
                        due.month != activeMonth.month) {
                      continue;
                    }
                    monthDueCounts[due.day] =
                        (monthDueCounts[due.day] ?? 0) + 1;
                  }
                  final totalCells =
                      (((startWeekdayOffset + daysInMonth) / 7).ceil()) * 7;
                  final timelineRows = rows
                      .where((item) => item.status != 'paid')
                      .toList()
                    ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Deadline Calendar (Next Items)',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => setState(() =>
                                _calendarMonthOffset =
                                    _calendarMonthOffset - 1),
                            icon: const Icon(Icons.chevron_left),
                          ),
                          Text(
                            '${firstDay.year}-${firstDay.month.toString().padLeft(2, '0')}',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          IconButton(
                            onPressed: () => setState(() =>
                                _calendarMonthOffset =
                                    _calendarMonthOffset + 1),
                            icon: const Icon(Icons.chevron_right),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () =>
                                setState(() => _calendarMonthOffset = 0),
                            child: const Text('Jump to Current Month'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: totalCells,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          childAspectRatio: 1.45,
                        ),
                        itemBuilder: (_, index) {
                          final dayNum = index - startWeekdayOffset + 1;
                          if (dayNum < 1 || dayNum > daysInMonth) {
                            return const SizedBox.shrink();
                          }
                          final count = monthDueCounts[dayNum] ?? 0;
                          return Container(
                            margin: const EdgeInsets.all(2),
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              color: count > 0
                                  ? Colors.orange.withAlpha(24)
                                  : Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('$dayNum',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                                if (count > 0)
                                  Text(
                                    '$count due',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      if (timelineRows.isEmpty)
                        const Text('No upcoming filing deadlines.')
                      else
                        ...timelineRows.take(8).map(
                              (item) => ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.event_note_outlined),
                                title: Text(
                                    '${item.taxType.toUpperCase()} • ${item.period}'),
                                subtitle: Text('Due ${item.dueDate}'),
                                trailing: Chip(
                                  label: Text(item.status.replaceAll('_', ' ')),
                                  backgroundColor:
                                      filingStatusColor(item.status)
                                          .withAlpha(24),
                                ),
                              ),
                            ),
                    ],
                  );
                },
                loading: () => const SizedBox(
                  height: 80,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, __) =>
                    const Text('Could not load deadline calendar.'),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: liabilitiesAsync.when(
                data: (rows) {
                  final ownerMap = teamMembersAsync.maybeWhen(
                    data: (members) => {
                      for (final item in members)
                        item['id']?.toString() ?? '':
                            (item['full_name'] ?? item['email'] ?? item['id'])
                                .toString(),
                    },
                    orElse: () => const <String, String>{},
                  );
                  if (rows.isEmpty) {
                    return const Text(
                        'No filing liabilities found yet. Generate tax liabilities to populate this table.');
                  }
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: [
                        DataColumn(
                          label: Checkbox(
                            value: rows.isNotEmpty &&
                                _selectedLiabilityIds.length == rows.length,
                            onChanged: (value) {
                              setState(() {
                                if (value == true) {
                                  _selectedLiabilityIds
                                    ..clear()
                                    ..addAll(rows.map((item) => item.id));
                                } else {
                                  _selectedLiabilityIds.clear();
                                }
                              });
                            },
                          ),
                        ),
                        DataColumn(label: Text('Tax Type')),
                        DataColumn(label: Text('Period')),
                        DataColumn(label: Text('Amount Due')),
                        DataColumn(label: Text('Status')),
                        DataColumn(label: Text('Escalation')),
                        DataColumn(label: Text('Due Date')),
                        DataColumn(label: Text('Owner')),
                        DataColumn(label: Text('Reference')),
                        DataColumn(label: Text('Actions')),
                      ],
                      rows: rows
                          .map(
                            (row) => DataRow(
                              cells: [
                                DataCell(
                                  Checkbox(
                                    value:
                                        _selectedLiabilityIds.contains(row.id),
                                    onChanged: (value) {
                                      setState(() {
                                        if (value == true) {
                                          _selectedLiabilityIds.add(row.id);
                                        } else {
                                          _selectedLiabilityIds.remove(row.id);
                                        }
                                      });
                                    },
                                  ),
                                ),
                                DataCell(Text(row.taxType.toUpperCase())),
                                DataCell(Text(row.period)),
                                DataCell(Text(
                                    '₦${row.amountDue.toStringAsFixed(2)}')),
                                DataCell(
                                  Chip(
                                    backgroundColor:
                                        filingStatusColor(row.status)
                                            .withAlpha(32),
                                    label:
                                        Text(row.status.replaceAll('_', ' ')),
                                  ),
                                ),
                                DataCell(
                                  Chip(
                                    label: Text(row.escalationLevel
                                        .replaceAll('_', ' ')),
                                    backgroundColor:
                                        row.escalationLevel == 'critical'
                                            ? Colors.red.withAlpha(25)
                                            : row.escalationLevel == 'high'
                                                ? Colors.orange.withAlpha(25)
                                                : Colors.blueGrey.withAlpha(25),
                                  ),
                                ),
                                DataCell(Text(row.dueDate)),
                                DataCell(
                                  Text(
                                    row.assignedTo == null
                                        ? '-'
                                        : (ownerMap[row.assignedTo!] ??
                                            row.assignedTo!.substring(
                                              0,
                                              row.assignedTo!.length < 8
                                                  ? row.assignedTo!.length
                                                  : 8,
                                            )),
                                  ),
                                ),
                                DataCell(Text(row.filingReference ?? '-')),
                                DataCell(
                                  OutlinedButton(
                                    onPressed: () => openFilingDrawer(row),
                                    child: const Text('Manage'),
                                  ),
                                ),
                              ],
                            ),
                          )
                          .toList(),
                    ),
                  );
                },
                loading: () => const SizedBox(
                  height: 80,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) =>
                    const Text('Could not load filings right now.'),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Text('Bulk Actions',
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<String>(
                      initialValue: _bulkStatusTarget,
                      decoration:
                          const InputDecoration(labelText: 'Set status'),
                      items: const [
                        DropdownMenuItem(value: 'ready', child: Text('Ready')),
                        DropdownMenuItem(
                            value: 'submitted', child: Text('Submitted')),
                        DropdownMenuItem(
                            value: 'acknowledged', child: Text('Acknowledged')),
                        DropdownMenuItem(value: 'paid', child: Text('Paid')),
                        DropdownMenuItem(
                            value: 'rejected', child: Text('Rejected')),
                      ],
                      onChanged: (value) =>
                          setState(() => _bulkStatusTarget = value ?? 'ready'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<String>(
                      initialValue: _bulkEscalationTarget,
                      decoration:
                          const InputDecoration(labelText: 'Escalation level'),
                      items: const [
                        DropdownMenuItem(
                            value: 'normal', child: Text('Normal')),
                        DropdownMenuItem(value: 'high', child: Text('High')),
                        DropdownMenuItem(
                            value: 'critical', child: Text('Critical')),
                      ],
                      onChanged: (value) => setState(
                          () => _bulkEscalationTarget = value ?? 'normal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: _selectedLiabilityIds.isEmpty
                        ? null
                        : () async {
                            final selectedCount = _selectedLiabilityIds.length;
                            await ref
                                .read(financialsServiceProvider)
                                .bulkUpdateFilingStatus(
                                  liabilityIds: _selectedLiabilityIds.toList(),
                                  status: _bulkStatusTarget,
                                );
                            ref.read(filingRefreshProvider.notifier).state++;
                            if (!mounted) return;
                            setState(() => _selectedLiabilityIds.clear());
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                    'Updated $selectedCount filings to ${_bulkStatusTarget.replaceAll('_', ' ')}.'),
                              ),
                            );
                          },
                    child: Text('Apply (${_selectedLiabilityIds.length})'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: _selectedLiabilityIds.isEmpty
                        ? null
                        : () async {
                            final selectedCount = _selectedLiabilityIds.length;
                            await ref
                                .read(financialsServiceProvider)
                                .bulkSetFilingEscalation(
                                  liabilityIds: _selectedLiabilityIds.toList(),
                                  escalationLevel: _bulkEscalationTarget,
                                );
                            ref.read(filingRefreshProvider.notifier).state++;
                            if (!mounted) return;
                            setState(() => _selectedLiabilityIds.clear());
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                    'Escalation updated for $selectedCount filings.'),
                              ),
                            );
                          },
                    child: Text('Escalate (${_selectedLiabilityIds.length})'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: _selectedLiabilityIds.isEmpty
                        ? null
                        : () async {
                            final members =
                                await ref.read(teamMembersProvider.future);
                            if (!mounted || members.isEmpty) return;
                            String? selectedAssignee =
                                members.first['id']?.toString();
                            final shouldAssign = await showDialog<bool>(
                              context: context,
                              builder: (dialogContext) => AlertDialog(
                                title: const Text('Assign Selected Filings'),
                                content: DropdownButtonFormField<String>(
                                  initialValue: selectedAssignee,
                                  items: members
                                      .map(
                                        (member) => DropdownMenuItem<String>(
                                          value: member['id']?.toString(),
                                          child: Text(
                                            (member['full_name'] ??
                                                    member['email'] ??
                                                    member['id'])
                                                .toString(),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (value) =>
                                      selectedAssignee = value,
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(dialogContext).pop(false),
                                    child: const Text('Cancel'),
                                  ),
                                  FilledButton(
                                    onPressed: () =>
                                        Navigator.of(dialogContext).pop(true),
                                    child: const Text('Assign'),
                                  ),
                                ],
                              ),
                            );
                            if (shouldAssign != true ||
                                selectedAssignee == null ||
                                selectedAssignee!.isEmpty) {
                              return;
                            }
                            final selectedCount = _selectedLiabilityIds.length;
                            await ref
                                .read(financialsServiceProvider)
                                .bulkAssignFilings(
                                  liabilityIds: _selectedLiabilityIds.toList(),
                                  assigneeUserId: selectedAssignee!,
                                );
                            ref.read(filingRefreshProvider.notifier).state++;
                            if (!mounted) return;
                            setState(() => _selectedLiabilityIds.clear());
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content:
                                    Text('Assigned $selectedCount filings.'),
                              ),
                            );
                          },
                    child: Text('Assign (${_selectedLiabilityIds.length})'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _automationRunning
                        ? null
                        : () async {
                            setState(() => _automationRunning = true);
                            try {
                              final orgId =
                                  await ref.read(currentOrgIdProvider.future);
                              if (orgId == null || orgId.isEmpty) return;
                              final count = await ref
                                  .read(financialsServiceProvider)
                                  .autoEscalateFilings(orgId: orgId);
                              ref.read(filingRefreshProvider.notifier).state++;
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text(
                                        'Filing automation sweep completed ($count actions).')),
                              );
                            } catch (_) {
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content:
                                        Text('Filing automation run failed.')),
                              );
                            } finally {
                              if (mounted) {
                                setState(() => _automationRunning = false);
                              }
                            }
                          },
                    icon: const Icon(Icons.auto_fix_high),
                    label: Text(
                      _automationRunning
                          ? 'Running...'
                          : 'Run Filing Automation',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: automationRunsAsync.when(
                data: (runs) {
                  if (runs.isEmpty) {
                    return const Text(
                        'No filing automation runs recorded yet. Run filing automation to populate history.');
                  }
                  final latest = runs.first;
                  final successRuns =
                      runs.where((run) => run.runStatus == 'success').toList();
                  final failureRuns =
                      runs.where((run) => run.runStatus == 'failed').toList();
                  final latestSuccess =
                      successRuns.isEmpty ? null : successRuns.first;
                  final latestFailure =
                      failureRuns.isEmpty ? null : failureRuns.first;
                  String? staleWarning;
                  if (latestSuccess != null) {
                    final at = DateTime.tryParse(latestSuccess.createdAt);
                    if (at != null) {
                      final delta = DateTime.now().difference(at);
                      if (delta.inHours > 24) {
                        staleWarning =
                            'Automation is stale. Last successful run was ${delta.inHours} hours ago.';
                      }
                    }
                  } else {
                    staleWarning = 'No successful automation run recorded yet.';
                  }
                  final sevenDaysAgo =
                      DateTime.now().subtract(const Duration(days: 7));
                  final runsLast7Days = runs.where((run) {
                    final runAt = DateTime.tryParse(run.createdAt);
                    return runAt != null && runAt.isAfter(sevenDaysAgo);
                  }).length;
                  final successRate = runs.isEmpty
                      ? 0
                      : ((successRuns.length / runs.length) * 100).round();
                  final filteredRuns = runs.where((run) {
                    final modeOk = _runModeFilter == 'all' ||
                        run.runMode == _runModeFilter;
                    final statusOk = _runStatusFilter == 'all' ||
                        run.runStatus == _runStatusFilter;
                    return modeOk && statusOk;
                  }).toList();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Filing Automation History',
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Latest: ${latest.createdAt} • mode: ${latest.runMode} • reminders: ${latest.remindersCreated} • escalations: ${latest.escalationsChanged}',
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Chip(
                            avatar:
                                const Icon(Icons.verified_outlined, size: 16),
                            label: Text('Success Rate: $successRate%'),
                          ),
                          Chip(
                            avatar:
                                const Icon(Icons.date_range_outlined, size: 16),
                            label: Text('Runs (7d): $runsLast7Days'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SizedBox(
                            width: 170,
                            child: DropdownButtonFormField<String>(
                              initialValue: _runModeFilter,
                              decoration:
                                  const InputDecoration(labelText: 'Mode'),
                              items: const [
                                DropdownMenuItem(
                                    value: 'all', child: Text('All Modes')),
                                DropdownMenuItem(
                                    value: 'manual', child: Text('Manual')),
                                DropdownMenuItem(
                                    value: 'scheduled',
                                    child: Text('Scheduled')),
                              ],
                              onChanged: (value) => setState(
                                  () => _runModeFilter = value ?? 'all'),
                            ),
                          ),
                          SizedBox(
                            width: 180,
                            child: DropdownButtonFormField<String>(
                              initialValue: _runStatusFilter,
                              decoration:
                                  const InputDecoration(labelText: 'Status'),
                              items: const [
                                DropdownMenuItem(
                                    value: 'all', child: Text('All Statuses')),
                                DropdownMenuItem(
                                    value: 'success', child: Text('Success')),
                                DropdownMenuItem(
                                    value: 'failed', child: Text('Failed')),
                              ],
                              onChanged: (value) => setState(
                                  () => _runStatusFilter = value ?? 'all'),
                            ),
                          ),
                          SizedBox(
                            width: 170,
                            child: DropdownButtonFormField<int>(
                              initialValue: _historyLimit,
                              decoration:
                                  const InputDecoration(labelText: 'Rows'),
                              items: const [
                                DropdownMenuItem(
                                    value: 5, child: Text('Last 5')),
                                DropdownMenuItem(
                                    value: 10, child: Text('Last 10')),
                                DropdownMenuItem(
                                    value: 20, child: Text('Last 20')),
                              ],
                              onChanged: (value) =>
                                  setState(() => _historyLimit = value ?? 5),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: filteredRuns.isEmpty
                                ? null
                                : () async {
                                    final csv = StringBuffer()
                                      ..writeln(
                                          'created_at,run_mode,run_status,reminders_created,escalations_changed,triggered_by,error_message');
                                    String esc(String value) =>
                                        '"${value.replaceAll('"', '""')}"';
                                    for (final run
                                        in filteredRuns.take(_historyLimit)) {
                                      csv.writeln([
                                        esc(run.createdAt),
                                        esc(run.runMode),
                                        esc(run.runStatus),
                                        run.remindersCreated.toString(),
                                        run.escalationsChanged.toString(),
                                        esc(run.triggeredBy ?? ''),
                                        esc(run.errorMessage ?? ''),
                                      ].join(','));
                                    }
                                    await Clipboard.setData(
                                        ClipboardData(text: csv.toString()));
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                            'Automation history CSV copied (${filteredRuns.take(_historyLimit).length} rows).'),
                                      ),
                                    );
                                  },
                            icon: const Icon(Icons.download_outlined),
                            label: const Text('Export CSV'),
                          ),
                          OutlinedButton.icon(
                            onPressed: filteredRuns.isEmpty
                                ? null
                                : () async {
                                    final csv = StringBuffer()
                                      ..writeln(
                                          'created_at,run_mode,run_status,reminders_created,escalations_changed,triggered_by,error_message');
                                    String esc(String value) =>
                                        '"${value.replaceAll('"', '""')}"';
                                    final exportRows = filteredRuns
                                        .take(_historyLimit)
                                        .toList();
                                    for (final run in exportRows) {
                                      csv.writeln([
                                        esc(run.createdAt),
                                        esc(run.runMode),
                                        esc(run.runStatus),
                                        run.remindersCreated.toString(),
                                        run.escalationsChanged.toString(),
                                        esc(run.triggeredBy ?? ''),
                                        esc(run.errorMessage ?? ''),
                                      ].join(','));
                                    }
                                    final bytes = utf8.encode(csv.toString());
                                    final now = DateTime.now();
                                    final stamp =
                                        '${now.year.toString().padLeft(4, '0')}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';
                                    final fileName =
                                        'filing_automation_history_${stamp}.csv';
                                    await Share.shareXFiles(
                                      [
                                        XFile.fromData(
                                          bytes,
                                          mimeType: 'text/csv',
                                          name: fileName,
                                        ),
                                      ],
                                      text: 'Filing automation history export',
                                      subject:
                                          'SabiTax Filing Automation History',
                                    );
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                            'CSV file prepared for download/share (${exportRows.length} rows).'),
                                      ),
                                    );
                                  },
                            icon: const Icon(Icons.file_download_outlined),
                            label: const Text('Download File'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (staleWarning != null)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.orange.withAlpha(24),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(staleWarning),
                        ),
                      if (latestSuccess != null)
                        Text(
                          'Last success: ${latestSuccess.createdAt} (${latestSuccess.runMode})',
                        ),
                      if (latestFailure != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Last failure: ${latestFailure.createdAt} (${latestFailure.runMode})',
                          style: const TextStyle(color: Colors.red),
                        ),
                        if (latestFailure.errorMessage != null &&
                            latestFailure.errorMessage!.isNotEmpty)
                          Text(
                            'Failure reason: ${latestFailure.errorMessage}',
                            style: const TextStyle(color: Colors.red),
                          ),
                      ],
                      if (latestFailure != null)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: OutlinedButton.icon(
                            onPressed: _automationRunning
                                ? null
                                : () async {
                                    setState(() => _automationRunning = true);
                                    try {
                                      final orgId = await ref
                                          .read(currentOrgIdProvider.future);
                                      if (orgId == null || orgId.isEmpty)
                                        return;
                                      final count = await ref
                                          .read(financialsServiceProvider)
                                          .autoEscalateFilings(orgId: orgId);
                                      ref
                                          .read(filingRefreshProvider.notifier)
                                          .state++;
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                            content: Text(
                                                'Retry completed ($count actions).')),
                                      );
                                    } finally {
                                      if (mounted) {
                                        setState(
                                            () => _automationRunning = false);
                                      }
                                    }
                                  },
                            icon: const Icon(Icons.refresh),
                            label: const Text('Retry Last Failed Run'),
                          ),
                        ),
                      const SizedBox(height: 8),
                      ...filteredRuns.take(_historyLimit).map(
                            (run) => ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                  '${run.runMode.toUpperCase()} • ${run.runStatus.toUpperCase()} • reminders ${run.remindersCreated}, escalations ${run.escalationsChanged}'),
                              subtitle: Text(run.createdAt),
                            ),
                          ),
                    ],
                  );
                },
                loading: () => const SizedBox(
                  height: 70,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, __) =>
                    const Text('Could not load filing automation history.'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AiAssistantModuleScreen extends ConsumerStatefulWidget {
  const AiAssistantModuleScreen({super.key});

  @override
  ConsumerState<AiAssistantModuleScreen> createState() =>
      _AiAssistantModuleScreenState();
}

class _AiAssistantModuleScreenState
    extends ConsumerState<AiAssistantModuleScreen> {
  final _messageController = TextEditingController();
  final _conversationSearchController = TextEditingController();
  final _retentionDaysController = TextEditingController(text: '30');
  final _costCapController = TextEditingController(text: '10000');
  final _alertThresholdController = TextEditingController(text: '80');
  String? _activeConversationId;
  bool _sending = false;
  bool _pruning = false;
  bool _savingGovernance = false;
  bool _aiEnabled = true;
  bool _governanceHydrated = false;

  @override
  void dispose() {
    _messageController.dispose();
    _conversationSearchController.dispose();
    _retentionDaysController.dispose();
    _costCapController.dispose();
    _alertThresholdController.dispose();
    super.dispose();
  }

  Future<void> _ensureConversation() async {
    if (_activeConversationId != null && _activeConversationId!.isNotEmpty)
      return;
    final orgId = await ref.read(currentOrgIdProvider.future);
    final user = ref.read(currentUserProvider);
    if (orgId == null || user == null) return;
    final id = await ref.read(aiAssistantServiceProvider).createConversation(
          orgId: orgId,
          userId: user.id,
          title: 'AI Assistant Chat',
        );
    if (!mounted) return;
    setState(() => _activeConversationId = id);
    ref.read(aiRefreshProvider.notifier).state++;
  }

  Future<void> _sendPrompt([String? preset]) async {
    final text = (preset ?? _messageController.text).trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    try {
      await _ensureConversation();
      final conversationId = _activeConversationId;
      final orgId = await ref.read(currentOrgIdProvider.future);
      final user = ref.read(currentUserProvider);
      if (conversationId == null || orgId == null || user == null) {
        throw Exception('Could not resolve AI conversation context.');
      }
      await ref.read(aiAssistantServiceProvider).sendMessage(
            orgId: orgId,
            userId: user.id,
            conversationId: conversationId,
            content: text,
          );
      _messageController.clear();
      ref.read(aiRefreshProvider.notifier).state++;
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not send AI message right now.')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _archiveActiveConversation() async {
    final id = _activeConversationId;
    if (id == null || id.isEmpty) return;
    await ref
        .read(aiAssistantServiceProvider)
        .archiveConversation(conversationId: id);
    setState(() => _activeConversationId = null);
    ref.read(aiRefreshProvider.notifier).state++;
  }

  Future<void> _togglePin({
    required String conversationId,
    required bool pinned,
  }) async {
    await ref.read(aiAssistantServiceProvider).togglePinnedConversation(
          conversationId: conversationId,
          pinned: pinned,
        );
    ref.read(aiRefreshProvider.notifier).state++;
  }

  Future<void> _escalateToHuman() async {
    final conversationId = _activeConversationId;
    final orgId = await ref.read(currentOrgIdProvider.future);
    if (conversationId == null || orgId == null) return;
    final messages =
        await ref.read(aiMessagesByConversationProvider(conversationId).future);
    String summary = 'AI escalation requested.';
    for (var i = messages.length - 1; i >= 0; i--) {
      if (messages[i].role == 'assistant') {
        summary = messages[i].content;
        break;
      }
    }
    await ref.read(aiAssistantServiceProvider).escalateToHumanExpert(
          orgId: orgId,
          conversationId: conversationId,
          summary: summary,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Escalation sent to human expert queue.')),
    );
  }

  Future<void> _pruneArchivedConversations() async {
    final orgId = await ref.read(currentOrgIdProvider.future);
    final user = ref.read(currentUserProvider);
    final retentionDays =
        int.tryParse(_retentionDaysController.text.trim()) ?? 30;
    if (orgId == null || user == null || retentionDays < 1) return;
    setState(() => _pruning = true);
    try {
      final deleted =
          await ref.read(aiAssistantServiceProvider).pruneOldConversations(
                orgId: orgId,
                userId: user.id,
                retentionDays: retentionDays,
              );
      ref.read(aiRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text('Retention cleanup complete. Deleted $deleted chats.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not run retention cleanup.')),
      );
    } finally {
      if (mounted) setState(() => _pruning = false);
    }
  }

  Future<void> _restoreConversation(String conversationId) async {
    await ref.read(aiAssistantServiceProvider).restoreConversation(
          conversationId: conversationId,
        );
    ref.read(aiRefreshProvider.notifier).state++;
  }

  Future<void> _saveGovernanceSettings() async {
    final orgId = await ref.read(currentOrgIdProvider.future);
    if (orgId == null) return;
    final retention = int.tryParse(_retentionDaysController.text.trim()) ?? 30;
    final cap = int.tryParse(_costCapController.text.trim()) ?? 10000;
    final threshold = int.tryParse(_alertThresholdController.text.trim()) ?? 80;
    if (retention < 1 || cap < 1 || threshold < 1 || threshold > 100) return;
    setState(() => _savingGovernance = true);
    try {
      await ref.read(aiAssistantServiceProvider).upsertGovernanceSettings(
            orgId: orgId,
            retentionDaysDefault: retention,
            costCapNgnMonthly: cap,
            alertThresholdPercent: threshold,
            aiEnabled: _aiEnabled,
          );
      ref.read(aiRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('AI governance settings saved.')),
      );
    } finally {
      if (mounted) setState(() => _savingGovernance = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final conversationsAsync = ref.watch(aiConversationsProvider);
    final search = _conversationSearchController.text.trim().toLowerCase();
    final conversations =
        (conversationsAsync.valueOrNull ?? const <AiConversationRecord>[])
            .where((item) =>
                search.isEmpty ||
                item.title.toLowerCase().contains(search) ||
                item.id.toLowerCase().contains(search))
            .toList();
    final activeId = _activeConversationId ??
        (conversations.isEmpty ? null : conversations.first.id);
    final activeConversation = conversations.firstWhere(
      (item) => item.id == activeId,
      orElse: () => const AiConversationRecord(
        id: '',
        title: '',
        pinned: false,
        archived: false,
        createdAt: '',
      ),
    );
    final messagesAsync =
        ref.watch(aiMessagesByConversationProvider(activeId ?? ''));
    final usageAsync = ref.watch(aiUsageMetricsProvider);
    final archivedAsync = ref.watch(aiArchivedConversationsProvider);
    final governanceAsync = ref.watch(aiGovernanceSettingsProvider);
    final role = ref.watch(currentProfileProvider).value?['role']?.toString() ??
        'employee';
    final canUseFinanceScope =
        role == 'owner' || role == 'admin' || role == 'accountant';
    final canGovernAi = role == 'owner' || role == 'admin';
    final rolePrompts = canUseFinanceScope
        ? const <String>[
            'Explain my tax exposure based on current records.',
            'What deductions can I claim this period?',
            'What filings or liabilities are overdue now?',
          ]
        : const <String>[
            'Explain my assigned filing tasks and priorities.',
            'What compliance actions should I complete this week?',
            'Help me prepare documents for review.',
          ];
    return GenericModuleScreen(
      title: 'AI Assistant',
      menuKey: 'ai',
      body: Column(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                      'Role scope: ${role.toUpperCase()} • ${canUseFinanceScope ? 'finance + tax context enabled' : 'tax + assigned-workflow context only'}'),
                  SizedBox(
                    width: 130,
                    child: TextField(
                      controller: _retentionDaysController,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Retention (days)'),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _pruning ? null : _pruneArchivedConversations,
                    icon: const Icon(Icons.cleaning_services_outlined),
                    label: Text(_pruning ? 'Pruning...' : 'Prune Archived'),
                  ),
                ],
              ),
            ),
          ),
          if (canGovernAi) ...[
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: governanceAsync.when(
                  data: (settings) {
                    if (settings != null && !_governanceHydrated) {
                      _retentionDaysController.text =
                          settings.retentionDaysDefault.toString();
                      _costCapController.text =
                          settings.costCapNgnMonthly.toString();
                      _alertThresholdController.text =
                          settings.alertThresholdPercent.toString();
                      _aiEnabled = settings.aiEnabled;
                      _governanceHydrated = true;
                    }
                    return Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text('AI Governance'),
                        SizedBox(
                          width: 130,
                          child: TextField(
                            controller: _costCapController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Cost cap (NGN/mo)'),
                          ),
                        ),
                        SizedBox(
                          width: 140,
                          child: TextField(
                            controller: _alertThresholdController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Alert threshold %'),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Checkbox(
                              value: _aiEnabled,
                              onChanged: (value) =>
                                  setState(() => _aiEnabled = value ?? true),
                            ),
                            const Text('AI enabled'),
                          ],
                        ),
                        FilledButton(
                          onPressed: _savingGovernance
                              ? null
                              : _saveGovernanceSettings,
                          child: Text(_savingGovernance ? 'Saving...' : 'Save'),
                        ),
                      ],
                    );
                  },
                  loading: () => const SizedBox(
                      height: 50,
                      child: Center(child: CircularProgressIndicator())),
                  error: (_, __) =>
                      const Text('Could not load AI governance settings.'),
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: usageAsync.when(
                data: (rows) {
                  final last30 = rows.where((row) {
                    final dt = DateTime.tryParse(row.createdAt);
                    if (dt == null) return false;
                    return dt.isAfter(
                        DateTime.now().subtract(const Duration(days: 30)));
                  }).toList();
                  final tokenTotal = last30.fold<int>(
                      0, (sum, row) => sum + row.estimatedTokens);
                  final avgLatency = last30.isEmpty
                      ? 0
                      : (last30.fold<int>(
                                  0, (sum, row) => sum + row.latencyMs) /
                              last30.length)
                          .round();
                  final estCostNaira = (tokenTotal / 1000) * 1.20;
                  final governance = governanceAsync.valueOrNull;
                  final cap = governance?.costCapNgnMonthly ?? 10000;
                  final threshold = governance?.alertThresholdPercent ?? 80;
                  final capUsedPct =
                      cap <= 0 ? 0 : ((estCostNaira / cap) * 100).round();
                  final capAlert = capUsedPct >= threshold;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _MiniCard(
                          title: 'AI Requests (30d)',
                          value: '${last30.length}'),
                      _MiniCard(title: 'Tokens (30d)', value: '$tokenTotal'),
                      _MiniCard(title: 'Avg Latency', value: '${avgLatency}ms'),
                      _MiniCard(
                          title: 'Est. Cost (NGN)',
                          value: '₦${estCostNaira.toStringAsFixed(2)}'),
                      _MiniCard(
                          title: 'Cost Cap Usage',
                          value: '$capUsedPct%${capAlert ? ' (ALERT)' : ''}'),
                    ],
                  );
                },
                loading: () => const SizedBox(
                    height: 60,
                    child: Center(child: CircularProgressIndicator())),
                error: (_, __) =>
                    const Text('Could not load AI usage metrics.'),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  SizedBox(
                    width: 220,
                    child: TextField(
                      controller: _conversationSearchController,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Search chats',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: conversationsAsync.when(
                      data: (rows) => DropdownButtonFormField<String>(
                        initialValue: activeId,
                        decoration:
                            const InputDecoration(labelText: 'Conversation'),
                        items: rows
                            .map((item) => DropdownMenuItem(
                                  value: item.id,
                                  child: Text(item.title),
                                ))
                            .toList(),
                        onChanged: (value) =>
                            setState(() => _activeConversationId = value),
                      ),
                      loading: () => const SizedBox(
                        height: 40,
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (_, __) => const Text('Could not load chats.'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: activeId == null || activeId.isEmpty
                        ? null
                        : () => _togglePin(
                              conversationId: activeId,
                              pinned: !activeConversation.pinned,
                            ),
                    icon: Icon(activeConversation.pinned
                        ? Icons.push_pin
                        : Icons.push_pin_outlined),
                    label: Text(activeConversation.pinned ? 'Unpin' : 'Pin'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: activeId == null || activeId.isEmpty
                        ? null
                        : _archiveActiveConversation,
                    icon: const Icon(Icons.archive_outlined),
                    label: const Text('Archive'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final orgId = await ref.read(currentOrgIdProvider.future);
                      final user = ref.read(currentUserProvider);
                      if (orgId == null || user == null) return;
                      final id = await ref
                          .read(aiAssistantServiceProvider)
                          .createConversation(
                            orgId: orgId,
                            userId: user.id,
                            title: 'New AI chat',
                          );
                      if (!mounted) return;
                      setState(() => _activeConversationId = id);
                      ref.read(aiRefreshProvider.notifier).state++;
                    },
                    icon: const Icon(Icons.add_comment_outlined),
                    label: const Text('New Chat'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Suggested prompts:'),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                          label: const Text('Explain my tax exposure'),
                          onPressed: () => _sendPrompt(rolePrompts[0])),
                      ActionChip(
                          label: const Text('What deductions can I claim?'),
                          onPressed: () => _sendPrompt(rolePrompts[1])),
                      ActionChip(
                          label: const Text('What filings are overdue?'),
                          onPressed: () => _sendPrompt(rolePrompts[2])),
                      ActionChip(
                          label: const Text('Escalate to human expert'),
                          onPressed: activeId == null || activeId.isEmpty
                              ? null
                              : _escalateToHuman),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: archivedAsync.when(
                data: (rows) {
                  if (rows.isEmpty) {
                    return const Text('No archived chats.');
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Archived Chats',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      ...rows.take(5).map(
                            (item) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.archive_outlined),
                              title: Text(item.title),
                              subtitle: Text(item.createdAt.split('T').first),
                              trailing: OutlinedButton(
                                onPressed: () => _restoreConversation(item.id),
                                child: const Text('Restore'),
                              ),
                            ),
                          ),
                    ],
                  );
                },
                loading: () => const SizedBox(
                    height: 50,
                    child: Center(child: CircularProgressIndicator())),
                error: (_, __) => const Text('Could not load archived chats.'),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: messagesAsync.when(
                  data: (messages) {
                    if (messages.isEmpty) {
                      return const Align(
                        alignment: Alignment.topLeft,
                        child:
                            Text('No messages yet. Ask your first question.'),
                      );
                    }
                    return ListView.builder(
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final msg = messages[index];
                        final isAssistant = msg.role == 'assistant';
                        final bubbleColor = isAssistant
                            ? Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest
                            : Theme.of(context)
                                .colorScheme
                                .primaryContainer
                                .withValues(alpha: 0.5);
                        final bubbleTextColor = isAssistant
                            ? Theme.of(context).colorScheme.onSurface
                            : Theme.of(context).colorScheme.onPrimaryContainer;
                        return Align(
                          alignment: isAssistant
                              ? Alignment.centerLeft
                              : Alignment.centerRight,
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 700),
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: bubbleColor,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  msg.content,
                                  style: TextStyle(color: bubbleTextColor),
                                ),
                                if (isAssistant &&
                                    msg.citations.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    'Citations: ${msg.citations.join(', ')}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: bubbleTextColor),
                                  ),
                                ],
                                if (isAssistant &&
                                    msg.confidenceScore != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Confidence: ${(msg.confidenceScore! * 100).toStringAsFixed(0)}%',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: bubbleTextColor),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, __) => const Text('Could not load chat messages.'),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _messageController,
                  decoration: const InputDecoration(
                    hintText: 'Ask a question...',
                    prefixIcon: Icon(Icons.auto_awesome_outlined),
                  ),
                  onSubmitted: (_) => _sendPrompt(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _sending ? null : _sendPrompt,
                icon: _sending
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class InvoicingModuleScreen extends ConsumerStatefulWidget {
  const InvoicingModuleScreen({super.key});

  @override
  ConsumerState<InvoicingModuleScreen> createState() =>
      _InvoicingModuleScreenState();
}

class _InvoicingModuleScreenState extends ConsumerState<InvoicingModuleScreen> {
  String? _busyInvoiceId;
  final TextEditingController _invoiceSearchController =
      TextEditingController();
  String _statusFilter = 'all';
  String _complianceFilter = 'all';
  String _deliveryFilter = 'all';
  String _approvalFilter = 'all';
  String _activeInvoiceTab = 'all';

  @override
  void dispose() {
    _invoiceSearchController.dispose();
    super.dispose();
  }

  Future<void> _copyNrsPayload(String invoiceId) async {
    setState(() => _busyInvoiceId = invoiceId);
    try {
      final payload = await ref.read(financialsServiceProvider).buildNrsPayload(
            invoiceId: invoiceId,
          );
      await Clipboard.setData(
        ClipboardData(
            text: const JsonEncoder.withIndent('  ').convert(payload.raw)),
      );
      await ref.read(financialsServiceProvider).logInvoiceDeliveryEvent(
        invoiceId: invoiceId,
        eventType: 'payload_built',
        message: 'NRS payload built and copied for review.',
        metadata: const {'channel': 'clipboard'},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('NRS payload copied to clipboard.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Could not prepare e-invoice data. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _busyInvoiceId = null);
    }
  }

  Future<void> _fiscalizeInvoice(String invoiceId) async {
    setState(() => _busyInvoiceId = invoiceId);
    try {
      final irn = await ref.read(financialsServiceProvider).fiscalizeInvoice(
            invoiceId: invoiceId,
          );
      ref.read(invoiceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Invoice fiscalized with IRN: $irn')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not fiscalize invoice. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _busyInvoiceId = null);
    }
  }

  Future<void> _markInvoiceStatus(String invoiceId, String status) async {
    setState(() => _busyInvoiceId = invoiceId);
    try {
      await ref.read(financialsServiceProvider).updateInvoiceStatus(
            invoiceId: invoiceId,
            status: status,
          );
      ref.read(invoiceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text('Invoice updated to "${status.replaceAll('_', ' ')}".')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update invoice status.')),
      );
    } finally {
      if (mounted) setState(() => _busyInvoiceId = null);
    }
  }

  Future<void> _recordPayment(String invoiceId) async {
    final amountController = TextEditingController();
    final amount = await showDialog<double>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Record Payment'),
        content: TextField(
          controller: amountController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Amount paid (₦)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext)
                .pop(double.tryParse(amountController.text.trim())),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    amountController.dispose();
    if (amount == null || amount <= 0) return;
    setState(() => _busyInvoiceId = invoiceId);
    try {
      await ref.read(financialsServiceProvider).recordInvoicePayment(
            invoiceId: invoiceId,
            amount: amount,
          );
      ref.read(invoiceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment recorded successfully.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not record payment.')),
      );
    } finally {
      if (mounted) setState(() => _busyInvoiceId = null);
    }
  }

  Future<void> _sendPaymentReminder(InvoiceRecord row) async {
    final reminder =
        'Payment reminder: Invoice ${row.id.substring(0, 8).toUpperCase()} for ${row.customerName} has outstanding balance of ₦${row.balanceDue.toStringAsFixed(2)}. Please settle before ${row.dueDate ?? 'the due date'}.';
    await Clipboard.setData(ClipboardData(text: reminder));
    await ref.read(financialsServiceProvider).logInvoiceDeliveryEvent(
      invoiceId: row.id,
      eventType: 'reminder_sent',
      message: 'Payment reminder prepared and copied to clipboard.',
      metadata: const {'channel': 'clipboard'},
    );
    ref.read(invoiceRefreshProvider.notifier).state++;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Reminder copied to clipboard.')),
    );
  }

  Future<void> _openCompliancePanel(InvoiceRecord row) async {
    final logs = await ref.read(invoiceActivityLogsProvider(row.id).future);
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.72,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Invoice Compliance',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text('Invoice: ${row.id.substring(0, 8).toUpperCase()}'),
              Text('Customer: ${row.customerName}'),
              Text('Compliance: ${row.complianceStatus.replaceAll('_', ' ')}'),
              Text('IRN: ${row.nrsIrn ?? '-'}'),
              Text(
                  'Provider Message ID: ${row.deliveryProviderMessageId ?? '-'}'),
              Text(
                  'Webhook Payload: ${row.deliveryWebhookPayload == null ? '-' : 'Captured'}'),
              if (row.fiscalizationError != null &&
                  row.fiscalizationError!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.withAlpha(18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('Error: ${row.fiscalizationError!}'),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _busyInvoiceId == row.id
                        ? null
                        : () => _copyNrsPayload(row.id),
                    icon: const Icon(Icons.copy_outlined),
                    label: const Text('Build Payload'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: _busyInvoiceId == row.id ||
                            row.complianceStatus == 'fiscalized'
                        ? null
                        : () => _fiscalizeInvoice(row.id),
                    icon: const Icon(Icons.verified_outlined),
                    label: const Text('Retry Fiscalize'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _busyInvoiceId == row.id
                        ? null
                        : () => _recordWebhookEvent(row),
                    icon: const Icon(Icons.webhook_outlined),
                    label: const Text('Record Webhook'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Activity Trail',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: logs.isEmpty
                    ? const Center(
                        child: Text(
                            'No compliance or delivery activity recorded yet.'),
                      )
                    : ListView.separated(
                        itemCount: logs.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, idx) {
                          final log = logs[idx];
                          return ListTile(
                            dense: true,
                            title: Text(log.message),
                            subtitle: Text(
                                '${log.eventType.replaceAll('_', ' ')} • ${log.createdAt}'),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _updateDeliveryStatus({
    required InvoiceRecord row,
    required String status,
  }) async {
    setState(() => _busyInvoiceId = row.id);
    try {
      await ref.read(financialsServiceProvider).logInvoiceDeliveryEvent(
        invoiceId: row.id,
        eventType: status,
        message: 'Invoice marked as ${status.replaceAll('_', ' ')}.',
        metadata: const {'source': 'manual_update'},
      );
      ref.read(invoiceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text('Delivery status set to ${status.replaceAll('_', ' ')}.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update delivery status.')),
      );
    } finally {
      if (mounted) setState(() => _busyInvoiceId = null);
    }
  }

  Future<void> _shareInvoicePdf(InvoiceRecord row) async {
    setState(() => _busyInvoiceId = row.id);
    try {
      final pdfBytes =
          await ref.read(financialsServiceProvider).buildInvoicePdf(
                invoice: row,
              );
      final fileName =
          'invoice_${row.id.substring(0, 8).toLowerCase()}_${row.customerName.replaceAll(' ', '_').toLowerCase()}.pdf';
      await Share.shareXFiles(
        [
          XFile.fromData(
            pdfBytes,
            mimeType: 'application/pdf',
            name: fileName,
          ),
        ],
        text:
            'Invoice ${row.id.substring(0, 8).toUpperCase()} for ${row.customerName}',
        subject: 'SabiTax Invoice PDF',
      );
      await ref.read(financialsServiceProvider).logInvoiceDeliveryEvent(
        invoiceId: row.id,
        eventType: 'pdf_shared',
        message: 'Invoice PDF was generated and shared.',
        metadata: {'file_name': fileName},
      );
      ref.read(invoiceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invoice PDF generated and shared.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not generate or share invoice PDF.')),
      );
    } finally {
      if (mounted) setState(() => _busyInvoiceId = null);
    }
  }

  Future<void> _approveInvoice(String invoiceId) async {
    setState(() => _busyInvoiceId = invoiceId);
    try {
      await ref
          .read(financialsServiceProvider)
          .approveInvoice(invoiceId: invoiceId);
      ref.read(invoiceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invoice approved successfully.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not approve invoice.')),
      );
    } finally {
      if (mounted) setState(() => _busyInvoiceId = null);
    }
  }

  Future<void> _rejectInvoice(String invoiceId) async {
    setState(() => _busyInvoiceId = invoiceId);
    try {
      await ref.read(financialsServiceProvider).rejectInvoice(
            invoiceId: invoiceId,
            reason: 'Invoice rejected pending corrections.',
          );
      ref.read(invoiceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invoice rejected.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not reject invoice.')),
      );
    } finally {
      if (mounted) setState(() => _busyInvoiceId = null);
    }
  }

  Future<void> _runAutomaticReminders() async {
    setState(() => _busyInvoiceId = '__reminder_sweep__');
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      if (orgId == null || orgId.isEmpty)
        throw Exception('No organization found.');
      final count =
          await ref.read(financialsServiceProvider).runAutomaticReminderSweep(
                orgId: orgId,
              );
      ref.read(invoiceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text('Automatic reminder sweep complete ($count reminders).')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not run reminder automation.')),
      );
    } finally {
      if (mounted) setState(() => _busyInvoiceId = null);
    }
  }

  Future<void> _recordWebhookEvent(InvoiceRecord row) async {
    final providerIdController = TextEditingController();
    final payloadController = TextEditingController();
    String selectedStatus = 'delivered';
    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Record Delivery Webhook'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedStatus,
                  decoration:
                      const InputDecoration(labelText: 'Delivery status'),
                  items: const [
                    DropdownMenuItem(value: 'sent', child: Text('Sent')),
                    DropdownMenuItem(
                        value: 'delivered', child: Text('Delivered')),
                    DropdownMenuItem(value: 'viewed', child: Text('Viewed')),
                  ],
                  onChanged: (value) => setDialogState(
                      () => selectedStatus = value ?? 'delivered'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: providerIdController,
                  decoration: const InputDecoration(
                    labelText: 'Provider message ID',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: payloadController,
                  minLines: 4,
                  maxLines: 8,
                  decoration: const InputDecoration(
                    labelText: 'Webhook payload (JSON object)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (submitted != true) return;
    setState(() => _busyInvoiceId = row.id);
    try {
      final providerId = providerIdController.text.trim();
      final payloadRaw = payloadController.text.trim();
      if (providerId.isEmpty || payloadRaw.isEmpty) {
        throw Exception('Provider message ID and payload are required.');
      }
      final parsedPayload = jsonDecode(payloadRaw);
      if (parsedPayload is! Map)
        throw Exception('Payload must be a JSON object.');
      final payload = Map<String, dynamic>.from(parsedPayload);
      payload['status'] = selectedStatus;
      await ref.read(financialsServiceProvider).setDeliveryWebhookPayload(
            invoiceId: row.id,
            providerMessageId: providerId,
            payload: payload,
          );
      ref.read(invoiceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Webhook event recorded successfully.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not record webhook payload.')),
      );
    } finally {
      providerIdController.dispose();
      payloadController.dispose();
      if (mounted) setState(() => _busyInvoiceId = null);
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'paid':
        return Colors.green;
      case 'partially_paid':
        return Colors.orange;
      case 'overdue':
        return Colors.red;
      case 'sent':
        return Colors.blue;
      case 'cancelled':
        return Colors.grey;
      default:
        return Colors.blueGrey;
    }
  }

  Color _complianceColor(String status) {
    switch (status) {
      case 'fiscalized':
        return Colors.green;
      case 'fiscalization_failed':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  Color _deliveryColor(String status) {
    switch (status) {
      case 'viewed':
        return Colors.green;
      case 'delivered':
        return Colors.blue;
      case 'sent':
        return Colors.orange;
      default:
        return Colors.blueGrey;
    }
  }

  Color _approvalColor(String status) {
    switch (status) {
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'pending':
        return Colors.orange;
      default:
        return Colors.blueGrey;
    }
  }

  String _daysSinceSentLabel(InvoiceRecord row) {
    if (row.lastSentAt == null || row.lastSentAt!.isEmpty) return '-';
    final sent = DateTime.tryParse(row.lastSentAt!);
    if (sent == null) return '-';
    final now = DateTime.now();
    final delta =
        now.difference(DateTime(sent.year, sent.month, sent.day)).inDays;
    return '$delta day${delta == 1 ? '' : 's'}';
  }

  bool _isOverdue(InvoiceRecord row) {
    if (row.dueDate == null || row.dueDate!.isEmpty) return false;
    final due = DateTime.tryParse(row.dueDate!);
    if (due == null) return false;
    final now = DateTime.now();
    final normalizedNow = DateTime(now.year, now.month, now.day);
    return row.balanceDue > 0 &&
        row.status != 'paid' &&
        row.status != 'cancelled' &&
        due.isBefore(normalizedNow);
  }

  String _effectivePaymentStatus(InvoiceRecord row) {
    if (_isOverdue(row)) return 'overdue';
    return row.status;
  }

  Future<void> _exportVisibleAsCsv(List<InvoiceRecord> rows) async {
    final csv = StringBuffer()
      ..writeln(
          'invoice_id,customer,issue_date,due_date,total_amount,amount_paid,balance_due,payment_status,compliance_status,delivery_status,nrs_irn');
    for (final row in rows) {
      String esc(String value) => '"${value.replaceAll('"', '""')}"';
      csv.writeln(
        [
          esc(row.id),
          esc(row.customerName),
          esc(row.issueDate),
          esc(row.dueDate ?? ''),
          row.totalAmount.toStringAsFixed(2),
          row.amountPaid.toStringAsFixed(2),
          row.balanceDue.toStringAsFixed(2),
          esc(_effectivePaymentStatus(row)),
          esc(row.complianceStatus),
          esc(row.deliveryStatus),
          esc(row.nrsIrn ?? ''),
        ].join(','),
      );
    }
    await Clipboard.setData(ClipboardData(text: csv.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text('Exported ${rows.length} rows to clipboard as CSV.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final invoicesAsync = ref.watch(invoicesProvider);
    final canUseInvoicingAsync = ref.watch(hasFeatureProvider('invoicing'));

    Future<void> openCreateInvoice() async {
      final created = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const CreateInvoiceScreen()),
      );
      if (created == true) {
        ref.read(invoiceRefreshProvider.notifier).state++;
      }
    }

    Future<void> openRequestInvoice() async {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const RequestInvoiceScreen()),
      );
    }

    return GenericModuleScreen(
      title: 'Invoicing',
      menuKey: 'invoicing',
      body: ListView(
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: invoicesAsync.when(
              data: (rows) {
                final outstanding = rows
                    .where((r) => _effectivePaymentStatus(r) != 'paid')
                    .fold<double>(0, (sum, r) => sum + r.balanceDue);
                final fiscalizedCount = rows
                    .where((r) => r.nrsIrn != null && r.nrsIrn!.isNotEmpty)
                    .length;
                final overdue = rows.where(_isOverdue).length;
                final coverage =
                    rows.isEmpty ? 0.0 : (fiscalizedCount / rows.length) * 100;
                return [
                  _MiniCard(
                      title: 'Outstanding Invoices',
                      value: _money(outstanding)),
                  _MiniCard(title: 'Total Invoices', value: '${rows.length}'),
                  _MiniCard(title: 'Overdue', value: '$overdue'),
                  _MiniCard(title: 'Fiscalized', value: '$fiscalizedCount'),
                  _MiniCard(
                      title: 'Invoice Compliance',
                      value: '${coverage.toStringAsFixed(0)}%'),
                ];
              },
              loading: () => const [
                _MiniCard(title: 'Outstanding Invoices', value: '...'),
                _MiniCard(title: 'Total Invoices', value: '...'),
                _MiniCard(title: 'Overdue', value: '...'),
                _MiniCard(title: 'Fiscalized', value: '...'),
                _MiniCard(title: 'Invoice Compliance', value: '...'),
              ],
              error: (_, __) => const [
                _MiniCard(title: 'Outstanding Invoices', value: '-'),
                _MiniCard(title: 'Total Invoices', value: '-'),
                _MiniCard(title: 'Overdue', value: '-'),
                _MiniCard(title: 'Fiscalized', value: '-'),
                _MiniCard(title: 'Invoice Compliance', value: '-'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Text('Invoice Workbench',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: canUseInvoicingAsync.maybeWhen(
                      data: (enabled) => enabled ? openCreateInvoice : null,
                      orElse: () => null,
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('Create Invoice'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                      onPressed: openRequestInvoice,
                      icon: const Icon(Icons.link),
                      label: const Text('Request Vendor Invoice')),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _busyInvoiceId == '__reminder_sweep__'
                        ? null
                        : _runAutomaticReminders,
                    icon: const Icon(Icons.alarm),
                    label: Text(
                      _busyInvoiceId == '__reminder_sweep__'
                          ? 'Running...'
                          : 'Run Auto Reminders',
                    ),
                  ),
                ],
              ),
            ),
          ),
          canUseInvoicingAsync.when(
            data: (enabled) => enabled
                ? const SizedBox.shrink()
                : const Card(
                    child: ListTile(
                      leading: Icon(Icons.lock_outline),
                      title: Text('Invoicing is locked on current plan'),
                      subtitle: Text(
                          'Upgrade billing plan from Payments to unlock invoicing workflows.'),
                    ),
                  ),
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('All Invoices'),
                    selected: _activeInvoiceTab == 'all',
                    onSelected: (_) =>
                        setState(() => _activeInvoiceTab = 'all'),
                  ),
                  ChoiceChip(
                    label: const Text('Drafts & Review'),
                    selected: _activeInvoiceTab == 'review',
                    onSelected: (_) =>
                        setState(() => _activeInvoiceTab = 'review'),
                  ),
                  ChoiceChip(
                    label: const Text('Compliance'),
                    selected: _activeInvoiceTab == 'compliance',
                    onSelected: (_) =>
                        setState(() => _activeInvoiceTab = 'compliance'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 280,
                    child: TextField(
                      controller: _invoiceSearchController,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        labelText: 'Search by customer or invoice ID',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  SizedBox(
                    width: 180,
                    child: DropdownButtonFormField<String>(
                      initialValue: _statusFilter,
                      decoration:
                          const InputDecoration(labelText: 'Payment Status'),
                      items: const [
                        DropdownMenuItem(
                            value: 'all', child: Text('All statuses')),
                        DropdownMenuItem(value: 'draft', child: Text('Draft')),
                        DropdownMenuItem(value: 'sent', child: Text('Sent')),
                        DropdownMenuItem(
                            value: 'partially_paid',
                            child: Text('Partially Paid')),
                        DropdownMenuItem(value: 'paid', child: Text('Paid')),
                        DropdownMenuItem(
                            value: 'overdue', child: Text('Overdue')),
                      ],
                      onChanged: (value) =>
                          setState(() => _statusFilter = value ?? 'all'),
                    ),
                  ),
                  SizedBox(
                    width: 180,
                    child: DropdownButtonFormField<String>(
                      initialValue: _approvalFilter,
                      decoration: const InputDecoration(labelText: 'Approval'),
                      items: const [
                        DropdownMenuItem(
                            value: 'all', child: Text('All approval')),
                        DropdownMenuItem(
                            value: 'not_required', child: Text('Not Required')),
                        DropdownMenuItem(
                            value: 'pending', child: Text('Pending')),
                        DropdownMenuItem(
                            value: 'approved', child: Text('Approved')),
                        DropdownMenuItem(
                            value: 'rejected', child: Text('Rejected')),
                      ],
                      onChanged: (value) =>
                          setState(() => _approvalFilter = value ?? 'all'),
                    ),
                  ),
                  SizedBox(
                    width: 200,
                    child: DropdownButtonFormField<String>(
                      initialValue: _complianceFilter,
                      decoration:
                          const InputDecoration(labelText: 'Compliance'),
                      items: const [
                        DropdownMenuItem(
                            value: 'all', child: Text('All compliance')),
                        DropdownMenuItem(
                            value: 'not_fiscalized',
                            child: Text('Not Fiscalized')),
                        DropdownMenuItem(
                            value: 'fiscalized', child: Text('Fiscalized')),
                        DropdownMenuItem(
                            value: 'fiscalization_failed',
                            child: Text('Fiscalization Failed')),
                      ],
                      onChanged: (value) =>
                          setState(() => _complianceFilter = value ?? 'all'),
                    ),
                  ),
                  SizedBox(
                    width: 180,
                    child: DropdownButtonFormField<String>(
                      initialValue: _deliveryFilter,
                      decoration: const InputDecoration(labelText: 'Delivery'),
                      items: const [
                        DropdownMenuItem(
                            value: 'all', child: Text('All delivery')),
                        DropdownMenuItem(
                            value: 'not_sent', child: Text('Not Sent')),
                        DropdownMenuItem(value: 'sent', child: Text('Sent')),
                        DropdownMenuItem(
                            value: 'delivered', child: Text('Delivered')),
                        DropdownMenuItem(
                            value: 'viewed', child: Text('Viewed')),
                      ],
                      onChanged: (value) =>
                          setState(() => _deliveryFilter = value ?? 'all'),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: invoicesAsync.maybeWhen(
                      data: (rows) {
                        final search =
                            _invoiceSearchController.text.trim().toLowerCase();
                        final visibleRows = rows.where((row) {
                          final effectiveStatus = _effectivePaymentStatus(row);
                          final matchesSearch = search.isEmpty ||
                              row.customerName.toLowerCase().contains(search) ||
                              row.id.toLowerCase().contains(search);
                          final matchesStatus = _statusFilter == 'all' ||
                              effectiveStatus == _statusFilter;
                          final matchesCompliance =
                              _complianceFilter == 'all' ||
                                  row.complianceStatus == _complianceFilter;
                          final matchesDelivery = _deliveryFilter == 'all' ||
                              row.deliveryStatus == _deliveryFilter;
                          final matchesApproval = _approvalFilter == 'all' ||
                              row.approvalStatus == _approvalFilter;
                          final matchesTab = switch (_activeInvoiceTab) {
                            'review' => effectiveStatus == 'draft' ||
                                effectiveStatus == 'sent' ||
                                effectiveStatus == 'viewed',
                            'compliance' =>
                              row.complianceStatus != 'fiscalized' ||
                                  (row.fiscalizationError != null &&
                                      row.fiscalizationError!.isNotEmpty),
                            _ => true,
                          };
                          return matchesSearch &&
                              matchesStatus &&
                              matchesCompliance &&
                              matchesDelivery &&
                              matchesApproval &&
                              matchesTab;
                        }).toList();
                        return visibleRows.isEmpty
                            ? null
                            : () => _exportVisibleAsCsv(visibleRows);
                      },
                      orElse: () => null,
                    ),
                    icon: const Icon(Icons.download_outlined),
                    label: const Text('Export Visible CSV'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: invoicesAsync.when(
                data: (rows) {
                  final search =
                      _invoiceSearchController.text.trim().toLowerCase();
                  final visibleRows = rows.where((row) {
                    final effectiveStatus = _effectivePaymentStatus(row);
                    final matchesSearch = search.isEmpty ||
                        row.customerName.toLowerCase().contains(search) ||
                        row.id.toLowerCase().contains(search);
                    final matchesStatus = _statusFilter == 'all' ||
                        effectiveStatus == _statusFilter;
                    final matchesCompliance = _complianceFilter == 'all' ||
                        row.complianceStatus == _complianceFilter;
                    final matchesDelivery = _deliveryFilter == 'all' ||
                        row.deliveryStatus == _deliveryFilter;
                    final matchesApproval = _approvalFilter == 'all' ||
                        row.approvalStatus == _approvalFilter;
                    final matchesTab = switch (_activeInvoiceTab) {
                      'review' => effectiveStatus == 'draft' ||
                          effectiveStatus == 'sent' ||
                          effectiveStatus == 'viewed',
                      'compliance' => row.complianceStatus != 'fiscalized' ||
                          (row.fiscalizationError != null &&
                              row.fiscalizationError!.isNotEmpty),
                      _ => true,
                    };
                    return matchesSearch &&
                        matchesStatus &&
                        matchesCompliance &&
                        matchesDelivery &&
                        matchesApproval &&
                        matchesTab;
                  }).toList();
                  if (visibleRows.isEmpty) {
                    return const Text(
                        'No invoices match this filter yet. Create one or adjust filters.');
                  }
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Invoice ID')),
                        DataColumn(label: Text('Customer')),
                        DataColumn(label: Text('Issue Date')),
                        DataColumn(label: Text('Amount')),
                        DataColumn(label: Text('Paid / Balance')),
                        DataColumn(label: Text('Payment')),
                        DataColumn(label: Text('Compliance')),
                        DataColumn(label: Text('Delivery')),
                        DataColumn(label: Text('Approval')),
                        DataColumn(label: Text('Last Activity')),
                        DataColumn(label: Text('Days Since Sent')),
                        DataColumn(label: Text('NRS IRN')),
                        DataColumn(label: Text('Actions')),
                      ],
                      rows: visibleRows
                          .map(
                            (row) => DataRow(
                              cells: [
                                DataCell(
                                    Text(row.id.substring(0, 8).toUpperCase())),
                                DataCell(Text(row.customerName)),
                                DataCell(Text(row.issueDate)),
                                DataCell(Text(
                                    '₦${row.totalAmount.toStringAsFixed(2)}')),
                                DataCell(Text(
                                    '₦${row.amountPaid.toStringAsFixed(2)} / ₦${row.balanceDue.toStringAsFixed(2)}')),
                                DataCell(
                                  Chip(
                                    backgroundColor: _statusColor(
                                            _effectivePaymentStatus(row))
                                        .withAlpha(35),
                                    label: Text(_effectivePaymentStatus(row)
                                        .replaceAll('_', ' ')),
                                  ),
                                ),
                                DataCell(
                                  Chip(
                                    backgroundColor:
                                        _complianceColor(row.complianceStatus)
                                            .withAlpha(35),
                                    label: Text(row.complianceStatus
                                        .replaceAll('_', ' ')),
                                  ),
                                ),
                                DataCell(
                                  Chip(
                                    backgroundColor:
                                        _deliveryColor(row.deliveryStatus)
                                            .withAlpha(35),
                                    label: Text(row.deliveryStatus
                                        .replaceAll('_', ' ')),
                                  ),
                                ),
                                DataCell(
                                  Chip(
                                    backgroundColor:
                                        _approvalColor(row.approvalStatus)
                                            .withAlpha(35),
                                    label: Text(
                                      row.approvalStatus.replaceAll('_', ' '),
                                    ),
                                  ),
                                ),
                                DataCell(Text(row.lastActivityAt ?? '-')),
                                DataCell(Text(_daysSinceSentLabel(row))),
                                DataCell(
                                  Text(row.nrsIrn == null ? '-' : row.nrsIrn!),
                                ),
                                DataCell(
                                  Wrap(
                                    spacing: 6,
                                    children: [
                                      TextButton(
                                        onPressed: _busyInvoiceId == row.id
                                            ? null
                                            : () => _copyNrsPayload(row.id),
                                        child: const Text('Build Payload'),
                                      ),
                                      OutlinedButton(
                                        onPressed: _busyInvoiceId == row.id ||
                                                row.complianceStatus ==
                                                    'fiscalized'
                                            ? null
                                            : () => _fiscalizeInvoice(row.id),
                                        child: Text(
                                          _busyInvoiceId == row.id
                                              ? 'Working...'
                                              : 'Fiscalize',
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: _busyInvoiceId == row.id
                                            ? null
                                            : () => _recordPayment(row.id),
                                        child: const Text('Record Payment'),
                                      ),
                                      if (row.requiresApproval &&
                                          row.approvalStatus != 'approved')
                                        TextButton(
                                          onPressed: _busyInvoiceId == row.id
                                              ? null
                                              : () => _approveInvoice(row.id),
                                          child: const Text('Approve'),
                                        ),
                                      if (row.requiresApproval &&
                                          row.approvalStatus != 'approved')
                                        TextButton(
                                          onPressed: _busyInvoiceId == row.id
                                              ? null
                                              : () => _rejectInvoice(row.id),
                                          child: const Text('Reject'),
                                        ),
                                      TextButton(
                                        onPressed: _busyInvoiceId == row.id ||
                                                row.balanceDue <= 0
                                            ? null
                                            : () => _sendPaymentReminder(row),
                                        child: const Text('Send Reminder'),
                                      ),
                                      TextButton(
                                        onPressed: _busyInvoiceId == row.id
                                            ? null
                                            : () => _shareInvoicePdf(row),
                                        child: const Text('PDF'),
                                      ),
                                      IconButton(
                                        onPressed: () =>
                                            _openCompliancePanel(row),
                                        tooltip: 'Compliance panel',
                                        icon: const Icon(Icons.shield_outlined),
                                      ),
                                      PopupMenuButton<String>(
                                        itemBuilder: (_) => const [
                                          PopupMenuItem(
                                              value: 'sent',
                                              child: Text('Mark Sent')),
                                          PopupMenuItem(
                                              value: 'overdue',
                                              child: Text('Mark Overdue')),
                                          PopupMenuItem(
                                              value: 'cancelled',
                                              child: Text('Mark Cancelled')),
                                          PopupMenuDivider(),
                                          PopupMenuItem(
                                              value: 'delivery_sent',
                                              child: Text('Delivery: Sent')),
                                          PopupMenuItem(
                                              value: 'delivery_delivered',
                                              child:
                                                  Text('Delivery: Delivered')),
                                          PopupMenuItem(
                                              value: 'delivery_viewed',
                                              child: Text('Delivery: Viewed')),
                                        ],
                                        onSelected: (value) {
                                          if (value.startsWith('delivery_')) {
                                            _updateDeliveryStatus(
                                              row: row,
                                              status: value.replaceFirst(
                                                  'delivery_', ''),
                                            );
                                            return;
                                          }
                                          _markInvoiceStatus(row.id, value);
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          )
                          .toList(),
                    ),
                  );
                },
                loading: () => const SizedBox(
                  height: 80,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) =>
                    const Text('Could not load invoices right now.'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class FinancialsModuleScreen extends ConsumerStatefulWidget {
  const FinancialsModuleScreen({super.key});

  @override
  ConsumerState<FinancialsModuleScreen> createState() =>
      _FinancialsModuleScreenState();
}

class _FinancialsModuleScreenState
    extends ConsumerState<FinancialsModuleScreen> {
  String _periodFilter = 'ytd';

  List<TransactionRecord> _rowsForPeriod(
      List<TransactionRecord> rows, DateTime now, String period,
      {bool previous = false}) {
    return rows.where((row) {
      final date = DateTime.tryParse(row.date);
      if (date == null) return false;
      if (period == '30d') {
        final start = now.subtract(Duration(days: previous ? 60 : 30));
        final end = now.subtract(Duration(days: previous ? 30 : 0));
        return date.isAfter(start) && (previous ? date.isBefore(end) : true);
      }
      if (period == '90d') {
        final start = now.subtract(Duration(days: previous ? 180 : 90));
        final end = now.subtract(Duration(days: previous ? 90 : 0));
        return date.isAfter(start) && (previous ? date.isBefore(end) : true);
      }
      final year = previous ? now.year - 1 : now.year;
      return date.year == year;
    }).toList();
  }

  ({double revenue, double expense, double net, double cash}) _statsForRows(
      List<TransactionRecord> rows) {
    double revenue = 0;
    double expense = 0;
    double cash = 0;
    for (final row in rows) {
      final isCredit = row.type.toLowerCase() == 'credit';
      if (isCredit) {
        revenue += row.amount;
        cash += row.amount;
      } else {
        expense += row.amount;
        cash -= row.amount;
      }
    }
    return (
      revenue: revenue,
      expense: expense,
      net: revenue - expense,
      cash: cash,
    );
  }

  Future<void> _openStatementDrilldown(String section) async {
    final txRows = await ref.read(transactionsProvider.future);
    final liabilities = await ref.read(taxLiabilitiesProvider.future);
    if (!mounted) return;
    final normalized = section.toLowerCase();
    final txMatches = txRows.where((row) {
      final category = (row.category ?? '').toLowerCase();
      final description = row.description.toLowerCase();
      return category.contains(normalized) || description.contains(normalized);
    }).toList();
    final liabilityMatches = liabilities.where((item) {
      final taxType = item.taxType.toLowerCase();
      return normalized.contains(taxType) || taxType.contains(normalized);
    }).toList();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.75,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$section Drilldown',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                  '${txMatches.length} transaction matches • ${liabilityMatches.length} filing matches'),
              const SizedBox(height: 10),
              Expanded(
                child: ListView(
                  children: [
                    Text('Transactions',
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    if (txMatches.isEmpty)
                      const Text('No matching transactions.')
                    else
                      ...txMatches.take(50).map(
                            (row) => ListTile(
                              dense: true,
                              title: Text(row.description),
                              subtitle:
                                  Text('${row.date} • ${row.category ?? '-'}'),
                              trailing: Text(_money(row.amount)),
                            ),
                          ),
                    const SizedBox(height: 10),
                    Text('Filing Liabilities',
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    if (liabilityMatches.isEmpty)
                      const Text('No matching filing liabilities.')
                    else
                      ...liabilityMatches.map(
                        (item) => ListTile(
                          dense: true,
                          title: Text(
                              '${item.taxType.toUpperCase()} • ${item.period}'),
                          subtitle:
                              Text('Due ${item.dueDate} • ${item.status}'),
                          trailing: Text(_money(item.amountDue)),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _drillRow(String label, String value, {bool bold = false}) {
    return InkWell(
      onTap: label.toLowerCase() == 'reporting period'
          ? null
          : () => _openStatementDrilldown(label),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w500),
            ),
          ),
          Text(
            value,
            style:
                TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w500),
          ),
          if (label.toLowerCase() != 'reporting period') ...[
            const SizedBox(width: 6),
            const Icon(Icons.open_in_new, size: 14),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(financialSummaryProvider);
    final txAsync = ref.watch(transactionsProvider);
    final statementsAsync = ref.watch(financialStatementsProvider);
    final notesAsync = ref.watch(financialNotesProvider);

    return GenericModuleScreen(
      title: 'Financials',
      menuKey: 'financials',
      body: ListView(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('YTD'),
                    selected: _periodFilter == 'ytd',
                    onSelected: (_) => setState(() => _periodFilter = 'ytd'),
                  ),
                  ChoiceChip(
                    label: const Text('Last 90 Days'),
                    selected: _periodFilter == '90d',
                    onSelected: (_) => setState(() => _periodFilter = '90d'),
                  ),
                  ChoiceChip(
                    label: const Text('Last 30 Days'),
                    selected: _periodFilter == '30d',
                    onSelected: (_) => setState(() => _periodFilter = '30d'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          summaryAsync.when(
            data: (summary) => txAsync.when(
              data: (rows) {
                final now = DateTime.now();
                final currentRows = _rowsForPeriod(rows, now, _periodFilter);
                final previousRows =
                    _rowsForPeriod(rows, now, _periodFilter, previous: true);
                final current = _statsForRows(currentRows);
                final previous = _statsForRows(previousRows);
                String delta(double currentValue, double previousValue) {
                  if (previousValue == 0) return 'n/a';
                  final change =
                      ((currentValue - previousValue) / previousValue) * 100;
                  final sign = change >= 0 ? '+' : '';
                  return '$sign${change.toStringAsFixed(1)}%';
                }

                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _MiniCard(
                        title: 'Revenue (${_periodFilter.toUpperCase()})',
                        value:
                            '${_money(current.revenue)} • ${delta(current.revenue, previous.revenue)}'),
                    _MiniCard(
                        title: 'Operating Expense',
                        value:
                            '${_money(current.expense)} • ${delta(current.expense, previous.expense)}'),
                    _MiniCard(
                        title: 'Net Profit',
                        value:
                            '${_money(current.net)} • ${delta(current.net, previous.net)}'),
                    _MiniCard(
                        title: 'Cash Position',
                        value:
                            '${_money(current.cash)} • ${delta(current.cash, previous.cash)}'),
                  ],
                );
              },
              loading: () => Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _MiniCard(
                      title: 'Revenue (${_periodFilter.toUpperCase()})',
                      value: _money(summary.revenue)),
                  _MiniCard(
                      title: 'Operating Expense',
                      value: _money(summary.expense)),
                  _MiniCard(
                      title: 'Net Profit', value: _money(summary.netProfit)),
                  _MiniCard(
                      title: 'Cash Position',
                      value: _money(summary.cashPosition)),
                ],
              ),
              error: (_, __) => Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _MiniCard(title: 'Revenue', value: _money(summary.revenue)),
                  _MiniCard(
                      title: 'Operating Expense',
                      value: _money(summary.expense)),
                  _MiniCard(
                      title: 'Net Profit', value: _money(summary.netProfit)),
                  _MiniCard(
                      title: 'Cash Position',
                      value: _money(summary.cashPosition)),
                ],
              ),
            ),
            loading: () => const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
            error: (error, _) => Card(
              child: const ListTile(
                  title: Text('Could not load financial summary right now.')),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: statementsAsync.when(
                data: (s) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Profit & Loss',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    _drillRow('Reporting Period', s.reportingPeriod),
                    _drillRow('Revenue', _money(s.revenue)),
                    _drillRow('Cost of Sales', _money(s.costOfSales)),
                    _drillRow('Operating Expense', _money(s.operatingExpense)),
                    _drillRow('Operating Profit', _money(s.operatingProfit)),
                    _drillRow('Tax Expense', _money(s.taxExpense)),
                    const Divider(),
                    _drillRow('Net Profit', _money(s.netProfit), bold: true),
                  ],
                ),
                loading: () => const SizedBox(
                  height: 60,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) =>
                    const Text('Could not load profit and loss right now.'),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: statementsAsync.when(
                data: (s) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Balance Sheet',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    _drillRow('Cash & Bank', _money(s.cashAndBank)),
                    _drillRow('Receivables', _money(s.receivables)),
                    _drillRow('Payables', _money(s.payables)),
                    _drillRow('Retained Earnings', _money(s.retainedEarnings)),
                    const Divider(),
                    _drillRow('Net Assets', _money(s.netAssets), bold: true),
                  ],
                ),
                loading: () => const SizedBox(
                  height: 60,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) =>
                    const Text('Could not load balance sheet right now.'),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: statementsAsync.when(
                data: (s) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Cash Flow Statement',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    _drillRow(
                        'Operating Activities', _money(s.operatingCashFlow)),
                    _drillRow(
                        'Investing Activities', _money(s.investingCashFlow)),
                    _drillRow(
                        'Financing Activities', _money(s.financingCashFlow)),
                    const Divider(),
                    _drillRow('Net Cash Movement', _money(s.netCashMovement),
                        bold: true),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: () async {
                        final csv = [
                          'section,amount',
                          'operating,${s.operatingCashFlow.toStringAsFixed(2)}',
                          'investing,${s.investingCashFlow.toStringAsFixed(2)}',
                          'financing,${s.financingCashFlow.toStringAsFixed(2)}',
                          'net_movement,${s.netCashMovement.toStringAsFixed(2)}',
                        ].join('\n');
                        await Clipboard.setData(ClipboardData(text: csv));
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content:
                                  Text('Cash flow CSV copied to clipboard.')),
                        );
                      },
                      child: const Text('Export Cash Flow CSV'),
                    ),
                  ],
                ),
                loading: () => const SizedBox(
                  height: 60,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) =>
                    const Text('Could not load cash flow right now.'),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: notesAsync.when(
                data: (notes) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Notes to the Financial Statements',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    ...notes.map(
                      (note) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              note.title,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 3),
                            Text(note.body),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                loading: () => const SizedBox(
                  height: 70,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) =>
                    const Text('Could not load notes right now.'),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: txAsync.when(
                data: (rows) {
                  final now = DateTime.now();
                  final filteredRows = rows.where((row) {
                    final date = DateTime.tryParse(row.date);
                    if (date == null) return true;
                    if (_periodFilter == '30d') {
                      return date
                          .isAfter(now.subtract(const Duration(days: 30)));
                    }
                    if (_periodFilter == '90d') {
                      return date
                          .isAfter(now.subtract(const Duration(days: 90)));
                    }
                    return date.year == now.year;
                  }).toList();
                  final categorized = filteredRows
                      .where((item) => (item.category ?? '').trim().isNotEmpty)
                      .length;
                  final mappingRate = filteredRows.isEmpty
                      ? 0
                      : ((categorized / filteredRows.length) * 100).round();
                  if (rows.isEmpty) {
                    return const Text(
                        'No transactions available yet. Import transactions to generate statements.');
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Chip(
                            avatar:
                                const Icon(Icons.fact_check_outlined, size: 16),
                            label: Text('Mapping Quality: $mappingRate%'),
                          ),
                          Chip(
                            avatar:
                                const Icon(Icons.analytics_outlined, size: 16),
                            label:
                                Text('Rows in scope: ${filteredRows.length}'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ...filteredRows
                          .take(5)
                          .map(
                            (row) => ListTile(
                              leading: Icon(
                                row.type == 'credit'
                                    ? Icons.arrow_downward
                                    : Icons.arrow_upward,
                                color: row.type == 'credit'
                                    ? Colors.green
                                    : Colors.redAccent,
                              ),
                              title: Text(row.description),
                              subtitle: Text(
                                  '${row.date} • ${row.category ?? 'uncategorized'}'),
                              trailing: Text(_money(row.amount)),
                            ),
                          )
                          .toList(),
                    ],
                  );
                },
                loading: () => const SizedBox(
                  height: 80,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) =>
                    const Text('Could not load transactions right now.'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DocumentsModuleScreen extends ConsumerStatefulWidget {
  const DocumentsModuleScreen({super.key});

  @override
  ConsumerState<DocumentsModuleScreen> createState() =>
      _DocumentsModuleScreenState();
}

class _DocumentsModuleScreenState extends ConsumerState<DocumentsModuleScreen> {
  final _searchController = TextEditingController();
  final _tagController = TextEditingController();
  final _linkIdController = TextEditingController();
  final _expiryDateController = TextEditingController();
  bool _uploading = false;
  String _accessLevel = 'org';
  String _tagFilter = 'all';
  String _docStatus = 'active';
  String _linkedEntityType = 'none';
  final Set<String> _restrictedRoles = {'accountant'};

  @override
  void dispose() {
    _searchController.dispose();
    _tagController.dispose();
    _linkIdController.dispose();
    _expiryDateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final docsAsync = ref.watch(documentsProvider);
    final invoicesAsync = ref.watch(invoicesProvider);
    final liabilitiesAsync = ref.watch(taxLiabilitiesProvider);
    final profileAsync = ref.watch(currentProfileProvider);
    final query = _searchController.text.trim().toLowerCase();
    final role = profileAsync.value?['role']?.toString() ?? '';
    final canManageDocs =
        role == 'owner' || role == 'admin' || role == 'accountant';

    return GenericModuleScreen(
      title: 'Documents',
      menuKey: 'documents',
      body: ListView(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search documents...',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed:
                        _uploading || !canManageDocs ? null : _uploadDocument,
                    icon: const Icon(Icons.upload_file),
                    label: Text(_uploading ? 'Uploading...' : 'Upload'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 260,
                    child: TextField(
                      controller: _tagController,
                      decoration: const InputDecoration(
                        labelText: 'Tags (comma separated)',
                        hintText: 'e.g vat, payroll, legal',
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 210,
                    child: DropdownButtonFormField<String>(
                      initialValue: _accessLevel,
                      decoration: const InputDecoration(labelText: 'Access'),
                      items: const [
                        DropdownMenuItem(value: 'org', child: Text('Org-wide')),
                        DropdownMenuItem(
                            value: 'restricted',
                            child: Text('Restricted role')),
                        DropdownMenuItem(
                            value: 'owner_admin',
                            child: Text('Owner/Admin only')),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _accessLevel = value);
                      },
                    ),
                  ),
                  SizedBox(
                    width: 180,
                    child: DropdownButtonFormField<String>(
                      initialValue: _docStatus,
                      decoration: const InputDecoration(labelText: 'Lifecycle'),
                      items: const [
                        DropdownMenuItem(
                            value: 'active', child: Text('Active')),
                        DropdownMenuItem(
                            value: 'archived', child: Text('Archived')),
                        DropdownMenuItem(
                            value: 'expired', child: Text('Expired')),
                        DropdownMenuItem(
                            value: 'superseded', child: Text('Superseded')),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _docStatus = value);
                      },
                    ),
                  ),
                  SizedBox(
                    width: 200,
                    child: DropdownButtonFormField<String>(
                      initialValue: _linkedEntityType,
                      decoration: const InputDecoration(labelText: 'Linked To'),
                      items: const [
                        DropdownMenuItem(
                            value: 'none', child: Text('Not linked')),
                        DropdownMenuItem(
                            value: 'invoice', child: Text('Invoice')),
                        DropdownMenuItem(
                            value: 'filing', child: Text('Filing')),
                        DropdownMenuItem(value: 'dpia', child: Text('DPIA')),
                        DropdownMenuItem(
                            value: 'incident', child: Text('Incident')),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _linkedEntityType = value);
                      },
                    ),
                  ),
                  SizedBox(
                    width: 220,
                    child: TextField(
                      controller: _linkIdController,
                      decoration: const InputDecoration(
                          labelText: 'Linked Record ID (optional)'),
                    ),
                  ),
                  SizedBox(
                    width: 220,
                    child: TextField(
                      controller: _expiryDateController,
                      readOnly: true,
                      onTap: _pickExpiryDate,
                      decoration: InputDecoration(
                        labelText: 'Expiry Date',
                        hintText: 'YYYY-MM-DD',
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_expiryDateController.text.trim().isNotEmpty)
                              IconButton(
                                tooltip: 'Clear date',
                                icon: const Icon(Icons.close),
                                onPressed: () {
                                  _expiryDateController.clear();
                                  setState(() {});
                                },
                              ),
                            IconButton(
                              tooltip: 'Select date',
                              icon: const Icon(Icons.calendar_today_outlined),
                              onPressed: _pickExpiryDate,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (_accessLevel == 'restricted')
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FilterChip(
                          label: const Text('Accountant'),
                          selected: _restrictedRoles.contains('accountant'),
                          onSelected: (_) => setState(() {
                            if (_restrictedRoles.contains('accountant')) {
                              _restrictedRoles.remove('accountant');
                            } else {
                              _restrictedRoles.add('accountant');
                            }
                          }),
                        ),
                        const SizedBox(width: 6),
                        FilterChip(
                          label: const Text('Agent'),
                          selected: _restrictedRoles.contains('agent'),
                          onSelected: (_) => setState(() {
                            if (_restrictedRoles.contains('agent')) {
                              _restrictedRoles.remove('agent');
                            } else {
                              _restrictedRoles.add('agent');
                            }
                          }),
                        ),
                      ],
                    ),
                  if (!canManageDocs)
                    const Text(
                        'View-only access (owner/admin/accountant required for uploads).'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          docsAsync.when(
            data: (docs) {
              final now = DateTime.now();
              final today = DateTime(now.year, now.month, now.day);
              int expiring7 = 0;
              int expiring30 = 0;
              int expired = 0;
              for (final doc in docs) {
                final expiry = DateTime.tryParse(doc.expiryDate ?? '');
                if (expiry == null) continue;
                final day = DateTime(expiry.year, expiry.month, expiry.day);
                final delta = day.difference(today).inDays;
                if (doc.status == 'expired' || delta < 0) {
                  expired++;
                } else if (delta <= 7) {
                  expiring7++;
                } else if (delta <= 30) {
                  expiring30++;
                }
              }
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _MiniCard(title: 'Expiring (7d)', value: '$expiring7'),
                  _MiniCard(title: 'Expiring (30d)', value: '$expiring30'),
                  _MiniCard(title: 'Expired', value: '$expired'),
                ],
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          const SizedBox(height: 12),
          docsAsync.when(
            data: (docs) {
              final allTags = <String>{};
              for (final doc in docs) {
                allTags.addAll(doc.tags.map((t) => t.toLowerCase()));
              }
              final tagsSorted = allTags.toList()..sort();
              final mapped = docs
                  .where((doc) {
                    final matchesName =
                        query.isEmpty || doc.name.toLowerCase().contains(query);
                    final matchesTag = _tagFilter == 'all' ||
                        doc.tags.any((tag) => tag.toLowerCase() == _tagFilter);
                    return matchesName && matchesTag;
                  })
                  .map(
                    (doc) => _DocTile(
                      name: doc.name,
                      folder:
                          'Supabase Storage • ${doc.tags.isEmpty ? "untagged" : doc.tags.join(", ")} • ${doc.linkedEntityType ?? "unlinked"}',
                      size: doc.size == null ? '-' : _fileSize(doc.size!),
                      owner:
                          '${doc.accessLevel} • ${doc.status} • ${doc.expiryDate ?? 'no-expiry'}',
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'open_linked') {
                            _openLinkedRecord(doc);
                          } else if (value == 'copy_link') {
                            _copyDownloadLink(doc.path);
                          } else if (value == 'delete' && canManageDocs) {
                            _deleteDocument(doc.path);
                          }
                        },
                        itemBuilder: (_) => [
                          if (doc.linkedEntityType != null &&
                              doc.linkedEntityType!.isNotEmpty &&
                              doc.linkedEntityType != 'none' &&
                              doc.linkedEntityId != null &&
                              doc.linkedEntityId!.isNotEmpty)
                            const PopupMenuItem(
                              value: 'open_linked',
                              child: Text('Open Linked Record'),
                            ),
                          const PopupMenuItem(
                            value: 'copy_link',
                            child: Text('Copy Download Link'),
                          ),
                          if (canManageDocs)
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete'),
                            ),
                        ],
                      ),
                    ),
                  )
                  .toList();
              final tagChips = [
                ChoiceChip(
                  label: const Text('All tags'),
                  selected: _tagFilter == 'all',
                  onSelected: (_) => setState(() => _tagFilter = 'all'),
                ),
                ...tagsSorted.map(
                  (tag) => ChoiceChip(
                    label: Text(tag),
                    selected: _tagFilter == tag,
                    onSelected: (_) => setState(() => _tagFilter = tag),
                  ),
                ),
              ];
              if (mapped.isEmpty) {
                return const Card(
                  child: ListTile(
                    title: Text('No uploaded documents yet'),
                    subtitle: Text(
                        'Upload VAT returns, receipts, and evidence files here.'),
                  ),
                );
              }
              return Column(
                children: [
                  if (tagsSorted.isNotEmpty)
                    Align(
                      alignment: Alignment.centerLeft,
                      child:
                          Wrap(spacing: 8, runSpacing: 8, children: tagChips),
                    ),
                  if (tagsSorted.isNotEmpty) const SizedBox(height: 8),
                  ...mapped,
                ],
              );
            },
            loading: () => const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
            error: (error, _) => Card(
              child: ListTile(
                title: Text('Storage documents unavailable: $error'),
                subtitle: const Text(
                    'Ensure the "documents" storage bucket exists and is accessible.'),
              ),
            ),
          ),
          const SizedBox(height: 8),
          invoicesAsync.when(
            data: (invoices) {
              final mapped = invoices
                  .map((invoice) => _DocTile(
                        name:
                            'Invoice_${invoice.id.substring(0, 8).toUpperCase()}.pdf',
                        folder: 'Invoicing',
                        size: 'Generated',
                        owner: invoice.customerName,
                      ))
                  .where((doc) =>
                      query.isEmpty || doc.name.toLowerCase().contains(query))
                  .toList();
              if (mapped.isEmpty) {
                return const Card(
                  child: ListTile(
                    title: Text('No invoice documents yet'),
                    subtitle:
                        Text('Create invoices to generate document records.'),
                  ),
                );
              }
              return Column(children: mapped);
            },
            loading: () => const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
            error: (error, _) => const Card(
                child: ListTile(
                    title: Text('Could not load documents right now.'))),
          ),
          const SizedBox(height: 8),
          liabilitiesAsync.when(
            data: (liabilities) {
              final mapped = liabilities
                  .map((liability) => _DocTile(
                        name:
                            '${liability.taxType.toUpperCase()}_${liability.period.replaceAll(' ', '_')}_WorkingPaper.pdf',
                        folder: 'Filings',
                        size: 'Draft',
                        owner: liability.status,
                      ))
                  .where((doc) =>
                      query.isEmpty || doc.name.toLowerCase().contains(query))
                  .toList();
              if (mapped.isEmpty) return const SizedBox.shrink();
              return Column(children: mapped);
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Future<void> _uploadDocument() async {
    setState(() => _uploading = true);
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      final userId = ref.read(currentUserProvider)?.id;
      final profile = await ref.read(currentProfileProvider.future);
      final role = profile?['role']?.toString() ?? '';
      if (orgId == null)
        throw Exception('No organization linked to your profile.');
      if (!(role == 'owner' || role == 'admin' || role == 'accountant')) {
        throw Exception('You do not have permission to upload documents.');
      }

      final result = await FilePicker.platform.pickFiles(
        withData: true,
        allowMultiple: false,
      );
      if (result == null || result.files.isEmpty) return;

      final file = result.files.single;
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) {
        throw Exception('Could not read file bytes from picker.');
      }

      final now = DateTime.now().millisecondsSinceEpoch;
      final safeName =
          (file.name.isEmpty ? 'document.bin' : file.name).replaceAll(' ', '_');
      final path = '$orgId/${now}_$safeName';

      await Supabase.instance.client.storage.from('documents').uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(upsert: false),
          );
      final tags = _tagController.text
          .split(',')
          .map((tag) => tag.trim().toLowerCase())
          .where((tag) => tag.isNotEmpty)
          .toSet()
          .toList();
      await Supabase.instance.client.from('document_records').insert({
        'org_id': orgId,
        'storage_path': path,
        'display_name': safeName,
        'tags': tags,
        'access_level': _accessLevel,
        'document_status': _docStatus,
        'linked_entity_type':
            _linkedEntityType == 'none' ? null : _linkedEntityType,
        'linked_entity_id': _linkIdController.text.trim().isEmpty
            ? null
            : _linkIdController.text.trim(),
        'expiry_date': _expiryDateController.text.trim().isEmpty
            ? null
            : _expiryDateController.text.trim(),
        'allowed_roles': _accessLevel == 'restricted'
            ? _restrictedRoles.toList()
            : <String>[],
        'file_size': bytes.length,
        'uploaded_by': userId,
      });
      ref.read(documentsRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Document uploaded successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _uploading = false);
      }
    }
  }

  Future<void> _pickExpiryDate() async {
    final now = DateTime.now();
    final initial = DateTime.tryParse(_expiryDateController.text.trim()) ?? now;
    final selected = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 10),
      lastDate: DateTime(now.year + 20),
    );
    if (selected == null) return;
    _expiryDateController.text = selected.toIso8601String().split('T').first;
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _openLinkedRecord(DocumentRecord doc) async {
    final type = doc.linkedEntityType;
    final id = doc.linkedEntityId;
    if (type == null || id == null || id.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('No linked record for this document yet.')),
      );
      return;
    }
    String title = 'Linked record';
    String subtitle = 'No matching linked record found.';
    if (type == 'invoice') {
      final invoices = await ref.read(invoicesProvider.future);
      final row = invoices
          .where((item) => item.id == id)
          .cast<InvoiceRecord?>()
          .firstWhere((_) => true, orElse: () => null);
      if (row != null) {
        title = 'Invoice ${row.id.substring(0, 8).toUpperCase()}';
        subtitle =
            '${row.customerName} • ${row.status} • ${_money(row.totalAmount)}';
      }
    } else if (type == 'filing') {
      final liabilities = await ref.read(taxLiabilitiesProvider.future);
      final row = liabilities
          .where((item) => item.id == id)
          .cast<TaxLiabilityRecord?>()
          .firstWhere((_) => true, orElse: () => null);
      if (row != null) {
        title = '${row.taxType.toUpperCase()} filing';
        subtitle = '${row.period} • ${row.status} • due ${row.dueDate}';
      }
    } else if (type == 'dpia') {
      final rows = await ref.read(dpiaAssessmentsProvider.future);
      final row = rows
          .where((item) => item.id == id)
          .cast<DpiaRecord?>()
          .firstWhere((_) => true, orElse: () => null);
      if (row != null) {
        title = 'DPIA';
        subtitle =
            '${row.processingActivity} • ${row.status} • ${row.escalationLevel}';
      }
    } else if (type == 'incident') {
      final rows = await ref.read(incidentAlertsProvider.future);
      final row = rows
          .where((item) => item.id == id)
          .cast<IncidentAlertRecord?>()
          .firstWhere((_) => true, orElse: () => null);
      if (row != null) {
        title = 'Incident';
        subtitle = '${row.title} • ${row.status} • ${row.severity}';
      }
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: Text(subtitle),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _copyDownloadLink(String path) async {
    try {
      final url = await Supabase.instance.client.storage
          .from('documents')
          .createSignedUrl(path, 3600);
      await Clipboard.setData(ClipboardData(text: url));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Download link copied to clipboard.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not create download link. Please try again.')),
      );
    }
  }

  Future<void> _deleteDocument(String path) async {
    try {
      await Supabase.instance.client.storage.from('documents').remove([path]);
      await Supabase.instance.client
          .from('document_records')
          .delete()
          .eq('storage_path', path);
      ref.read(documentsRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Document deleted.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e')),
      );
    }
  }
}

class ComplianceModuleScreen extends ConsumerStatefulWidget {
  const ComplianceModuleScreen({super.key});

  @override
  ConsumerState<ComplianceModuleScreen> createState() =>
      _ComplianceModuleScreenState();
}

class _ComplianceModuleScreenState
    extends ConsumerState<ComplianceModuleScreen> {
  final _purposeController = TextEditingController();
  final _dpiaActivityController = TextEditingController();
  final _retentionDaysController = TextEditingController(text: '365');
  final _incidentTitleController = TextEditingController();
  final _incidentDescriptionController = TextEditingController();
  final _exceptionReasonController = TextEditingController();
  final _exceptionResourceIdController = TextEditingController();
  String _subjectType = 'customer';
  String _legalBasis = 'consent';
  String _dpiaRisk = 'medium';
  String _dpiaStatus = 'draft';
  String _retentionClass = 'tax_records';
  String _retentionAction = 'archive';
  String _incidentSeverity = 'medium';
  String? _dpiaOwnerId;
  String? _incidentOwnerId;
  String _exceptionResourceType = 'dpia';
  bool _exceptionsPendingOnly = true;

  @override
  void dispose() {
    _purposeController.dispose();
    _dpiaActivityController.dispose();
    _retentionDaysController.dispose();
    _incidentTitleController.dispose();
    _incidentDescriptionController.dispose();
    _exceptionReasonController.dispose();
    _exceptionResourceIdController.dispose();
    super.dispose();
  }

  Future<void> _addConsent() async {
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      if (orgId == null) throw Exception('No organization linked to user.');
      if (_purposeController.text.trim().isEmpty) {
        throw Exception('Purpose is required.');
      }
      await ref.read(complianceServiceProvider).addConsent(
            orgId: orgId,
            subjectType: _subjectType,
            legalBasis: _legalBasis,
            purpose: _purposeController.text.trim(),
            consentGiven: true,
          );
      await ref.read(complianceServiceProvider).logCriticalAction(
        orgId: orgId,
        actionType: 'ndpa_consent_recorded',
        targetResource: 'ndpa_consents',
        severity: 'medium',
        metadata: {'legal_basis': _legalBasis, 'subject_type': _subjectType},
      );
      ref.read(complianceRefreshProvider.notifier).state++;
      if (!mounted) return;
      _purposeController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('NDPA consent record saved.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not save consent record. Please try again.')),
      );
    }
  }

  Future<void> _createDpia() async {
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      if (orgId == null) throw Exception('No organization linked to user.');
      if (_dpiaActivityController.text.trim().isEmpty) {
        throw Exception('Processing activity is required.');
      }
      await ref.read(complianceServiceProvider).createDpia(
            orgId: orgId,
            processingActivity: _dpiaActivityController.text.trim(),
            riskLevel: _dpiaRisk,
            status: _dpiaStatus,
            ownerUserId: _dpiaOwnerId,
            dueDate: DateTime.now()
                .add(const Duration(days: 14))
                .toIso8601String()
                .split('T')
                .first,
          );
      await ref.read(complianceServiceProvider).logCriticalAction(
        orgId: orgId,
        actionType: 'dpia_created',
        targetResource: 'dpia_assessments',
        severity: _dpiaRisk == 'high' ? 'high' : 'medium',
        metadata: {'risk_level': _dpiaRisk, 'status': _dpiaStatus},
      );
      ref.read(complianceRefreshProvider.notifier).state++;
      if (!mounted) return;
      _dpiaActivityController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('DPIA assessment created.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not create DPIA. Please try again.')),
      );
    }
  }

  Future<void> _saveRetentionPolicy() async {
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      if (orgId == null) throw Exception('No organization linked to user.');
      final retentionDays =
          int.tryParse(_retentionDaysController.text.trim()) ?? 0;
      if (retentionDays <= 0)
        throw Exception('Retention days must be greater than zero.');
      await ref.read(complianceServiceProvider).upsertRetentionPolicy(
            orgId: orgId,
            dataClass: _retentionClass,
            retentionDays: retentionDays,
            actionOnExpiry: _retentionAction,
            enabled: true,
          );
      await ref.read(complianceServiceProvider).logCriticalAction(
        orgId: orgId,
        actionType: 'retention_policy_updated',
        targetResource: 'retention_policies',
        severity: 'medium',
        metadata: {'data_class': _retentionClass, 'days': retentionDays},
      );
      ref.read(complianceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Retention policy saved.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Could not save retention policy. Please try again.')),
      );
    }
  }

  Future<void> _createIncident() async {
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      if (orgId == null) throw Exception('No organization linked to user.');
      final title = _incidentTitleController.text.trim();
      if (title.isEmpty) throw Exception('Incident title is required.');
      await ref.read(complianceServiceProvider).createIncident(
            orgId: orgId,
            title: title,
            severity: _incidentSeverity,
            description: _incidentDescriptionController.text.trim(),
            ownerUserId: _incidentOwnerId,
          );
      await ref.read(complianceServiceProvider).logCriticalAction(
        orgId: orgId,
        actionType: 'incident_created',
        targetResource: 'incident_alerts',
        severity: _incidentSeverity,
        metadata: {'title': title},
      );
      ref.read(complianceRefreshProvider.notifier).state++;
      if (!mounted) return;
      _incidentTitleController.clear();
      _incidentDescriptionController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Incident alert created.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not create incident. Please try again.')),
      );
    }
  }

  Future<void> _createComplianceException() async {
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      if (orgId == null) throw Exception('No organization linked to user.');
      final reason = _exceptionReasonController.text.trim();
      if (reason.isEmpty) throw Exception('Exception reason is required.');
      await ref.read(complianceServiceProvider).createComplianceException(
            orgId: orgId,
            resourceType: _exceptionResourceType,
            resourceId: _exceptionResourceIdController.text.trim().isEmpty
                ? null
                : _exceptionResourceIdController.text.trim(),
            reason: reason,
            expiresAt: DateTime.now().add(const Duration(days: 30)),
          );
      await ref.read(complianceServiceProvider).logCriticalAction(
        orgId: orgId,
        actionType: 'compliance_exception_requested',
        targetResource: 'compliance_exceptions',
        severity: 'high',
        metadata: {'resource_type': _exceptionResourceType},
      );
      ref.read(complianceRefreshProvider.notifier).state++;
      _exceptionReasonController.clear();
      _exceptionResourceIdController.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Compliance exception request submitted.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not submit exception request.')),
      );
    }
  }

  Future<bool> _confirmExceptionAction({
    required String action,
    required String resourceType,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title:
            Text('${action[0].toUpperCase()}${action.substring(1)} Exception'),
        content: Text(
            'Are you sure you want to $action this $resourceType exception request?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(action[0].toUpperCase() + action.substring(1)),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _handleExceptionDecision({
    required ComplianceExceptionRecord row,
    required String status,
  }) async {
    final action = status == 'approved' ? 'approve' : 'reject';
    final confirmed = await _confirmExceptionAction(
      action: action,
      resourceType: row.resourceType,
    );
    if (!confirmed) return;
    try {
      await ref.read(complianceServiceProvider).updateComplianceExceptionStatus(
            exceptionId: row.id,
            status: status,
          );
      final orgId = await ref.read(currentOrgIdProvider.future);
      if (orgId != null) {
        await ref.read(complianceServiceProvider).logCriticalAction(
          orgId: orgId,
          actionType: status == 'approved'
              ? 'compliance_exception_approved'
              : 'compliance_exception_rejected',
          targetResource: 'compliance_exceptions',
          severity: 'medium',
          metadata: {'exception_id': row.id},
        );
      }
      ref.read(complianceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Exception ${status == 'approved' ? 'approved' : 'rejected'} successfully.'),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update exception status.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(complianceSummaryProvider);
    final consentAsync = ref.watch(ndpaConsentsProvider);
    final dpiaAsync = ref.watch(dpiaAssessmentsProvider);
    final retentionAsync = ref.watch(retentionPoliciesProvider);
    final auditAsync = ref.watch(complianceAuditLogsProvider);
    final incidentsAsync = ref.watch(incidentAlertsProvider);
    final exceptionsAsync = ref.watch(complianceExceptionsProvider);
    final teamAsync = ref.watch(teamMembersProvider);
    final profileAsync = ref.watch(currentProfileProvider);
    final role = profileAsync.value?['role']?.toString() ?? '';
    final canApproveExceptions = role == 'owner' || role == 'admin';

    return GenericModuleScreen(
      title: 'Compliance',
      menuKey: 'compliance',
      body: ListView(
        children: [
          summaryAsync.when(
            data: (s) => Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _MiniCard(title: 'NDPA Consents', value: '${s.consents}'),
                _MiniCard(title: 'Open DPIA', value: '${s.openDpia}'),
                _MiniCard(
                    title: 'Retention Policies',
                    value: '${s.retentionPolicies}'),
                _MiniCard(title: 'Open Incidents', value: '${s.openIncidents}'),
                _MiniCard(
                    title: 'Compliance Health',
                    value:
                        '${s.healthScore}% (${s.healthDelta >= 0 ? '+' : ''}${s.healthDelta})'),
              ],
            ),
            loading: () => const SizedBox(
              height: 70,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) =>
                const Text('Could not load compliance summary right now.'),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.health_and_safety_outlined),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                        'Run auto-escalation to update DPIA and Incident urgency based on due dates and age.'),
                  ),
                  OutlinedButton.icon(
                    onPressed: !canApproveExceptions
                        ? null
                        : () async {
                            try {
                              final orgId =
                                  await ref.read(currentOrgIdProvider.future);
                              if (orgId == null) return;
                              final changed = await ref
                                  .read(complianceServiceProvider)
                                  .runComplianceEscalation(orgId: orgId);
                              ref
                                  .read(complianceRefreshProvider.notifier)
                                  .state++;
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text(
                                        'Compliance auto-escalation updated $changed records.')),
                              );
                            } catch (_) {
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'Compliance escalation could not run.'),
                                ),
                              );
                            }
                          },
                    icon: const Icon(Icons.auto_fix_high),
                    label: const Text('Run Compliance Escalation'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Owner Workload Board',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  teamAsync.when(
                    data: (members) {
                      final dpiaRows =
                          dpiaAsync.asData?.value ?? const <DpiaRecord>[];
                      final incidentRows = incidentsAsync.asData?.value ??
                          const <IncidentAlertRecord>[];
                      if (members.isEmpty) {
                        return const Text(
                            'No team members found for workload mapping.');
                      }
                      final tiles = members
                          .map((member) {
                            final id = member['id']?.toString() ?? '';
                            final name =
                                (member['full_name'] ?? member['email'] ?? id)
                                    .toString();
                            final openDpia = dpiaRows
                                .where((item) =>
                                    item.ownerUserId == id &&
                                    item.status != 'approved')
                                .length;
                            final highDpia = dpiaRows
                                .where((item) =>
                                    item.ownerUserId == id &&
                                    item.status != 'approved' &&
                                    item.escalationLevel != 'normal')
                                .length;
                            final openIncidents = incidentRows
                                .where((item) =>
                                    item.ownerUserId == id &&
                                    item.status != 'resolved')
                                .length;
                            final criticalIncidents = incidentRows
                                .where((item) =>
                                    item.ownerUserId == id &&
                                    item.status != 'resolved' &&
                                    (item.severity == 'critical' ||
                                        item.escalationLevel == 'critical'))
                                .length;
                            if (openDpia == 0 && openIncidents == 0) {
                              return null;
                            }
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading:
                                  const Icon(Icons.manage_accounts_outlined),
                              title: Text(name),
                              subtitle: Text(
                                'DPIA: $openDpia open ($highDpia escalated) • Incidents: $openIncidents open ($criticalIncidents critical)',
                              ),
                            );
                          })
                          .whereType<Widget>()
                          .toList();
                      if (tiles.isEmpty) {
                        return const Text('All owners are currently clear.');
                      }
                      return Column(children: tiles);
                    },
                    loading: () => const SizedBox(
                      height: 60,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (_, __) =>
                        const Text('Could not load owner workload.'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Compliance Exceptions',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SizedBox(
                        width: 180,
                        child: DropdownButtonFormField<String>(
                          initialValue: _exceptionResourceType,
                          decoration:
                              const InputDecoration(labelText: 'Resource Type'),
                          items: const [
                            DropdownMenuItem(
                                value: 'dpia', child: Text('DPIA')),
                            DropdownMenuItem(
                                value: 'incident', child: Text('Incident')),
                            DropdownMenuItem(
                                value: 'retention_policy',
                                child: Text('Retention Policy')),
                            DropdownMenuItem(
                                value: 'document', child: Text('Document')),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _exceptionResourceType = value);
                          },
                        ),
                      ),
                      SizedBox(
                        width: 230,
                        child: TextField(
                          controller: _exceptionResourceIdController,
                          decoration:
                              const InputDecoration(labelText: 'Resource ID'),
                        ),
                      ),
                      SizedBox(
                        width: 360,
                        child: TextField(
                          controller: _exceptionReasonController,
                          decoration: const InputDecoration(
                              labelText: 'Exception Reason'),
                        ),
                      ),
                      FilledButton(
                        onPressed: _createComplianceException,
                        child: const Text('Request Exception'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilterChip(
                        label: const Text('Pending only'),
                        selected: _exceptionsPendingOnly,
                        onSelected: (selected) =>
                            setState(() => _exceptionsPendingOnly = selected),
                      ),
                      exceptionsAsync.when(
                        data: (rows) => Text(
                            'Pending: ${rows.where((row) => row.status == 'pending').length}'),
                        loading: () => const SizedBox.shrink(),
                        error: (_, __) => const SizedBox.shrink(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (!canApproveExceptions)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text(
                        'Only owner/admin can approve or reject exception requests.',
                      ),
                    ),
                  exceptionsAsync.when(
                    data: (rows) {
                      final filtered = _exceptionsPendingOnly
                          ? rows
                              .where((row) => row.status == 'pending')
                              .toList()
                          : rows;
                      if (filtered.isEmpty) {
                        return const Text(
                            'No exception requests in the current filter.');
                      }
                      return Column(
                        children: filtered
                            .take(8)
                            .map(
                              (row) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.rule_folder_outlined),
                                title: Text(
                                    '${row.resourceType} • ${row.status.toUpperCase()}'),
                                subtitle: Text(
                                    '${row.reason} • resource: ${row.resourceId ?? '-'} • created: ${row.createdAt.split('T').first}'),
                                trailing: row.status != 'pending'
                                    ? const Text('Finalized')
                                    : Wrap(
                                        spacing: 8,
                                        children: [
                                          OutlinedButton(
                                            onPressed: !canApproveExceptions
                                                ? null
                                                : () =>
                                                    _handleExceptionDecision(
                                                      row: row,
                                                      status: 'approved',
                                                    ),
                                            child: const Text('Approve'),
                                          ),
                                          OutlinedButton(
                                            onPressed: !canApproveExceptions
                                                ? null
                                                : () =>
                                                    _handleExceptionDecision(
                                                      row: row,
                                                      status: 'rejected',
                                                    ),
                                            child: const Text('Reject'),
                                          ),
                                        ],
                                      ),
                              ),
                            )
                            .toList(),
                      );
                    },
                    loading: () => const SizedBox(
                      height: 50,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (_, __) =>
                        const Text('Could not load exception requests.'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('NDPA Consent and Legal Basis Logging',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SizedBox(
                        width: 190,
                        child: DropdownButtonFormField<String>(
                          initialValue: _subjectType,
                          decoration:
                              const InputDecoration(labelText: 'Subject'),
                          items: const [
                            DropdownMenuItem(
                                value: 'customer', child: Text('Customer')),
                            DropdownMenuItem(
                                value: 'employee', child: Text('Employee')),
                            DropdownMenuItem(
                                value: 'vendor', child: Text('Vendor')),
                            DropdownMenuItem(
                                value: 'partner', child: Text('Partner')),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _subjectType = value);
                          },
                        ),
                      ),
                      SizedBox(
                        width: 230,
                        child: DropdownButtonFormField<String>(
                          initialValue: _legalBasis,
                          decoration:
                              const InputDecoration(labelText: 'Legal Basis'),
                          items: const [
                            DropdownMenuItem(
                                value: 'consent', child: Text('Consent')),
                            DropdownMenuItem(
                                value: 'contract', child: Text('Contract')),
                            DropdownMenuItem(
                                value: 'legal_obligation',
                                child: Text('Legal Obligation')),
                            DropdownMenuItem(
                                value: 'legitimate_interest',
                                child: Text('Legitimate Interest')),
                            DropdownMenuItem(
                                value: 'public_task',
                                child: Text('Public Task')),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _legalBasis = value);
                          },
                        ),
                      ),
                      SizedBox(
                        width: 330,
                        child: TextField(
                          controller: _purposeController,
                          decoration: const InputDecoration(
                              labelText: 'Processing Purpose'),
                        ),
                      ),
                      FilledButton(
                          onPressed: _addConsent,
                          child: const Text('Log Consent')),
                    ],
                  ),
                  const SizedBox(height: 8),
                  consentAsync.when(
                    data: (rows) => Column(
                      children: rows
                          .take(4)
                          .map((row) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading:
                                    const Icon(Icons.verified_user_outlined),
                                title: Text(
                                    '${row.subjectType} • ${row.legalBasis}'),
                                subtitle: Text(
                                    '${row.purpose} • ${row.consentedAt.split('T').first}'),
                              ))
                          .toList(),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('DPIA Workflow and Retention Controls',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SizedBox(
                        width: 300,
                        child: TextField(
                          controller: _dpiaActivityController,
                          decoration: const InputDecoration(
                              labelText: 'Processing Activity'),
                        ),
                      ),
                      SizedBox(
                        width: 150,
                        child: DropdownButtonFormField<String>(
                          initialValue: _dpiaRisk,
                          decoration: const InputDecoration(labelText: 'Risk'),
                          items: const [
                            DropdownMenuItem(value: 'low', child: Text('Low')),
                            DropdownMenuItem(
                                value: 'medium', child: Text('Medium')),
                            DropdownMenuItem(
                                value: 'high', child: Text('High')),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _dpiaRisk = value);
                          },
                        ),
                      ),
                      SizedBox(
                        width: 150,
                        child: DropdownButtonFormField<String>(
                          initialValue: _dpiaStatus,
                          decoration:
                              const InputDecoration(labelText: 'Status'),
                          items: const [
                            DropdownMenuItem(
                                value: 'draft', child: Text('Draft')),
                            DropdownMenuItem(
                                value: 'in_review', child: Text('In Review')),
                            DropdownMenuItem(
                                value: 'approved', child: Text('Approved')),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _dpiaStatus = value);
                          },
                        ),
                      ),
                      SizedBox(
                        width: 220,
                        child: teamAsync.when(
                          data: (members) => DropdownButtonFormField<String>(
                            initialValue: _dpiaOwnerId ?? 'unassigned',
                            decoration:
                                const InputDecoration(labelText: 'Owner'),
                            items: [
                              const DropdownMenuItem<String>(
                                  value: 'unassigned',
                                  child: Text('Unassigned')),
                              ...members.map(
                                (m) => DropdownMenuItem<String>(
                                  value: m['id']?.toString(),
                                  child: Text(
                                      (m['full_name'] ?? m['email'] ?? m['id'])
                                          .toString()),
                                ),
                              ),
                            ],
                            onChanged: (value) => setState(() => _dpiaOwnerId =
                                value == 'unassigned' ? null : value),
                          ),
                          loading: () => const SizedBox(
                              height: 50,
                              child:
                                  Center(child: CircularProgressIndicator())),
                          error: (_, __) =>
                              const Text('Owner list unavailable'),
                        ),
                      ),
                      FilledButton(
                          onPressed: _createDpia,
                          child: const Text('Create DPIA')),
                    ],
                  ),
                  const SizedBox(height: 8),
                  dpiaAsync.when(
                    data: (rows) => Column(
                      children: rows
                          .take(4)
                          .map((row) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.fact_check_outlined),
                                title: Text(row.processingActivity),
                                subtitle: Text(
                                    'Risk: ${row.riskLevel} • Status: ${row.status} • Escalation: ${row.escalationLevel} • Due: ${row.dueDate ?? '-'}'),
                              ))
                          .toList(),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                  const Divider(height: 24),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SizedBox(
                        width: 180,
                        child: DropdownButtonFormField<String>(
                          initialValue: _retentionClass,
                          decoration:
                              const InputDecoration(labelText: 'Data Class'),
                          items: const [
                            DropdownMenuItem(
                                value: 'tax_records',
                                child: Text('Tax Records')),
                            DropdownMenuItem(
                                value: 'payroll_records',
                                child: Text('Payroll Records')),
                            DropdownMenuItem(
                                value: 'billing_records',
                                child: Text('Billing Records')),
                            DropdownMenuItem(
                                value: 'user_profiles',
                                child: Text('User Profiles')),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _retentionClass = value);
                          },
                        ),
                      ),
                      SizedBox(
                        width: 140,
                        child: TextField(
                          controller: _retentionDaysController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Days'),
                        ),
                      ),
                      SizedBox(
                        width: 150,
                        child: DropdownButtonFormField<String>(
                          initialValue: _retentionAction,
                          decoration:
                              const InputDecoration(labelText: 'Expiry Action'),
                          items: const [
                            DropdownMenuItem(
                                value: 'archive', child: Text('Archive')),
                            DropdownMenuItem(
                                value: 'delete', child: Text('Delete')),
                            DropdownMenuItem(
                                value: 'anonymize', child: Text('Anonymize')),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _retentionAction = value);
                          },
                        ),
                      ),
                      FilledButton(
                          onPressed: _saveRetentionPolicy,
                          child: const Text('Save Policy')),
                    ],
                  ),
                  const SizedBox(height: 8),
                  retentionAsync.when(
                    data: (rows) => Column(
                      children: rows
                          .take(4)
                          .map((row) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.policy_outlined),
                                title: Text(row.dataClass),
                                subtitle: Text(
                                    '${row.retentionDays} days • ${row.actionOnExpiry} • ${row.enabled ? 'enabled' : 'disabled'}'),
                              ))
                          .toList(),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Incident Response and Alerting',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SizedBox(
                        width: 260,
                        child: TextField(
                          controller: _incidentTitleController,
                          decoration: const InputDecoration(
                              labelText: 'Incident Title'),
                        ),
                      ),
                      SizedBox(
                        width: 200,
                        child: TextField(
                          controller: _incidentDescriptionController,
                          decoration:
                              const InputDecoration(labelText: 'Description'),
                        ),
                      ),
                      SizedBox(
                        width: 150,
                        child: DropdownButtonFormField<String>(
                          initialValue: _incidentSeverity,
                          decoration:
                              const InputDecoration(labelText: 'Severity'),
                          items: const [
                            DropdownMenuItem(value: 'low', child: Text('Low')),
                            DropdownMenuItem(
                                value: 'medium', child: Text('Medium')),
                            DropdownMenuItem(
                                value: 'high', child: Text('High')),
                            DropdownMenuItem(
                                value: 'critical', child: Text('Critical')),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _incidentSeverity = value);
                          },
                        ),
                      ),
                      SizedBox(
                        width: 220,
                        child: teamAsync.when(
                          data: (members) => DropdownButtonFormField<String>(
                            initialValue: _incidentOwnerId ?? 'unassigned',
                            decoration:
                                const InputDecoration(labelText: 'Owner'),
                            items: [
                              const DropdownMenuItem<String>(
                                  value: 'unassigned',
                                  child: Text('Unassigned')),
                              ...members.map(
                                (m) => DropdownMenuItem<String>(
                                  value: m['id']?.toString(),
                                  child: Text(
                                      (m['full_name'] ?? m['email'] ?? m['id'])
                                          .toString()),
                                ),
                              ),
                            ],
                            onChanged: (value) => setState(() =>
                                _incidentOwnerId =
                                    value == 'unassigned' ? null : value),
                          ),
                          loading: () => const SizedBox(
                              height: 50,
                              child:
                                  Center(child: CircularProgressIndicator())),
                          error: (_, __) =>
                              const Text('Owner list unavailable'),
                        ),
                      ),
                      FilledButton(
                          onPressed: _createIncident,
                          child: const Text('Create Alert')),
                    ],
                  ),
                  const SizedBox(height: 8),
                  incidentsAsync.when(
                    data: (rows) => Column(
                      children: rows
                          .take(5)
                          .map((row) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.warning_amber_rounded,
                                    color: Colors.orange),
                                title: Text(row.title),
                                subtitle: Text(
                                    '${row.severity} • ${row.status} • ${row.escalationLevel} • ${row.createdAt.split('T').first}'),
                                trailing: row.status == 'resolved'
                                    ? const Text('Closed')
                                    : OutlinedButton(
                                        onPressed: () async {
                                          await ref
                                              .read(complianceServiceProvider)
                                              .resolveIncident(
                                                incidentId: row.id,
                                              );
                                          ref
                                              .read(complianceRefreshProvider
                                                  .notifier)
                                              .state++;
                                        },
                                        child: const Text('Resolve'),
                                      ),
                              ))
                          .toList(),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Immutable Audit Logs for Critical Actions',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  auditAsync.when(
                    data: (rows) {
                      if (rows.isEmpty) {
                        return const Text(
                            'No audit records yet. Compliance actions will appear here.');
                      }
                      return Column(
                        children: rows
                            .take(8)
                            .map((row) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(Icons.lock_outline),
                                  title: Text(
                                      '${row.actionType} • ${row.targetResource}'),
                                  subtitle: Text(
                                      '${row.severity} • ${row.createdAt.split('T').first}'),
                                ))
                            .toList(),
                      );
                    },
                    loading: () => const SizedBox(
                      height: 60,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) =>
                        const Text('Could not load audit logs right now.'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PaymentsModuleScreen extends ConsumerStatefulWidget {
  const PaymentsModuleScreen({super.key});

  @override
  ConsumerState<PaymentsModuleScreen> createState() =>
      _PaymentsModuleScreenState();
}

class _PaymentsModuleScreenState extends ConsumerState<PaymentsModuleScreen> {
  String _provider = 'paystack';
  String? _busyPlanId;
  String? _busyReference;
  String? _busyRefundId;
  String? _busyRefundReviewId;

  Future<void> _startCheckout(PlanRecord plan) async {
    setState(() => _busyPlanId = plan.id);
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      if (orgId == null) throw Exception('No organization linked to user.');
      final url =
          await ref.read(billingServiceProvider).startSubscriptionCheckout(
                orgId: orgId,
                planId: plan.id,
                provider: _provider,
                amountKobo: plan.priceKobo,
              );
      ref.read(billingRefreshProvider.notifier).state++;
      if (!mounted) return;
      await Clipboard.setData(ClipboardData(text: url));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'Checkout URL copied. Complete payment then verify webhook.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not start checkout. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _busyPlanId = null);
    }
  }

  Future<void> _verifyTransaction(PaymentTransactionRecord tx) async {
    if (!kDebugMode) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Manual verification is disabled in production. Use provider webhook events only.'),
        ),
      );
      return;
    }
    setState(() => _busyReference = tx.reference);
    try {
      await ref.read(billingServiceProvider).verifyWebhook(
            reference: tx.reference,
            signature: 'local-dev-signature',
            success: true,
          );
      ref.read(billingRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Webhook verified and billing records updated.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Verification failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _busyReference = null);
    }
  }

  Future<void> _requestRefund(PaymentTransactionRecord tx) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Request Refund'),
        content: Text(
            'Create refund request for ${tx.reference} (${_money(tx.amountKobo / 100)})?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Request'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _busyRefundId = tx.id);
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      if (orgId == null) throw Exception('No organization linked to user.');
      await ref.read(billingServiceProvider).requestRefund(
            transactionId: tx.id,
            orgId: orgId,
            amountKobo: tx.amountKobo,
            reason: 'User-requested refund from billing dashboard',
          );
      ref.read(billingRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Refund request created.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not request refund. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _busyRefundId = null);
    }
  }

  Future<void> _reviewRefund({
    required BillingRefundRecord refund,
    required String status,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('${status[0].toUpperCase()}${status.substring(1)} Refund'),
        content: Text(
            'Confirm $status for refund request ${refund.id.substring(0, 8)}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(status[0].toUpperCase() + status.substring(1)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _busyRefundReviewId = refund.id);
    try {
      await ref.read(billingServiceProvider).reviewRefund(
            refundId: refund.id,
            status: status,
            reviewNote: 'Reviewed from Payments dashboard',
          );
      ref.read(billingRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Refund ${status.toUpperCase()} successfully.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update refund status.')),
      );
    } finally {
      if (mounted) setState(() => _busyRefundReviewId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final plansAsync = ref.watch(plansProvider);
    final subAsync = ref.watch(activeSubscriptionProvider);
    final paymentTxAsync = ref.watch(paymentTransactionsProvider);
    final receiptsAsync = ref.watch(billingReceiptsProvider);
    final refundsAsync = ref.watch(billingRefundsProvider);
    final role =
        ref.watch(currentProfileProvider).value?['role']?.toString() ?? '';
    final canManageRefunds = role == 'owner' || role == 'admin';

    return GenericModuleScreen(
      title: 'Payments',
      menuKey: 'payments',
      body: ListView(
        children: [
          subAsync.when(
            data: (sub) {
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _MiniCard(
                      title: 'Current Plan',
                      value: sub?.planId.toUpperCase() ?? 'FREE'),
                  _MiniCard(
                      title: 'Status',
                      value: sub?.status.toUpperCase() ?? 'INACTIVE'),
                  _MiniCard(
                      title: 'Provider',
                      value: sub?.provider.toUpperCase() ?? '-'),
                  _MiniCard(title: 'Expiry', value: sub?.endsAt ?? '-'),
                ],
              );
            },
            loading: () => const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
            error: (error, _) => Card(
              child: const ListTile(
                  title:
                      Text('Could not load subscription summary right now.')),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Subscription & Plan Enforcement',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      SizedBox(
                        width: 200,
                        child: DropdownButtonFormField<String>(
                          initialValue: _provider,
                          decoration:
                              const InputDecoration(labelText: 'Payment Rail'),
                          items: const [
                            DropdownMenuItem(
                                value: 'paystack', child: Text('Paystack')),
                            DropdownMenuItem(
                                value: 'flutterwave',
                                child: Text('Flutterwave')),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _provider = value);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  plansAsync.when(
                    data: (plans) {
                      if (plans.isEmpty) {
                        return const Text('No plans configured yet.');
                      }
                      return Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: plans
                            .map(
                              (plan) => SizedBox(
                                width: 280,
                                child: Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          plan.name,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                  fontWeight: FontWeight.w700),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                            '₦${(plan.priceKobo / 100).toStringAsFixed(2)} / month'),
                                        const SizedBox(height: 8),
                                        Text(
                                          plan.features.join(', '),
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                        const SizedBox(height: 10),
                                        FilledButton(
                                          onPressed: _busyPlanId == plan.id
                                              ? null
                                              : () => _startCheckout(plan),
                                          child: Text(
                                            _busyPlanId == plan.id
                                                ? 'Starting...'
                                                : 'Checkout',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      );
                    },
                    loading: () => const SizedBox(
                      height: 70,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) =>
                        const Text('Could not load plans right now.'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: paymentTxAsync.when(
                data: (rows) {
                  if (rows.isEmpty)
                    return const Text('No billing transactions yet.');
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Webhook Verification & Billing History',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 10),
                      ...rows.take(8).map(
                            (row) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text('${row.reference} • ${row.provider}'),
                              subtitle: Text(
                                '${row.status.toUpperCase()} • ${row.type} • ${_money(row.amountKobo / 100)}',
                              ),
                              trailing: Wrap(
                                spacing: 6,
                                children: [
                                  if (row.status == 'pending' && kDebugMode)
                                    OutlinedButton(
                                      onPressed: _busyReference == row.reference
                                          ? null
                                          : () => _verifyTransaction(row),
                                      child: Text(
                                        _busyReference == row.reference
                                            ? 'Verifying...'
                                            : 'Verify Webhook',
                                      ),
                                    ),
                                  if (row.status == 'successful')
                                    TextButton(
                                      onPressed: !canManageRefunds ||
                                              _busyRefundId == row.id
                                          ? null
                                          : () => _requestRefund(row),
                                      child: Text(_busyRefundId == row.id
                                          ? 'Requesting...'
                                          : 'Request Refund'),
                                    ),
                                ],
                              ),
                            ),
                          ),
                    ],
                  );
                },
                loading: () => const SizedBox(
                  height: 80,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => const Text(
                    'Could not load billing transactions right now.'),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: receiptsAsync.when(
                data: (rows) {
                  if (rows.isEmpty) {
                    return const Text('No receipts issued yet.');
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: rows
                        .take(6)
                        .map(
                          (row) => ListTile(
                            leading: const Icon(Icons.receipt_long_outlined),
                            title: Text(row.receiptNumber),
                            subtitle:
                                Text('Issued ${row.issuedAt.split('T').first}'),
                            trailing: Text(_money(row.amountKobo / 100)),
                          ),
                        )
                        .toList(),
                  );
                },
                loading: () => const SizedBox(
                  height: 80,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) =>
                    const Text('Could not load receipts right now.'),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: refundsAsync.when(
                data: (rows) {
                  if (rows.isEmpty) {
                    return const Text('No refunds yet.');
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: rows
                        .take(6)
                        .map(
                          (row) => ListTile(
                            leading: const Icon(Icons.undo_outlined),
                            title: Text('Refund ${row.status.toUpperCase()}'),
                            subtitle: Text(
                              '${row.reason} • ${row.createdAt.split('T').first}'
                              '${row.reviewedBy != null ? ' • reviewed' : ''}',
                            ),
                            trailing: row.status == 'requested' &&
                                    canManageRefunds
                                ? Wrap(
                                    spacing: 6,
                                    children: [
                                      TextButton(
                                        onPressed: _busyRefundReviewId == row.id
                                            ? null
                                            : () => _reviewRefund(
                                                  refund: row,
                                                  status: 'approved',
                                                ),
                                        child: const Text('Approve'),
                                      ),
                                      TextButton(
                                        onPressed: _busyRefundReviewId == row.id
                                            ? null
                                            : () => _reviewRefund(
                                                  refund: row,
                                                  status: 'rejected',
                                                ),
                                        child: const Text('Reject'),
                                      ),
                                    ],
                                  )
                                : Text(_money(row.amountKobo / 100)),
                          ),
                        )
                        .toList(),
                  );
                },
                loading: () => const SizedBox(
                  height: 80,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) =>
                    const Text('Could not load refunds right now.'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ReportsModuleScreen extends ConsumerStatefulWidget {
  const ReportsModuleScreen({super.key});

  @override
  ConsumerState<ReportsModuleScreen> createState() =>
      _ReportsModuleScreenState();
}

class _ReportsModuleScreenState extends ConsumerState<ReportsModuleScreen> {
  String _reportPeriod = '90d';
  String _taxTypeFilter = 'all';
  final _reportRecipientsController = TextEditingController();
  String _reportDeliveryChannel = 'email';
  bool _schedulingReport = false;
  String? _busyReportJobId;

  @override
  void dispose() {
    _reportRecipientsController.dispose();
    super.dispose();
  }

  Future<void> _exportCsvPack() async {
    try {
      final invoices = await ref.read(invoicesProvider.future);
      final liabilities = await ref.read(taxLiabilitiesProvider.future);
      final transactions = await ref.read(transactionsProvider.future);

      final now = DateTime.now();
      final since = _reportPeriod == '30d'
          ? now.subtract(const Duration(days: 30))
          : _reportPeriod == '90d'
              ? now.subtract(const Duration(days: 90))
              : DateTime(now.year, 1, 1);

      final filteredInvoices = invoices.where((row) {
        final date = DateTime.tryParse(row.issueDate);
        final inRange = date != null ? !date.isBefore(since) : true;
        return inRange;
      }).toList();
      final filteredLiabilities = liabilities.where((row) {
        final date = DateTime.tryParse(row.dueDate);
        final inRange = date != null ? !date.isBefore(since) : true;
        final typeMatches = _taxTypeFilter == 'all' ||
            row.taxType.toLowerCase() == _taxTypeFilter;
        return inRange && typeMatches;
      }).toList();
      final filteredTransactions = transactions.where((row) {
        final date = DateTime.tryParse(row.date);
        return date != null ? !date.isBefore(since) : true;
      }).toList();

      final generatedAt = DateTime.now().toIso8601String();
      final lines = <List<String>>[
        ['meta', 'generated_at', generatedAt, 'period', _reportPeriod],
        ['meta', 'tax_filter', _taxTypeFilter, '', ''],
        ['section', 'field1', 'field2', 'field3', 'field4'],
      ];
      for (final i in filteredInvoices) {
        lines.add([
          'invoice',
          i.id,
          i.customerName,
          i.issueDate,
          i.totalAmount.toStringAsFixed(2),
        ]);
      }
      for (final f in filteredLiabilities) {
        lines.add([
          'liability',
          f.taxType,
          f.period,
          f.status,
          f.amountDue.toStringAsFixed(2),
        ]);
      }
      for (final t in filteredTransactions) {
        lines.add([
          'transaction',
          t.date,
          t.type,
          t.description,
          t.amount.toStringAsFixed(2),
        ]);
      }

      final csv = lines.map((row) => row.map(_escapeCsv).join(',')).join('\n');
      await Clipboard.setData(ClipboardData(text: csv));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'CSV report pack copied (${filteredInvoices.length} invoices, ${filteredLiabilities.length} liabilities, ${filteredTransactions.length} transactions).')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not export report. Please try again.')),
      );
    }
  }

  Future<void> _scheduleReportJob() async {
    final orgId = await ref.read(currentOrgIdProvider.future);
    if (orgId == null) return;
    final recipients = _reportRecipientsController.text
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
    if (recipients.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter at least one recipient email.')),
      );
      return;
    }
    setState(() => _schedulingReport = true);
    try {
      await ref.read(financialsServiceProvider).scheduleReportJob(
            orgId: orgId,
            reportType: 'executive',
            periodKey: _reportPeriod,
            taxTypeFilter: _taxTypeFilter,
            deliveryChannel: _reportDeliveryChannel,
            recipients: recipients,
          );
      ref.read(transactionRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Report schedule created.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not schedule report job.')),
      );
    } finally {
      if (mounted) setState(() => _schedulingReport = false);
    }
  }

  Future<void> _logManualDelivery({
    required ReportJobRecord job,
  }) async {
    final recipient = job.recipients.isEmpty ? '' : job.recipients.first;
    if (recipient.isEmpty) return;
    final orgId = await ref.read(currentOrgIdProvider.future);
    if (orgId == null) return;
    try {
      await ref.read(financialsServiceProvider).logReportDelivery(
            orgId: orgId,
            reportJobId: job.id,
            deliveryChannel: job.deliveryChannel,
            recipient: recipient,
            status: 'delivered',
          );
      ref.read(transactionRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Delivery log entry created.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not log report delivery.')),
      );
    }
  }

  Future<void> _setReportJobStatus({
    required ReportJobRecord job,
    required String status,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Set Job ${status.toUpperCase()}'),
        content: Text(
            'Update report job ${job.id.substring(0, 8)} status to ${status.toUpperCase()}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _busyReportJobId = job.id);
    try {
      await ref.read(financialsServiceProvider).updateReportJobStatus(
            reportJobId: job.id,
            status: status,
            errorMessage:
                status == 'failed' ? 'Marked failed from dashboard.' : null,
          );
      ref.read(transactionRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Report job marked ${status.toUpperCase()}.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update report job status.')),
      );
    } finally {
      if (mounted) setState(() => _busyReportJobId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final invoicesAsync = ref.watch(invoicesProvider);
    final liabilitiesAsync = ref.watch(taxLiabilitiesProvider);
    final transactionsAsync = ref.watch(transactionsProvider);
    final summaryAsync = ref.watch(financialSummaryProvider);
    final reportJobsAsync = ref.watch(reportJobsProvider);
    final reportDeliveriesAsync = ref.watch(reportDeliveryLogsProvider);
    final reconciliationAsync = ref.watch(reconciliationMatchesProvider);
    final role =
        ref.watch(currentProfileProvider).value?['role']?.toString() ?? '';
    final canManageReportJobs = role == 'owner' || role == 'admin';

    return GenericModuleScreen(
      title: 'Reports & Analytics',
      menuKey: 'reports',
      body: ListView(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('Executive Reports',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700)),
                      ),
                      FilledButton.icon(
                          onPressed: _exportCsvPack,
                          icon: const Icon(Icons.download),
                          label: const Text('Export Pack')),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      SizedBox(
                        width: 160,
                        child: DropdownButtonFormField<String>(
                          initialValue: _reportPeriod,
                          decoration:
                              const InputDecoration(labelText: 'Period'),
                          items: const [
                            DropdownMenuItem(
                                value: '30d', child: Text('Last 30 days')),
                            DropdownMenuItem(
                                value: '90d', child: Text('Last 90 days')),
                            DropdownMenuItem(
                                value: 'ytd', child: Text('Year to date')),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _reportPeriod = value);
                          },
                        ),
                      ),
                      SizedBox(
                        width: 180,
                        child: DropdownButtonFormField<String>(
                          initialValue: _taxTypeFilter,
                          decoration:
                              const InputDecoration(labelText: 'Tax Type'),
                          items: const [
                            DropdownMenuItem(
                                value: 'all', child: Text('All types')),
                            DropdownMenuItem(value: 'vat', child: Text('VAT')),
                            DropdownMenuItem(value: 'cit', child: Text('CIT')),
                            DropdownMenuItem(value: 'pit', child: Text('PIT')),
                            DropdownMenuItem(value: 'wht', child: Text('WHT')),
                            DropdownMenuItem(
                                value: 'paye', child: Text('PAYE')),
                            DropdownMenuItem(value: 'cgt', child: Text('CGT')),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _taxTypeFilter = value);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          summaryAsync.when(
            data: (summary) => Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _MiniCard(title: 'Revenue', value: _money(summary.revenue)),
                _MiniCard(title: 'Expense', value: _money(summary.expense)),
                _MiniCard(
                    title: 'Net Profit', value: _money(summary.netProfit)),
                _MiniCard(
                    title: 'Cash Position',
                    value: _money(summary.cashPosition)),
                _MiniCard(
                    title: 'Transactions',
                    value: '${summary.transactionCount}'),
              ],
            ),
            loading: () => const SizedBox(
              height: 70,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, __) => const Text('Could not load financial summary.'),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Reporting Health Alerts',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  reportJobsAsync.when(
                    data: (jobs) {
                      final now = DateTime.now().toUtc();
                      final runningStale = jobs.where((job) {
                        if (job.status != 'running') return false;
                        final runAt = DateTime.tryParse(job.lastRunAt ?? '');
                        return runAt != null &&
                            now.difference(runAt).inHours >= 2;
                      }).length;
                      return reportDeliveriesAsync.when(
                        data: (deliveries) {
                          final recent = deliveries.take(20).toList();
                          final failedCount = recent
                              .where((row) => row.status == 'failed')
                              .length;
                          final failureRate = recent.isEmpty
                              ? 0
                              : ((failedCount / recent.length) * 100).round();
                          final stuckSeverity = runningStale >= 3
                              ? 'high'
                              : runningStale >= 1
                                  ? 'medium'
                                  : 'low';
                          final failedSeverity = failureRate >= 40
                              ? 'high'
                              : failureRate >= 15
                                  ? 'medium'
                                  : 'low';
                          Color _severityColor(String level) {
                            switch (level) {
                              case 'high':
                                return Colors.red;
                              case 'medium':
                                return Colors.orange;
                              default:
                                return Colors.green;
                            }
                          }

                          return Column(
                            children: [
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(
                                    Icons.health_and_safety_outlined),
                                title:
                                    Text('Stuck running jobs: $runningStale'),
                                subtitle: Text(
                                    'Jobs running more than 2 hours require operational review.'),
                                trailing: Chip(
                                  label: Text(stuckSeverity.toUpperCase()),
                                  backgroundColor: _severityColor(stuckSeverity)
                                      .withValues(alpha: 0.15),
                                  side: BorderSide(
                                    color: _severityColor(stuckSeverity),
                                  ),
                                ),
                              ),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading:
                                    const Icon(Icons.warning_amber_outlined),
                                title:
                                    Text('Failed delivery rate: $failureRate%'),
                                subtitle: Text(
                                    'Based on last ${recent.length} delivery attempts.'),
                                trailing: Chip(
                                  label: Text(failedSeverity.toUpperCase()),
                                  backgroundColor:
                                      _severityColor(failedSeverity)
                                          .withValues(alpha: 0.15),
                                  side: BorderSide(
                                    color: _severityColor(failedSeverity),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                        loading: () => const SizedBox(
                          height: 50,
                          child: Center(child: CircularProgressIndicator()),
                        ),
                        error: (_, __) => const Text(
                            'Could not compute delivery failure alerts.'),
                      );
                    },
                    loading: () => const SizedBox(
                      height: 50,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (_, __) => const Text(
                        'Could not compute report job health alerts.'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Reconciliation Control Board',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  reconciliationAsync.when(
                    data: (rows) {
                      if (rows.isEmpty) {
                        return const Text('No reconciliation results yet.');
                      }
                      final matched = rows
                          .where((row) => row.matchStatus == 'matched')
                          .length;
                      final variance = rows
                          .where((row) => row.matchStatus == 'variance')
                          .length;
                      final unmatched = rows
                          .where((row) => row.matchStatus == 'unmatched')
                          .length;
                      final exposure = rows.fold<double>(
                          0, (sum, row) => sum + row.varianceAmount);
                      return Column(
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                                'Matched: $matched • Variance: $variance • Unmatched: $unmatched'),
                            subtitle: Text(
                                'Variance exposure: ${_money(exposure)} • Latest ${rows.length} checks'),
                          ),
                          ...rows.take(6).map(
                                (row) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(Icons.compare_arrows),
                                  title: Text(
                                      '${row.matchStatus.toUpperCase()} • Entry ${row.bankEntryId.substring(0, row.bankEntryId.length < 8 ? row.bankEntryId.length : 8)}'),
                                  subtitle: Text(
                                      'Variance: ${_money(row.varianceAmount)} • ${row.matchedAt.split('T').first}'),
                                ),
                              ),
                        ],
                      );
                    },
                    loading: () => const SizedBox(
                      height: 60,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (_, __) =>
                        const Text('Could not load reconciliation overview.'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Scheduled Report Jobs',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SizedBox(
                        width: 220,
                        child: DropdownButtonFormField<String>(
                          initialValue: _reportDeliveryChannel,
                          decoration: const InputDecoration(
                              labelText: 'Delivery Channel'),
                          items: const [
                            DropdownMenuItem(
                                value: 'email', child: Text('Email')),
                            DropdownMenuItem(
                                value: 'in_app', child: Text('In-app')),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _reportDeliveryChannel = value);
                          },
                        ),
                      ),
                      SizedBox(
                        width: 360,
                        child: TextField(
                          controller: _reportRecipientsController,
                          decoration: const InputDecoration(
                            labelText: 'Recipients (comma separated)',
                            hintText: 'finance@sabitax.com, ceo@sabitax.com',
                          ),
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: !canManageReportJobs || _schedulingReport
                            ? null
                            : _scheduleReportJob,
                        icon: const Icon(Icons.schedule_send_outlined),
                        label: Text(
                            _schedulingReport ? 'Scheduling...' : 'Schedule'),
                      ),
                    ],
                  ),
                  if (!canManageReportJobs)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                          'Only owner/admin can schedule or change report job status.'),
                    ),
                  const SizedBox(height: 8),
                  reportJobsAsync.when(
                    data: (rows) {
                      if (rows.isEmpty)
                        return const Text('No report jobs yet.');
                      return Column(
                        children: rows.take(6).map((job) {
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.schedule_outlined),
                            title: Text(
                                '${job.reportType} • ${job.status.toUpperCase()}'),
                            subtitle: Text(
                                '${job.periodKey} • ${job.taxTypeFilter} • ${job.deliveryChannel} • recipients: ${job.recipients.join(', ')}'),
                            trailing: Wrap(
                              spacing: 6,
                              children: [
                                if (job.status != 'running')
                                  OutlinedButton(
                                    onPressed: !canManageReportJobs ||
                                            _busyReportJobId == job.id
                                        ? null
                                        : () => _setReportJobStatus(
                                              job: job,
                                              status: 'running',
                                            ),
                                    child: const Text('Run'),
                                  ),
                                if (job.status != 'paused')
                                  OutlinedButton(
                                    onPressed: !canManageReportJobs ||
                                            _busyReportJobId == job.id
                                        ? null
                                        : () => _setReportJobStatus(
                                              job: job,
                                              status: 'paused',
                                            ),
                                    child: const Text('Pause'),
                                  ),
                                if (job.status != 'scheduled')
                                  OutlinedButton(
                                    onPressed: !canManageReportJobs ||
                                            _busyReportJobId == job.id
                                        ? null
                                        : () => _setReportJobStatus(
                                              job: job,
                                              status: 'scheduled',
                                            ),
                                    child: const Text('Resume'),
                                  ),
                                if (job.status != 'success')
                                  OutlinedButton(
                                    onPressed: !canManageReportJobs ||
                                            _busyReportJobId == job.id
                                        ? null
                                        : () => _setReportJobStatus(
                                              job: job,
                                              status: 'success',
                                            ),
                                    child: const Text('Success'),
                                  ),
                                if (job.status != 'failed')
                                  OutlinedButton(
                                    onPressed: !canManageReportJobs ||
                                            _busyReportJobId == job.id
                                        ? null
                                        : () => _setReportJobStatus(
                                              job: job,
                                              status: 'failed',
                                            ),
                                    child: const Text('Fail'),
                                  ),
                                OutlinedButton(
                                  onPressed: !canManageReportJobs ||
                                          _busyReportJobId == job.id
                                      ? null
                                      : () => _logManualDelivery(job: job),
                                  child: const Text('Log Delivery'),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      );
                    },
                    loading: () => const SizedBox(
                        height: 60,
                        child: Center(child: CircularProgressIndicator())),
                    error: (_, __) => const Text('Could not load report jobs.'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Report Delivery Logs',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  reportDeliveriesAsync.when(
                    data: (rows) {
                      if (rows.isEmpty)
                        return const Text('No report delivery logs yet.');
                      return Column(
                        children: rows.take(8).map((row) {
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.mark_email_read_outlined),
                            title: Text(
                                '${row.deliveryChannel} • ${row.status.toUpperCase()}'),
                            subtitle: Text(
                                '${row.recipient} • ${row.createdAt.split('T').first}'
                                '${row.errorMessage != null ? ' • ${row.errorMessage}' : ''}'),
                          );
                        }).toList(),
                      );
                    },
                    loading: () => const SizedBox(
                        height: 60,
                        child: Center(child: CircularProgressIndicator())),
                    error: (_, __) =>
                        const Text('Could not load report delivery logs.'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tax Liability Trend',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  liabilitiesAsync.when(
                    data: (rows) {
                      final filtered = rows.where((row) {
                        final typeMatches = _taxTypeFilter == 'all' ||
                            row.taxType.toLowerCase() == _taxTypeFilter;
                        return typeMatches;
                      }).toList();
                      if (filtered.isEmpty) {
                        return const Text(
                            'No liabilities for selected filters.');
                      }
                      final totalDue = filtered.fold<double>(
                          0, (sum, row) => sum + row.amountDue);
                      final unpaid = filtered
                          .where((row) =>
                              row.status != 'paid' &&
                              row.status != 'acknowledged')
                          .length;
                      return Column(
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title:
                                Text('Total liabilities: ${filtered.length}'),
                            subtitle: Text(
                                'Outstanding items: $unpaid • Total due: ${_money(totalDue)}'),
                          ),
                          ...filtered.take(6).map((row) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading:
                                    const Icon(Icons.account_balance_outlined),
                                title: Text(
                                    '${row.taxType.toUpperCase()} • ${row.period}'),
                                subtitle: Text(
                                    'Status: ${row.status} • Due: ${row.dueDate} • Escalation: ${row.escalationLevel}'),
                                trailing: Text(_money(row.amountDue)),
                              )),
                        ],
                      );
                    },
                    loading: () => const SizedBox(
                      height: 60,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (_, __) => const Text('Could not load liabilities.'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Invoice and Cashflow Snapshot',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  invoicesAsync.when(
                    data: (invoices) {
                      final draft =
                          invoices.where((i) => i.status == 'draft').length;
                      final overdue = invoices
                          .where((i) =>
                              i.balanceDue > 0 &&
                              i.dueDate != null &&
                              DateTime.tryParse(i.dueDate!)
                                      ?.isBefore(DateTime.now()) ==
                                  true)
                          .length;
                      final outstanding = invoices.fold<double>(
                          0, (sum, invoice) => sum + invoice.balanceDue);
                      return Column(
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Draft invoices: $draft'),
                            subtitle: Text(
                                'Overdue invoices: $overdue • Outstanding receivables: ${_money(outstanding)}'),
                          ),
                          ...invoices.take(6).map((invoice) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading:
                                    const Icon(Icons.receipt_long_outlined),
                                title: Text(invoice.customerName),
                                subtitle: Text(
                                    '${invoice.issueDate} • ${invoice.status.toUpperCase()}'),
                                trailing: Text(_money(invoice.totalAmount)),
                              )),
                        ],
                      );
                    },
                    loading: () => const SizedBox(
                      height: 60,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (_, __) => const Text('Could not load invoices.'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Transaction Operations Feed',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  transactionsAsync.when(
                    data: (rows) {
                      if (rows.isEmpty) {
                        return const Text('No transactions available.');
                      }
                      final credits =
                          rows.where((row) => row.type == 'credit').length;
                      final debits =
                          rows.where((row) => row.type == 'debit').length;
                      return Column(
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Credits: $credits • Debits: $debits'),
                            subtitle: Text(
                                'Latest operational posting feed for finance review.'),
                          ),
                          ...rows.take(8).map((row) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(
                                  row.type == 'credit'
                                      ? Icons.arrow_downward
                                      : Icons.arrow_upward,
                                ),
                                title: Text(row.description),
                                subtitle: Text(
                                    '${row.date} • ${row.category ?? 'uncategorized'}'),
                                trailing: Text(_money(row.amount)),
                              )),
                        ],
                      );
                    },
                    loading: () => const SizedBox(
                      height: 60,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (_, __) =>
                        const Text('Could not load transaction feed.'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MarketplaceModuleScreen extends StatefulWidget {
  const MarketplaceModuleScreen({super.key});

  @override
  State<MarketplaceModuleScreen> createState() =>
      _MarketplaceModuleScreenState();
}

class _MarketplaceModuleScreenState extends State<MarketplaceModuleScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController =
      TabController(length: 2, vsync: this);

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GenericModuleScreen(
      title: 'Marketplace',
      menuKey: 'marketplace',
      body: Column(
        children: [
          TabBar(
            controller: _tabController,
            labelColor: Theme.of(context).colorScheme.onSurface,
            unselectedLabelColor:
                Theme.of(context).colorScheme.onSurfaceVariant,
            indicatorColor: Theme.of(context).colorScheme.primary,
            tabs: const [
              Tab(text: 'Marketplace'),
              Tab(text: 'Marketplace Settings'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: const [
                _MarketplaceHomeTab(),
                _MarketplaceSettingsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MarketplaceHomeTab extends ConsumerStatefulWidget {
  const _MarketplaceHomeTab();

  @override
  ConsumerState<_MarketplaceHomeTab> createState() =>
      _MarketplaceHomeTabState();
}

class _MarketplaceHomeTabState extends ConsumerState<_MarketplaceHomeTab> {
  final _requestTitleController = TextEditingController();
  final _requestDescriptionController = TextEditingController();
  final _requestBudgetController = TextEditingController(text: '150000');
  final _messageController = TextEditingController();
  String _requestTaxType = 'vat';
  String? _activeConversationId;
  bool _creatingRequest = false;
  bool _sendingMessage = false;

  @override
  void dispose() {
    _requestTitleController.dispose();
    _requestDescriptionController.dispose();
    _requestBudgetController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _createRequest() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final title = _requestTitleController.text.trim();
    final description = _requestDescriptionController.text.trim();
    final budget = int.tryParse(_requestBudgetController.text.trim()) ?? 0;
    if (title.isEmpty || description.isEmpty || budget <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter title, details, and budget.')),
      );
      return;
    }
    setState(() => _creatingRequest = true);
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      await ref.read(marketplaceServiceProvider).createClientRequest(
            requesterUserId: user.id,
            requesterOrgId: orgId,
            title: title,
            description: description,
            taxType: _requestTaxType,
            budgetMinKobo: budget,
            budgetMaxKobo: budget,
          );
      _requestTitleController.clear();
      _requestDescriptionController.clear();
      ref.read(marketplaceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Request posted to marketplace.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not post request. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _creatingRequest = false);
    }
  }

  Future<void> _sendMessage() async {
    final user = ref.read(currentUserProvider);
    final conversationId = _activeConversationId;
    final body = _messageController.text.trim();
    if (user == null || conversationId == null || body.isEmpty) return;
    setState(() => _sendingMessage = true);
    try {
      await ref.read(marketplaceServiceProvider).sendMessage(
            conversationId: conversationId,
            senderUserId: user.id,
            body: body,
          );
      _messageController.clear();
      ref.read(marketplaceRefreshProvider.notifier).state++;
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not send message. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _sendingMessage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final openRequestsAsync = ref.watch(marketplaceOpenRequestsProvider);
    final conversationsAsync = ref.watch(marketplaceConversationsProvider);
    final managedAccountsAsync = ref.watch(marketplaceManagedAccountsProvider);
    final agentsAsync = ref.watch(marketplaceAgentProfilesProvider);
    final loadedConversations = conversationsAsync.valueOrNull ??
        const <MarketplaceConversationRecord>[];
    final activeConversationId = _activeConversationId ??
        (loadedConversations.isEmpty ? null : loadedConversations.first.id);
    if (activeConversationId != null && _activeConversationId == null) {
      _activeConversationId = activeConversationId;
    }
    final messagesAsync = ref.watch(
      marketplaceMessagesByConversationProvider(activeConversationId ?? ''),
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Post Request',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    SizedBox(
                      width: 280,
                      child: TextField(
                        controller: _requestTitleController,
                        decoration: const InputDecoration(
                            labelText: 'What do you need help with?'),
                      ),
                    ),
                    SizedBox(
                      width: 160,
                      child: DropdownButtonFormField<String>(
                        initialValue: _requestTaxType,
                        decoration:
                            const InputDecoration(labelText: 'Tax Type'),
                        items: const [
                          DropdownMenuItem(value: 'vat', child: Text('VAT')),
                          DropdownMenuItem(value: 'cit', child: Text('CIT')),
                          DropdownMenuItem(value: 'pit', child: Text('PIT')),
                          DropdownMenuItem(value: 'paye', child: Text('PAYE')),
                          DropdownMenuItem(
                              value: 'general', child: Text('General')),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() => _requestTaxType = value);
                        },
                      ),
                    ),
                    SizedBox(
                      width: 170,
                      child: TextField(
                        controller: _requestBudgetController,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Budget (NGN)'),
                      ),
                    ),
                    SizedBox(
                      width: 420,
                      child: TextField(
                        controller: _requestDescriptionController,
                        decoration: const InputDecoration(
                            labelText: 'Describe your request'),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: _creatingRequest ? null : _createRequest,
                      icon: const Icon(Icons.post_add_outlined),
                      label: Text(
                          _creatingRequest ? 'Posting...' : 'Post Request'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.support_agent_outlined),
                      label: const Text('Hire SabiTax Team'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Find Agents',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                agentsAsync.when(
                  data: (rows) {
                    if (rows.isEmpty) {
                      return const Text('No public agents yet.');
                    }
                    return Column(
                      children: rows.take(6).map((agent) {
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(
                              child: Icon(Icons.person_outline)),
                          title: Text(agent.displayName),
                          subtitle: Text(
                            '${agent.headline} • ${agent.verificationStatus} • ₦${(agent.hourlyRateKobo / 100).toStringAsFixed(2)}/hr',
                          ),
                          trailing: OutlinedButton(
                            onPressed: () {},
                            child: const Text('Contact'),
                          ),
                        );
                      }).toList(),
                    );
                  },
                  loading: () => const SizedBox(
                      height: 52,
                      child: Center(child: CircularProgressIndicator())),
                  error: (_, __) =>
                      const Text('Could not load agents right now.'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Potential Clients',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                openRequestsAsync.when(
                  data: (rows) {
                    if (rows.isEmpty) {
                      return const Text('No open requests at the moment.');
                    }
                    return Column(
                      children: rows.take(8).map((lead) {
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(lead.title),
                          subtitle: Text(
                            '${lead.taxType.toUpperCase()} • Budget ₦${(lead.budgetMaxKobo / 100).toStringAsFixed(2)}',
                          ),
                          trailing: OutlinedButton(
                            onPressed: () {},
                            child: const Text('Send Offer'),
                          ),
                        );
                      }).toList(),
                    );
                  },
                  loading: () => const SizedBox(
                      height: 52,
                      child: Center(child: CircularProgressIndicator())),
                  error: (_, __) =>
                      const Text('Could not load requests right now.'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Messages',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                conversationsAsync.when(
                  data: (rows) {
                    if (rows.isEmpty) {
                      return const Text('No active chats yet.');
                    }
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: rows.take(8).map((conversation) {
                        final active = conversation.id == activeConversationId;
                        return ChoiceChip(
                          label: Text(
                              'Chat ${conversation.id.substring(0, 6).toUpperCase()}'),
                          selected: active,
                          onSelected: (_) => setState(
                              () => _activeConversationId = conversation.id),
                        );
                      }).toList(),
                    );
                  },
                  loading: () => const SizedBox(
                      height: 52,
                      child: Center(child: CircularProgressIndicator())),
                  error: (_, __) =>
                      const Text('Could not load chats right now.'),
                ),
                const SizedBox(height: 8),
                messagesAsync.when(
                  data: (rows) {
                    if (rows.isEmpty) {
                      return const Text('No messages yet.');
                    }
                    return Column(
                      children: rows.take(6).map((msg) {
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.chat_bubble_outline),
                          title: Text(msg.body),
                          subtitle: Text(msg.createdAt.split('T').first),
                        );
                      }).toList(),
                    );
                  },
                  loading: () => const SizedBox(
                      height: 52,
                      child: Center(child: CircularProgressIndicator())),
                  error: (_, __) =>
                      const Text('Could not load messages right now.'),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        decoration:
                            const InputDecoration(labelText: 'Write a message'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _sendingMessage ? null : _sendMessage,
                      child: Text(_sendingMessage ? 'Sending...' : 'Send'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.attach_file_outlined),
                      label: const Text('Share File'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.wallet_outlined),
                      label: const Text('Record Payment'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Accounts You Manage',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                managedAccountsAsync.when(
                  data: (rows) {
                    if (rows.isEmpty) {
                      return const Text('No managed accounts yet.');
                    }
                    return Column(
                      children: rows.take(10).map((account) {
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(account.accountName),
                          subtitle: Text(
                            '${account.status} • Next deadline: ${account.nextDeadline?.split('T').first ?? '-'}',
                          ),
                        );
                      }).toList(),
                    );
                  },
                  loading: () => const SizedBox(
                      height: 52,
                      child: Center(child: CircularProgressIndicator())),
                  error: (_, __) =>
                      const Text('Could not load managed accounts right now.'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MarketplaceSettingsTab extends ConsumerStatefulWidget {
  const _MarketplaceSettingsTab();

  @override
  ConsumerState<_MarketplaceSettingsTab> createState() =>
      _MarketplaceSettingsTabState();
}

class _MarketplaceSettingsTabState
    extends ConsumerState<_MarketplaceSettingsTab> {
  final _displayNameController = TextEditingController();
  final _headlineController = TextEditingController();
  final _hourlyRateController = TextEditingController(text: '250000');
  bool _agentPublic = true;
  bool _allowAgentContact = true;
  bool _shareContactAfterAcceptance = false;
  bool _allowSabiTaxOutreach = true;
  bool _saving = false;

  @override
  void dispose() {
    _displayNameController.dispose();
    _headlineController.dispose();
    _hourlyRateController.dispose();
    super.dispose();
  }

  Future<void> _saveAgentProfile() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final displayName = _displayNameController.text.trim();
    final headline = _headlineController.text.trim();
    final hourlyRate = int.tryParse(_hourlyRateController.text.trim()) ?? 0;
    if (displayName.isEmpty || headline.isEmpty || hourlyRate <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Enter display name, headline, and rate.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(marketplaceServiceProvider).upsertAgentProfile(
            userId: user.id,
            displayName: displayName,
            headline: headline,
            hourlyRateKobo: hourlyRate,
            isPublic: _agentPublic,
          );
      ref.read(marketplaceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Marketplace settings saved.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Could not save marketplace settings. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Agent Settings',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _displayNameController,
                  decoration:
                      const InputDecoration(labelText: 'Public Display Name'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _headlineController,
                  decoration: const InputDecoration(
                      labelText: 'Headline / Specialties'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _hourlyRateController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'Service Rate (kobo per hour)'),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  value: _agentPublic,
                  onChanged: (value) => setState(() => _agentPublic = value),
                  title: const Text('Show my profile in marketplace'),
                  contentPadding: EdgeInsets.zero,
                ),
                FilledButton(
                  onPressed: _saving ? null : _saveAgentProfile,
                  child: Text(_saving ? 'Saving...' : 'Save Agent Profile'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Client Settings',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  value: _allowAgentContact,
                  onChanged: (value) =>
                      setState(() => _allowAgentContact = value),
                  title: const Text('Allow agents to contact me in-app'),
                  contentPadding: EdgeInsets.zero,
                ),
                SwitchListTile(
                  value: _shareContactAfterAcceptance,
                  onChanged: (value) =>
                      setState(() => _shareContactAfterAcceptance = value),
                  title: const Text('Share phone/email after offer acceptance'),
                  contentPadding: EdgeInsets.zero,
                ),
                SwitchListTile(
                  value: _allowSabiTaxOutreach,
                  onChanged: (value) =>
                      setState(() => _allowSabiTaxOutreach = value),
                  title: const Text('Allow SabiTax team outreach'),
                  contentPadding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class OperationsModuleScreen extends ConsumerStatefulWidget {
  const OperationsModuleScreen({super.key});

  @override
  ConsumerState<OperationsModuleScreen> createState() =>
      _OperationsModuleScreenState();
}

class _OperationsModuleScreenState
    extends ConsumerState<OperationsModuleScreen> {
  final _titleController = TextEditingController();
  final _bankDescriptionController = TextEditingController();
  final _bankAmountController = TextEditingController();
  final _varianceController = TextEditingController();
  final _chartController = TextEditingController();
  final _calendarController = TextEditingController();
  final _notificationChannelsController =
      TextEditingController(text: 'email,in_app');
  final _templateNameController = TextEditingController();
  final _templateMappingController = TextEditingController(
      text: '{"date":"date","amount":"amount","desc":"description"}');
  final _templateRequiredController =
      TextEditingController(text: 'date,amount,description');
  final _importRowsController = TextEditingController(text: '10');
  final _sampleRowController = TextEditingController(
      text:
          '{"date":"2026-04-01","amount":"12000","description":"Bank charge"}');
  final _vaultTagsController = TextEditingController(text: 'vat,receipt');
  final _vaultExpiryDaysController = TextEditingController(text: '365');
  final _vaultWeightController = TextEditingController(text: '20');
  String _workflowType = 'filings';
  String _ownerRole = 'accountant';
  String _bankType = 'debit';
  int _fiscalYearStartMonth = 1;
  String? _selectedVarianceMatchId;
  String _importTargetEntity = 'transactions';
  String _vaultFilingType = 'vat';

  @override
  void dispose() {
    _titleController.dispose();
    _bankDescriptionController.dispose();
    _bankAmountController.dispose();
    _varianceController.dispose();
    _chartController.dispose();
    _calendarController.dispose();
    _notificationChannelsController.dispose();
    _templateNameController.dispose();
    _templateMappingController.dispose();
    _templateRequiredController.dispose();
    _importRowsController.dispose();
    _sampleRowController.dispose();
    _vaultTagsController.dispose();
    _vaultExpiryDaysController.dispose();
    _vaultWeightController.dispose();
    super.dispose();
  }

  Future<void> _createApprovalRequest() async {
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      final user = ref.read(currentUserProvider);
      if (orgId == null || user == null) {
        throw Exception('Could not resolve organization/user context.');
      }
      final title = _titleController.text.trim();
      if (title.isEmpty) throw Exception('Approval title is required.');
      await ref.read(workflowServiceProvider).createWorkflowRequest(
            orgId: orgId,
            workflowType: _workflowType,
            title: title,
            ownerRole: _ownerRole,
            createdBy: user.id,
            dueAt:
                DateTime.now().add(const Duration(hours: 24)).toIso8601String(),
          );
      ref.read(workflowRefreshProvider.notifier).state++;
      _titleController.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Workflow approval request created.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not create request. Please try again.')),
      );
    }
  }

  Future<void> _addBankEntry() async {
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      if (orgId == null) throw Exception('No organization linked to user.');
      final amount = double.tryParse(_bankAmountController.text.trim()) ?? 0;
      if (_bankDescriptionController.text.trim().isEmpty || amount <= 0) {
        throw Exception('Enter a valid bank entry description and amount.');
      }
      await ref.read(reconciliationTenantServiceProvider).addBankEntry(
            orgId: orgId,
            description: _bankDescriptionController.text.trim(),
            amount: amount,
            type: _bankType,
            date: DateTime.now(),
          );
      _bankDescriptionController.clear();
      _bankAmountController.clear();
      ref.read(reconciliationRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bank statement entry added.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save bank entry. Please try again.')),
      );
    }
  }

  Future<void> _runAutoMatch() async {
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      if (orgId == null) throw Exception('No organization linked to user.');
      await ref
          .read(reconciliationTenantServiceProvider)
          .autoMatch(orgId: orgId);
      ref.read(reconciliationRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Auto-match reconciliation completed.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Could not run matching now. Please try again.')),
      );
    }
  }

  Future<void> _saveVarianceExplanation() async {
    try {
      final id = _selectedVarianceMatchId;
      if (id == null || id.isEmpty) throw Exception('Select a variance item.');
      final explanation = _varianceController.text.trim();
      if (explanation.isEmpty) throw Exception('Enter a variance explanation.');
      await ref.read(reconciliationTenantServiceProvider).explainVariance(
            matchId: id,
            explanation: explanation,
          );
      _varianceController.clear();
      ref.read(reconciliationRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Variance explanation saved.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save note. Please try again.')),
      );
    }
  }

  Future<void> _saveTenantConfiguration() async {
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      final user = ref.read(currentUserProvider);
      if (orgId == null || user == null) {
        throw Exception('Could not resolve org/user for tenant configuration.');
      }
      final chart = _chartController.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      final calendar = _calendarController.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      final channels = _notificationChannels;
      await ref
          .read(reconciliationTenantServiceProvider)
          .saveTenantConfiguration(
            orgId: orgId,
            fiscalYearStartMonth: _fiscalYearStartMonth,
            chartOfAccounts: chart,
            filingCalendar: calendar,
            notificationChannels: channels,
            updatedBy: user.id,
          );
      ref.read(reconciliationRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tenant configuration saved.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save setup. Please try again.')),
      );
    }
  }

  List<String> get _notificationChannels => _notificationChannelsController.text
      .split(',')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();

  Map<String, dynamic> _parseJsonMap(String source) {
    final decoded = jsonDecode(source);
    if (decoded is Map) {
      return decoded.map((k, v) => MapEntry(k.toString(), v));
    }
    return <String, dynamic>{};
  }

  Future<void> _createImportTemplate() async {
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      final user = ref.read(currentUserProvider);
      if (orgId == null || user == null) {
        throw Exception('Could not resolve org/user for import template.');
      }
      final name = _templateNameController.text.trim();
      if (name.isEmpty) throw Exception('Template name is required.');
      final mapping = _parseJsonMap(_templateMappingController.text.trim());
      final required = _templateRequiredController.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      await ref.read(importEvidenceServiceProvider).createImportTemplate(
            orgId: orgId,
            name: name,
            targetEntity: _importTargetEntity,
            mapping: mapping,
            requiredFields: required,
            createdBy: user.id,
          );
      ref.read(importEvidenceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Import template created.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save template. Please try again.')),
      );
    }
  }

  Future<void> _runImportValidation() async {
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      final user = ref.read(currentUserProvider);
      if (orgId == null || user == null) {
        throw Exception('Could not resolve org/user for import run.');
      }
      final rowsTotal = int.tryParse(_importRowsController.text.trim()) ?? 0;
      if (rowsTotal <= 0)
        throw Exception('Rows total must be greater than zero.');
      final required = _templateRequiredController.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      final sample = _parseJsonMap(_sampleRowController.text.trim());
      await ref.read(importEvidenceServiceProvider).runValidation(
            orgId: orgId,
            targetEntity: _importTargetEntity,
            rowsTotal: rowsTotal,
            requiredFields: required,
            sampleRow: sample,
            createdBy: user.id,
          );
      ref.read(importEvidenceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Import validation report generated.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not check file now. Please try again.')),
      );
    }
  }

  Future<void> _createEvidenceVaultRule() async {
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      final user = ref.read(currentUserProvider);
      if (orgId == null || user == null) {
        throw Exception('Could not resolve org/user for evidence rule.');
      }
      final tags = _vaultTagsController.text
          .split(',')
          .map((e) => e.trim().toLowerCase())
          .where((e) => e.isNotEmpty)
          .toList();
      if (tags.isEmpty) throw Exception('At least one required tag is needed.');
      final expiry = int.tryParse(_vaultExpiryDaysController.text.trim()) ?? 0;
      final weight = int.tryParse(_vaultWeightController.text.trim()) ?? 0;
      if (expiry <= 0 || weight <= 0) {
        throw Exception('Expiry days and compliance weight must be positive.');
      }
      await ref.read(importEvidenceServiceProvider).createEvidenceVaultRule(
            orgId: orgId,
            filingType: _vaultFilingType,
            requiredTags: tags,
            expiryDays: expiry,
            complianceWeight: weight,
            createdBy: user.id,
          );
      ref.read(importEvidenceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Evidence vault rule created.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save rule. Please try again.')),
      );
    }
  }

  Future<void> _runEvidenceEvaluation() async {
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      if (orgId == null) throw Exception('No organization linked to user.');
      final rules = await ref.read(evidenceVaultRulesProvider.future);
      final docs = await ref.read(documentsProvider.future);
      if (rules.isEmpty)
        throw Exception('Create at least one evidence vault rule first.');
      await ref.read(importEvidenceServiceProvider).evaluateEvidenceVault(
            orgId: orgId,
            rules: rules,
            documents: docs,
          );
      ref.read(importEvidenceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Evidence vault evaluation completed.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Could not run compliance check. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final workflowsAsync = ref.watch(workflowRequestsProvider);
    final tasksAsync = ref.watch(taskInboxProvider);
    final bankEntriesAsync = ref.watch(bankStatementEntriesProvider);
    final matchesAsync = ref.watch(reconciliationMatchesProvider);
    final tenantConfigAsync = ref.watch(tenantConfigurationProvider);
    final importTemplatesAsync = ref.watch(importTemplatesProvider);
    final importRunsAsync = ref.watch(importRunsProvider);
    final vaultRulesAsync = ref.watch(evidenceVaultRulesProvider);
    final vaultEventsAsync = ref.watch(evidenceVaultEventsProvider);
    final profileRole =
        ref.watch(currentProfileProvider).valueOrNull?['role']?.toString() ??
            'accountant';

    return GenericModuleScreen(
      title: 'Operations',
      menuKey: 'operations',
      body: ListView(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Workflow Engine (Approvals)',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SizedBox(
                        width: 240,
                        child: TextField(
                          controller: _titleController,
                          decoration:
                              const InputDecoration(labelText: 'Request Title'),
                        ),
                      ),
                      SizedBox(
                        width: 170,
                        child: DropdownButtonFormField<String>(
                          initialValue: _workflowType,
                          decoration:
                              const InputDecoration(labelText: 'Workflow Type'),
                          items: const [
                            DropdownMenuItem(
                                value: 'filings', child: Text('Filings')),
                            DropdownMenuItem(
                                value: 'payroll', child: Text('Payroll')),
                            DropdownMenuItem(
                                value: 'payments', child: Text('Payments')),
                            DropdownMenuItem(
                                value: 'settings', child: Text('Settings')),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _workflowType = value);
                          },
                        ),
                      ),
                      SizedBox(
                        width: 170,
                        child: DropdownButtonFormField<String>(
                          initialValue: _ownerRole,
                          decoration:
                              const InputDecoration(labelText: 'Owner Role'),
                          items: const [
                            DropdownMenuItem(
                                value: 'owner', child: Text('Owner')),
                            DropdownMenuItem(
                                value: 'admin', child: Text('Admin')),
                            DropdownMenuItem(
                                value: 'accountant', child: Text('Accountant')),
                            DropdownMenuItem(
                                value: 'employee', child: Text('Employee')),
                            DropdownMenuItem(
                                value: 'agent', child: Text('Agent')),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _ownerRole = value);
                          },
                        ),
                      ),
                      FilledButton(
                        onPressed: _createApprovalRequest,
                        child: const Text('Create Approval'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  workflowsAsync.when(
                    data: (rows) {
                      if (rows.isEmpty) {
                        return const Text(
                            'No workflow approvals yet. Create one above.');
                      }
                      return Column(
                        children: rows.take(6).map((row) {
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.account_tree_outlined),
                            title: Text(row.title),
                            subtitle: Text(
                                '${row.workflowType} • owner ${row.ownerRole} • due ${row.dueAt?.split('T').first ?? '-'}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(row.status),
                                if (row.status == 'pending' &&
                                    (profileRole == 'owner' ||
                                        profileRole == 'admin')) ...[
                                  const SizedBox(width: 6),
                                  TextButton(
                                    onPressed: () async {
                                      final user =
                                          ref.read(currentUserProvider);
                                      if (user == null) return;
                                      await ref
                                          .read(workflowServiceProvider)
                                          .setWorkflowStatus(
                                            workflowId: row.id,
                                            status: 'approved',
                                            reviewerId: user.id,
                                          );
                                      ref
                                          .read(
                                              workflowRefreshProvider.notifier)
                                          .state++;
                                    },
                                    child: const Text('Approve'),
                                  ),
                                ],
                              ],
                            ),
                          );
                        }).toList(),
                      );
                    },
                    loading: () => const SizedBox(
                      height: 60,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) =>
                        const Text('Could not load workflows right now.'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Unified Task Center / Inbox',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  tasksAsync.when(
                    data: (rows) {
                      if (rows.isEmpty) {
                        return const Text(
                            'Task inbox is empty. Workflow approvals generate tasks automatically.');
                      }
                      return Column(
                        children: rows.take(10).map((task) {
                          final due = DateTime.tryParse(task.slaDueAt);
                          final overdue =
                              due != null && due.isBefore(DateTime.now());
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              overdue
                                  ? Icons.timer_off_outlined
                                  : Icons.timer_outlined,
                              color: overdue ? Colors.redAccent : null,
                            ),
                            title: Text(task.title),
                            subtitle: Text(
                                'Role: ${task.ownerRole} • Priority: ${task.priority} • SLA: ${task.slaDueAt.split('T').first}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(task.status),
                                if (task.status != 'completed')
                                  TextButton(
                                    onPressed: () async {
                                      await ref
                                          .read(workflowServiceProvider)
                                          .setTaskStatus(
                                            taskId: task.id,
                                            status: 'completed',
                                          );
                                      ref
                                          .read(
                                              workflowRefreshProvider.notifier)
                                          .state++;
                                    },
                                    child: const Text('Done'),
                                  ),
                              ],
                            ),
                          );
                        }).toList(),
                      );
                    },
                    loading: () => const SizedBox(
                      height: 60,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) =>
                        const Text('Could not load task list right now.'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Reconciliation Module',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SizedBox(
                        width: 260,
                        child: TextField(
                          controller: _bankDescriptionController,
                          decoration: const InputDecoration(
                              labelText: 'Bank Entry Description'),
                        ),
                      ),
                      SizedBox(
                        width: 150,
                        child: TextField(
                          controller: _bankAmountController,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Amount'),
                        ),
                      ),
                      SizedBox(
                        width: 130,
                        child: DropdownButtonFormField<String>(
                          initialValue: _bankType,
                          decoration: const InputDecoration(labelText: 'Type'),
                          items: const [
                            DropdownMenuItem(
                                value: 'debit', child: Text('Debit')),
                            DropdownMenuItem(
                                value: 'credit', child: Text('Credit')),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _bankType = value);
                          },
                        ),
                      ),
                      FilledButton(
                          onPressed: _addBankEntry,
                          child: const Text('Add Entry')),
                      OutlinedButton(
                          onPressed: _runAutoMatch,
                          child: const Text('Run Auto-Match')),
                    ],
                  ),
                  const SizedBox(height: 8),
                  bankEntriesAsync.when(
                    data: (rows) => Column(
                      children: rows
                          .take(4)
                          .map((e) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(e.description),
                                subtitle: Text(
                                    '${e.entryDate} • ${e.type} • ${_money(e.amount)}'),
                                trailing:
                                    Text(e.reconciled ? 'Reconciled' : 'Open'),
                              ))
                          .toList(),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (error, _) =>
                        const Text('Could not load bank entries right now.'),
                  ),
                  const Divider(height: 20),
                  matchesAsync.when(
                    data: (rows) {
                      final variances = rows
                          .where((m) => m.matchStatus == 'variance')
                          .toList();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Variance Explanations',
                              style: Theme.of(context).textTheme.titleSmall),
                          const SizedBox(height: 6),
                          if (variances.isEmpty)
                            const Text('No variances found.'),
                          if (variances.isNotEmpty)
                            DropdownButtonFormField<String>(
                              initialValue: _selectedVarianceMatchId,
                              items: variances
                                  .map((m) => DropdownMenuItem(
                                        value: m.id,
                                        child: Text(
                                            '${m.id.substring(0, 8).toUpperCase()} • ${_money(m.varianceAmount)}'),
                                      ))
                                  .toList(),
                              onChanged: (value) => setState(
                                  () => _selectedVarianceMatchId = value),
                              decoration: const InputDecoration(
                                  labelText: 'Select Variance'),
                            ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _varianceController,
                            decoration:
                                const InputDecoration(labelText: 'Explanation'),
                          ),
                          const SizedBox(height: 8),
                          FilledButton(
                            onPressed: variances.isEmpty
                                ? null
                                : _saveVarianceExplanation,
                            child: const Text('Save Explanation'),
                          ),
                        ],
                      );
                    },
                    loading: () => const SizedBox.shrink(),
                    error: (error, _) =>
                        const Text('Could not load matches right now.'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tenant Configuration Center',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  tenantConfigAsync.when(
                    data: (config) {
                      if (config != null) {
                        _fiscalYearStartMonth = config.fiscalYearStartMonth;
                        if (_chartController.text.isEmpty) {
                          _chartController.text =
                              config.chartOfAccounts.join(', ');
                        }
                        if (_calendarController.text.isEmpty) {
                          _calendarController.text =
                              config.filingCalendar.join(', ');
                        }
                        if (_notificationChannelsController.text ==
                                'email,in_app' &&
                            config.notificationChannels.isNotEmpty) {
                          _notificationChannelsController.text =
                              config.notificationChannels.join(', ');
                        }
                      }
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          SizedBox(
                            width: 200,
                            child: DropdownButtonFormField<int>(
                              initialValue: _fiscalYearStartMonth,
                              decoration: const InputDecoration(
                                  labelText: 'Fiscal Year Starts'),
                              items: List.generate(
                                12,
                                (index) => DropdownMenuItem(
                                  value: index + 1,
                                  child: Text('Month ${index + 1}'),
                                ),
                              ),
                              onChanged: (value) {
                                if (value == null) return;
                                setState(() => _fiscalYearStartMonth = value);
                              },
                            ),
                          ),
                          SizedBox(
                            width: 320,
                            child: TextField(
                              controller: _chartController,
                              decoration: const InputDecoration(
                                labelText: 'Account List (comma-separated)',
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 320,
                            child: TextField(
                              controller: _calendarController,
                              decoration: const InputDecoration(
                                labelText: 'Filing Dates (comma-separated)',
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 320,
                            child: TextField(
                              controller: _notificationChannelsController,
                              decoration: const InputDecoration(
                                labelText: 'Alert Channels (comma-separated)',
                              ),
                            ),
                          ),
                          FilledButton(
                            onPressed: _saveTenantConfiguration,
                            child: const Text('Save Setup'),
                          ),
                        ],
                      );
                    },
                    loading: () => const SizedBox(
                      height: 60,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) =>
                        const Text('Could not load setup right now.'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Import Framework',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SizedBox(
                        width: 220,
                        child: TextField(
                          controller: _templateNameController,
                          decoration:
                              const InputDecoration(labelText: 'Template Name'),
                        ),
                      ),
                      SizedBox(
                        width: 170,
                        child: DropdownButtonFormField<String>(
                          initialValue: _importTargetEntity,
                          decoration:
                              const InputDecoration(labelText: 'Data Type'),
                          items: const [
                            DropdownMenuItem(
                                value: 'transactions',
                                child: Text('Transactions')),
                            DropdownMenuItem(
                                value: 'invoices', child: Text('Invoices')),
                            DropdownMenuItem(
                                value: 'employees', child: Text('Employees')),
                            DropdownMenuItem(
                                value: 'documents', child: Text('Documents')),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _importTargetEntity = value);
                          },
                        ),
                      ),
                      SizedBox(
                        width: 360,
                        child: TextField(
                          controller: _templateMappingController,
                          decoration: const InputDecoration(
                              labelText: 'Field Mapping (JSON)'),
                        ),
                      ),
                      SizedBox(
                        width: 260,
                        child: TextField(
                          controller: _templateRequiredController,
                          decoration: const InputDecoration(
                              labelText: 'Required Fields (comma-separated)'),
                        ),
                      ),
                      FilledButton(
                          onPressed: _createImportTemplate,
                          child: const Text('Save Template')),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SizedBox(
                        width: 150,
                        child: TextField(
                          controller: _importRowsController,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Total Rows'),
                        ),
                      ),
                      SizedBox(
                        width: 500,
                        child: TextField(
                          controller: _sampleRowController,
                          decoration: const InputDecoration(
                              labelText: 'Paste One Row (JSON)'),
                        ),
                      ),
                      OutlinedButton(
                          onPressed: _runImportValidation,
                          child: const Text('Check File')),
                    ],
                  ),
                  const SizedBox(height: 8),
                  importTemplatesAsync.when(
                    data: (rows) => Column(
                      children: rows
                          .take(4)
                          .map((t) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text('${t.name} • ${t.targetEntity}'),
                                subtitle: Text(
                                    'Required: ${t.requiredFields.join(', ')}'),
                              ))
                          .toList(),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (error, _) =>
                        const Text('Could not load templates right now.'),
                  ),
                  importRunsAsync.when(
                    data: (rows) => Column(
                      children: rows
                          .take(4)
                          .map((r) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                    '${r.targetEntity} • ${r.status.toUpperCase()}'),
                                subtitle: Text(
                                  'Rows ${r.rowsValid}/${r.rowsTotal} • Missing: ${(r.validationReport['missing_fields'] as List?)?.join(', ') ?? '-'}',
                                ),
                              ))
                          .toList(),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (error, _) =>
                        const Text('Could not load import history right now.'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Evidence Vault Rules',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SizedBox(
                        width: 170,
                        child: DropdownButtonFormField<String>(
                          initialValue: _vaultFilingType,
                          decoration:
                              const InputDecoration(labelText: 'Tax Type'),
                          items: const [
                            DropdownMenuItem(value: 'vat', child: Text('VAT')),
                            DropdownMenuItem(value: 'cit', child: Text('CIT')),
                            DropdownMenuItem(value: 'pit', child: Text('PIT')),
                            DropdownMenuItem(
                                value: 'paye', child: Text('PAYE')),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _vaultFilingType = value);
                          },
                        ),
                      ),
                      SizedBox(
                        width: 260,
                        child: TextField(
                          controller: _vaultTagsController,
                          decoration: const InputDecoration(
                              labelText: 'Required Document Tags'),
                        ),
                      ),
                      SizedBox(
                        width: 130,
                        child: TextField(
                          controller: _vaultExpiryDaysController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Expires After (Days)'),
                        ),
                      ),
                      SizedBox(
                        width: 150,
                        child: TextField(
                          controller: _vaultWeightController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Compliance Weight'),
                        ),
                      ),
                      FilledButton(
                          onPressed: _createEvidenceVaultRule,
                          child: const Text('Save Rule')),
                      OutlinedButton(
                          onPressed: _runEvidenceEvaluation,
                          child: const Text('Check Compliance')),
                    ],
                  ),
                  const SizedBox(height: 8),
                  vaultRulesAsync.when(
                    data: (rows) => Column(
                      children: rows
                          .take(4)
                          .map((r) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                    '${r.filingType.toUpperCase()} • ${r.requiredTags.join(', ')}'),
                                subtitle: Text(
                                    'Expiry ${r.expiryDays}d • Weight ${r.complianceWeight}'),
                                trailing:
                                    Text(r.enabled ? 'Enabled' : 'Disabled'),
                              ))
                          .toList(),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (error, _) =>
                        const Text('Could not load rules right now.'),
                  ),
                  vaultEventsAsync.when(
                    data: (rows) => Column(
                      children: rows
                          .take(6)
                          .map((e) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                    '${e.eventType} • impact ${e.impactScore}'),
                                subtitle: Text(
                                    '${e.details ?? '-'} • ${e.createdAt.split('T').first}'),
                              ))
                          .toList(),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (error, _) => const Text(
                        'Could not load compliance events right now.'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SettingsModuleScreen extends ConsumerStatefulWidget {
  const SettingsModuleScreen({super.key});

  @override
  ConsumerState<SettingsModuleScreen> createState() =>
      _SettingsModuleScreenState();
}

class _SettingsModuleScreenState extends ConsumerState<SettingsModuleScreen> {
  final _fullNameController = TextEditingController();
  final _orgNameController = TextEditingController();
  final _tinController = TextEditingController();
  String _companySize = 'small';
  bool _notifyEmail = true;
  bool _notifyInApp = true;
  bool _notifyDeadlines = true;
  bool _mfaEnabled = false;
  String? _avatarPath;
  String? _avatarSignedUrl;
  final _inviteEmailController = TextEditingController();
  final _landingPayloadController = TextEditingController();
  final _landingSectionController = TextEditingController();
  final _landingOrderController = TextEditingController();
  String _inviteRole = 'employee';
  bool _isInitialized = false;
  bool _saving = false;
  bool _accountActionLoading = false;
  bool _reverifyingMfa = false;
  int _mfaReverifyFailedAttempts = 0;
  DateTime? _mfaReverifyLockedUntil;
  String? _updatingRoleUserId;
  bool _inviting = false;
  String? _mfaFactorId;
  String? _mfaTotpSecret;
  String? _mfaTotpUri;
  final _securityAuditSearchController = TextEditingController();
  String _securityAuditSeverityFilter = 'all';
  bool _landingSaving = false;
  String _landingSectionFilter = 'all';

  @override
  void dispose() {
    _fullNameController.dispose();
    _orgNameController.dispose();
    _tinController.dispose();
    _inviteEmailController.dispose();
    _landingPayloadController.dispose();
    _landingSectionController.dispose();
    _landingOrderController.dispose();
    _securityAuditSearchController.dispose();
    super.dispose();
  }

  void _hydrateFromProfile(
    Map<String, dynamic>? profile,
    Map<String, dynamic>? org,
    User? user,
  ) {
    if (_isInitialized) return;
    _fullNameController.text = profile?['full_name']?.toString() ?? '';
    _orgNameController.text = org?['name']?.toString() ?? '';
    _tinController.text = org?['tin']?.toString() ?? '';
    _companySize = org?['company_size']?.toString() ?? 'small';
    final prefs = user?.userMetadata?['preferences'];
    if (prefs is Map) {
      _notifyEmail = prefs['notify_email'] == true;
      _notifyInApp = prefs['notify_in_app'] != false;
      _notifyDeadlines = prefs['deadline_reminders'] != false;
    }
    _mfaEnabled = user?.userMetadata?['mfa_enabled'] == true;
    _avatarPath = user?.userMetadata?['avatar_path']?.toString();
    if (_avatarPath != null) {
      _resolveAvatarPreview(_avatarPath!);
    }
    _isInitialized = true;
  }

  Future<void> _resolveAvatarPreview(String storagePath) async {
    try {
      final url = await Supabase.instance.client.storage
          .from('documents')
          .createSignedUrl(storagePath, 3600);
      if (!mounted) return;
      setState(() => _avatarSignedUrl = url);
    } catch (_) {
      if (!mounted) return;
      setState(() => _avatarSignedUrl = null);
    }
  }

  Future<void> _saveSettings() async {
    final confirmed = await _confirmSensitiveAction(
      title: 'Confirm organization update',
      message:
          'You are about to update organization settings. Recent MFA verification is required.',
      confirmLabel: 'Update settings',
    );
    if (!confirmed) return;
    setState(() => _saving = true);
    try {
      final user = ref.read(currentUserProvider);
      final orgId = await ref.read(currentOrgIdProvider.future);
      if (user == null || orgId == null) {
        throw Exception(
            'Your account details are missing. Please sign in again.');
      }
      final settingsService = ref.read(settingsSecurityServiceProvider);
      await settingsService.requireRoleForOrg(
        orgId: orgId,
        allowedRoles: const {'owner', 'admin'},
      );
      await _requireStepUpForSensitiveAction();

      await settingsService.saveCoreSettings(
        userId: user.id,
        orgId: orgId,
        fullName: _fullNameController.text.trim(),
        orgName: _orgNameController.text.trim(),
        tin: _tinController.text.trim().isEmpty
            ? null
            : _tinController.text.trim(),
        companySize: _companySize,
      );
      await _logSecurityAudit(
        actionType: 'settings_profile_updated',
        severity: 'medium',
        metadata: {
          'updated_profile': true,
          'updated_organization': true,
          'company_size': _companySize,
        },
      );

      ref.read(accountRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Settings updated successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not save settings. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveNotificationSettings() async {
    setState(() => _accountActionLoading = true);
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) throw Exception('No signed in user.');

      final existing = Map<String, dynamic>.from(user.userMetadata ?? {});
      final existingPrefs = Map<String, dynamic>.from(
        (existing['preferences'] as Map?)?.cast<String, dynamic>() ?? const {},
      );
      existingPrefs['notify_email'] = _notifyEmail;
      existingPrefs['notify_in_app'] = _notifyInApp;
      existingPrefs['deadline_reminders'] = _notifyDeadlines;
      existing['preferences'] = existingPrefs;

      await ref
          .read(settingsSecurityServiceProvider)
          .updateCurrentUserMetadata(data: existing);
      await _logSecurityAudit(
        actionType: 'settings_notifications_updated',
        severity: 'low',
        metadata: {
          'notify_email': _notifyEmail,
          'notify_in_app': _notifyInApp,
          'deadline_reminders': _notifyDeadlines,
        },
      );
      ref.read(accountRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notification preferences saved.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not save notifications. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _accountActionLoading = false);
    }
  }

  Future<void> _uploadAvatar() async {
    setState(() => _accountActionLoading = true);
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      final user = ref.read(currentUserProvider);
      if (orgId == null || user == null) {
        throw Exception('Your account is not linked to an organization.');
      }

      final picked = await FilePicker.platform.pickFiles(
        withData: true,
        allowMultiple: false,
        type: FileType.image,
      );
      if (picked == null || picked.files.isEmpty) return;
      final file = picked.files.single;
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) {
        throw Exception('Selected image could not be read.');
      }
      final ext = file.extension?.toLowerCase() ?? 'png';
      final path =
          '$orgId/avatars/${user.id}_${DateTime.now().millisecondsSinceEpoch}.$ext';

      await Supabase.instance.client.storage.from('documents').uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(upsert: false),
          );

      final existing = Map<String, dynamic>.from(user.userMetadata ?? {});
      existing['avatar_path'] = path;
      await ref
          .read(settingsSecurityServiceProvider)
          .updateCurrentUserMetadata(data: existing);
      setState(() => _avatarPath = path);
      await _resolveAvatarPreview(path);
      ref.read(accountRefreshProvider.notifier).state++;

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Avatar uploaded successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not upload profile photo. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _accountActionLoading = false);
    }
  }

  Future<void> _sendPasswordReset() async {
    setState(() => _accountActionLoading = true);
    try {
      final user = ref.read(currentUserProvider);
      final email = user?.email;
      if (email == null || email.isEmpty) {
        throw Exception('No email found for current user.');
      }
      await Supabase.instance.client.auth.resetPasswordForEmail(email);
      await _logSecurityAudit(
        actionType: 'password_reset_requested',
        severity: 'medium',
        metadata: {'email': email},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Password reset link sent to your email.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Could not send password reset email. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _accountActionLoading = false);
    }
  }

  Future<void> _saveSecurityPreferences() async {
    setState(() => _accountActionLoading = true);
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) throw Exception('No signed in user.');
      final existing = Map<String, dynamic>.from(user.userMetadata ?? {});
      existing['mfa_enabled'] = _mfaEnabled;
      await ref
          .read(settingsSecurityServiceProvider)
          .updateCurrentUserMetadata(data: existing);
      ref.read(accountRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Security preferences updated.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Could not save security settings. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _accountActionLoading = false);
    }
  }

  Future<void> _logSecurityAudit({
    required String actionType,
    required String severity,
    required Map<String, dynamic> metadata,
  }) async {
    final orgId = await ref.read(currentOrgIdProvider.future);
    final user = ref.read(currentUserProvider);
    if (orgId == null || user == null) return;
    await ref.read(settingsSecurityServiceProvider).logAudit(
          orgId: orgId,
          createdBy: user.id,
          actionType: actionType,
          severity: severity,
          metadata: metadata,
        );
    ref.read(complianceRefreshProvider.notifier).state++;
  }

  Future<void> _requireStepUpForSensitiveAction() async {
    await ref
        .read(settingsSecurityServiceProvider)
        .requireRecentTotpVerification(
          maxAge: const Duration(minutes: 10),
        );
  }

  Future<void> _reverifyMfaNow() async {
    if (_mfaReverifyLockedUntil != null &&
        DateTime.now().isBefore(_mfaReverifyLockedUntil!)) {
      final remaining = _mfaReverifyLockedUntil!.difference(DateTime.now());
      final minutes = remaining.inMinutes.clamp(0, 60);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'Too many failed attempts. Retry in about ${minutes + 1} minute(s).')),
      );
      return;
    }
    final codeController = TextEditingController();
    final proceed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Re-verify MFA'),
            content: TextField(
              controller: codeController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: '6-digit authenticator code',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Verify'),
              ),
            ],
          ),
        ) ??
        false;
    if (!proceed) {
      codeController.dispose();
      return;
    }
    setState(() => _reverifyingMfa = true);
    try {
      await ref.read(settingsSecurityServiceProvider).verifyStepUpWithTotpCode(
            code: codeController.text,
          );
      await _logSecurityAudit(
        actionType: 'mfa_reverified',
        severity: 'medium',
        metadata: {'via': 'settings_security_card'},
      );
      _mfaReverifyFailedAttempts = 0;
      _mfaReverifyLockedUntil = null;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('MFA re-verification successful.')),
      );
      setState(() {});
    } catch (e) {
      _mfaReverifyFailedAttempts++;
      var locked = false;
      if (_mfaReverifyFailedAttempts >= 3) {
        _mfaReverifyLockedUntil =
            DateTime.now().add(const Duration(minutes: 5));
        _mfaReverifyFailedAttempts = 0;
        locked = true;
      }
      await _logSecurityAudit(
        actionType: 'mfa_reverify_failed',
        severity: 'high',
        metadata: {
          'attempt_source': 'settings_security_card',
          'locked': locked,
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(locked
                ? 'Too many failed attempts. Re-verification is locked for 5 minutes.'
                : 'Could not re-verify MFA. Check code and try again.')),
      );
    } finally {
      codeController.dispose();
      if (mounted) setState(() => _reverifyingMfa = false);
    }
  }

  Future<bool> _confirmSensitiveAction({
    required String title,
    required String message,
    String confirmLabel = 'Continue',
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(confirmLabel),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _openMfaEnrollmentFlow() async {
    setState(() => _accountActionLoading = true);
    final controller = TextEditingController();
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) throw Exception('No signed in user.');
      final enrolled = await client.auth.mfa.enroll(
        issuer: 'SabiTax',
        friendlyName: 'SabiTax ${DateTime.now().toIso8601String()}',
      );
      _mfaFactorId = enrolled.id;
      _mfaTotpSecret = enrolled.totp.secret;
      _mfaTotpUri = enrolled.totp.uri;

      final confirmed = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Complete MFA setup'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                      'Add this account in your authenticator app, then enter the 6-digit code to verify.'),
                  const SizedBox(height: 10),
                  if ((_mfaTotpUri ?? '').isNotEmpty)
                    SelectableText(
                      _mfaTotpUri!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  const SizedBox(height: 8),
                  if ((_mfaTotpSecret ?? '').isNotEmpty)
                    SelectableText(
                      'Secret: $_mfaTotpSecret',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: '6-digit authenticator code',
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Verify & Enable'),
                ),
              ],
            ),
          ) ??
          false;

      if (!confirmed) return;
      final code = controller.text.trim();
      if (code.isEmpty || _mfaFactorId == null) {
        throw Exception('Verification code is required.');
      }

      await client.auth.mfa.challengeAndVerify(
        factorId: _mfaFactorId!,
        code: code,
      );
      setState(() => _mfaEnabled = true);
      await _saveSecurityPreferences();
      await _logSecurityAudit(
        actionType: 'mfa_enabled',
        severity: 'high',
        metadata: {'factor_id': _mfaFactorId},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('MFA enabled and verified successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not enable MFA. Please try again.')),
      );
    } finally {
      controller.dispose();
      if (mounted) setState(() => _accountActionLoading = false);
    }
  }

  Future<void> _disableMfaFlow() async {
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Disable MFA'),
            content: const Text(
                'Are you sure you want to disable MFA? This reduces account security.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton.tonal(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Disable'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed) return;
    setState(() => _accountActionLoading = true);
    try {
      final client = Supabase.instance.client;
      await _requireStepUpForSensitiveAction();
      final factors = await client.auth.mfa.listFactors();
      final candidates = factors.totp.isNotEmpty ? factors.totp : factors.all;
      if (candidates.isNotEmpty) {
        await client.auth.mfa.unenroll(candidates.first.id);
      }
      setState(() => _mfaEnabled = false);
      await _saveSecurityPreferences();
      await _logSecurityAudit(
        actionType: 'mfa_disabled',
        severity: 'high',
        metadata: {
          'factor_id': candidates.isNotEmpty ? candidates.first.id : null,
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('MFA disabled successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not disable MFA right now.')),
      );
    } finally {
      if (mounted) setState(() => _accountActionLoading = false);
    }
  }

  Future<void> _requestAccountConversion(String toRole) async {
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      final currentUser = ref.read(currentUserProvider);
      final profile = await ref.read(currentProfileProvider.future);
      if (orgId == null || currentUser == null || profile == null) {
        throw Exception('Account conversion details are missing.');
      }
      final fromRole = profile['role']?.toString() ?? 'individual';
      await ref.read(settingsSecurityServiceProvider).requestAccountConversion(
            orgId: orgId,
            requestedBy: currentUser.id,
            fromRole: fromRole,
            toRole: toRole,
          );
      await _logSecurityAudit(
        actionType: 'account_conversion_requested',
        severity: 'medium',
        metadata: {
          'from_role': fromRole,
          'to_role': toRole,
        },
      );
      ref.read(accountRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text('Conversion request to $toRole submitted for review.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Could not submit conversion request. Please try again.')),
      );
    }
  }

  Future<void> _signOutCurrentSession() async {
    setState(() => _accountActionLoading = true);
    try {
      await Supabase.instance.client.auth.signOut();
      await _logSecurityAudit(
        actionType: 'session_signed_out',
        severity: 'low',
        metadata: {'scope': 'current'},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Signed out successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not sign out. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _accountActionLoading = false);
    }
  }

  Future<void> _signOutAllSessions() async {
    setState(() => _accountActionLoading = true);
    try {
      await Supabase.instance.client.auth.signOut(scope: SignOutScope.global);
      await _logSecurityAudit(
        actionType: 'session_signed_out',
        severity: 'medium',
        metadata: {'scope': 'global'},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Signed out from all sessions.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not sign out all devices. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _accountActionLoading = false);
    }
  }

  Future<void> _updateTeamRole(String userId, String role) async {
    final confirmed = await _confirmSensitiveAction(
      title: 'Confirm role change',
      message:
          'This action changes access permissions. Recent MFA verification is required.',
      confirmLabel: 'Change role',
    );
    if (!confirmed) return;
    setState(() => _updatingRoleUserId = userId);
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      if (orgId == null) throw Exception('No organization found.');
      final settingsService = ref.read(settingsSecurityServiceProvider);
      await settingsService.requireRoleForOrg(
        orgId: orgId,
        allowedRoles: const {'owner', 'admin'},
      );
      await _requireStepUpForSensitiveAction();
      await settingsService.updateTeamRole(userId: userId, role: role);
      await _logSecurityAudit(
        actionType: 'team_role_updated',
        severity: 'high',
        metadata: {
          'target_user_id': userId,
          'new_role': role,
        },
      );
      ref.read(accountRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Team role updated.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not update team role. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _updatingRoleUserId = null);
    }
  }

  Future<void> _inviteTeamMember() async {
    final email = _inviteEmailController.text.trim().toLowerCase();
    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid team member email.')),
      );
      return;
    }
    final confirmed = await _confirmSensitiveAction(
      title: 'Confirm team invitation',
      message:
          'Inviting a team member grants organization access. Recent MFA verification is required.',
      confirmLabel: 'Send invite',
    );
    if (!confirmed) return;

    setState(() => _inviting = true);
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      final currentUser = ref.read(currentUserProvider);
      if (orgId == null || currentUser == null) {
        throw Exception('No organization found for this account.');
      }
      final settingsService = ref.read(settingsSecurityServiceProvider);
      await settingsService.requireRoleForOrg(
        orgId: orgId,
        allowedRoles: const {'owner', 'admin'},
      );
      await _requireStepUpForSensitiveAction();

      final token =
          '${DateTime.now().millisecondsSinceEpoch}_${email.hashCode.abs()}';
      await settingsService.createTeamInvitation(
        orgId: orgId,
        email: email,
        role: _inviteRole,
        token: token,
        invitedBy: currentUser.id,
      );
      await _logSecurityAudit(
        actionType: 'team_invitation_created',
        severity: 'medium',
        metadata: {
          'email': email,
          'role': _inviteRole,
        },
      );

      _inviteEmailController.clear();
      ref.read(accountRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'Team invitation created. Share onboarding link with invitee.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not create invitation. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _inviting = false);
    }
  }

  Future<void> _copyInviteLink(String token) async {
    if (token.isEmpty) return;
    final link = Uri.base.replace(
        path: '/auth/accept-invite',
        queryParameters: {'token': token}).toString();
    await Clipboard.setData(ClipboardData(text: link));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Invite link copied to clipboard.')),
    );
  }

  Future<void> _openLandingContentEditor({LandingContentRecord? record}) async {
    _landingSectionController.text = record?.sectionKey ?? 'metrics';
    _landingOrderController.text = (record?.itemOrder ?? 1).toString();
    final initialPayload =
        Map<String, dynamic>.from(record?.payload ?? const {});
    _landingPayloadController.text =
        const JsonEncoder.withIndent('  ').convert(initialPayload);
    final titleController =
        TextEditingController(text: initialPayload['title']?.toString() ?? '');
    final subtitleController = TextEditingController(
        text: initialPayload['subtitle']?.toString() ?? '');
    final labelController =
        TextEditingController(text: initialPayload['label']?.toString() ?? '');
    final valueController =
        TextEditingController(text: initialPayload['value']?.toString() ?? '');
    final detailController =
        TextEditingController(text: initialPayload['detail']?.toString() ?? '');
    final iconController = TextEditingController(
        text: initialPayload['icon']?.toString() ?? 'calculator');
    final quoteController =
        TextEditingController(text: initialPayload['quote']?.toString() ?? '');
    final bylineController =
        TextEditingController(text: initialPayload['byline']?.toString() ?? '');
    final tierController =
        TextEditingController(text: initialPayload['tier']?.toString() ?? '');
    final textController =
        TextEditingController(text: initialPayload['text']?.toString() ?? '');
    final primaryLabelController = TextEditingController(
        text: initialPayload['primary_label']?.toString() ?? '');
    final secondaryLabelController = TextEditingController(
        text: initialPayload['secondary_label']?.toString() ?? '');
    final bulletsController = TextEditingController(
        text: initialPayload['bullets'] is List
            ? (initialPayload['bullets'] as List)
                .map((e) => e.toString())
                .join('\n')
            : '');
    var highlighted = initialPayload['highlighted'] == true;
    var useRawJson = false;
    var section = _landingSectionController.text.trim();
    var enabled = record?.enabled ?? true;
    Map<String, dynamic> buildPayloadFromForm() {
      switch (section) {
        case 'metrics':
          return {
            'label': labelController.text.trim(),
            'value': valueController.text.trim(),
          };
        case 'workflow_steps':
          return {'text': textController.text.trim()};
        case 'quotes':
          return {
            'quote': quoteController.text.trim(),
            'byline': bylineController.text.trim(),
          };
        case 'plans':
          return {
            'tier': tierController.text.trim(),
            'headline': titleController.text.trim(),
            'bullets': bulletsController.text
                .split('\n')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList(),
            'highlighted': highlighted,
          };
        case 'product_modules':
          return {
            'title': titleController.text.trim(),
            'detail': detailController.text.trim(),
            'icon': iconController.text.trim(),
          };
        case 'product_modules_meta':
          return {
            'title': titleController.text.trim(),
            'subtitle': subtitleController.text.trim(),
          };
        case 'cta':
          return {
            'title': titleController.text.trim(),
            'subtitle': subtitleController.text.trim(),
            'primary_label': primaryLabelController.text.trim(),
            'secondary_label': secondaryLabelController.text.trim(),
          };
        default:
          return initialPayload;
      }
    }

    final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => StatefulBuilder(
            builder: (context, setLocalState) => AlertDialog(
              title: Text(
                  record == null ? 'Add Landing Block' : 'Edit Landing Block'),
              content: SizedBox(
                width: 520,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: section,
                      decoration:
                          const InputDecoration(labelText: 'Section key'),
                      items: const [
                        DropdownMenuItem(
                            value: 'metrics', child: Text('metrics')),
                        DropdownMenuItem(
                            value: 'workflow_steps',
                            child: Text('workflow_steps')),
                        DropdownMenuItem(
                            value: 'quotes', child: Text('quotes')),
                        DropdownMenuItem(value: 'plans', child: Text('plans')),
                        DropdownMenuItem(
                            value: 'product_modules',
                            child: Text('product_modules')),
                        DropdownMenuItem(
                            value: 'product_modules_meta',
                            child: Text('product_modules_meta')),
                        DropdownMenuItem(value: 'cta', child: Text('cta')),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setLocalState(() {
                          section = value;
                          _landingSectionController.text = value;
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _landingOrderController,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Item order'),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Advanced JSON mode'),
                      value: useRawJson,
                      onChanged: (value) =>
                          setLocalState(() => useRawJson = value),
                    ),
                    if (!useRawJson) ...[
                      if (section == 'metrics') ...[
                        TextField(
                          controller: labelController,
                          decoration: const InputDecoration(labelText: 'Label'),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: valueController,
                          decoration: const InputDecoration(labelText: 'Value'),
                        ),
                      ] else if (section == 'workflow_steps') ...[
                        TextField(
                          controller: textController,
                          decoration:
                              const InputDecoration(labelText: 'Step text'),
                        ),
                      ] else if (section == 'quotes') ...[
                        TextField(
                          controller: quoteController,
                          minLines: 2,
                          maxLines: 4,
                          decoration: const InputDecoration(labelText: 'Quote'),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: bylineController,
                          decoration:
                              const InputDecoration(labelText: 'Byline'),
                        ),
                      ] else if (section == 'plans') ...[
                        TextField(
                          controller: tierController,
                          decoration: const InputDecoration(labelText: 'Tier'),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: titleController,
                          decoration:
                              const InputDecoration(labelText: 'Headline'),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: bulletsController,
                          minLines: 4,
                          maxLines: 8,
                          decoration: const InputDecoration(
                            labelText: 'Bullets (one per line)',
                            alignLabelWithHint: true,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Highlighted'),
                          value: highlighted,
                          onChanged: (value) =>
                              setLocalState(() => highlighted = value),
                        ),
                      ] else if (section == 'product_modules') ...[
                        TextField(
                          controller: titleController,
                          decoration: const InputDecoration(labelText: 'Title'),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: detailController,
                          decoration:
                              const InputDecoration(labelText: 'Detail'),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          initialValue: iconController.text.isEmpty
                              ? 'calculator'
                              : iconController.text,
                          decoration:
                              const InputDecoration(labelText: 'Icon key'),
                          items: const [
                            DropdownMenuItem(
                                value: 'calculator', child: Text('calculator')),
                            DropdownMenuItem(
                                value: 'business', child: Text('business')),
                            DropdownMenuItem(
                                value: 'admin', child: Text('admin')),
                            DropdownMenuItem(
                                value: 'compliance', child: Text('compliance')),
                            DropdownMenuItem(
                                value: 'invoicing', child: Text('invoicing')),
                            DropdownMenuItem(
                                value: 'offline', child: Text('offline')),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            iconController.text = value;
                          },
                        ),
                      ] else if (section == 'product_modules_meta') ...[
                        TextField(
                          controller: titleController,
                          decoration:
                              const InputDecoration(labelText: 'Section title'),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: subtitleController,
                          decoration: const InputDecoration(
                              labelText: 'Section subtitle'),
                        ),
                      ] else if (section == 'cta') ...[
                        TextField(
                          controller: titleController,
                          decoration:
                              const InputDecoration(labelText: 'CTA title'),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: subtitleController,
                          decoration:
                              const InputDecoration(labelText: 'CTA subtitle'),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: primaryLabelController,
                          decoration: const InputDecoration(
                              labelText: 'Primary button label'),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: secondaryLabelController,
                          decoration: const InputDecoration(
                              labelText: 'Secondary button label'),
                        ),
                      ],
                    ] else ...[
                      TextField(
                        controller: _landingPayloadController,
                        minLines: 8,
                        maxLines: 12,
                        decoration: const InputDecoration(
                          labelText: 'Payload JSON',
                          alignLabelWithHint: true,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Enabled'),
                      value: enabled,
                      onChanged: (value) =>
                          setLocalState(() => enabled = value),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Save'),
                ),
              ],
            ),
          ),
        ) ??
        false;
    if (!confirmed) return;
    try {
      setState(() => _landingSaving = true);
      final sectionKey = section.trim();
      final order = int.tryParse(_landingOrderController.text.trim()) ?? 1;
      if (sectionKey.isEmpty) throw Exception('Section key is required.');
      Map<String, dynamic> payload;
      if (useRawJson) {
        final payloadText = _landingPayloadController.text.trim();
        final decoded = jsonDecode(payloadText);
        if (decoded is! Map) throw Exception('Payload must be a JSON object.');
        payload = Map<String, dynamic>.from(decoded.cast<String, dynamic>());
      } else {
        payload = buildPayloadFromForm();
      }
      await ref.read(landingContentServiceProvider).upsertBlock(
            id: record?.id,
            sectionKey: sectionKey,
            itemOrder: order,
            payload: payload,
            enabled: enabled,
          );
      ref.read(landingContentRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Landing content saved.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Could not save landing content. Check JSON format.')),
      );
    } finally {
      titleController.dispose();
      subtitleController.dispose();
      labelController.dispose();
      valueController.dispose();
      detailController.dispose();
      iconController.dispose();
      quoteController.dispose();
      bylineController.dispose();
      tierController.dispose();
      textController.dispose();
      primaryLabelController.dispose();
      secondaryLabelController.dispose();
      bulletsController.dispose();
      if (mounted) setState(() => _landingSaving = false);
    }
  }

  Future<void> _deleteLandingContent(String id) async {
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete Landing Block'),
            content: const Text(
                'This will permanently remove this landing content block.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton.tonal(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed) return;
    try {
      await ref.read(landingContentServiceProvider).deleteBlock(id);
      ref.read(landingContentRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Landing content deleted.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete landing content.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(currentProfileProvider);
    final orgAsync = ref.watch(currentOrganizationProvider);
    final teamAsync = ref.watch(teamMembersProvider);
    final invitesAsync = ref.watch(teamInvitationsProvider);
    final conversionAsync = ref.watch(accountConversionRequestsProvider);
    final auditAsync = ref.watch(complianceAuditLogsProvider);
    final landingAdminAsync = ref.watch(landingContentAdminProvider);
    final user = ref.watch(currentUserProvider);
    final taxState = ref.watch(taxRegimeProvider);
    final themeMode = ref.watch(themeModeProvider);

    final profileData = profileAsync.valueOrNull;
    final orgData = orgAsync.valueOrNull;
    final userRole = profileData?['role']?.toString() ?? '';
    final canViewSecurityAudit = userRole == 'owner' || userRole == 'admin';
    final canManageLandingContent = userRole == 'owner' || userRole == 'admin';
    final mfaFreshness = ref
        .read(settingsSecurityServiceProvider)
        .getMfaFreshness(maxAge: const Duration(minutes: 10));
    final mfaLocked = _mfaReverifyLockedUntil != null &&
        DateTime.now().isBefore(_mfaReverifyLockedUntil!);
    final mfaLockLabel = mfaLocked
        ? 'Locked until ${_mfaReverifyLockedUntil!.toLocal().toString().split(".").first}'
        : null;
    ({int score, Map<String, int> deductions}) _securityRiskScore(
      List<ComplianceAuditRecord> events,
    ) {
      var score = 100;
      final deductions = <String, int>{};
      if (!mfaFreshness.isAal2) {
        score -= 30;
        deductions['Session not AAL2'] = 30;
      }
      if (!mfaFreshness.isFresh) {
        score -= 20;
        deductions['MFA verification stale'] = 20;
      }
      if (mfaLocked) {
        score -= 20;
        deductions['MFA re-verify locked'] = 20;
      }
      final recentWindow = DateTime.now().subtract(const Duration(hours: 24));
      final recent = events.where((entry) {
        final ts = DateTime.tryParse(entry.createdAt);
        return ts != null && ts.isAfter(recentWindow);
      }).toList();
      final failedReverify = recent
          .where((entry) => entry.actionType == 'mfa_reverify_failed')
          .length;
      final highRiskActions = recent
          .where((entry) =>
              entry.actionType == 'team_role_updated' ||
              entry.actionType == 'mfa_disabled' ||
              entry.actionType == 'settings_profile_updated')
          .length;
      final failedPenalty = (failedReverify * 5).clamp(0, 20);
      final highRiskPenalty = (highRiskActions * 4).clamp(0, 20);
      if (failedPenalty > 0) {
        score -= failedPenalty;
        deductions['Failed MFA re-verification attempts (24h)'] = failedPenalty;
      }
      if (highRiskPenalty > 0) {
        score -= highRiskPenalty;
        deductions['High-risk security actions (24h)'] = highRiskPenalty;
      }
      return (score: score.clamp(0, 100), deductions: deductions);
    }

    String _securityRiskLabel(int score) {
      if (score >= 80) return 'Low risk';
      if (score >= 60) return 'Medium risk';
      return 'High risk';
    }

    Color _securityRiskColor(int score) {
      if (score >= 80) return Colors.green;
      if (score >= 60) return Colors.orange;
      return Colors.red;
    }

    final mfaFreshnessText = mfaFreshness.latestTotpAt == null
        ? 'No recent MFA verification'
        : 'Last verified ${mfaFreshness.latestTotpAt!.toLocal().toString().split(".").first}';
    _hydrateFromProfile(profileData, orgData, user);

    Color _severityColor(String severity) {
      switch (severity) {
        case 'high':
          return Colors.red;
        case 'medium':
          return Colors.orange;
        default:
          return Colors.green;
      }
    }

    return GenericModuleScreen(
      title: 'Settings',
      menuKey: 'settings',
      body: ListView(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: profileAsync.when(
                data: (profile) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('User Profile',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundImage: _avatarSignedUrl == null
                              ? null
                              : NetworkImage(_avatarSignedUrl!),
                          child: _avatarSignedUrl != null
                              ? null
                              : Text(
                                  (_fullNameController.text.isNotEmpty
                                          ? _fullNameController.text
                                              .trim()
                                              .substring(0, 1)
                                          : 'U')
                                      .toUpperCase(),
                                ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _avatarPath == null
                                ? 'No avatar uploaded'
                                : 'Avatar path saved',
                            style: const TextStyle(color: Color(0xFF6B7280)),
                          ),
                        ),
                        OutlinedButton(
                          onPressed:
                              _accountActionLoading ? null : _uploadAvatar,
                          child: const Text('Upload Avatar'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _fullNameController,
                      decoration: const InputDecoration(labelText: 'Full Name'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      enabled: false,
                      decoration: InputDecoration(
                        labelText: 'Email',
                        hintText: profile?['email']?.toString() ?? '',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      enabled: false,
                      decoration: InputDecoration(
                        labelText: 'Role',
                        hintText: profile?['role']?.toString() ?? 'unknown',
                      ),
                    ),
                  ],
                ),
                loading: () => const SizedBox(
                  height: 80,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) =>
                    const Text('Could not load profile right now.'),
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (canManageLandingContent)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Landing Content Admin',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: _landingSaving
                              ? null
                              : () => _openLandingContentEditor(),
                          icon: const Icon(Icons.add),
                          label: const Text('Add Block'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Edit public landing sections in-app (metrics, steps, quotes, plans, modules, CTA).',
                      style: TextStyle(color: Color(0xFF6B7280)),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _landingSectionFilter,
                            decoration: const InputDecoration(
                              labelText: 'Filter section',
                            ),
                            items: const [
                              DropdownMenuItem(
                                  value: 'all', child: Text('All')),
                              DropdownMenuItem(
                                  value: 'metrics', child: Text('metrics')),
                              DropdownMenuItem(
                                  value: 'workflow_steps',
                                  child: Text('workflow_steps')),
                              DropdownMenuItem(
                                  value: 'quotes', child: Text('quotes')),
                              DropdownMenuItem(
                                  value: 'plans', child: Text('plans')),
                              DropdownMenuItem(
                                  value: 'product_modules_meta',
                                  child: Text('product_modules_meta')),
                              DropdownMenuItem(
                                  value: 'product_modules',
                                  child: Text('product_modules')),
                              DropdownMenuItem(
                                  value: 'cta', child: Text('cta')),
                            ],
                            onChanged: (value) {
                              if (value == null) return;
                              setState(() => _landingSectionFilter = value);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    landingAdminAsync.when(
                      data: (rows) {
                        final filtered = _landingSectionFilter == 'all'
                            ? rows
                            : rows
                                .where((row) =>
                                    row.sectionKey == _landingSectionFilter)
                                .toList();
                        if (filtered.isEmpty) {
                          return const Text('No landing content blocks found.');
                        }
                        return Column(
                          children: filtered
                              .map(
                                (row) => Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: ListTile(
                                    title: Text(
                                        '${row.sectionKey} • order ${row.itemOrder}'),
                                    subtitle: Text(
                                      row.payload.toString(),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    trailing: Wrap(
                                      spacing: 6,
                                      children: [
                                        Chip(
                                          label: Text(row.enabled
                                              ? 'enabled'
                                              : 'disabled'),
                                          visualDensity: VisualDensity.compact,
                                        ),
                                        IconButton(
                                          tooltip: 'Edit',
                                          onPressed: _landingSaving
                                              ? null
                                              : () => _openLandingContentEditor(
                                                  record: row),
                                          icon: const Icon(Icons.edit_outlined),
                                        ),
                                        IconButton(
                                          tooltip: 'Delete',
                                          onPressed: _landingSaving
                                              ? null
                                              : () =>
                                                  _deleteLandingContent(row.id),
                                          icon:
                                              const Icon(Icons.delete_outline),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        );
                      },
                      loading: () => const SizedBox(
                        height: 50,
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (_, __) =>
                          const Text('Could not load landing content blocks.'),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: orgAsync.when(
                data: (org) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Organization Profile',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _orgNameController,
                      decoration:
                          const InputDecoration(labelText: 'Organization Name'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _tinController,
                      decoration: const InputDecoration(labelText: 'TIN'),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: _companySize,
                      items: const [
                        DropdownMenuItem(value: 'small', child: Text('Small')),
                        DropdownMenuItem(
                            value: 'medium', child: Text('Medium')),
                        DropdownMenuItem(value: 'large', child: Text('Large')),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _companySize = value);
                      },
                      decoration:
                          const InputDecoration(labelText: 'Company Size'),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      (org?['is_verified'] == true)
                          ? 'Verification Status: Verified'
                          : 'Verification Status: Pending',
                      style: TextStyle(
                        color: (org?['is_verified'] == true)
                            ? Colors.green
                            : Colors.orange,
                      ),
                    ),
                  ],
                ),
                loading: () => const SizedBox(
                  height: 80,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => const Text(
                    'Could not load organization details right now.'),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tax Defaults',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: taxState.assessmentYear,
                    items: List.generate(
                      8,
                      (index) {
                        final year = DateTime.now().year - 3 + index;
                        return DropdownMenuItem(
                            value: year, child: Text('$year'));
                      },
                    ),
                    onChanged: (value) {
                      if (value != null) {
                        ref
                            .read(taxRegimeProvider.notifier)
                            .setAssessmentYear(value);
                      }
                    },
                    decoration: const InputDecoration(
                        labelText: 'Default Assessment Year'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<RegimeSelection>(
                    initialValue: taxState.regimeSelection,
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
                        ref
                            .read(taxRegimeProvider.notifier)
                            .setRegimeSelection(value);
                      }
                    },
                    decoration:
                        const InputDecoration(labelText: 'Default Regime'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: SwitchListTile(
              title: const Text('Dark Mode'),
              subtitle: const Text('Use dark appearance across the app'),
              value: themeMode == ThemeMode.dark,
              onChanged: (_) =>
                  ref.read(themeModeProvider.notifier).toggleLightDark(),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Notification Preferences',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _notifyEmail,
                    onChanged: (v) => setState(() => _notifyEmail = v),
                    title: const Text('Email Notifications'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _notifyInApp,
                    onChanged: (v) => setState(() => _notifyInApp = v),
                    title: const Text('In-app Notifications'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _notifyDeadlines,
                    onChanged: (v) => setState(() => _notifyDeadlines = v),
                    title: const Text('Deadline Reminders'),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton(
                      onPressed: _accountActionLoading
                          ? null
                          : _saveNotificationSettings,
                      child: const Text('Save Notifications'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('User & Roles',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  teamAsync.when(
                    data: (members) {
                      if (members.isEmpty) {
                        return const Text(
                            'No team members found for this organization.');
                      }
                      return Column(
                        children: members.map((member) {
                          final memberId = member['id']?.toString() ?? '';
                          final selectedRole =
                              member['role']?.toString() ?? 'employee';
                          final displayName =
                              member['full_name']?.toString().isNotEmpty == true
                                  ? member['full_name'].toString()
                                  : (member['email']?.toString() ??
                                      'Unknown user');
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(displayName),
                            subtitle: Text(member['email']?.toString() ?? ''),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_updatingRoleUserId == memberId)
                                  const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  ),
                                const SizedBox(width: 8),
                                DropdownButton<String>(
                                  value: selectedRole,
                                  items: const [
                                    DropdownMenuItem(
                                        value: 'owner', child: Text('Owner')),
                                    DropdownMenuItem(
                                        value: 'admin', child: Text('Admin')),
                                    DropdownMenuItem(
                                        value: 'accountant',
                                        child: Text('Accountant')),
                                    DropdownMenuItem(
                                        value: 'employee',
                                        child: Text('Employee')),
                                    DropdownMenuItem(
                                        value: 'agent', child: Text('Agent')),
                                  ],
                                  onChanged: (value) {
                                    if (value == null ||
                                        value == selectedRole ||
                                        memberId.isEmpty) return;
                                    _updateTeamRole(memberId, value);
                                  },
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      );
                    },
                    loading: () => const SizedBox(
                      height: 60,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) =>
                        const Text('Could not load team members right now.'),
                  ),
                  const Divider(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _inviteEmailController,
                          decoration: const InputDecoration(
                              labelText: 'Invite by Email'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      DropdownButton<String>(
                        value: _inviteRole,
                        items: const [
                          DropdownMenuItem(
                              value: 'admin', child: Text('Admin')),
                          DropdownMenuItem(
                              value: 'accountant', child: Text('Accountant')),
                          DropdownMenuItem(
                              value: 'employee', child: Text('Employee')),
                          DropdownMenuItem(
                              value: 'agent', child: Text('Agent')),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() => _inviteRole = value);
                        },
                      ),
                      const SizedBox(width: 10),
                      FilledButton(
                        onPressed: _inviting ? null : _inviteTeamMember,
                        child: Text(_inviting ? 'Inviting...' : 'Invite'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  invitesAsync.when(
                    data: (invites) {
                      if (invites.isEmpty) {
                        return const Text('No pending invites yet.');
                      }
                      return Column(
                        children: invites.take(5).map((invite) {
                          final email = invite['email']?.toString() ?? '';
                          final role = invite['role']?.toString() ?? '';
                          final status = invite['status']?.toString() ?? '';
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading:
                                const Icon(Icons.mark_email_unread_outlined),
                            title: Text(email),
                            subtitle: Text('Role: $role'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(status),
                                IconButton(
                                  tooltip: 'Copy invite link',
                                  onPressed: () => _copyInviteLink(
                                    invite['token']?.toString() ?? '',
                                  ),
                                  icon: const Icon(Icons.link_outlined),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      );
                    },
                    loading: () => const SizedBox(
                      height: 40,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) =>
                        const Text('Could not load invitations right now.'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Account Conversion Journeys',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  const Text(
                      'Individual -> Business keeps existing data. Business -> Agent enters review queue.'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: () =>
                            _requestAccountConversion('sme_business'),
                        child: const Text('Convert to Business'),
                      ),
                      OutlinedButton(
                        onPressed: () => _requestAccountConversion('tax_agent'),
                        child: const Text('Convert to Tax Agent'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  conversionAsync.when(
                    data: (rows) {
                      if (rows.isEmpty)
                        return const Text('No conversion requests yet.');
                      return Column(
                        children: rows.take(5).map((row) {
                          final from = row['from_role']?.toString() ?? '';
                          final to = row['to_role']?.toString() ?? '';
                          final status = row['status']?.toString() ?? '';
                          final createdAt = row['created_at']?.toString() ?? '';
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('$from -> $to'),
                            subtitle:
                                Text('Requested ${createdAt.split('T').first}'),
                            trailing: Text(status),
                          );
                        }).toList(),
                      );
                    },
                    loading: () => const SizedBox(
                      height: 40,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) => const Text(
                        'Could not load conversion requests right now.'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              title: const Text('Security & Sessions'),
              subtitle: const Text(
                  'MFA option, password reset, and session controls'),
              trailing: Wrap(
                spacing: 8,
                children: [
                  SizedBox(
                    width: 160,
                    child: SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('MFA'),
                      value: _mfaEnabled,
                      onChanged: _accountActionLoading
                          ? null
                          : (value) {
                              if (value) {
                                _openMfaEnrollmentFlow();
                              } else {
                                _disableMfaFlow();
                              }
                            },
                    ),
                  ),
                  OutlinedButton(
                    onPressed:
                        _accountActionLoading ? null : _sendPasswordReset,
                    child: const Text('Reset Password'),
                  ),
                  FilledButton.tonal(
                    onPressed:
                        _accountActionLoading ? null : _signOutCurrentSession,
                    child: const Text('Sign Out'),
                  ),
                  FilledButton.tonal(
                    onPressed:
                        _accountActionLoading ? null : _signOutAllSessions,
                    child: const Text('Sign Out All'),
                  ),
                ],
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: Icon(
                mfaFreshness.isFresh
                    ? Icons.verified_user
                    : Icons.warning_amber_outlined,
                color: mfaFreshness.isFresh ? Colors.green : Colors.orange,
              ),
              title: Text(
                mfaFreshness.isFresh
                    ? 'MFA step-up active'
                    : 'MFA re-verification required',
              ),
              subtitle: Text(
                '${mfaFreshness.isAal2 ? 'Session AAL2' : 'Session not AAL2'} • $mfaFreshnessText${mfaLockLabel == null ? '' : ' • $mfaLockLabel'}',
              ),
              trailing: FilledButton.tonalIcon(
                onPressed:
                    (_accountActionLoading || _reverifyingMfa || mfaLocked)
                        ? null
                        : _reverifyMfaNow,
                icon: const Icon(Icons.verified_user_outlined),
                label: Text(_reverifyingMfa ? 'Verifying...' : 'Re-verify now'),
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: auditAsync.when(
                data: (rows) {
                  final scoped = rows
                      .where((entry) =>
                          entry.targetResource == 'settings_security')
                      .toList();
                  final risk = _securityRiskScore(scoped);
                  final score = risk.score;
                  final color = _securityRiskColor(score);
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () async {
                      await showDialog<void>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Security Risk Breakdown'),
                          content: SizedBox(
                            width: 420,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    'Current score: $score (${_securityRiskLabel(score)})'),
                                const SizedBox(height: 10),
                                if (risk.deductions.isEmpty)
                                  const Text(
                                      'No active deductions. Security posture looks strong.'),
                                ...risk.deductions.entries.map(
                                  (entry) => ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading:
                                        const Icon(Icons.remove_circle_outline),
                                    title: Text(entry.key),
                                    trailing: Text('-${entry.value}'),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    FilledButton.tonalIcon(
                                      onPressed: () {
                                        Navigator.pop(context);
                                        Future<void>.delayed(
                                            Duration.zero, _reverifyMfaNow);
                                      },
                                      icon: const Icon(
                                          Icons.verified_user_outlined),
                                      label: const Text('Re-verify MFA now'),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: () {
                                        setState(() {
                                          _securityAuditSeverityFilter = 'high';
                                          _securityAuditSearchController.text =
                                              '';
                                        });
                                        Navigator.pop(context);
                                      },
                                      icon:
                                          const Icon(Icons.filter_alt_outlined),
                                      label: const Text('Show high-risk logs'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Close'),
                            ),
                          ],
                        ),
                      );
                    },
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: color.withValues(alpha: 0.15),
                          child: Text(
                            '$score',
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Security Risk Score',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${_securityRiskLabel(score)} • based on MFA posture and recent sensitive activity.',
                                style:
                                    const TextStyle(color: Color(0xFF6B7280)),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Tap to view score breakdown',
                                style: TextStyle(
                                    color: Color(0xFF6B7280), fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  );
                },
                loading: () => const SizedBox(
                  height: 48,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, __) => const Text(
                  'Could not compute security risk score right now.',
                ),
              ),
            ),
          ),
          if (canViewSecurityAudit) ...[
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Security Audit Stream',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Immutable activity for admin/security operations.',
                      style: TextStyle(color: Color(0xFF6B7280)),
                    ),
                    const SizedBox(height: 8),
                    auditAsync.when(
                      data: (rows) {
                        final scoped = rows
                            .where((entry) =>
                                entry.targetResource == 'settings_security')
                            .toList();
                        final query = _securityAuditSearchController.text
                            .trim()
                            .toLowerCase();
                        final filtered = scoped
                            .where((entry) {
                              final severityMatch =
                                  _securityAuditSeverityFilter == 'all' ||
                                      entry.severity ==
                                          _securityAuditSeverityFilter;
                              final textMatch = query.isEmpty ||
                                  entry.actionType
                                      .toLowerCase()
                                      .contains(query) ||
                                  (entry.createdBy ?? '')
                                      .toLowerCase()
                                      .contains(query);
                              return severityMatch && textMatch;
                            })
                            .take(10)
                            .toList();
                        final suspicious = scoped.where((entry) {
                          final ts = DateTime.tryParse(entry.createdAt);
                          if (ts == null) return false;
                          final isRecent = DateTime.now().difference(ts) <=
                              const Duration(minutes: 15);
                          if (!isRecent) return false;
                          return entry.actionType == 'team_role_updated' ||
                              entry.actionType == 'mfa_disabled' ||
                              entry.actionType == 'settings_profile_updated' ||
                              entry.actionType == 'mfa_reverify_failed';
                        }).length;
                        final lastActor = scoped.isNotEmpty
                            ? (scoped.first.createdBy ?? 'unknown')
                            : 'none';
                        final lastActorLabel = lastActor.length > 12
                            ? '${lastActor.substring(0, 12)}...'
                            : lastActor;
                        if (scoped.isEmpty) {
                          return const Text('No security audit events yet.');
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _securityAuditSearchController,
                                    onChanged: (_) => setState(() {}),
                                    decoration: const InputDecoration(
                                      isDense: true,
                                      labelText: 'Search action or actor',
                                      prefixIcon: Icon(Icons.search),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: 130,
                                  child: DropdownButtonFormField<String>(
                                    initialValue: _securityAuditSeverityFilter,
                                    isDense: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Severity',
                                    ),
                                    items: const [
                                      DropdownMenuItem(
                                          value: 'all', child: Text('All')),
                                      DropdownMenuItem(
                                          value: 'high', child: Text('High')),
                                      DropdownMenuItem(
                                          value: 'medium',
                                          child: Text('Medium')),
                                      DropdownMenuItem(
                                          value: 'low', child: Text('Low')),
                                    ],
                                    onChanged: (value) {
                                      if (value == null) return;
                                      setState(() =>
                                          _securityAuditSeverityFilter = value);
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text('Last security actor: $lastActorLabel'),
                            if (suspicious >= 3)
                              Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(top: 8),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.orange.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.orange),
                                ),
                                child: Text(
                                  'Suspicious pattern detected: $suspicious high-risk actions in 15 minutes.',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                              ),
                            const SizedBox(height: 8),
                            if (filtered.isEmpty)
                              const Text(
                                  'No security events match current filters.'),
                            ...filtered.map(
                              (entry) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.shield_outlined),
                                title: Text(entry.actionType),
                                subtitle: Text(
                                    '${entry.createdAt.split('T').first} • actor ${entry.createdBy ?? 'unknown'}'),
                                trailing: Chip(
                                  label: Text(entry.severity.toUpperCase()),
                                  side: BorderSide(
                                      color: _severityColor(entry.severity)),
                                  backgroundColor:
                                      _severityColor(entry.severity)
                                          .withValues(alpha: 0.12),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                      loading: () => const SizedBox(
                        height: 50,
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (_, __) => const Text(
                        'Could not load security audit stream right now.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: _saving ? null : _saveSettings,
              icon: const Icon(Icons.save_outlined),
              label: Text(_saving ? 'Saving...' : 'Save Settings'),
            ),
          ),
        ],
      ),
    );
  }
}

class OnboardingFlowScreen extends ConsumerStatefulWidget {
  const OnboardingFlowScreen({super.key});

  @override
  ConsumerState<OnboardingFlowScreen> createState() =>
      _OnboardingFlowScreenState();
}

class _OnboardingFlowScreenState extends ConsumerState<OnboardingFlowScreen> {
  int step = 0;
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _businessNameController = TextEditingController();
  final _tinController = TextEditingController();
  final _ninController = TextEditingController();
  final _bvnController = TextEditingController();
  bool _connectTin = false;
  bool _connectNin = false;
  bool _connectBvn = false;
  bool _loading = false;
  String _role = 'individual';

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _fullNameController.dispose();
    _businessNameController.dispose();
    _tinController.dispose();
    _ninController.dispose();
    _bvnController.dispose();
    super.dispose();
  }

  Future<void> _createAccountAndContinue() async {
    setState(() => _loading = true);
    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;
      if (email.isEmpty || !email.contains('@')) {
        throw Exception('Enter a valid email.');
      }
      if (password.length < 10) {
        throw Exception('Password must be at least 10 characters.');
      }
      await ref.read(supabaseClientProvider).auth.signUp(
        email: email,
        password: password,
        data: {'role': _role},
      );
      if (!mounted) return;
      setState(() => step = 2);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account created. Continue onboarding.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not create account. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveQuickProfileAndContinue() async {
    setState(() => _loading = true);
    try {
      final user = ref.read(currentUserProvider);
      if (user == null) {
        throw Exception(
            'Please verify email and login to continue profile setup.');
      }
      final existing = Map<String, dynamic>.from(user.userMetadata ?? {});
      existing['onboarding'] = {
        'full_name': _fullNameController.text.trim(),
        'business_name': _businessNameController.text.trim(),
        'role': _role,
      };
      await ref
          .read(supabaseClientProvider)
          .auth
          .updateUser(UserAttributes(data: existing));
      if (!mounted) return;
      setState(() => step = 3);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not save profile. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _OnboardingCard(
        title: 'Welcome to SabiTax',
        subtitle: 'Nigeria tax operations, simplified.',
        child: FilledButton(
          onPressed: () => setState(() => step = 1),
          child: const Text('Get Started'),
        ),
      ),
      _OnboardingCard(
        title: 'Create Account',
        subtitle: 'Email/password plus role selection.',
        child: Column(
          children: [
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _role,
              decoration: const InputDecoration(labelText: 'Role Selection'),
              items: const [
                DropdownMenuItem(
                    value: 'individual', child: Text('Individual')),
                DropdownMenuItem(
                    value: 'sme_business', child: Text('Business Owner')),
                DropdownMenuItem(value: 'tax_agent', child: Text('Tax Agent')),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() => _role = value);
              },
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: _loading ? null : _createAccountAndContinue,
              child: Text(_loading ? 'Creating...' : 'Continue'),
            ),
          ],
        ),
      ),
      _OnboardingCard(
        title: 'Quick Profile',
        subtitle: 'Tell us who you are and basic business info.',
        child: Column(
          children: [
            TextField(
              controller: _fullNameController,
              decoration: const InputDecoration(labelText: 'Full Name'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _businessNameController,
              decoration:
                  const InputDecoration(labelText: 'Business Name (Optional)'),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _loading ? null : _saveQuickProfileAndContinue,
              child: Text(_loading ? 'Saving...' : 'Continue'),
            ),
          ],
        ),
      ),
      _OnboardingCard(
        title: 'Identity Connections',
        subtitle: 'Optional: connect TIN, NIN, and BVN.',
        child: Column(
          children: [
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Connect TIN'),
              value: _connectTin,
              onChanged: (value) => setState(() => _connectTin = value),
            ),
            if (_connectTin)
              TextField(
                  controller: _tinController,
                  decoration: const InputDecoration(labelText: 'TIN')),
            const SizedBox(height: 6),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Connect NIN'),
              value: _connectNin,
              onChanged: (value) => setState(() => _connectNin = value),
            ),
            if (_connectNin)
              TextField(
                  controller: _ninController,
                  decoration: const InputDecoration(labelText: 'NIN')),
            const SizedBox(height: 6),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Connect BVN'),
              value: _connectBvn,
              onChanged: (value) => setState(() => _connectBvn = value),
            ),
            if (_connectBvn)
              TextField(
                  controller: _bvnController,
                  decoration: const InputDecoration(labelText: 'BVN')),
            const SizedBox(height: 12),
            FilledButton(
                onPressed: () => setState(() => step = 4),
                child: const Text('Continue')),
          ],
        ),
      ),
      _OnboardingCard(
        title: 'First-task Wizard',
        subtitle: 'Pick and run your first operational task.',
        child: Column(
          children: [
            const ListTile(
                leading: Icon(Icons.check_circle_outline),
                title: Text('Run first tax calculation')),
            const ListTile(
                leading: Icon(Icons.check_circle_outline),
                title: Text('Prepare first filing')),
            const ListTile(
                leading: Icon(Icons.check_circle_outline),
                title: Text('Upload first compliance document')),
            const SizedBox(height: 10),
            FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Go to Dashboard')),
          ],
        ),
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Onboarding')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: pages[step],
          ),
        ),
      ),
    );
  }
}

class _OnboardingCard extends StatelessWidget {
  const _OnboardingCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });
  final String title;
  final String subtitle;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title,
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(subtitle),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _MiniCard extends StatelessWidget {
  const _MiniCard({required this.title, required this.value});
  final String title;
  final String value;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 250,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: Color(0xFF6B7280))),
              const SizedBox(height: 8),
              Text(value,
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}

class _DocTile extends StatelessWidget {
  const _DocTile({
    required this.name,
    required this.folder,
    required this.size,
    required this.owner,
    this.trailing,
  });
  final String name;
  final String folder;
  final String size;
  final String owner;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.description_outlined),
        title: Text(name),
        subtitle: Text('$folder • $size • $owner'),
        trailing: trailing ?? const Icon(Icons.more_horiz),
      ),
    );
  }
}

String _money(double value) => '₦${value.toStringAsFixed(2)}';

String _date(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

String _fileSize(int bytes) {
  if (bytes < 1024) return '${bytes}B';
  final kb = bytes / 1024;
  if (kb < 1024) return '${kb.toStringAsFixed(1)}KB';
  final mb = kb / 1024;
  return '${mb.toStringAsFixed(2)}MB';
}

String _escapeCsv(String value) {
  final safe = value.replaceAll('"', '""');
  if (safe.contains(',') || safe.contains('"') || safe.contains('\n')) {
    return '"$safe"';
  }
  return safe;
}
