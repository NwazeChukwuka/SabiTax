import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sabi_tax/src/features/compliance/application/compliance_providers.dart';
import 'package:sabi_tax/src/features/dashboard/presentation/sabitax_shell.dart';
import 'package:sabi_tax/src/features/financials/application/financial_providers.dart';
import 'package:sabi_tax/src/features/payroll/application/payroll_providers.dart';
import 'package:sabi_tax/src/shared/theme/app_theme.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final financialSummary = ref.watch(financialSummaryProvider);
    final liabilities = ref.watch(taxLiabilitiesProvider);
    final transactions = ref.watch(transactionsProvider);
    final payrollSummary = ref.watch(payrollSummaryProvider);
    final complianceSummary = ref.watch(complianceSummaryProvider);

    return SabiTaxShell(
      pageTitle: 'Dashboard',
      activeMenuKey: 'dashboard',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth > 900;
          final snapshot = _buildSnapshot(
            financialSummary: financialSummary.valueOrNull,
            liabilities: liabilities.valueOrNull ?? const [],
            transactions: transactions.valueOrNull ?? const [],
            payrollSummary: payrollSummary.valueOrNull,
            complianceSummary: complianceSummary.valueOrNull,
          );

          return ListView(
            children: [
              if (!isDesktop) ...[
                Text(
                  'Welcome back',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
              ],
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  DashboardCard(
                    title: 'Cash In',
                    value: _money(snapshot.revenue),
                    delta: 'Total money received so far',
                  ),
                  DashboardCard(
                    title: 'Unpaid Tax Bills',
                    value: '${snapshot.unpaidLiabilitiesCount}',
                    delta: snapshot.nextTaxDeadlineText,
                  ),
                  DashboardCard(
                    title: 'Team Payroll',
                    value: _money(snapshot.totalPayroll),
                    delta: 'Monthly payroll for active staff',
                  ),
                  DashboardCard(
                    title: 'Health Score',
                    value: '${snapshot.healthScore}%',
                    delta: snapshot.healthScoreNote,
                    withRing: true,
                    ringValue: snapshot.healthScore / 100,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (isDesktop)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 2, child: ChartWidget(points: snapshot.trendPoints)),
                    const SizedBox(width: 12),
                    Expanded(child: ActivityList(activities: snapshot.activities)),
                  ],
                )
              else ...[
                ChartWidget(points: snapshot.trendPoints),
                const SizedBox(height: 12),
                ActivityList(activities: snapshot.activities),
              ],
              const SizedBox(height: 12),
              if (isDesktop)
                Row(
                  children: [
                    Expanded(
                      child: _SubscriptionCard(
                        unpaidTaxAmount: snapshot.unpaidTaxAmount,
                        openIncidents: snapshot.openIncidents,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: _StorageIntegrationCard(
                        transactionCount: snapshot.transactionCount,
                        openTasks: snapshot.unpaidLiabilitiesCount,
                        payeDue: snapshot.payeDue,
                      ),
                    ),
                  ],
                )
              else ...[
                _SubscriptionCard(
                  unpaidTaxAmount: snapshot.unpaidTaxAmount,
                  openIncidents: snapshot.openIncidents,
                ),
                const SizedBox(height: 12),
                _StorageIntegrationCard(
                  transactionCount: snapshot.transactionCount,
                  openTasks: snapshot.unpaidLiabilitiesCount,
                  payeDue: snapshot.payeDue,
                ),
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
    this.ringValue = 0.0,
  });
  final String title;
  final String value;
  final String delta;
  final bool withRing;
  final double ringValue;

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
                        value: ringValue.clamp(0.0, 1.0),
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
  const ChartWidget({super.key, required this.points});
  final List<_TrendPoint> points;
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Money In vs Money Out', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            const Text('Last 6 months', style: TextStyle(color: AppTheme.lightTextSecondary)),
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
                      spots: points
                          .asMap()
                          .entries
                          .map((entry) => FlSpot(entry.key.toDouble(), entry.value.inflow / 1000))
                          .toList(),
                      color: AppTheme.lightPrimary,
                      barWidth: 3,
                      dotData: const FlDotData(show: false),
                    ),
                    LineChartBarData(
                      spots: points
                          .asMap()
                          .entries
                          .map((entry) => FlSpot(entry.key.toDouble(), entry.value.outflow / 1000))
                          .toList(),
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
  const ActivityList({super.key, required this.activities});
  final List<_ActivityItem> activities;
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Recent Updates', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            ...activities.map((item) {
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(item.icon, color: AppTheme.lightPrimary),
                title: Text(item.title),
                subtitle: Text(item.subtitle),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _SubscriptionCard extends StatelessWidget {
  const _SubscriptionCard({
    required this.unpaidTaxAmount,
    required this.openIncidents,
  });
  final double unpaidTaxAmount;
  final int openIncidents;
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Today at a Glance', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Text('Unpaid taxes: ${_money(unpaidTaxAmount)}'),
            Text(
              openIncidents > 0 ? 'Security alerts: $openIncidents open' : 'Security alerts: all clear',
              style: TextStyle(color: openIncidents > 0 ? Colors.orange : AppTheme.lightPrimary),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => context.go('/app/filings'),
              child: const Text('Review Tax Tasks'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StorageIntegrationCard extends StatelessWidget {
  const _StorageIntegrationCard({
    required this.transactionCount,
    required this.openTasks,
    required this.payeDue,
  });
  final int transactionCount;
  final int openTasks;
  final double payeDue;

  @override
  Widget build(BuildContext context) {
    final completion = openTasks == 0 ? 1.0 : (1 - (openTasks / (openTasks + 5))).clamp(0.1, 0.95);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Operations', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            const Text('Task completion'),
            const SizedBox(height: 6),
            LinearProgressIndicator(value: completion, minHeight: 8),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.check_circle_outline, color: AppTheme.lightPrimary, size: 18),
                SizedBox(width: 6),
                Text('Transactions posted'),
                Spacer(),
                Text('$transactionCount'),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.payments_outlined, color: AppTheme.lightPrimary, size: 18),
                SizedBox(width: 6),
                Text('Estimated PAYE'),
                Spacer(),
                Text(_money(payeDue)),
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
      ('Calculate Tax', Icons.calculate_outlined, '/app/tax-calculator'),
      ('Run Payroll', Icons.payments_outlined, '/app/payroll'),
      ('Create Invoice', Icons.receipt_long_outlined, '/app/invoicing'),
      ('Import Records', Icons.upload_file_outlined, '/app/operations'),
      ('Submit Filing', Icons.task_alt_outlined, '/app/filings'),
      ('Upload Document', Icons.folder_open_outlined, '/app/documents'),
      ('Track Payments', Icons.wallet_outlined, '/app/payments'),
      ('Ask AI', Icons.auto_awesome_outlined, '/app/ai-assistant'),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('What do you want to do?', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: actions
                  .map(
                    (item) => OutlinedButton.icon(
                      onPressed: () => context.go(item.$3),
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

String _money(double amount) => '₦${amount.toStringAsFixed(2)}';

class _TrendPoint {
  const _TrendPoint({
    required this.month,
    required this.inflow,
    required this.outflow,
  });

  final String month;
  final double inflow;
  final double outflow;
}

class _ActivityItem {
  const _ActivityItem({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;
}

class _DashboardSnapshot {
  const _DashboardSnapshot({
    required this.revenue,
    required this.unpaidLiabilitiesCount,
    required this.nextTaxDeadlineText,
    required this.totalPayroll,
    required this.healthScore,
    required this.healthScoreNote,
    required this.trendPoints,
    required this.activities,
    required this.unpaidTaxAmount,
    required this.openIncidents,
    required this.transactionCount,
    required this.payeDue,
  });

  final double revenue;
  final int unpaidLiabilitiesCount;
  final String nextTaxDeadlineText;
  final double totalPayroll;
  final int healthScore;
  final String healthScoreNote;
  final List<_TrendPoint> trendPoints;
  final List<_ActivityItem> activities;
  final double unpaidTaxAmount;
  final int openIncidents;
  final int transactionCount;
  final double payeDue;
}

_DashboardSnapshot _buildSnapshot({
  required FinancialSummary? financialSummary,
  required List<TaxLiabilityRecord> liabilities,
  required List<TransactionRecord> transactions,
  required PayrollSummary? payrollSummary,
  required ComplianceSummary? complianceSummary,
}) {
  final unpaid = liabilities.where((row) => row.status.toLowerCase() != 'paid').toList();
  unpaid.sort((a, b) => a.dueDate.compareTo(b.dueDate));
  final unpaidAmount = unpaid.fold<double>(0, (sum, row) => sum + row.amountDue);

  final now = DateTime.now();
  String nextDeadlineText = 'No deadline yet';
  if (unpaid.isNotEmpty) {
    final due = DateTime.tryParse(unpaid.first.dueDate);
    if (due != null) {
      final days = due.difference(DateTime(now.year, now.month, now.day)).inDays;
      if (days < 0) {
        nextDeadlineText = '${unpaid.first.taxType}: overdue by ${days.abs()} day(s)';
      } else {
        nextDeadlineText = '${unpaid.first.taxType}: due in $days day(s)';
      }
    }
  }

  final openIncidents = complianceSummary?.openIncidents ?? 0;
  final openDpia = complianceSummary?.openDpia ?? 0;
  final health = (100 - (openIncidents * 10) - (openDpia * 4) - (unpaid.length * 3)).clamp(35, 100);
  final healthScore = health.toInt();
  final healthNote = healthScore >= 85
      ? 'Good standing'
      : healthScore >= 70
          ? 'Needs attention'
          : 'Action needed soon';

  final trendMap = <String, _TrendPoint>{};
  for (var i = 5; i >= 0; i--) {
    final d = DateTime(now.year, now.month - i, 1);
    final key = '${d.year}-${d.month.toString().padLeft(2, '0')}';
    trendMap[key] = _TrendPoint(
      month: key,
      inflow: 0,
      outflow: 0,
    );
  }
  for (final tx in transactions) {
    final dt = DateTime.tryParse(tx.date);
    if (dt == null) continue;
    final key = '${dt.year}-${dt.month.toString().padLeft(2, '0')}';
    final existing = trendMap[key];
    if (existing == null) continue;
    trendMap[key] = _TrendPoint(
      month: existing.month,
      inflow: tx.type.toLowerCase() == 'credit' ? existing.inflow + tx.amount : existing.inflow,
      outflow: tx.type.toLowerCase() == 'debit' ? existing.outflow + tx.amount : existing.outflow,
    );
  }

  final activities = <_ActivityItem>[
    ...transactions.take(3).map(
          (tx) => _ActivityItem(
            title: tx.description,
            subtitle: tx.date,
            icon: tx.type.toLowerCase() == 'credit' ? Icons.south_west : Icons.north_east,
          ),
        ),
    ...unpaid.take(2).map(
          (tax) => _ActivityItem(
            title: '${tax.taxType} bill is ${tax.status}',
            subtitle: 'Due ${tax.dueDate}',
            icon: Icons.task_alt_outlined,
          ),
        ),
  ];

  return _DashboardSnapshot(
    revenue: financialSummary?.revenue ?? 0,
    unpaidLiabilitiesCount: unpaid.length,
    nextTaxDeadlineText: nextDeadlineText,
    totalPayroll: payrollSummary?.totalPayroll ?? 0,
    healthScore: healthScore,
    healthScoreNote: healthNote,
    trendPoints: trendMap.values.toList(),
    activities: activities.isEmpty
        ? const [
            _ActivityItem(
              title: 'No activity yet',
              subtitle: 'Your updates will show here',
              icon: Icons.info_outline,
            ),
          ]
        : activities,
    unpaidTaxAmount: unpaidAmount,
    openIncidents: openIncidents,
    transactionCount: transactions.length,
    payeDue: payrollSummary?.payeDue ?? 0,
  );
}
