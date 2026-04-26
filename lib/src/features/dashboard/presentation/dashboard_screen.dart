import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:sabi_tax/src/features/dashboard/presentation/sabitax_shell.dart';
import 'package:sabi_tax/src/shared/theme/app_theme.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SabiTaxShell(
      pageTitle: 'Dashboard',
      activeMenuKey: 'dashboard',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth > 900;
          return ListView(
            children: [
              if (!isDesktop) ...[
                Text(
                  'Good morning, Adenike',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
              ],
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: const [
                  DashboardCard(
                    title: 'Total Tax Liability (YTD)',
                    value: '₦2,485,230.00',
                    delta: '+8.5% vs last year',
                  ),
                  DashboardCard(
                    title: 'Outstanding Filings',
                    value: '7',
                    delta: '3 due this week',
                  ),
                  DashboardCard(
                    title: 'Upcoming Deadlines',
                    value: '4',
                    delta: 'Next: VAT in 3 days',
                  ),
                  DashboardCard(
                    title: 'Compliance Score',
                    value: '89%',
                    delta: 'Above benchmark',
                    withRing: true,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (isDesktop)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Expanded(flex: 2, child: ChartWidget()),
                    const SizedBox(width: 12),
                    const Expanded(child: ActivityList()),
                  ],
                )
              else ...[
                const ChartWidget(),
                const SizedBox(height: 12),
                const ActivityList(),
              ],
              const SizedBox(height: 12),
              if (isDesktop)
                const Row(
                  children: [
                    Expanded(child: _SubscriptionCard()),
                    SizedBox(width: 12),
                    Expanded(child: _StorageIntegrationCard()),
                  ],
                )
              else ...[
                const _SubscriptionCard(),
                const SizedBox(height: 12),
                const _StorageIntegrationCard(),
              ],
              const SizedBox(height: 12),
              const _QuickActionsGrid(),
            ],
          );
        },
      ),
    );
  }
}

class DashboardCard extends StatelessWidget {
  const DashboardCard({
    required this.title,
    required this.value,
    required this.delta,
    this.withRing = false,
  });
  final String title;
  final String value;
  final String delta;
  final bool withRing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 250,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: AppTheme.lightTextSecondary)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      value,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (withRing)
                    SizedBox(
                      width: 36,
                      height: 36,
                      child: CircularProgressIndicator(
                        value: 0.89,
                        strokeWidth: 4,
                        color: AppTheme.lightPrimary,
                        backgroundColor: const Color(0xFFE5E7EB),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(delta, style: const TextStyle(color: AppTheme.lightTextSecondary)),
            ],
          ),
        ),
      ),
    );
  }
}

class ChartWidget extends StatelessWidget {
  const ChartWidget({super.key});
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tax Liability Trend', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            const Text('Current year vs previous year', style: TextStyle(color: AppTheme.lightTextSecondary)),
            const SizedBox(height: 16),
            SizedBox(
              height: 230,
              child: LineChart(
                LineChartData(
                  gridData: const FlGridData(show: true, drawVerticalLine: false),
                  borderData: FlBorderData(show: false),
                  titlesData: const FlTitlesData(
                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: const [
                        FlSpot(0, 20),
                        FlSpot(1, 26),
                        FlSpot(2, 24),
                        FlSpot(3, 30),
                        FlSpot(4, 35),
                        FlSpot(5, 38),
                        FlSpot(6, 41),
                      ],
                      color: AppTheme.lightPrimary,
                      barWidth: 3,
                      dotData: const FlDotData(show: false),
                    ),
                    LineChartBarData(
                      spots: const [
                        FlSpot(0, 16),
                        FlSpot(1, 19),
                        FlSpot(2, 20),
                        FlSpot(3, 24),
                        FlSpot(4, 27),
                        FlSpot(5, 30),
                        FlSpot(6, 34),
                      ],
                      color: const Color(0xFFA7B09F),
                      barWidth: 3,
                      dotData: const FlDotData(show: false),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ActivityList extends StatelessWidget {
  const ActivityList({super.key});
  @override
  Widget build(BuildContext context) {
    final activities = const [
      ('Payroll run completed', '10 mins ago', Icons.payments_outlined),
      ('VAT return prepared', '45 mins ago', Icons.task_alt_outlined),
      ('Invoice generated', '1 hour ago', Icons.receipt_long_outlined),
      ('Payment received', '3 hours ago', Icons.wallet_outlined),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Recent Activities', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            ...activities.map((item) {
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(item.$3, color: AppTheme.lightPrimary),
                title: Text(item.$1),
                subtitle: Text(item.$2),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _SubscriptionCard extends StatelessWidget {
  const _SubscriptionCard();
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Subscription', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            const Text('Plan: SME Business'),
            const Text('Status: Active', style: TextStyle(color: AppTheme.lightPrimary)),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: () {}, child: const Text('View Plan Details')),
          ],
        ),
      ),
    );
  }
}

class _StorageIntegrationCard extends StatelessWidget {
  const _StorageIntegrationCard();
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Storage & Integrations', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            const Text('Storage Usage'),
            const SizedBox(height: 6),
            const LinearProgressIndicator(value: 0.58, minHeight: 8),
            const SizedBox(height: 10),
            const Row(
              children: [
                Icon(Icons.check_circle_outline, color: AppTheme.lightPrimary, size: 18),
                SizedBox(width: 6),
                Text('Paystack Connected'),
                Spacer(),
                Text('Connected'),
              ],
            ),
            const SizedBox(height: 4),
            const Row(
              children: [
                Icon(Icons.error_outline, color: Colors.orange, size: 18),
                SizedBox(width: 6),
                Text('NIBSS Open Banking'),
                Spacer(),
                Text('Not connected'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionsGrid extends StatelessWidget {
  const _QuickActionsGrid();
  @override
  Widget build(BuildContext context) {
    final actions = const [
      ('PIT Calculator', Icons.calculate_outlined),
      ('Run Payroll', Icons.payments_outlined),
      ('Create Invoice', Icons.receipt_long_outlined),
      ('Import Transactions', Icons.upload_file_outlined),
      ('Prepare Filing', Icons.task_alt_outlined),
      ('Upload Document', Icons.folder_open_outlined),
      ('Request Payment', Icons.wallet_outlined),
      ('AI Assistant', Icons.auto_awesome_outlined),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Quick Actions', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: actions
                  .map(
                    (item) => OutlinedButton.icon(
                      onPressed: () {},
                      icon: Icon(item.$2, size: 18),
                      label: Text(item.$1),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}
