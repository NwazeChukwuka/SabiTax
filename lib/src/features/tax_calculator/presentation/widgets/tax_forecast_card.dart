import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TaxForecastCard extends ConsumerWidget {
  const TaxForecastCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text('Projected Tax Liability: ₦150,000'),
            SizedBox(height: 8),
            Text('Estimated for Financial Year 2026'),
          ],
        ),
      ),
    );
  }
}
