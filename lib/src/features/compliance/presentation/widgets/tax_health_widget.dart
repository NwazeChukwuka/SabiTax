import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sabi_tax/src/shared/tax_engine/providers/tax_regime_provider.dart';

final taxHealthProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final regimeState = ref.watch(taxRegimeProvider);
  final supabase = Supabase.instance.client;
  final response = await supabase.functions.invoke(
    'calculate-tax-health',
    body: {
      'org_id': 'YOUR_ORG_ID',
      'assessment_year': regimeState.assessmentYear,
      'regime_key': regimeState.regimeKey,
    },
  );
  return response.data;
});

class TaxHealthWidget extends ConsumerWidget {
  const TaxHealthWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final healthAsync = ref.watch(taxHealthProvider);

    return healthAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, s) => Text('Error: $e'),
      data: (data) {
        final score = data['score'] as int;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Text('Tax Health Score: $score', style: Theme.of(context).textTheme.headlineSmall),
                LinearProgressIndicator(value: score / 100, color: Colors.green),
              ],
            ),
          ),
        );
      },
    );
  }
}
