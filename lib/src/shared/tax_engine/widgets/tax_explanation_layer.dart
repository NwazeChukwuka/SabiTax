import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sabi_tax/src/shared/tax_engine/domain/tax_engine_models.dart';

class TaxExplanationLayer extends StatelessWidget {
  const TaxExplanationLayer({
    super.key,
    required this.title,
    required this.result,
  });

  final String title;
  final TaxComputationResult result;

  @override
  Widget build(BuildContext context) {
    final currency =
        NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 2);
    final effectiveRate = result.taxableIncome > 0
        ? (result.totalTax / result.taxableIncome) * 100
        : 0.0;
    final publishedAt = result.metadata['law_published_at']?.toString();
    final reviewedBy = result.metadata['law_reviewed_by']?.toString();
    final changeReason = result.metadata['law_change_reason']?.toString();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text('Regime: ${result.regimeKey}'),
            Text('Taxable Income: ${currency.format(result.taxableIncome)}'),
            Text('Total Tax: ${currency.format(result.totalTax)}'),
            Text('Effective Rate: ${effectiveRate.toStringAsFixed(2)}%'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(
                  label: Text('Total Tax ${currency.format(result.totalTax)}'),
                  avatar: const Icon(Icons.account_balance_wallet_outlined,
                      size: 16),
                ),
                Chip(
                  label:
                      Text('Taxable ${currency.format(result.taxableIncome)}'),
                  avatar: const Icon(Icons.calculate_outlined, size: 16),
                ),
                Chip(
                  label: Text('Rate ${effectiveRate.toStringAsFixed(2)}%'),
                  avatar: const Icon(Icons.percent_outlined, size: 16),
                ),
              ],
            ),
            if (publishedAt != null ||
                reviewedBy != null ||
                changeReason != null) ...[
              const SizedBox(height: 12),
              Text('Rule Metadata',
                  style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 6),
              if (publishedAt != null) Text('Published: $publishedAt'),
              if (reviewedBy != null && reviewedBy.isNotEmpty)
                Text('Reviewed by: $reviewedBy'),
              if (changeReason != null && changeReason.isNotEmpty)
                Text('Change reason: $changeReason'),
            ],
            const SizedBox(height: 12),
            if (result.brackets.isNotEmpty) ...[
              Text('Brackets Used',
                  style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              ...result.brackets.map((band) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '${band.label}: ${currency.format(band.taxableAmount)} x '
                    '${(band.rate * 100).toStringAsFixed(2)}% = ${currency.format(band.taxAmount)}',
                  ),
                );
              }),
              const SizedBox(height: 12),
            ],
            if (result.reliefsApplied.isNotEmpty) ...[
              Text('Reliefs Applied',
                  style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              ...result.reliefsApplied.entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('${entry.key}: ${currency.format(entry.value)}'),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (result.legalCitations.isNotEmpty) ...[
              Text('Legal Citations',
                  style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              ...result.legalCitations.map(
                (citation) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('- $citation'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
