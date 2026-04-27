import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sabi_tax/src/features/financials/application/financial_providers.dart';

class TaxForecastCard extends ConsumerWidget {
  const TaxForecastCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final liabilitiesAsync = ref.watch(taxLiabilitiesProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: liabilitiesAsync.when(
          data: (rows) {
            final projection = rows.fold<double>(0, (sum, row) => sum + row.amountDue);
            final year = DateTime.now().year;
            return Column(
              children: [
                Text('Projected Tax Liability: ₦${projection.toStringAsFixed(2)}'),
                const SizedBox(height: 8),
                Text('Estimated for Financial Year $year'),
              ],
            );
          },
          loading: () => const Column(
            children: [
              Text('Projected Tax Liability: loading...'),
              SizedBox(height: 8),
              Text('Estimated from latest liabilities'),
            ],
          ),
          error: (_, __) => const Column(
            children: [
              Text('Projected Tax Liability unavailable'),
              SizedBox(height: 8),
              Text('Could not load liabilities right now'),
            ],
          ),
        ),
      ),
    );
  }
}
