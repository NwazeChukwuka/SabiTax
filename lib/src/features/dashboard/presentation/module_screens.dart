import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'package:sabi_tax/src/features/auth/application/auth_providers.dart';
import 'package:sabi_tax/src/features/billing/application/billing_providers.dart';
import 'package:sabi_tax/src/features/compliance/application/compliance_providers.dart';
import 'package:sabi_tax/src/features/documents/application/document_providers.dart';
import 'package:sabi_tax/src/features/improvements/application/workflow_providers.dart';
import 'package:sabi_tax/src/features/improvements/application/reconciliation_tenant_providers.dart';
import 'package:sabi_tax/src/features/improvements/application/import_evidence_providers.dart';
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
import 'package:sabi_tax/src/shared/tax_engine/widgets/tax_explanation_layer.dart';
import 'package:sabi_tax/src/shared/theme/theme_mode_provider.dart';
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
    await _runComputation((engine, configs, regime) => engine.computeVat(
          input: VatComputationInput(
            assessmentYear: regime.assessmentYear,
            taxableSupplies: _parse(_vatSuppliesController.text),
            inputVat: _parse(_vatInputController.text),
          ),
          selection: regime.regimeSelection,
          configs: configs,
        ));
  }

  Future<void> _runCgt() async {
    await _runComputation((engine, configs, regime) => engine.computeCgt(
          input: CgtComputationInput(
            assessmentYear: regime.assessmentYear,
            chargeableGain: _parse(_cgtGainController.text),
          ),
          selection: regime.regimeSelection,
          configs: configs,
        ));
  }

  Future<void> _runPayeWht() async {
    await _runComputation((engine, configs, regime) => engine.computePayeWht(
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
        ));
  }

  Future<void> _runComputation(
    TaxComputationResult Function(
      TaxCalculatorEngine engine,
      List<TaxLawConfigRecord> configs,
      TaxRegimeState regime,
    )
        executor,
  ) async {
    try {
      final configs = await ref.read(publishedTaxLawConfigsProvider.future);
      final regime = ref.read(taxRegimeProvider);
      final engine = ref.read(taxCalculatorEngineProvider);
      final result = executor(engine, configs, regime);
      setState(() {
        _result = result;
        _error = null;
      });
    } catch (e) {
      setState(() {
        _result = null;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final regime = ref.watch(taxRegimeProvider);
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
                      MaterialPageRoute(builder: (_) => const PitWizardScreen()),
                    ),
                    child: const Text('Open PIT Wizard'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const CitDashboardScreen()),
                    ),
                    child: const Text('Open CIT Dashboard'),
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
                    decoration:
                        const InputDecoration(labelText: 'Taxable Supplies (₦)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _vatInputController,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Input VAT Credit (₦)'),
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
          if (_result != null) ...[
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
  ConsumerState<PayrollModuleScreen> createState() => _PayrollModuleScreenState();
}

class _PayrollModuleScreenState extends ConsumerState<PayrollModuleScreen> {
  final _employeeNameController = TextEditingController();
  final _employeeEmailController = TextEditingController();
  final _salaryController = TextEditingController();
  DateTime _periodStart = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _periodEnd = DateTime.now();
  bool _runningPayroll = false;
  String? _busyRunId;
  String? _busyRemittanceId;

  @override
  void dispose() {
    _employeeNameController.dispose();
    _employeeEmailController.dispose();
    _salaryController.dispose();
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
      if (orgId == null) throw Exception('No organization linked to user.');
      await ref.read(payrollServiceProvider).createEmployee(
            orgId: orgId,
            fullName: name,
            email: _employeeEmailController.text.trim().isEmpty
                ? null
                : _employeeEmailController.text.trim(),
            salaryMonthly: salary,
          );
      _employeeNameController.clear();
      _employeeEmailController.clear();
      _salaryController.clear();
      ref.read(payrollRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Employee added.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not add employee: $e')),
      );
    }
  }

  Future<void> _runPayroll() async {
    setState(() => _runningPayroll = true);
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      final employees = await ref.read(employeesProvider.future);
      if (orgId == null) throw Exception('No organization linked to user.');
      if (employees.isEmpty) {
        throw Exception('Add employees before running payroll.');
      }

      await ref.read(payrollServiceProvider).runPayroll(
            orgId: orgId,
            periodStart: _periodStart,
            periodEnd: _periodEnd,
            employees: employees.where((e) => e.status == 'active').toList(),
          );
      ref.read(payrollRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payroll run completed.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not run payroll: $e')),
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
        SnackBar(content: Text('Could not export payslips: $e')),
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
      final path = await ref.read(payrollServiceProvider).generateAndUploadPayslipPack(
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
        SnackBar(content: Text('Could not generate payslip PDF: $e')),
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
          );
      ref.read(payrollRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Remittance scheduled.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not schedule remittance: $e')),
      );
    } finally {
      if (mounted) setState(() => _busyRunId = null);
    }
  }

  Future<void> _markRemittanceSubmitted(String remittanceId) async {
    setState(() => _busyRemittanceId = remittanceId);
    try {
      await ref
          .read(payrollServiceProvider)
          .markRemittanceSubmitted(remittanceId: remittanceId);
      ref.read(payrollRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Remittance marked as submitted.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update remittance: $e')),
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
          );
      ref.read(payrollRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Remittance status updated to $status.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update remittance: $e')),
      );
    } finally {
      if (mounted) setState(() => _busyRemittanceId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(payrollSummaryProvider);
    final runsAsync = ref.watch(payrollRunsProvider);
    final employeesAsync = ref.watch(employeesProvider);
    final remittancesAsync = ref.watch(payrollRemittancesProvider);
    final remittanceAlertAsync = ref.watch(payrollRemittanceAlertProvider);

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
                _MiniCard(title: 'Total Employees', value: '${summary.totalEmployees}'),
                _MiniCard(title: 'Total Payroll', value: _money(summary.totalPayroll)),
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
              child: ListTile(title: Text('Could not load payroll summary: $error')),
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
                  leading: const Icon(Icons.warning_amber_outlined),
                  title: Text(
                    '${alert.overdueCount} overdue remittance(s) • ${_money(alert.overdueAmount)} outstanding',
                  ),
                  subtitle: Text(
                    'Nearest missed due date: ${alert.nearestDueDate ?? '-'}',
                  ),
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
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
                      Text('Employee Master', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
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
                          decoration: const InputDecoration(labelText: 'Full Name'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _employeeEmailController,
                          decoration: const InputDecoration(labelText: 'Email'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 170,
                        child: TextField(
                          controller: _salaryController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Monthly Salary'),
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
                                subtitle: Text(e.email ?? 'No email'),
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
                    error: (error, _) => Text('Could not load employees: $error'),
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
                      Text('Payroll Runs', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                      const Spacer(),
                      OutlinedButton(
                        onPressed: () async {
                          final start = await showDatePicker(
                            context: context,
                            initialDate: _periodStart,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                          );
                          if (start != null) setState(() => _periodStart = start);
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
                        child: Text(_runningPayroll ? 'Running...' : 'Run Payroll'),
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
                                  DataCell(Text('${row.periodStart} - ${row.periodEnd}')),
                                  DataCell(Text(row.executedAt?.split('T').first ?? '-')),
                                  DataCell(Text(_money(row.grossPay))),
                                  DataCell(Text(_money(row.totalTax))),
                                  DataCell(Text(_money(row.netPay))),
                                  const DataCell(Text('Completed')),
                                  DataCell(
                                    Row(
                                      children: [
                                        TextButton(
                                          onPressed: _busyRunId == row.id
                                              ? null
                                              : () => _exportPayslipsCsv(row.id),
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
                                          onPressed: _busyRunId == row.id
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
                    error: (error, _) => Text('Could not load payroll runs: $error'),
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
                                    Text(row.status),
                                    const SizedBox(width: 8),
                                    if (row.status == 'pending')
                                      OutlinedButton(
                                        onPressed: _busyRemittanceId == row.id
                                            ? null
                                            : () => _markRemittanceSubmitted(row.id),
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
                                            : () => _setRemittanceStatus(
                                                  remittanceId: row.id,
                                                  status: 'paid',
                                                ),
                                        child: const Text('Mark Paid'),
                                      ),
                                    ],
                                    if (row.status == 'pending' || row.status == 'submitted') ...[
                                      const SizedBox(width: 6),
                                      TextButton(
                                        onPressed: _busyRemittanceId == row.id
                                            ? null
                                            : () => _setRemittanceStatus(
                                                  remittanceId: row.id,
                                                  status: 'failed',
                                                ),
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
                        Text('Could not load remittances: $error'),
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

class FilingsModuleScreen extends ConsumerWidget {
  const FilingsModuleScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final liabilitiesAsync = ref.watch(taxLiabilitiesProvider);
    return GenericModuleScreen(
      title: 'Filings',
      menuKey: 'filings',
      body: ListView(
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: const [
              _MiniCard(title: 'Pending Filings', value: '7'),
              _MiniCard(title: 'Submitted This Month', value: '12'),
              _MiniCard(title: 'At-Risk Deadlines', value: '3'),
              _MiniCard(title: 'Compliance Rate', value: '89%'),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Expanded(flex: 2, child: StepperForm()),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('What\'s Next', style: TextStyle(fontWeight: FontWeight.w700)),
                          SizedBox(height: 8),
                          Text('1. Validate organization metadata'),
                          Text('2. Download filing artifact'),
                          Text('3. Login to tax portal and upload'),
                          Text('4. Attach submission evidence'),
                        ],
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
              padding: const EdgeInsets.all(16),
              child: liabilitiesAsync.when(
                data: (rows) {
                  if (rows.isEmpty) {
                    return const Text('No filing liabilities found yet. Generate tax liabilities to populate this table.');
                  }
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Tax Type')),
                        DataColumn(label: Text('Period')),
                        DataColumn(label: Text('Amount Due')),
                        DataColumn(label: Text('Status')),
                        DataColumn(label: Text('Due Date')),
                      ],
                      rows: rows
                          .map(
                            (row) => DataRow(
                              cells: [
                                DataCell(Text(row.taxType.toUpperCase())),
                                DataCell(Text(row.period)),
                                DataCell(Text('₦${row.amountDue.toStringAsFixed(2)}')),
                                DataCell(Text(row.status)),
                                DataCell(Text(row.dueDate)),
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
                error: (error, _) => Text('Could not load liabilities: $error'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _noControls(BuildContext context, ControlsDetails details) => const SizedBox.shrink();

class StepperForm extends StatelessWidget {
  const StepperForm({super.key});

  @override
  Widget build(BuildContext context) {
    return Stepper(
      currentStep: 1,
      controlsBuilder: _noControls,
      steps: const [
        Step(title: Text('Information'), content: Text('Organization and filing details')),
        Step(title: Text('Review'), content: Text('Validate filing summary and outputs')),
        Step(title: Text('Download'), content: Text('Download generated filing artifacts')),
        Step(title: Text('Submit'), content: Text('Manual upload instructions to government portal')),
      ],
    );
  }
}

class AiAssistantModuleScreen extends StatelessWidget {
  const AiAssistantModuleScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return GenericModuleScreen(
      title: 'AI Assistant',
      menuKey: 'ai',
      body: Card(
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
                children: const [
                  Chip(label: Text('Explain my tax results')),
                  Chip(label: Text('What deductions can I claim?')),
                  Chip(label: Text('Help me onboard my business')),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                  ),
                  padding: const EdgeInsets.all(12),
                  child: const Align(
                    alignment: Alignment.topLeft,
                    child: Text('AI chat transcript will appear here...'),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const TextField(
                decoration: InputDecoration(
                  hintText: 'Ask SabiTax AI...',
                  prefixIcon: Icon(Icons.auto_awesome_outlined),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class InvoicingModuleScreen extends ConsumerStatefulWidget {
  const InvoicingModuleScreen({super.key});

  @override
  ConsumerState<InvoicingModuleScreen> createState() => _InvoicingModuleScreenState();
}

class _InvoicingModuleScreenState extends ConsumerState<InvoicingModuleScreen> {
  String? _busyInvoiceId;

  Future<void> _copyNrsPayload(String invoiceId) async {
    setState(() => _busyInvoiceId = invoiceId);
    try {
      final payload = await ref.read(financialsServiceProvider).buildNrsPayload(
            invoiceId: invoiceId,
          );
      await Clipboard.setData(
        ClipboardData(text: const JsonEncoder.withIndent('  ').convert(payload.raw)),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('NRS payload copied to clipboard.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not build NRS payload: $e')),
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
        SnackBar(content: Text('Could not fiscalize invoice: $e')),
      );
    } finally {
      if (mounted) setState(() => _busyInvoiceId = null);
    }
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
                    .where((r) => r.status != 'paid' && r.status != 'fiscalized')
                    .fold<double>(0, (sum, r) => sum + r.totalAmount);
                final fiscalizedCount =
                    rows.where((r) => r.nrsIrn != null && r.nrsIrn!.isNotEmpty).length;
                final coverage = rows.isEmpty
                    ? 0.0
                    : (fiscalizedCount / rows.length) * 100;
                return [
                  _MiniCard(title: 'Outstanding Invoices', value: _money(outstanding)),
                  _MiniCard(title: 'Total Invoices', value: '${rows.length}'),
                  _MiniCard(title: 'Fiscalized', value: '$fiscalizedCount'),
                  _MiniCard(title: 'E-Invoice Coverage', value: '${coverage.toStringAsFixed(0)}%'),
                ];
              },
              loading: () => const [
                _MiniCard(title: 'Outstanding Invoices', value: '...'),
                _MiniCard(title: 'Total Invoices', value: '...'),
                _MiniCard(title: 'Fiscalized', value: '...'),
                _MiniCard(title: 'E-Invoice Coverage', value: '...'),
              ],
              error: (_, __) => const [
                _MiniCard(title: 'Outstanding Invoices', value: '-'),
                _MiniCard(title: 'Total Invoices', value: '-'),
                _MiniCard(title: 'Fiscalized', value: '-'),
                _MiniCard(title: 'E-Invoice Coverage', value: '-'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Text('Invoice Workbench', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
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
                  OutlinedButton.icon(onPressed: openRequestInvoice, icon: const Icon(Icons.link), label: const Text('Request Vendor Invoice')),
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
                      subtitle: Text('Upgrade billing plan from Payments to unlock invoicing workflows.'),
                    ),
                  ),
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          const SizedBox(height: 12),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: invoicesAsync.when(
                data: (rows) {
                  if (rows.isEmpty) {
                    return const Text('No invoices yet. Create your first invoice to start tracking collections.');
                  }
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Invoice ID')),
                        DataColumn(label: Text('Customer')),
                        DataColumn(label: Text('Issue Date')),
                        DataColumn(label: Text('Amount')),
                        DataColumn(label: Text('Status')),
                        DataColumn(label: Text('NRS IRN')),
                        DataColumn(label: Text('Actions')),
                      ],
                      rows: rows
                          .map(
                            (row) => DataRow(
                              cells: [
                                DataCell(Text(row.id.substring(0, 8).toUpperCase())),
                                DataCell(Text(row.customerName)),
                                DataCell(Text(row.issueDate)),
                                DataCell(Text('₦${row.totalAmount.toStringAsFixed(2)}')),
                                DataCell(Text(row.status)),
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
                                                row.nrsIrn != null
                                            ? null
                                            : () => _fiscalizeInvoice(row.id),
                                        child: Text(
                                          _busyInvoiceId == row.id
                                              ? 'Working...'
                                              : 'Fiscalize',
                                        ),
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
                error: (error, _) => Text('Could not load invoices: $error'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class FinancialsModuleScreen extends ConsumerWidget {
  const FinancialsModuleScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(financialSummaryProvider);
    final txAsync = ref.watch(transactionsProvider);
    final statementsAsync = ref.watch(financialStatementsProvider);
    final notesAsync = ref.watch(financialNotesProvider);

    return GenericModuleScreen(
      title: 'Financials',
      menuKey: 'financials',
      body: ListView(
        children: [
          summaryAsync.when(
            data: (summary) => Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _MiniCard(title: 'Revenue (YTD)', value: _money(summary.revenue)),
                _MiniCard(title: 'Operating Expense', value: _money(summary.expense)),
                _MiniCard(title: 'Net Profit', value: _money(summary.netProfit)),
                _MiniCard(title: 'Cash Position', value: _money(summary.cashPosition)),
              ],
            ),
            loading: () => const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
            error: (error, _) => Card(
              child: ListTile(title: Text('Could not compute financial summary: $error')),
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
                    Text('Profit & Loss', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    _statementRow('Reporting Period', s.reportingPeriod),
                    _statementRow('Revenue', _money(s.revenue)),
                    _statementRow('Cost of Sales', _money(s.costOfSales)),
                    _statementRow('Operating Expense', _money(s.operatingExpense)),
                    _statementRow('Operating Profit', _money(s.operatingProfit)),
                    _statementRow('Tax Expense', _money(s.taxExpense)),
                    const Divider(),
                    _statementRow('Net Profit', _money(s.netProfit), bold: true),
                  ],
                ),
                loading: () => const SizedBox(
                  height: 60,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => Text('Could not build P&L: $error'),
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
                    Text('Balance Sheet', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    _statementRow('Cash & Bank', _money(s.cashAndBank)),
                    _statementRow('Receivables', _money(s.receivables)),
                    _statementRow('Payables', _money(s.payables)),
                    _statementRow('Retained Earnings', _money(s.retainedEarnings)),
                    const Divider(),
                    _statementRow('Net Assets', _money(s.netAssets), bold: true),
                  ],
                ),
                loading: () => const SizedBox(
                  height: 60,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => Text('Could not build balance sheet: $error'),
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
                    Text('Cash Flow Statement', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    _statementRow('Operating Activities', _money(s.operatingCashFlow)),
                    _statementRow('Investing Activities', _money(s.investingCashFlow)),
                    _statementRow('Financing Activities', _money(s.financingCashFlow)),
                    const Divider(),
                    _statementRow('Net Cash Movement', _money(s.netCashMovement), bold: true),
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
                          const SnackBar(content: Text('Cash flow CSV copied to clipboard.')),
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
                error: (error, _) => Text('Could not build cash flow: $error'),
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
                error: (error, _) => Text('Could not load statement notes: $error'),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: txAsync.when(
                data: (rows) {
                  if (rows.isEmpty) {
                    return const Text('No transactions available yet. Import transactions to generate statements.');
                  }
                  return Column(
                    children: rows
                        .take(5)
                        .map(
                          (row) => ListTile(
                            leading: Icon(
                              row.type == 'credit' ? Icons.arrow_downward : Icons.arrow_upward,
                              color: row.type == 'credit' ? Colors.green : Colors.redAccent,
                            ),
                            title: Text(row.description),
                            subtitle: Text('${row.date} • ${row.category ?? 'uncategorized'}'),
                            trailing: Text(_money(row.amount)),
                          ),
                        )
                        .toList(),
                  );
                },
                loading: () => const SizedBox(
                  height: 80,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => Text('Could not load transactions: $error'),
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
  ConsumerState<DocumentsModuleScreen> createState() => _DocumentsModuleScreenState();
}

class _DocumentsModuleScreenState extends ConsumerState<DocumentsModuleScreen> {
  final _searchController = TextEditingController();
  final _tagController = TextEditingController();
  bool _uploading = false;
  String _accessLevel = 'org';
  String _tagFilter = 'all';
  final Set<String> _restrictedRoles = {'accountant'};

  @override
  void dispose() {
    _searchController.dispose();
    _tagController.dispose();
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
    final canManageDocs = role == 'owner' || role == 'admin' || role == 'accountant';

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
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: _uploading || !canManageDocs ? null : _uploadDocument,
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
                        DropdownMenuItem(value: 'restricted', child: Text('Restricted role')),
                        DropdownMenuItem(value: 'owner_admin', child: Text('Owner/Admin only')),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _accessLevel = value);
                      },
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
                    const Text('View-only access (owner/admin/accountant required for uploads).'),
                ],
              ),
            ),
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
                          'Supabase Storage • ${doc.tags.isEmpty ? "untagged" : doc.tags.join(", ")}',
                      size: doc.size == null ? '-' : _fileSize(doc.size!),
                      owner:
                          '${doc.accessLevel} • ${doc.createdAt ?? 'unknown'}',
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'copy_link') {
                            _copyDownloadLink(doc.path);
                          } else if (value == 'delete' && canManageDocs) {
                            _deleteDocument(doc.path);
                          }
                        },
                        itemBuilder: (_) => [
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
                    subtitle: Text('Upload VAT returns, receipts, and evidence files here.'),
                  ),
                );
              }
              return Column(
                children: [
                  if (tagsSorted.isNotEmpty)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(spacing: 8, runSpacing: 8, children: tagChips),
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
                subtitle: const Text('Ensure the "documents" storage bucket exists and is accessible.'),
              ),
            ),
          ),
          const SizedBox(height: 8),
          invoicesAsync.when(
            data: (invoices) {
              final mapped = invoices
                  .map((invoice) => _DocTile(
                        name: 'Invoice_${invoice.id.substring(0, 8).toUpperCase()}.pdf',
                        folder: 'Invoicing',
                        size: 'Generated',
                        owner: invoice.customerName,
                      ))
                  .where((doc) => query.isEmpty || doc.name.toLowerCase().contains(query))
                  .toList();
              if (mapped.isEmpty) {
                return const Card(
                  child: ListTile(
                    title: Text('No invoice documents yet'),
                    subtitle: Text('Create invoices to generate document records.'),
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
            error: (error, _) => Card(child: ListTile(title: Text('Could not load invoice docs: $error'))),
          ),
          const SizedBox(height: 8),
          liabilitiesAsync.when(
            data: (liabilities) {
              final mapped = liabilities
                  .map((liability) => _DocTile(
                        name: '${liability.taxType.toUpperCase()}_${liability.period.replaceAll(' ', '_')}_WorkingPaper.pdf',
                        folder: 'Filings',
                        size: 'Draft',
                        owner: liability.status,
                      ))
                  .where((doc) => query.isEmpty || doc.name.toLowerCase().contains(query))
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
      if (orgId == null) throw Exception('No organization linked to your profile.');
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
      final safeName = (file.name.isEmpty ? 'document.bin' : file.name)
          .replaceAll(' ', '_');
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
        SnackBar(content: Text('Could not create download link: $e')),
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
  ConsumerState<ComplianceModuleScreen> createState() => _ComplianceModuleScreenState();
}

class _ComplianceModuleScreenState extends ConsumerState<ComplianceModuleScreen> {
  final _purposeController = TextEditingController();
  final _dpiaActivityController = TextEditingController();
  final _retentionDaysController = TextEditingController(text: '365');
  final _incidentTitleController = TextEditingController();
  final _incidentDescriptionController = TextEditingController();
  String _subjectType = 'customer';
  String _legalBasis = 'consent';
  String _dpiaRisk = 'medium';
  String _dpiaStatus = 'draft';
  String _retentionClass = 'tax_records';
  String _retentionAction = 'archive';
  String _incidentSeverity = 'medium';

  @override
  void dispose() {
    _purposeController.dispose();
    _dpiaActivityController.dispose();
    _retentionDaysController.dispose();
    _incidentTitleController.dispose();
    _incidentDescriptionController.dispose();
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
        SnackBar(content: Text('Could not save consent: $e')),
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
            dueDate: DateTime.now().add(const Duration(days: 14)).toIso8601String().split('T').first,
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
        SnackBar(content: Text('Could not create DPIA: $e')),
      );
    }
  }

  Future<void> _saveRetentionPolicy() async {
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      if (orgId == null) throw Exception('No organization linked to user.');
      final retentionDays = int.tryParse(_retentionDaysController.text.trim()) ?? 0;
      if (retentionDays <= 0) throw Exception('Retention days must be greater than zero.');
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
        SnackBar(content: Text('Could not save retention policy: $e')),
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
        SnackBar(content: Text('Could not create incident: $e')),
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
                _MiniCard(title: 'Retention Policies', value: '${s.retentionPolicies}'),
                _MiniCard(title: 'Open Incidents', value: '${s.openIncidents}'),
              ],
            ),
            loading: () => const SizedBox(
              height: 70,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => Text('Could not load compliance summary: $error'),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('NDPA Consent and Legal Basis Logging', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SizedBox(
                        width: 190,
                        child: DropdownButtonFormField<String>(
                          initialValue: _subjectType,
                          decoration: const InputDecoration(labelText: 'Subject'),
                          items: const [
                            DropdownMenuItem(value: 'customer', child: Text('Customer')),
                            DropdownMenuItem(value: 'employee', child: Text('Employee')),
                            DropdownMenuItem(value: 'vendor', child: Text('Vendor')),
                            DropdownMenuItem(value: 'partner', child: Text('Partner')),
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
                          decoration: const InputDecoration(labelText: 'Legal Basis'),
                          items: const [
                            DropdownMenuItem(value: 'consent', child: Text('Consent')),
                            DropdownMenuItem(value: 'contract', child: Text('Contract')),
                            DropdownMenuItem(value: 'legal_obligation', child: Text('Legal Obligation')),
                            DropdownMenuItem(value: 'legitimate_interest', child: Text('Legitimate Interest')),
                            DropdownMenuItem(value: 'public_task', child: Text('Public Task')),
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
                          decoration: const InputDecoration(labelText: 'Processing Purpose'),
                        ),
                      ),
                      FilledButton(onPressed: _addConsent, child: const Text('Log Consent')),
                    ],
                  ),
                  const SizedBox(height: 8),
                  consentAsync.when(
                    data: (rows) => Column(
                      children: rows.take(4).map((row) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.verified_user_outlined),
                        title: Text('${row.subjectType} • ${row.legalBasis}'),
                        subtitle: Text('${row.purpose} • ${row.consentedAt.split('T').first}'),
                      )).toList(),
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
                  Text('DPIA Workflow and Retention Controls', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SizedBox(
                        width: 300,
                        child: TextField(
                          controller: _dpiaActivityController,
                          decoration: const InputDecoration(labelText: 'Processing Activity'),
                        ),
                      ),
                      SizedBox(
                        width: 150,
                        child: DropdownButtonFormField<String>(
                          initialValue: _dpiaRisk,
                          decoration: const InputDecoration(labelText: 'Risk'),
                          items: const [
                            DropdownMenuItem(value: 'low', child: Text('Low')),
                            DropdownMenuItem(value: 'medium', child: Text('Medium')),
                            DropdownMenuItem(value: 'high', child: Text('High')),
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
                          decoration: const InputDecoration(labelText: 'Status'),
                          items: const [
                            DropdownMenuItem(value: 'draft', child: Text('Draft')),
                            DropdownMenuItem(value: 'in_review', child: Text('In Review')),
                            DropdownMenuItem(value: 'approved', child: Text('Approved')),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _dpiaStatus = value);
                          },
                        ),
                      ),
                      FilledButton(onPressed: _createDpia, child: const Text('Create DPIA')),
                    ],
                  ),
                  const SizedBox(height: 8),
                  dpiaAsync.when(
                    data: (rows) => Column(
                      children: rows.take(4).map((row) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.fact_check_outlined),
                        title: Text(row.processingActivity),
                        subtitle: Text('Risk: ${row.riskLevel} • Status: ${row.status} • Due: ${row.dueDate ?? '-'}'),
                      )).toList(),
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
                          decoration: const InputDecoration(labelText: 'Data Class'),
                          items: const [
                            DropdownMenuItem(value: 'tax_records', child: Text('Tax Records')),
                            DropdownMenuItem(value: 'payroll_records', child: Text('Payroll Records')),
                            DropdownMenuItem(value: 'billing_records', child: Text('Billing Records')),
                            DropdownMenuItem(value: 'user_profiles', child: Text('User Profiles')),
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
                          decoration: const InputDecoration(labelText: 'Expiry Action'),
                          items: const [
                            DropdownMenuItem(value: 'archive', child: Text('Archive')),
                            DropdownMenuItem(value: 'delete', child: Text('Delete')),
                            DropdownMenuItem(value: 'anonymize', child: Text('Anonymize')),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _retentionAction = value);
                          },
                        ),
                      ),
                      FilledButton(onPressed: _saveRetentionPolicy, child: const Text('Save Policy')),
                    ],
                  ),
                  const SizedBox(height: 8),
                  retentionAsync.when(
                    data: (rows) => Column(
                      children: rows.take(4).map((row) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.policy_outlined),
                        title: Text(row.dataClass),
                        subtitle: Text('${row.retentionDays} days • ${row.actionOnExpiry} • ${row.enabled ? 'enabled' : 'disabled'}'),
                      )).toList(),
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
                  Text('Incident Response and Alerting', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SizedBox(
                        width: 260,
                        child: TextField(
                          controller: _incidentTitleController,
                          decoration: const InputDecoration(labelText: 'Incident Title'),
                        ),
                      ),
                      SizedBox(
                        width: 200,
                        child: TextField(
                          controller: _incidentDescriptionController,
                          decoration: const InputDecoration(labelText: 'Description'),
                        ),
                      ),
                      SizedBox(
                        width: 150,
                        child: DropdownButtonFormField<String>(
                          initialValue: _incidentSeverity,
                          decoration: const InputDecoration(labelText: 'Severity'),
                          items: const [
                            DropdownMenuItem(value: 'low', child: Text('Low')),
                            DropdownMenuItem(value: 'medium', child: Text('Medium')),
                            DropdownMenuItem(value: 'high', child: Text('High')),
                            DropdownMenuItem(value: 'critical', child: Text('Critical')),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _incidentSeverity = value);
                          },
                        ),
                      ),
                      FilledButton(onPressed: _createIncident, child: const Text('Create Alert')),
                    ],
                  ),
                  const SizedBox(height: 8),
                  incidentsAsync.when(
                    data: (rows) => Column(
                      children: rows.take(5).map((row) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.warning_amber_rounded, color: Colors.orange),
                        title: Text(row.title),
                        subtitle: Text('${row.severity} • ${row.status} • ${row.createdAt.split('T').first}'),
                        trailing: row.status == 'resolved'
                            ? const Text('Closed')
                            : OutlinedButton(
                                onPressed: () async {
                                  await ref.read(complianceServiceProvider).resolveIncident(
                                        incidentId: row.id,
                                      );
                                  ref.read(complianceRefreshProvider.notifier).state++;
                                },
                                child: const Text('Resolve'),
                              ),
                      )).toList(),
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
                  Text('Immutable Audit Logs for Critical Actions', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  auditAsync.when(
                    data: (rows) {
                      if (rows.isEmpty) {
                        return const Text('No audit records yet. Compliance actions will appear here.');
                      }
                      return Column(
                        children: rows.take(8).map((row) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.lock_outline),
                          title: Text('${row.actionType} • ${row.targetResource}'),
                          subtitle: Text('${row.severity} • ${row.createdAt.split('T').first}'),
                        )).toList(),
                      );
                    },
                    loading: () => const SizedBox(
                      height: 60,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) => Text('Could not load audit logs: $error'),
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
  ConsumerState<PaymentsModuleScreen> createState() => _PaymentsModuleScreenState();
}

class _PaymentsModuleScreenState extends ConsumerState<PaymentsModuleScreen> {
  String _provider = 'paystack';
  String? _busyPlanId;
  String? _busyReference;

  Future<void> _startCheckout(PlanRecord plan) async {
    setState(() => _busyPlanId = plan.id);
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      if (orgId == null) throw Exception('No organization linked to user.');
      final url = await ref.read(billingServiceProvider).startSubscriptionCheckout(
            orgId: orgId,
            planId: plan.id,
            provider: _provider,
            amountKobo: plan.priceKobo,
          );
      ref.read(billingRefreshProvider.notifier).state++;
      if (!mounted) return;
      await Clipboard.setData(ClipboardData(text: url));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Checkout URL copied. Complete payment then verify webhook.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not initialize checkout: $e')),
      );
    } finally {
      if (mounted) setState(() => _busyPlanId = null);
    }
  }

  Future<void> _verifyTransaction(PaymentTransactionRecord tx) async {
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
        const SnackBar(content: Text('Webhook verified and billing records updated.')),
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
        SnackBar(content: Text('Could not request refund: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final plansAsync = ref.watch(plansProvider);
    final subAsync = ref.watch(activeSubscriptionProvider);
    final paymentTxAsync = ref.watch(paymentTransactionsProvider);
    final receiptsAsync = ref.watch(billingReceiptsProvider);
    final refundsAsync = ref.watch(billingRefundsProvider);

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
                  _MiniCard(title: 'Current Plan', value: sub?.planId.toUpperCase() ?? 'FREE'),
                  _MiniCard(title: 'Status', value: sub?.status.toUpperCase() ?? 'INACTIVE'),
                  _MiniCard(title: 'Provider', value: sub?.provider.toUpperCase() ?? '-'),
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
              child: ListTile(title: Text('Could not load subscription KPIs: $error')),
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
                          decoration: const InputDecoration(labelText: 'Payment Rail'),
                          items: const [
                            DropdownMenuItem(value: 'paystack', child: Text('Paystack')),
                            DropdownMenuItem(value: 'flutterwave', child: Text('Flutterwave')),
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
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          plan.name,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(fontWeight: FontWeight.w700),
                                        ),
                                        const SizedBox(height: 4),
                                        Text('₦${(plan.priceKobo / 100).toStringAsFixed(2)} / month'),
                                        const SizedBox(height: 8),
                                        Text(
                                          plan.features.join(', '),
                                          style: Theme.of(context).textTheme.bodySmall,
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
                    error: (error, _) => Text('Could not load plans: $error'),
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
                  if (rows.isEmpty) return const Text('No billing transactions yet.');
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
                                  if (row.status == 'pending')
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
                                      onPressed: () => _requestRefund(row),
                                      child: const Text('Request Refund'),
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
                error: (error, _) => Text('Could not load billing transactions: $error'),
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
                            subtitle: Text('Issued ${row.issuedAt.split('T').first}'),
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
                error: (error, _) => Text('Could not load receipts: $error'),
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
                    children: rows
                        .take(6)
                        .map(
                          (row) => ListTile(
                            leading: const Icon(Icons.undo_outlined),
                            title: Text('Refund ${row.status.toUpperCase()}'),
                            subtitle: Text(
                              '${row.reason} • ${row.createdAt.split('T').first}',
                            ),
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
                error: (error, _) => Text('Could not load refunds: $error'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ReportsModuleScreen extends ConsumerWidget {
  const ReportsModuleScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> exportCsvPack() async {
      try {
        final invoices = await ref.read(invoicesProvider.future);
        final liabilities = await ref.read(taxLiabilitiesProvider.future);
        final transactions = await ref.read(transactionsProvider.future);

        final lines = <List<String>>[
          ['section', 'field1', 'field2', 'field3', 'field4'],
        ];
        for (final i in invoices) {
          lines.add([
            'invoice',
            i.id,
            i.customerName,
            i.issueDate,
            i.totalAmount.toStringAsFixed(2),
          ]);
        }
        for (final f in liabilities) {
          lines.add([
            'liability',
            f.taxType,
            f.period,
            f.status,
            f.amountDue.toStringAsFixed(2),
          ]);
        }
        for (final t in transactions) {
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
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('CSV report pack copied to clipboard.')),
        );
      } catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not export reports: $e')),
        );
      }
    }

    return GenericModuleScreen(
      title: 'Reports & Analytics',
      menuKey: 'reports',
      body: ListView(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Text('Executive Reports', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  ),
                  OutlinedButton.icon(onPressed: () {}, icon: const Icon(Icons.filter_list), label: const Text('Filter')),
                  const SizedBox(width: 8),
                  FilledButton.icon(onPressed: exportCsvPack, icon: const Icon(Icons.download), label: const Text('Export Pack')),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          ...const [
            _ReportTile(title: 'Tax Liability Trend', period: 'Jan - Apr 2026', owner: 'Finance Ops'),
            _ReportTile(title: 'Payroll Variance Analysis', period: 'Q1 2026', owner: 'Payroll Team'),
            _ReportTile(title: 'Filing Compliance Heatmap', period: 'YTD 2026', owner: 'Compliance Team'),
          ],
        ],
      ),
    );
  }
}

class MarketplaceModuleScreen extends ConsumerStatefulWidget {
  const MarketplaceModuleScreen({super.key});

  @override
  ConsumerState<MarketplaceModuleScreen> createState() =>
      _MarketplaceModuleScreenState();
}

class _MarketplaceModuleScreenState
    extends ConsumerState<MarketplaceModuleScreen> {
  final _titleController = TextEditingController();
  final _bankDescriptionController = TextEditingController();
  final _bankAmountController = TextEditingController();
  final _varianceController = TextEditingController();
  final _chartController = TextEditingController();
  final _calendarController = TextEditingController();
  final _notificationChannelsController = TextEditingController(text: 'email,in_app');
  final _templateNameController = TextEditingController();
  final _templateMappingController = TextEditingController(text: '{"date":"date","amount":"amount","desc":"description"}');
  final _templateRequiredController = TextEditingController(text: 'date,amount,description');
  final _importRowsController = TextEditingController(text: '10');
  final _sampleRowController = TextEditingController(text: '{"date":"2026-04-01","amount":"12000","description":"Bank charge"}');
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
            dueAt: DateTime.now()
                .add(const Duration(hours: 24))
                .toIso8601String(),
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
        SnackBar(content: Text('Could not create workflow request: $e')),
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
        SnackBar(content: Text('Could not add bank entry: $e')),
      );
    }
  }

  Future<void> _runAutoMatch() async {
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      if (orgId == null) throw Exception('No organization linked to user.');
      await ref.read(reconciliationTenantServiceProvider).autoMatch(orgId: orgId);
      ref.read(reconciliationRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Auto-match reconciliation completed.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not run reconciliation: $e')),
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
        SnackBar(content: Text('Could not save variance explanation: $e')),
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
      await ref.read(reconciliationTenantServiceProvider).saveTenantConfiguration(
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
        SnackBar(content: Text('Could not save tenant configuration: $e')),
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
        SnackBar(content: Text('Could not create import template: $e')),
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
      if (rowsTotal <= 0) throw Exception('Rows total must be greater than zero.');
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
        SnackBar(content: Text('Could not run import validation: $e')),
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
        SnackBar(content: Text('Could not create evidence rule: $e')),
      );
    }
  }

  Future<void> _runEvidenceEvaluation() async {
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      if (orgId == null) throw Exception('No organization linked to user.');
      final rules = await ref.read(evidenceVaultRulesProvider.future);
      final docs = await ref.read(documentsProvider.future);
      if (rules.isEmpty) throw Exception('Create at least one evidence vault rule first.');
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
        SnackBar(content: Text('Could not evaluate evidence vault: $e')),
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
    final profileRole = ref.watch(currentProfileProvider).valueOrNull?['role']?.toString() ?? 'accountant';

    return GenericModuleScreen(
      title: 'Marketplace',
      menuKey: 'marketplace',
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
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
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
                          decoration: const InputDecoration(labelText: 'Request Title'),
                        ),
                      ),
                      SizedBox(
                        width: 170,
                        child: DropdownButtonFormField<String>(
                          initialValue: _workflowType,
                          decoration: const InputDecoration(labelText: 'Workflow Type'),
                          items: const [
                            DropdownMenuItem(value: 'filings', child: Text('Filings')),
                            DropdownMenuItem(value: 'payroll', child: Text('Payroll')),
                            DropdownMenuItem(value: 'payments', child: Text('Payments')),
                            DropdownMenuItem(value: 'settings', child: Text('Settings')),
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
                          decoration: const InputDecoration(labelText: 'Owner Role'),
                          items: const [
                            DropdownMenuItem(value: 'owner', child: Text('Owner')),
                            DropdownMenuItem(value: 'admin', child: Text('Admin')),
                            DropdownMenuItem(value: 'accountant', child: Text('Accountant')),
                            DropdownMenuItem(value: 'employee', child: Text('Employee')),
                            DropdownMenuItem(value: 'agent', child: Text('Agent')),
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
                        return const Text('No workflow approvals yet. Create one above.');
                      }
                      return Column(
                        children: rows.take(6).map((row) {
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.account_tree_outlined),
                            title: Text(row.title),
                            subtitle: Text('${row.workflowType} • owner ${row.ownerRole} • due ${row.dueAt?.split('T').first ?? '-'}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(row.status),
                                if (row.status == 'pending' &&
                                    (profileRole == 'owner' || profileRole == 'admin')) ...[
                                  const SizedBox(width: 6),
                                  TextButton(
                                    onPressed: () async {
                                      final user = ref.read(currentUserProvider);
                                      if (user == null) return;
                                      await ref.read(workflowServiceProvider).setWorkflowStatus(
                                            workflowId: row.id,
                                            status: 'approved',
                                            reviewerId: user.id,
                                          );
                                      ref.read(workflowRefreshProvider.notifier).state++;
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
                    error: (error, _) => Text('Could not load workflows: $error'),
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
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  tasksAsync.when(
                    data: (rows) {
                      if (rows.isEmpty) {
                        return const Text('Task inbox is empty. Workflow approvals generate tasks automatically.');
                      }
                      return Column(
                        children: rows.take(10).map((task) {
                          final due = DateTime.tryParse(task.slaDueAt);
                          final overdue = due != null && due.isBefore(DateTime.now());
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              overdue ? Icons.timer_off_outlined : Icons.timer_outlined,
                              color: overdue ? Colors.redAccent : null,
                            ),
                            title: Text(task.title),
                            subtitle: Text('Role: ${task.ownerRole} • Priority: ${task.priority} • SLA: ${task.slaDueAt.split('T').first}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(task.status),
                                if (task.status != 'completed')
                                  TextButton(
                                    onPressed: () async {
                                      await ref.read(workflowServiceProvider).setTaskStatus(
                                            taskId: task.id,
                                            status: 'completed',
                                          );
                                      ref.read(workflowRefreshProvider.notifier).state++;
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
                    error: (error, _) => Text('Could not load task inbox: $error'),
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
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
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
                          decoration: const InputDecoration(labelText: 'Bank Entry Description'),
                        ),
                      ),
                      SizedBox(
                        width: 150,
                        child: TextField(
                          controller: _bankAmountController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Amount'),
                        ),
                      ),
                      SizedBox(
                        width: 130,
                        child: DropdownButtonFormField<String>(
                          initialValue: _bankType,
                          decoration: const InputDecoration(labelText: 'Type'),
                          items: const [
                            DropdownMenuItem(value: 'debit', child: Text('Debit')),
                            DropdownMenuItem(value: 'credit', child: Text('Credit')),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _bankType = value);
                          },
                        ),
                      ),
                      FilledButton(onPressed: _addBankEntry, child: const Text('Add Entry')),
                      OutlinedButton(onPressed: _runAutoMatch, child: const Text('Run Auto-Match')),
                    ],
                  ),
                  const SizedBox(height: 8),
                  bankEntriesAsync.when(
                    data: (rows) => Column(
                      children: rows.take(4).map((e) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(e.description),
                        subtitle: Text('${e.entryDate} • ${e.type} • ${_money(e.amount)}'),
                        trailing: Text(e.reconciled ? 'Reconciled' : 'Open'),
                      )).toList(),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (error, _) => Text('Could not load bank entries: $error'),
                  ),
                  const Divider(height: 20),
                  matchesAsync.when(
                    data: (rows) {
                      final variances = rows.where((m) => m.matchStatus == 'variance').toList();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Variance Explanations', style: Theme.of(context).textTheme.titleSmall),
                          const SizedBox(height: 6),
                          if (variances.isEmpty) const Text('No variances found.'),
                          if (variances.isNotEmpty)
                            DropdownButtonFormField<String>(
                              initialValue: _selectedVarianceMatchId,
                              items: variances
                                  .map((m) => DropdownMenuItem(
                                        value: m.id,
                                        child: Text('${m.id.substring(0, 8).toUpperCase()} • ${_money(m.varianceAmount)}'),
                                      ))
                                  .toList(),
                              onChanged: (value) => setState(() => _selectedVarianceMatchId = value),
                              decoration: const InputDecoration(labelText: 'Select Variance'),
                            ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _varianceController,
                            decoration: const InputDecoration(labelText: 'Explanation'),
                          ),
                          const SizedBox(height: 8),
                          FilledButton(
                            onPressed: variances.isEmpty ? null : _saveVarianceExplanation,
                            child: const Text('Save Explanation'),
                          ),
                        ],
                      );
                    },
                    loading: () => const SizedBox.shrink(),
                    error: (error, _) => Text('Could not load reconciliation matches: $error'),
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
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  tenantConfigAsync.when(
                    data: (config) {
                      if (config != null) {
                        _fiscalYearStartMonth = config.fiscalYearStartMonth;
                        if (_chartController.text.isEmpty) {
                          _chartController.text = config.chartOfAccounts.join(', ');
                        }
                        if (_calendarController.text.isEmpty) {
                          _calendarController.text = config.filingCalendar.join(', ');
                        }
                        if (_notificationChannelsController.text == 'email,in_app' &&
                            config.notificationChannels.isNotEmpty) {
                          _notificationChannelsController.text = config.notificationChannels.join(', ');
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
                              decoration: const InputDecoration(labelText: 'Fiscal Year Start Month'),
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
                                labelText: 'Chart of Accounts (comma-separated)',
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 320,
                            child: TextField(
                              controller: _calendarController,
                              decoration: const InputDecoration(
                                labelText: 'Filing Calendar (comma-separated)',
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 320,
                            child: TextField(
                              controller: _notificationChannelsController,
                              decoration: const InputDecoration(
                                labelText: 'Notification Channels (comma-separated)',
                              ),
                            ),
                          ),
                          FilledButton(
                            onPressed: _saveTenantConfiguration,
                            child: const Text('Save Tenant Config'),
                          ),
                        ],
                      );
                    },
                    loading: () => const SizedBox(
                      height: 60,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) => Text('Could not load tenant config: $error'),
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
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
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
                          decoration: const InputDecoration(labelText: 'Template Name'),
                        ),
                      ),
                      SizedBox(
                        width: 170,
                        child: DropdownButtonFormField<String>(
                          initialValue: _importTargetEntity,
                          decoration: const InputDecoration(labelText: 'Target Entity'),
                          items: const [
                            DropdownMenuItem(value: 'transactions', child: Text('Transactions')),
                            DropdownMenuItem(value: 'invoices', child: Text('Invoices')),
                            DropdownMenuItem(value: 'employees', child: Text('Employees')),
                            DropdownMenuItem(value: 'documents', child: Text('Documents')),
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
                          decoration: const InputDecoration(labelText: 'Mapping JSON'),
                        ),
                      ),
                      SizedBox(
                        width: 260,
                        child: TextField(
                          controller: _templateRequiredController,
                          decoration: const InputDecoration(labelText: 'Required Fields (comma-separated)'),
                        ),
                      ),
                      FilledButton(onPressed: _createImportTemplate, child: const Text('Save Template')),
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
                          decoration: const InputDecoration(labelText: 'Rows Total'),
                        ),
                      ),
                      SizedBox(
                        width: 500,
                        child: TextField(
                          controller: _sampleRowController,
                          decoration: const InputDecoration(labelText: 'Sample Row JSON'),
                        ),
                      ),
                      OutlinedButton(onPressed: _runImportValidation, child: const Text('Run Validation')),
                    ],
                  ),
                  const SizedBox(height: 8),
                  importTemplatesAsync.when(
                    data: (rows) => Column(
                      children: rows.take(4).map((t) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('${t.name} • ${t.targetEntity}'),
                        subtitle: Text('Required: ${t.requiredFields.join(', ')}'),
                      )).toList(),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (error, _) => Text('Could not load templates: $error'),
                  ),
                  importRunsAsync.when(
                    data: (rows) => Column(
                      children: rows.take(4).map((r) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('${r.targetEntity} • ${r.status.toUpperCase()}'),
                        subtitle: Text(
                          'Rows ${r.rowsValid}/${r.rowsTotal} • Missing: ${(r.validationReport['missing_fields'] as List?)?.join(', ') ?? '-'}',
                        ),
                      )).toList(),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (error, _) => Text('Could not load import runs: $error'),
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
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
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
                          decoration: const InputDecoration(labelText: 'Filing Type'),
                          items: const [
                            DropdownMenuItem(value: 'vat', child: Text('VAT')),
                            DropdownMenuItem(value: 'cit', child: Text('CIT')),
                            DropdownMenuItem(value: 'pit', child: Text('PIT')),
                            DropdownMenuItem(value: 'paye', child: Text('PAYE')),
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
                          decoration: const InputDecoration(labelText: 'Required Tags (comma-separated)'),
                        ),
                      ),
                      SizedBox(
                        width: 130,
                        child: TextField(
                          controller: _vaultExpiryDaysController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Expiry Days'),
                        ),
                      ),
                      SizedBox(
                        width: 150,
                        child: TextField(
                          controller: _vaultWeightController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Compliance Weight'),
                        ),
                      ),
                      FilledButton(onPressed: _createEvidenceVaultRule, child: const Text('Add Rule')),
                      OutlinedButton(onPressed: _runEvidenceEvaluation, child: const Text('Run Evaluation')),
                    ],
                  ),
                  const SizedBox(height: 8),
                  vaultRulesAsync.when(
                    data: (rows) => Column(
                      children: rows.take(4).map((r) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('${r.filingType.toUpperCase()} • ${r.requiredTags.join(', ')}'),
                        subtitle: Text('Expiry ${r.expiryDays}d • Weight ${r.complianceWeight}'),
                        trailing: Text(r.enabled ? 'Enabled' : 'Disabled'),
                      )).toList(),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (error, _) => Text('Could not load vault rules: $error'),
                  ),
                  vaultEventsAsync.when(
                    data: (rows) => Column(
                      children: rows.take(6).map((e) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('${e.eventType} • impact ${e.impactScore}'),
                        subtitle: Text('${e.details ?? '-'} • ${e.createdAt.split('T').first}'),
                      )).toList(),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (error, _) => Text('Could not load vault events: $error'),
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
  ConsumerState<SettingsModuleScreen> createState() => _SettingsModuleScreenState();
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
  String _inviteRole = 'employee';
  bool _isInitialized = false;
  bool _saving = false;
  bool _accountActionLoading = false;
  String? _updatingRoleUserId;
  bool _inviting = false;

  @override
  void dispose() {
    _fullNameController.dispose();
    _orgNameController.dispose();
    _tinController.dispose();
    _inviteEmailController.dispose();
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
    setState(() => _saving = true);
    try {
      final user = ref.read(currentUserProvider);
      final orgId = await ref.read(currentOrgIdProvider.future);
      if (user == null || orgId == null) {
        throw Exception('Could not resolve current user profile.');
      }

      final client = Supabase.instance.client;
      await client.from('profiles').update({
        'full_name': _fullNameController.text.trim(),
      }).eq('id', user.id);

      await client.from('organizations').update({
        'name': _orgNameController.text.trim(),
        'tin': _tinController.text.trim().isEmpty ? null : _tinController.text.trim(),
        'company_size': _companySize,
      }).eq('id', orgId);

      ref.read(accountRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Settings updated successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save settings: $e')),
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

      await client.auth.updateUser(UserAttributes(data: existing));
      ref.read(accountRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notification preferences saved.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save notification settings: $e')),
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
        throw Exception('Could not resolve organization or user.');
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
        throw Exception('Could not read selected image.');
      }
      final ext = file.extension?.toLowerCase() ?? 'png';
      final path = '$orgId/avatars/${user.id}_${DateTime.now().millisecondsSinceEpoch}.$ext';

      await Supabase.instance.client.storage.from('documents').uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(upsert: false),
          );

      final existing = Map<String, dynamic>.from(user.userMetadata ?? {});
      existing['avatar_path'] = path;
      await Supabase.instance.client.auth.updateUser(UserAttributes(data: existing));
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
        SnackBar(content: Text('Avatar upload failed: $e')),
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
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password reset link sent to your email.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not send password reset: $e')),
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
      await client.auth.updateUser(UserAttributes(data: existing));
      ref.read(accountRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Security preferences updated.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update security preferences: $e')),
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
        throw Exception('Could not resolve account conversion context.');
      }
      final fromRole = profile['role']?.toString() ?? 'individual';
      await Supabase.instance.client.from('account_conversion_requests').insert({
        'org_id': orgId,
        'requested_by': currentUser.id,
        'from_role': fromRole,
        'to_role': toRole,
        'reason': 'Requested from settings conversion journey',
        'status': 'pending_review',
      });
      ref.read(accountRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Conversion request to $toRole submitted for review.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not submit conversion request: $e')),
      );
    }
  }

  Future<void> _signOutCurrentSession() async {
    setState(() => _accountActionLoading = true);
    try {
      await Supabase.instance.client.auth.signOut();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Signed out successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not sign out: $e')),
      );
    } finally {
      if (mounted) setState(() => _accountActionLoading = false);
    }
  }

  Future<void> _signOutAllSessions() async {
    setState(() => _accountActionLoading = true);
    try {
      await Supabase.instance.client.auth.signOut(scope: SignOutScope.global);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Signed out from all sessions.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not sign out all sessions: $e')),
      );
    } finally {
      if (mounted) setState(() => _accountActionLoading = false);
    }
  }

  Future<void> _updateTeamRole(String userId, String role) async {
    setState(() => _updatingRoleUserId = userId);
    try {
      await Supabase.instance.client.from('profiles').update({
        'role': role,
      }).eq('id', userId);
      ref.read(accountRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Team role updated.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update role: $e')),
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

    setState(() => _inviting = true);
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      final currentUser = ref.read(currentUserProvider);
      if (orgId == null || currentUser == null) {
        throw Exception('Could not resolve current organization.');
      }

      final token = '${DateTime.now().millisecondsSinceEpoch}_${email.hashCode.abs()}';
      await Supabase.instance.client.from('team_invitations').insert({
        'org_id': orgId,
        'email': email,
        'role': _inviteRole,
        'token': token,
        'status': 'pending',
        'invited_by': currentUser.id,
      });

      _inviteEmailController.clear();
      ref.read(accountRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Team invitation created. Share onboarding link with invitee.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not create invitation: $e')),
      );
    } finally {
      if (mounted) setState(() => _inviting = false);
    }
  }

  Future<void> _copyInviteLink(String token) async {
    if (token.isEmpty) return;
    final link = Uri.base
        .replace(path: '/auth/accept-invite', queryParameters: {'token': token})
        .toString();
    await Clipboard.setData(ClipboardData(text: link));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Invite link copied to clipboard.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(currentProfileProvider);
    final orgAsync = ref.watch(currentOrganizationProvider);
    final teamAsync = ref.watch(teamMembersProvider);
    final invitesAsync = ref.watch(teamInvitationsProvider);
    final conversionAsync = ref.watch(accountConversionRequestsProvider);
    final user = ref.watch(currentUserProvider);
    final taxState = ref.watch(taxRegimeProvider);
    final themeMode = ref.watch(themeModeProvider);

    final profileData = profileAsync.valueOrNull;
    final orgData = orgAsync.valueOrNull;
    _hydrateFromProfile(profileData, orgData, user);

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
                    Text('User Profile', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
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
                                          ? _fullNameController.text.trim().substring(0, 1)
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
                          onPressed: _accountActionLoading ? null : _uploadAvatar,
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
                error: (error, _) => Text('Could not load profile: $error'),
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
                    Text('Organization Profile', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _orgNameController,
                      decoration: const InputDecoration(labelText: 'Organization Name'),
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
                        DropdownMenuItem(value: 'medium', child: Text('Medium')),
                        DropdownMenuItem(value: 'large', child: Text('Large')),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _companySize = value);
                      },
                      decoration: const InputDecoration(labelText: 'Company Size'),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      (org?['is_verified'] == true) ? 'Verification Status: Verified' : 'Verification Status: Pending',
                      style: TextStyle(
                        color: (org?['is_verified'] == true) ? Colors.green : Colors.orange,
                      ),
                    ),
                  ],
                ),
                loading: () => const SizedBox(
                  height: 80,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => Text('Could not load organization: $error'),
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
                  Text('Tax Defaults', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: taxState.assessmentYear,
                    items: List.generate(
                      8,
                      (index) {
                        final year = DateTime.now().year - 3 + index;
                        return DropdownMenuItem(value: year, child: Text('$year'));
                      },
                    ),
                    onChanged: (value) {
                      if (value != null) {
                        ref.read(taxRegimeProvider.notifier).setAssessmentYear(value);
                      }
                    },
                    decoration: const InputDecoration(labelText: 'Default Assessment Year'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<RegimeSelection>(
                    initialValue: taxState.regimeSelection,
                    items: const [
                      DropdownMenuItem(value: RegimeSelection.auto, child: Text('Auto')),
                      DropdownMenuItem(value: RegimeSelection.legacy, child: Text('Legacy')),
                      DropdownMenuItem(value: RegimeSelection.nta2025, child: Text('NTA 2025')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        ref.read(taxRegimeProvider.notifier).setRegimeSelection(value);
                      }
                    },
                    decoration: const InputDecoration(labelText: 'Default Regime'),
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
              onChanged: (_) => ref.read(themeModeProvider.notifier).toggleLightDark(),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Notification Preferences', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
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
                      onPressed: _accountActionLoading ? null : _saveNotificationSettings,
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
                  Text('User & Roles', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  teamAsync.when(
                    data: (members) {
                      if (members.isEmpty) {
                        return const Text('No team members found for this organization.');
                      }
                      return Column(
                        children: members.map((member) {
                          final memberId = member['id']?.toString() ?? '';
                          final selectedRole = member['role']?.toString() ?? 'employee';
                          final displayName = member['full_name']?.toString().isNotEmpty == true
                              ? member['full_name'].toString()
                              : (member['email']?.toString() ?? 'Unknown user');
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
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                const SizedBox(width: 8),
                                DropdownButton<String>(
                                  value: selectedRole,
                                  items: const [
                                    DropdownMenuItem(value: 'owner', child: Text('Owner')),
                                    DropdownMenuItem(value: 'admin', child: Text('Admin')),
                                    DropdownMenuItem(value: 'accountant', child: Text('Accountant')),
                                    DropdownMenuItem(value: 'employee', child: Text('Employee')),
                                    DropdownMenuItem(value: 'agent', child: Text('Agent')),
                                  ],
                                  onChanged: (value) {
                                    if (value == null || value == selectedRole || memberId.isEmpty) return;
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
                    error: (error, _) => Text('Could not load team members: $error'),
                  ),
                  const Divider(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _inviteEmailController,
                          decoration: const InputDecoration(labelText: 'Invite by Email'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      DropdownButton<String>(
                        value: _inviteRole,
                        items: const [
                          DropdownMenuItem(value: 'admin', child: Text('Admin')),
                          DropdownMenuItem(value: 'accountant', child: Text('Accountant')),
                          DropdownMenuItem(value: 'employee', child: Text('Employee')),
                          DropdownMenuItem(value: 'agent', child: Text('Agent')),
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
                            leading: const Icon(Icons.mark_email_unread_outlined),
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
                    error: (error, _) => Text('Could not load invitations: $error'),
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
                  Text('Account Conversion Journeys', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  const Text('Individual -> Business keeps existing data. Business -> Agent enters review queue.'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: () => _requestAccountConversion('sme_business'),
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
                      if (rows.isEmpty) return const Text('No conversion requests yet.');
                      return Column(
                        children: rows.take(5).map((row) {
                          final from = row['from_role']?.toString() ?? '';
                          final to = row['to_role']?.toString() ?? '';
                          final status = row['status']?.toString() ?? '';
                          final createdAt = row['created_at']?.toString() ?? '';
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('$from -> $to'),
                            subtitle: Text('Requested ${createdAt.split('T').first}'),
                            trailing: Text(status),
                          );
                        }).toList(),
                      );
                    },
                    loading: () => const SizedBox(
                      height: 40,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) => Text('Could not load conversion requests: $error'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              title: const Text('Security & Sessions'),
              subtitle: const Text('MFA option, password reset, and session controls'),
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
                              setState(() => _mfaEnabled = value);
                              _saveSecurityPreferences();
                            },
                    ),
                  ),
                  OutlinedButton(
                    onPressed: _accountActionLoading ? null : _sendPasswordReset,
                    child: const Text('Reset Password'),
                  ),
                  FilledButton.tonal(
                    onPressed: _accountActionLoading ? null : _signOutCurrentSession,
                    child: const Text('Sign Out'),
                  ),
                  FilledButton.tonal(
                    onPressed: _accountActionLoading ? null : _signOutAllSessions,
                    child: const Text('Sign Out All'),
                  ),
                ],
              ),
            ),
          ),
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
  ConsumerState<OnboardingFlowScreen> createState() => _OnboardingFlowScreenState();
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
        SnackBar(content: Text('Could not create account: $e')),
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
        throw Exception('Please verify email and login to continue profile setup.');
      }
      final existing = Map<String, dynamic>.from(user.userMetadata ?? {});
      existing['onboarding'] = {
        'full_name': _fullNameController.text.trim(),
        'business_name': _businessNameController.text.trim(),
        'role': _role,
      };
      await ref.read(supabaseClientProvider).auth.updateUser(UserAttributes(data: existing));
      if (!mounted) return;
      setState(() => step = 3);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save quick profile: $e')),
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
                DropdownMenuItem(value: 'individual', child: Text('Individual')),
                DropdownMenuItem(value: 'sme_business', child: Text('Business Owner')),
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
              decoration: const InputDecoration(labelText: 'Business Name (Optional)'),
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
              TextField(controller: _tinController, decoration: const InputDecoration(labelText: 'TIN')),
            const SizedBox(height: 6),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Connect NIN'),
              value: _connectNin,
              onChanged: (value) => setState(() => _connectNin = value),
            ),
            if (_connectNin)
              TextField(controller: _ninController, decoration: const InputDecoration(labelText: 'NIN')),
            const SizedBox(height: 6),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Connect BVN'),
              value: _connectBvn,
              onChanged: (value) => setState(() => _connectBvn = value),
            ),
            if (_connectBvn)
              TextField(controller: _bvnController, decoration: const InputDecoration(labelText: 'BVN')),
            const SizedBox(height: 12),
            FilledButton(onPressed: () => setState(() => step = 4), child: const Text('Continue')),
          ],
        ),
      ),
      _OnboardingCard(
        title: 'First-task Wizard',
        subtitle: 'Pick and run your first operational task.',
        child: Column(
          children: [
            const ListTile(leading: Icon(Icons.check_circle_outline), title: Text('Run first tax calculation')),
            const ListTile(leading: Icon(Icons.check_circle_outline), title: Text('Prepare first filing')),
            const ListTile(leading: Icon(Icons.check_circle_outline), title: Text('Upload first compliance document')),
            const SizedBox(height: 10),
            FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Go to Dashboard')),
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
            Text(title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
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
              Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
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

class _ReportTile extends StatelessWidget {
  const _ReportTile({
    required this.title,
    required this.period,
    required this.owner,
  });
  final String title;
  final String period;
  final String owner;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(title),
        subtitle: Text('$period • $owner'),
        trailing: OutlinedButton(onPressed: () {}, child: const Text('Open')),
      ),
    );
  }
}

String _money(double value) => '₦${value.toStringAsFixed(2)}';

Widget _statementRow(String label, String value, {bool bold = false}) {
  final style = TextStyle(
    fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
  );
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Expanded(child: Text(label, style: style)),
        Text(value, style: style),
      ],
    ),
  );
}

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
