import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sabi_tax/src/features/ai/application/ai_assistant_providers.dart';
import 'package:sabi_tax/src/features/auth/application/auth_providers.dart';
import 'package:sabi_tax/src/features/mobile/presentation/mobile_app_shell.dart';
import 'package:sabi_tax/src/features/financials/application/financial_providers.dart';
import 'package:sabi_tax/src/features/payroll/application/payroll_providers.dart';
import 'package:sabi_tax/src/shared/tax_engine/data/tax_law_config_repository.dart';
import 'package:sabi_tax/src/shared/tax_engine/domain/tax_engine_models.dart';
import 'package:sabi_tax/src/shared/tax_engine/engine/tax_calculator_engine.dart';
import 'package:sabi_tax/src/shared/tax_engine/providers/tax_regime_provider.dart';
import 'package:sabi_tax/src/shared/theme/app_theme.dart';
import 'package:sabi_tax/src/shared/theme/theme_mode_provider.dart';
import 'package:sabi_tax/src/shared/widgets/sabitax_branding.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MobileHomeScreen extends ConsumerWidget {
  const MobileHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentProfileProvider);
    final orgAsync = ref.watch(currentOrganizationProvider);
    final user = ref.watch(currentUserProvider);
    final fullName = profileAsync.valueOrNull?['full_name']?.toString().trim();
    final role = profileAsync.valueOrNull?['role']?.toString().trim();
    final orgName = orgAsync.valueOrNull?['name']?.toString().trim();
    final firstName = ((fullName != null && fullName.isNotEmpty)
            ? fullName.split(' ').first
            : user?.email?.split('@').first) ??
        'there';
    final roleLabel = (role != null && role.isNotEmpty)
        ? role
        : ((orgName != null && orgName.isNotEmpty) ? orgName : 'Member');
    final initials = (fullName != null && fullName.isNotEmpty)
        ? fullName
            .split(' ')
            .where((e) => e.trim().isNotEmpty)
            .take(2)
            .map((e) => e.trim()[0].toUpperCase())
            .join()
        : firstName.substring(0, 1).toUpperCase();
    final liabilitiesAsync = ref.watch(taxLiabilitiesProvider);
    final payrollSummaryAsync = ref.watch(payrollSummaryProvider);
    final liabilities =
        liabilitiesAsync.valueOrNull ?? const <TaxLiabilityRecord>[];
    final ytdLiability =
        liabilities.fold<double>(0, (sum, row) => sum + row.amountDue);
    final upcoming = [...liabilities]
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    final upcomingDeadlines = upcoming.take(2).toList();
    final payrollSummary = payrollSummaryAsync.valueOrNull;
    final salaryPreview = payrollSummary?.totalPayroll ?? 0;
    final paidLiability = liabilities
        .where((row) => row.status.toLowerCase() == 'paid')
        .fold<double>(0, (sum, row) => sum + row.amountDue);
    final unpaidLiability = ytdLiability - paidLiability;
    final paidRatio = ytdLiability <= 0
        ? 0
        : ((paidLiability / ytdLiability) * 100).clamp(0, 100);
    List<FlSpot> _liabilitySpots(List<TaxLiabilityRecord> rows) {
      if (rows.isEmpty) return const [FlSpot(0, 0)];
      final sorted = [...rows]..sort((a, b) => a.dueDate.compareTo(b.dueDate));
      final recent = sorted.take(6).toList();
      return List<FlSpot>.generate(
        recent.length,
        (i) => FlSpot(i.toDouble(), recent[i].amountDue),
      );
    }

    final liabilitySpots = _liabilitySpots(liabilities);
    final periodSpots = liabilitySpots.isEmpty
        ? const [FlSpot(0, 0)]
        : liabilitySpots
            .asMap()
            .entries
            .map((e) => FlSpot(e.key.toDouble(), e.value.y * 0.9))
            .toList();
    return MobileAppShell(
      currentIndex: 0,
      title: 'Home',
      child: RefreshIndicator(
        onRefresh: () async =>
            Future<void>.delayed(const Duration(milliseconds: 500)),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Good morning, $firstName 👋',
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const SabiTaxIconLogo(
                              size: SabiTaxBrandSizes.iconCompact),
                          const SizedBox(width: 6),
                          Text(roleLabel,
                              style: const TextStyle(
                                  color: AppTheme.lightTextSecondary)),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                    onPressed: () {},
                    icon: const Icon(Icons.notifications_none_outlined)),
                CircleAvatar(radius: 17, child: Text(initials)),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                  colors: [Color(0xFF008753), Color(0xFF00AA6A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Total Tax Liability (YTD)',
                      style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 8),
                  Text(
                    '₦${ytdLiability.toStringAsFixed(2)}',
                    style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Paid ${paidRatio.toStringAsFixed(1)}% • Unpaid ₦${unpaidLiability.toStringAsFixed(2)}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Upcoming Deadlines',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    if (upcomingDeadlines.isEmpty)
                      const Text('No upcoming filing deadlines yet.')
                    else ...[
                      for (var i = 0; i < upcomingDeadlines.length; i++) ...[
                        _DeadlineRow(
                          icon: Icons.task_alt_outlined,
                          label: upcomingDeadlines[i].taxType.toUpperCase(),
                          date: upcomingDeadlines[i].dueDate,
                        ),
                        if (i < upcomingDeadlines.length - 1)
                          const SizedBox(height: 8),
                      ]
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            const _QuickActionsGrid(),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  height: 170,
                  child: PageView(
                    children: [
                      _MiniChartCard(
                        title:
                            'Payroll preview: ₦${salaryPreview.toStringAsFixed(2)}',
                        spots: liabilitySpots,
                      ),
                      _MiniChartCard(
                        title:
                            'Next remittance: ${payrollSummary?.nextRemittanceDate ?? 'N/A'}',
                        spots: periodSpots,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MobileFilingsScreen extends StatefulWidget {
  const MobileFilingsScreen({super.key});

  @override
  State<MobileFilingsScreen> createState() => _MobileFilingsScreenState();
}

class _MobileFilingsScreenState extends State<MobileFilingsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _controller = TabController(length: 3, vsync: this);

  @override
  Widget build(BuildContext context) {
    return MobileAppShell(
      currentIndex: 1,
      title: 'Filings',
      child: Column(
        children: [
          TabBar(
            controller: _controller,
            labelColor: Theme.of(context).colorScheme.onSurface,
            unselectedLabelColor:
                Theme.of(context).colorScheme.onSurfaceVariant,
            indicatorColor: Theme.of(context).colorScheme.primary,
            tabs: const [
              Tab(text: 'All'),
              Tab(text: 'Pending'),
              Tab(text: 'Submitted')
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _controller,
              children: const [
                _FilingsListView(),
                _FilingsListView(statusFilter: 'Pending'),
                _FilingsListView(statusFilter: 'Submitted'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class MobileInvoicesScreen extends ConsumerWidget {
  const MobileInvoicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoicesAsync = ref.watch(invoicesProvider);
    return MobileAppShell(
      currentIndex: 2,
      title: 'Invoices',
      child: Stack(
        children: [
          RefreshIndicator(
            onRefresh: () async =>
                Future<void>.delayed(const Duration(milliseconds: 500)),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const TextField(
                  decoration: InputDecoration(
                    hintText: 'Search invoices',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 12),
                ...invoicesAsync.when(
                  loading: () => List.generate(
                    3,
                    (index) => const Card(
                      child: ListTile(
                        title: Text('Loading invoice...'),
                        subtitle: Text('Please wait'),
                      ),
                    ),
                  ),
                  error: (_, __) => [
                    const Card(
                      child: ListTile(
                        title: Text('Could not load invoices'),
                        subtitle: Text('Pull to refresh or try again later.'),
                      ),
                    ),
                  ],
                  data: (invoices) {
                    if (invoices.isEmpty) {
                      return [
                        const Card(
                          child: ListTile(
                            title: Text('No invoices yet'),
                            subtitle: Text(
                                'Tap "Create Invoice" to add your first invoice.'),
                          ),
                        ),
                      ];
                    }
                    return invoices.take(30).map((invoice) {
                      final paid = invoice.status.toLowerCase() == 'paid';
                      return Card(
                        child: ListTile(
                          title: Text(
                              '₦${invoice.totalAmount.toStringAsFixed(2)}'),
                          subtitle: Text(invoice.issueDate),
                          trailing: Chip(
                            label: Text(invoice.status),
                            backgroundColor: paid
                                ? Colors.green.shade100
                                : Colors.orange.shade100,
                          ),
                        ),
                      );
                    }).toList();
                  },
                ),
                const SizedBox(height: 80),
              ],
            ),
          ),
          Positioned(
            right: 16,
            bottom: 20,
            child: FloatingActionButton.extended(
              onPressed: () => context.push('/m/invoices/create'),
              label: const Text('Create Invoice'),
              icon: const Icon(Icons.add),
            ),
          ),
        ],
      ),
    );
  }
}

class MobileMenuScreen extends ConsumerWidget {
  const MobileMenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentProfileProvider);
    final user = ref.watch(currentUserProvider);
    final fullName = profileAsync.valueOrNull?['full_name']?.toString().trim();
    final role = profileAsync.valueOrNull?['role']?.toString().trim();
    final displayName = (fullName != null && fullName.isNotEmpty)
        ? fullName
        : (user?.email?.split('@').first ?? 'User');
    final roleLabel = (role != null && role.isNotEmpty) ? role : 'Member';
    final initials = displayName
        .split(' ')
        .where((e) => e.trim().isNotEmpty)
        .take(2)
        .map((e) => e.trim()[0].toUpperCase())
        .join();
    final entries = const [
      ('Dashboard', '/m/home'),
      ('Tax Calculator', '/m/tax-calculator'),
      ('Payroll', '/m/payroll'),
      ('Filings', '/m/filings'),
      ('Documents', '/app/documents'),
      ('Compliance', '/app/compliance'),
      ('Reports', '/app/reports'),
      ('Settings', '/app/settings'),
    ];
    return MobileAppShell(
      currentIndex: 3,
      title: 'Menu',
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: SabiTaxFullLogo(
                        height: SabiTaxBrandSizes.fullMobileMenu),
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                        child: Text(initials.isEmpty ? 'U' : initials)),
                    title: Text(displayName),
                    subtitle: Text(roleLabel),
                    trailing: IconButton(
                        onPressed: () {},
                        icon: const Icon(Icons.edit_outlined)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          ...entries.map((entry) => Card(
                child: ListTile(
                  title: Text(entry.$1),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go(entry.$2),
                ),
              )),
          const SizedBox(height: 8),
          Card(
            child: SwitchListTile(
              title: const Text('Dark mode'),
              value: ref.watch(themeModeProvider) == ThemeMode.dark,
              onChanged: (_) =>
                  ref.read(themeModeProvider.notifier).toggleLightDark(),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.tonal(onPressed: () {}, child: const Text('Logout')),
        ],
      ),
    );
  }
}

class MobileTaxCalculatorScreen extends ConsumerStatefulWidget {
  const MobileTaxCalculatorScreen({super.key});

  @override
  ConsumerState<MobileTaxCalculatorScreen> createState() =>
      _MobileTaxCalculatorScreenState();
}

class _MobileTaxCalculatorScreenState
    extends ConsumerState<MobileTaxCalculatorScreen> {
  final _amountAController = TextEditingController();
  final _amountBController = TextEditingController();
  String _mode = 'pit';

  @override
  void dispose() {
    _amountAController.dispose();
    _amountBController.dispose();
    super.dispose();
  }

  double _parse(String value) =>
      double.tryParse(value.replaceAll(',', '')) ?? 0;

  Future<void> _calculate() async {
    try {
      final configs = await ref.read(publishedTaxLawConfigsProvider.future);
      final regime = ref.read(taxRegimeProvider);
      final engine = ref.read(taxCalculatorEngineProvider);
      TaxComputationResult result;
      switch (_mode) {
        case 'cit':
          result = engine.computeCit(
            input: CitComputationInput(
              assessmentYear: regime.assessmentYear,
              turnover: _parse(_amountAController.text),
              assessableProfit: _parse(_amountBController.text),
            ),
            selection: regime.regimeSelection,
            configs: configs,
          );
          break;
        case 'vat':
          result = engine.computeVat(
            input: VatComputationInput(
              assessmentYear: regime.assessmentYear,
              taxableSupplies: _parse(_amountAController.text),
              inputVat: _parse(_amountBController.text),
            ),
            selection: regime.regimeSelection,
            configs: configs,
          );
          break;
        default:
          result = engine.computePit(
            input: PitComputationInput(
              assessmentYear: regime.assessmentYear,
              annualGrossIncome: _parse(_amountAController.text),
              annualRentPaid: _parse(_amountBController.text),
            ),
            selection: regime.regimeSelection,
            configs: configs,
          );
      }
      if (!mounted) return;
      context.push('/m/tax-calculator/result', extra: {
        'mode': _mode.toUpperCase(),
        'taxable_income': result.taxableIncome,
        'total_tax': result.totalTax,
        'breakdown': result.brackets
            .map((b) => '${b.label}: ${b.taxAmount.toStringAsFixed(2)}')
            .toList(),
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Could not calculate tax right now. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tax Calculator')),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: [
              DropdownButtonFormField<int>(
                initialValue: ref.watch(taxRegimeProvider).assessmentYear,
                items: const [
                  DropdownMenuItem(value: 2024, child: Text('2024')),
                  DropdownMenuItem(value: 2025, child: Text('2025')),
                  DropdownMenuItem(value: 2026, child: Text('2026')),
                ],
                onChanged: (value) async {
                  if (value == null) return;
                  await ref
                      .read(taxRegimeProvider.notifier)
                      .setAssessmentYear(value);
                },
                decoration: const InputDecoration(labelText: 'Tax Year'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _mode,
                decoration: const InputDecoration(labelText: 'Tax Flow'),
                items: const [
                  DropdownMenuItem(value: 'pit', child: Text('PIT')),
                  DropdownMenuItem(value: 'cit', child: Text('CIT')),
                  DropdownMenuItem(value: 'vat', child: Text('VAT')),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _mode = value);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _amountAController,
                decoration: InputDecoration(
                  labelText: _mode == 'cit'
                      ? 'Turnover'
                      : _mode == 'vat'
                          ? 'Taxable Supplies'
                          : 'Gross Income',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _amountBController,
                decoration: InputDecoration(
                  labelText: _mode == 'cit'
                      ? 'Assessable Profit'
                      : _mode == 'vat'
                          ? 'Input VAT'
                          : 'Annual Rent Paid',
                ),
              ),
            ],
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: SizedBox(
              height: 50,
              child: FilledButton(
                onPressed: _calculate,
                child: const Text('Calculate Tax'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MobileTaxResultScreen extends StatelessWidget {
  const MobileTaxResultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = (GoRouterState.of(context).extra as Map?) ?? const {};
    final mode = data['mode']?.toString() ?? 'RESULT';
    final taxableIncome = (data['taxable_income'] as num?)?.toDouble() ?? 0;
    final totalTax = (data['total_tax'] as num?)?.toDouble() ?? 0;
    final breakdown =
        (data['breakdown'] as List?)?.cast<String>() ?? const <String>[];
    return Scaffold(
      appBar: AppBar(title: Text('$mode Result')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Taxable Income'),
                  const SizedBox(height: 6),
                  Text('₦${taxableIncome.toStringAsFixed(2)}',
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  Text('Tax Due'),
                  const SizedBox(height: 6),
                  Text('₦${totalTax.toStringAsFixed(2)}',
                      style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.lightPrimary)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          ...breakdown.map((line) => ListTile(title: Text(line))).toList(),
          const SizedBox(height: 12),
          SizedBox(
              height: 50,
              child: OutlinedButton(
                  onPressed: () {}, child: const Text('Download PDF'))),
          const SizedBox(height: 10),
          SizedBox(
              height: 50,
              child: FilledButton(
                  onPressed: () {}, child: const Text('Save Result'))),
        ],
      ),
    );
  }
}

class MobileFilingDetailsScreen extends ConsumerWidget {
  const MobileFilingDetailsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final org = ref.watch(currentOrganizationProvider).valueOrNull;
    final liabilities = ref.watch(taxLiabilitiesProvider).valueOrNull ??
        const <TaxLiabilityRecord>[];
    final active = liabilities.isEmpty ? null : liabilities.first;
    final orgName = org?['name']?.toString() ?? 'Organization';
    final tin = org?['tin']?.toString() ?? '-';
    final filingType = active?.taxType.toUpperCase() ?? 'FILING';
    final period = active?.period ?? '-';
    return Scaffold(
      appBar: AppBar(title: const Text('Filing Details')),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Organization: $orgName'),
                      Text('Filing type: $filingType'),
                      Text('Period: $period'),
                      Text('TIN: $tin'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const StepperFormMobile(),
            ],
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: SizedBox(
              height: 50,
              child: FilledButton(
                  onPressed: () {}, child: const Text('Download & Continue')),
            ),
          ),
        ],
      ),
    );
  }
}

class MobilePayrollDashboardScreen extends ConsumerWidget {
  const MobilePayrollDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final payrollSummaryAsync = ref.watch(payrollSummaryProvider);
    final payrollRunsAsync = ref.watch(payrollRunsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Payroll')),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _StatCard(
                    title: 'Employees',
                    value: payrollSummaryAsync.when(
                      data: (v) => '${v.totalEmployees}',
                      loading: () => '...',
                      error: (_, __) => '-',
                    ),
                  ),
                  _StatCard(
                    title: 'Total payroll',
                    value: payrollSummaryAsync.when(
                      data: (v) => '₦${v.totalPayroll.toStringAsFixed(2)}',
                      loading: () => '...',
                      error: (_, __) => '-',
                    ),
                  ),
                  _StatCard(
                    title: 'PAYE due',
                    value: payrollSummaryAsync.when(
                      data: (v) => '₦${v.payeDue.toStringAsFixed(2)}',
                      loading: () => '...',
                      error: (_, __) => '-',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text('Recent payroll runs',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ...payrollRunsAsync.when(
                loading: () => List.generate(
                  2,
                  (_) => const Card(
                    child: ListTile(
                      title: Text('Loading run...'),
                      subtitle: Text('Please wait'),
                    ),
                  ),
                ),
                error: (_, __) => [
                  const Card(
                    child: ListTile(
                      title: Text('Could not load payroll runs'),
                      subtitle: Text('Try again shortly.'),
                    ),
                  ),
                ],
                data: (runs) {
                  if (runs.isEmpty) {
                    return [
                      const Card(
                        child: ListTile(
                          title: Text('No payroll run yet'),
                          subtitle:
                              Text('Tap "Run Payroll" to process this month.'),
                        ),
                      ),
                    ];
                  }
                  return runs.take(8).map((run) {
                    return Card(
                      child: ListTile(
                        title: Text('${run.periodStart} to ${run.periodEnd}'),
                        subtitle:
                            Text('Net pay: ₦${run.netPay.toStringAsFixed(2)}'),
                        trailing: const Icon(Icons.chevron_right),
                      ),
                    );
                  }).toList();
                },
              ),
              const SizedBox(height: 80),
            ],
          ),
          Positioned(
            right: 16,
            bottom: 18,
            child: FloatingActionButton.extended(
              onPressed: () => context.push('/m/payroll/run'),
              label: const Text('Run Payroll'),
              icon: const Icon(Icons.play_arrow_outlined),
            ),
          ),
        ],
      ),
    );
  }
}

class MobileRunPayrollScreen extends ConsumerWidget {
  const MobileRunPayrollScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final employeesAsync = ref.watch(employeesProvider);
    final payrollSummaryAsync = ref.watch(payrollSummaryProvider);
    final employees = employeesAsync.valueOrNull ?? const <EmployeeRecord>[];
    final salaryPreview = payrollSummaryAsync.valueOrNull?.totalPayroll ?? 0;
    final periodHint =
        payrollSummaryAsync.valueOrNull?.nextRemittanceDate ?? 'Current period';
    return Scaffold(
      appBar: AppBar(title: const Text('Run Payroll')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<String>(
            initialValue: periodHint,
            items: [
              DropdownMenuItem(value: periodHint, child: Text(periodHint))
            ],
            onChanged: (_) {},
            decoration: const InputDecoration(labelText: 'Period'),
          ),
          const SizedBox(height: 12),
          const Text('Employee list',
              style: TextStyle(fontWeight: FontWeight.w700)),
          if (employees.isEmpty)
            const ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('No active employees found.'),
            )
          else
            ...employees
                .where((employee) => employee.status == 'active')
                .take(12)
                .map((employee) => CheckboxListTile(
                      value: true,
                      onChanged: null,
                      title: Text(employee.fullName),
                      subtitle:
                          Text('₦${employee.salaryMonthly.toStringAsFixed(2)}'),
                    )),
          const SizedBox(height: 8),
          Text('Salary preview: ₦${salaryPreview.toStringAsFixed(2)}'),
          const SizedBox(height: 16),
          SizedBox(
              height: 50,
              child: FilledButton(
                  onPressed: () {}, child: const Text('Run Payroll'))),
        ],
      ),
    );
  }
}

class MobileCreateInvoiceScreen extends StatelessWidget {
  const MobileCreateInvoiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Invoice')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const TextField(decoration: InputDecoration(labelText: 'Customer')),
          const SizedBox(height: 12),
          const TextField(decoration: InputDecoration(labelText: 'Items')),
          const SizedBox(height: 12),
          const TextField(decoration: InputDecoration(labelText: 'Amount')),
          const SizedBox(height: 12),
          const TextField(
              decoration: InputDecoration(labelText: 'Tax applied')),
          const SizedBox(height: 16),
          SizedBox(
              height: 50,
              child: FilledButton(
                  onPressed: () {}, child: const Text('Generate Invoice'))),
        ],
      ),
    );
  }
}

class MobileAiAssistantScreen extends ConsumerStatefulWidget {
  const MobileAiAssistantScreen({super.key});

  @override
  ConsumerState<MobileAiAssistantScreen> createState() =>
      _MobileAiAssistantScreenState();
}

class _MobileAiAssistantScreenState
    extends ConsumerState<MobileAiAssistantScreen> {
  final _messageController = TextEditingController();
  String? _activeConversationId;
  bool _sending = false;

  @override
  void dispose() {
    _messageController.dispose();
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
          title: 'Mobile AI chat',
        );
    if (!mounted) return;
    setState(() => _activeConversationId = id);
    ref.read(aiRefreshProvider.notifier).state++;
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _messageController.text).trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    try {
      await _ensureConversation();
      final orgId = await ref.read(currentOrgIdProvider.future);
      final user = ref.read(currentUserProvider);
      final conversationId = _activeConversationId;
      if (orgId == null || user == null || conversationId == null) return;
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
        const SnackBar(content: Text('Could not send AI message.')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _escalate() async {
    final orgId = await ref.read(currentOrgIdProvider.future);
    final conversationId = _activeConversationId;
    if (orgId == null || conversationId == null) return;
    final messages =
        await ref.read(aiMessagesByConversationProvider(conversationId).future);
    String summary = 'AI escalation requested from mobile assistant.';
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
      const SnackBar(content: Text('Escalated to human expert queue.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final conversations = ref.watch(aiConversationsProvider).valueOrNull ??
        const <AiConversationRecord>[];
    final activeId = _activeConversationId ??
        (conversations.isEmpty ? null : conversations.first.id);
    final messagesAsync =
        ref.watch(aiMessagesByConversationProvider(activeId ?? ''));
    return Scaffold(
      appBar: AppBar(title: const Text('AI Assistant')),
      body: Column(
        children: [
          Expanded(
            child: messagesAsync.when(
              data: (messages) => ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ...messages
                      .map((m) => _bubble(m.content, m.role == 'assistant')),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                          label: const Text('Explain my tax result'),
                          onPressed: () => _send('Explain my tax result')),
                      ActionChip(
                          label: const Text('What can I deduct?'),
                          onPressed: () =>
                              _send('What can I deduct this period?')),
                      ActionChip(
                          label: const Text('Help me file VAT'),
                          onPressed: () =>
                              _send('Help me file VAT this month.')),
                      ActionChip(
                          label: const Text('Escalate to expert'),
                          onPressed: activeId == null ? null : _escalate),
                    ],
                  ),
                ],
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) =>
                  const Center(child: Text('Could not load AI chat.')),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(hintText: 'Ask SabiTax AI'),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                    onPressed: _sending ? null : _send,
                    icon: _sending
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bubble(String text, bool ai) {
    return Align(
      alignment: ai ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: ai
              ? const Color(0xFFF3F4F6)
              : AppTheme.lightPrimary.withValues(alpha: 0.12),
        ),
        child: Text(text),
      ),
    );
  }
}

class _FilingsListView extends ConsumerWidget {
  const _FilingsListView({this.statusFilter});
  final String? statusFilter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filingsAsync = ref.watch(taxLiabilitiesProvider);
    return RefreshIndicator(
      onRefresh: () async =>
          Future<void>.delayed(const Duration(milliseconds: 500)),
      child: filingsAsync.when(
        loading: () => ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            Card(child: ListTile(title: Text('Loading filings...'))),
          ],
        ),
        error: (_, __) => ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            Card(
              child: ListTile(
                title: Text('Could not load filings'),
                subtitle: Text('Pull to refresh or try again later.'),
              ),
            ),
          ],
        ),
        data: (rows) {
          final filtered = statusFilter == null
              ? rows
              : rows
                  .where((row) =>
                      row.status.toLowerCase() == statusFilter!.toLowerCase())
                  .toList();
          if (filtered.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: const [
                Card(
                  child: ListTile(
                    title: Text('No filing in this tab'),
                    subtitle: Text('You are all clear here.'),
                  ),
                ),
              ],
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              final item = filtered[index];
              final isPending = item.status.toLowerCase() != 'paid' &&
                  item.status.toLowerCase() != 'submitted';
              return Card(
                child: ListTile(
                  title: Text(item.taxType),
                  subtitle: Text('${item.period} • Due ${item.dueDate}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Chip(
                        label: Text(item.status),
                        backgroundColor: isPending
                            ? Colors.orange.shade100
                            : Colors.green.shade100,
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                  onTap: () => context.push('/m/filings/details'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _QuickActionsGrid extends StatelessWidget {
  const _QuickActionsGrid();
  @override
  Widget build(BuildContext context) {
    final entries = const [
      ('PIT Calculator', Icons.calculate_outlined, '/m/tax-calculator'),
      ('Run Payroll', Icons.payments_outlined, '/m/payroll'),
      ('Create Invoice', Icons.receipt_long_outlined, '/m/invoices/create'),
      ('Prepare Filing', Icons.task_alt_outlined, '/m/filings'),
      ('Upload Document', Icons.upload_file_outlined, '/app/documents'),
      ('Import Data', Icons.import_export_outlined, '/app/financials'),
      ('Payments', Icons.wallet_outlined, '/app/payments'),
      ('AI Assistant', Icons.auto_awesome_outlined, '/m/ai'),
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: entries.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        childAspectRatio: 1,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemBuilder: (context, index) {
        final item = entries[index];
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => context.push(item.$3),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: Theme.of(context)
                  .colorScheme
                  .surfaceContainerHighest
                  .withValues(alpha: 0.5),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(item.$2, size: 20, color: AppTheme.lightPrimary),
                const SizedBox(height: 6),
                Text(item.$1,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MiniChartCard extends StatelessWidget {
  const _MiniChartCard({required this.title, required this.spots});
  final String title;
  final List<FlSpot> spots;
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Expanded(
          child: LineChart(
            LineChartData(
              borderData: FlBorderData(show: false),
              gridData: const FlGridData(show: false),
              titlesData: const FlTitlesData(show: false),
              lineBarsData: [
                LineChartBarData(
                  color: AppTheme.lightPrimary,
                  barWidth: 2.5,
                  isCurved: true,
                  dotData: const FlDotData(show: false),
                  spots: spots,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DeadlineRow extends StatelessWidget {
  const _DeadlineRow(
      {required this.icon, required this.label, required this.date});
  final IconData icon;
  final String label;
  final String date;
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppTheme.lightPrimary),
        const SizedBox(width: 8),
        Text(label),
        const Spacer(),
        Text(date, style: const TextStyle(color: AppTheme.lightTextSecondary)),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.title, required this.value});
  final String title;
  final String value;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 110,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 12, color: AppTheme.lightTextSecondary)),
              const SizedBox(height: 6),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}

class StepperFormMobile extends StatelessWidget {
  const StepperFormMobile({super.key});

  @override
  Widget build(BuildContext context) {
    return Stepper(
      currentStep: 1,
      controlsBuilder: (_, __) => const SizedBox.shrink(),
      steps: const [
        Step(
            title: Text('Info'), content: Text('Provide organization details')),
        Step(title: Text('Review'), content: Text('Review filing output')),
        Step(title: Text('Download'), content: Text('Download generated file')),
        Step(
            title: Text('Submit'),
            content: Text('Upload to portal and submit')),
      ],
    );
  }
}
