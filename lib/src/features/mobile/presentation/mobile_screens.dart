import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sabi_tax/src/features/mobile/presentation/mobile_app_shell.dart';
import 'package:sabi_tax/src/shared/tax_engine/data/tax_law_config_repository.dart';
import 'package:sabi_tax/src/shared/tax_engine/domain/tax_engine_models.dart';
import 'package:sabi_tax/src/shared/tax_engine/engine/tax_calculator_engine.dart';
import 'package:sabi_tax/src/shared/tax_engine/providers/tax_regime_provider.dart';
import 'package:sabi_tax/src/shared/theme/app_theme.dart';
import 'package:sabi_tax/src/shared/theme/theme_mode_provider.dart';
import 'package:sabi_tax/src/shared/widgets/sabitax_branding.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MobileHomeScreen extends StatelessWidget {
  const MobileHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MobileAppShell(
      currentIndex: 0,
      title: 'Home',
      child: RefreshIndicator(
        onRefresh: () async => Future<void>.delayed(const Duration(milliseconds: 500)),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text('Good morning, Adenike 👋', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                      SizedBox(height: 4),
                      Row(
                        children: [
                          SabiTaxIconLogo(size: 16),
                          SizedBox(width: 6),
                          Text('SME Business', style: TextStyle(color: AppTheme.lightTextSecondary)),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none_outlined)),
                const CircleAvatar(radius: 17, child: Text('AA')),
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
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Total Tax Liability (YTD)', style: TextStyle(color: Colors.white70)),
                  SizedBox(height: 8),
                  Text('₦2,485,230', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Colors.white)),
                  SizedBox(height: 4),
                  Text('+8.5% vs last year', style: TextStyle(color: Colors.white70)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text('Upcoming Deadlines', style: TextStyle(fontWeight: FontWeight.w700)),
                    SizedBox(height: 10),
                    _DeadlineRow(icon: Icons.task_alt_outlined, label: 'VAT', date: 'May 07, 2026'),
                    SizedBox(height: 8),
                    _DeadlineRow(icon: Icons.payments_outlined, label: 'PAYE', date: 'May 10, 2026'),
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
                    children: const [
                      _MiniChartCard(title: 'Last 6 months'),
                      _MiniChartCard(title: 'Previous period'),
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

class _MobileFilingsScreenState extends State<MobileFilingsScreen> with SingleTickerProviderStateMixin {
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
            labelColor: AppTheme.lightPrimary,
            tabs: const [Tab(text: 'All'), Tab(text: 'Pending'), Tab(text: 'Submitted')],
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

class MobileInvoicesScreen extends StatelessWidget {
  const MobileInvoicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MobileAppShell(
      currentIndex: 2,
      title: 'Invoices',
      child: Stack(
        children: [
          RefreshIndicator(
            onRefresh: () async => Future<void>.delayed(const Duration(milliseconds: 500)),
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
                ...List.generate(
                  8,
                  (index) => Card(
                    child: ListTile(
                      title: Text('₦${(index + 1) * 120000}'),
                      subtitle: Text('Apr ${index + 2}, 2026'),
                      trailing: Chip(
                        label: Text(index.isEven ? 'Paid' : 'Pending'),
                        backgroundColor: index.isEven ? Colors.green.shade100 : Colors.orange.shade100,
                      ),
                    ),
                  ),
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
                    child: SabiTaxFullLogo(height: 56),
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(child: Text('AA')),
                    title: const Text('Adenike Adebayo'),
                    subtitle: const Text('Tax Agent'),
                    trailing: IconButton(onPressed: () {}, icon: const Icon(Icons.edit_outlined)),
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
              onChanged: (_) => ref.read(themeModeProvider.notifier).toggleLightDark(),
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

  double _parse(String value) => double.tryParse(value.replaceAll(',', '')) ?? 0;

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
        SnackBar(content: Text('Could not compute tax: $e')),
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
                  await ref.read(taxRegimeProvider.notifier).setAssessmentYear(value);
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
    final breakdown = (data['breakdown'] as List?)?.cast<String>() ?? const <String>[];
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
                  Text('₦${taxableIncome.toStringAsFixed(2)}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  Text('Tax Due'),
                  const SizedBox(height: 6),
                  Text('₦${totalTax.toStringAsFixed(2)}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppTheme.lightPrimary)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          ...breakdown.map((line) => ListTile(title: Text(line))).toList(),
          const SizedBox(height: 12),
          SizedBox(height: 50, child: OutlinedButton(onPressed: () {}, child: const Text('Download PDF'))),
          const SizedBox(height: 10),
          SizedBox(height: 50, child: FilledButton(onPressed: () {}, child: const Text('Save Result'))),
        ],
      ),
    );
  }
}

class MobileFilingDetailsScreen extends StatelessWidget {
  const MobileFilingDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Filing Details')),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: const [
              Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Organization: SabiTax Ltd'),
                      Text('Filing type: VAT'),
                      Text('Period: Apr 2026'),
                      Text('TIN: 12345678-0001'),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 12),
              StepperFormMobile(),
            ],
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: SizedBox(
              height: 50,
              child: FilledButton(onPressed: () {}, child: const Text('Download & Continue')),
            ),
          ),
        ],
      ),
    );
  }
}

class MobilePayrollDashboardScreen extends StatelessWidget {
  const MobilePayrollDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Payroll')),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _StatCard(title: 'Employees', value: '184'),
                  _StatCard(title: 'Total payroll', value: '₦42.7M'),
                  _StatCard(title: 'PAYE due', value: '₦5.2M'),
                ],
              ),
              const SizedBox(height: 12),
              const Text('Recent payroll runs', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ...List.generate(
                5,
                (index) => Card(
                  child: ListTile(
                    title: Text('Period 2026-0${index + 1}'),
                    subtitle: const Text('184 employees'),
                    trailing: const Icon(Icons.chevron_right),
                  ),
                ),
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

class MobileRunPayrollScreen extends StatelessWidget {
  const MobileRunPayrollScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Run Payroll')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<String>(
            initialValue: 'Apr 2026',
            items: const [DropdownMenuItem(value: 'Apr 2026', child: Text('Apr 2026'))],
            onChanged: (_) {},
            decoration: const InputDecoration(labelText: 'Period'),
          ),
          const SizedBox(height: 12),
          const Text('Employee list', style: TextStyle(fontWeight: FontWeight.w700)),
          ...List.generate(4, (index) => const CheckboxListTile(value: true, onChanged: null, title: Text('Employee Name'))),
          const SizedBox(height: 8),
          const Text('Salary preview: ₦42,700,000'),
          const SizedBox(height: 16),
          SizedBox(height: 50, child: FilledButton(onPressed: () {}, child: const Text('Run Payroll'))),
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
          const TextField(decoration: InputDecoration(labelText: 'Tax applied')),
          const SizedBox(height: 16),
          SizedBox(height: 50, child: FilledButton(onPressed: () {}, child: const Text('Generate Invoice'))),
        ],
      ),
    );
  }
}

class MobileAiAssistantScreen extends StatelessWidget {
  const MobileAiAssistantScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Assistant')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _bubble('Explain my tax result', false),
                _bubble('Your tax due is based on published PIT bands and reliefs for 2026.', true),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: const [
                    Chip(label: Text('Explain my tax result')),
                    Chip(label: Text('What can I deduct?')),
                    Chip(label: Text('Help me file VAT')),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                const Expanded(
                  child: TextField(
                    decoration: InputDecoration(hintText: 'Ask SabiTax AI'),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(onPressed: () {}, icon: const Icon(Icons.send)),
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
          color: ai ? const Color(0xFFF3F4F6) : AppTheme.lightPrimary.withValues(alpha: 0.12),
        ),
        child: Text(text),
      ),
    );
  }
}

class _FilingsListView extends StatelessWidget {
  const _FilingsListView({this.statusFilter});
  final String? statusFilter;

  @override
  Widget build(BuildContext context) {
    final items = const [
      ('VAT', 'Apr 2026', 'Pending'),
      ('CIT', 'Q1 2026', 'Submitted'),
      ('PAYE', 'Apr 2026', 'Pending'),
    ];
    final filtered = statusFilter == null ? items : items.where((e) => e.$3 == statusFilter).toList();
    return RefreshIndicator(
      onRefresh: () async => Future<void>.delayed(const Duration(milliseconds: 500)),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: filtered.length,
        itemBuilder: (context, index) {
          final item = filtered[index];
          final isPending = item.$3 == 'Pending';
          return Card(
            child: ListTile(
              title: Text(item.$1),
              subtitle: Text(item.$2),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Chip(
                    label: Text(item.$3),
                    backgroundColor: isPending ? Colors.orange.shade100 : Colors.green.shade100,
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              onTap: () => context.push('/m/filings/details'),
            ),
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
              color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(item.$2, size: 20, color: AppTheme.lightPrimary),
                const SizedBox(height: 6),
                Text(item.$1, maxLines: 2, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MiniChartCard extends StatelessWidget {
  const _MiniChartCard({required this.title});
  final String title;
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
                  spots: const [
                    FlSpot(0, 10),
                    FlSpot(1, 13),
                    FlSpot(2, 12),
                    FlSpot(3, 16),
                    FlSpot(4, 15),
                    FlSpot(5, 18),
                  ],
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
  const _DeadlineRow({required this.icon, required this.label, required this.date});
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
              Text(title, style: const TextStyle(fontSize: 12, color: AppTheme.lightTextSecondary)),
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
        Step(title: Text('Info'), content: Text('Provide organization details')),
        Step(title: Text('Review'), content: Text('Review filing output')),
        Step(title: Text('Download'), content: Text('Download generated file')),
        Step(title: Text('Submit'), content: Text('Upload to portal and submit')),
      ],
    );
  }
}
