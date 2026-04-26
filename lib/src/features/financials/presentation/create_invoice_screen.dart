import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sabi_tax/src/features/auth/application/auth_providers.dart';
import 'package:sabi_tax/src/features/financials/application/financial_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CreateInvoiceScreen extends ConsumerStatefulWidget {
  const CreateInvoiceScreen({super.key});

  @override
  ConsumerState<CreateInvoiceScreen> createState() => _CreateInvoiceScreenState();
}

class _CreateInvoiceScreenState extends ConsumerState<CreateInvoiceScreen> {
  final _customerController = TextEditingController();
  final _amountController = TextEditingController();
  final _vatController = TextEditingController(text: '0');
  final _dueDateController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _customerController.dispose();
    _amountController.dispose();
    _vatController.dispose();
    _dueDateController.dispose();
    super.dispose();
  }

  Future<void> _submitInvoice() async {
    final customer = _customerController.text.trim();
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;
    final vat = double.tryParse(_vatController.text.trim()) ?? 0;
    if (customer.isEmpty || amount <= 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid customer and amount.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      if (orgId == null) throw Exception('No organization linked to user profile.');

      final today = DateTime.now();
      final issueDate =
          '${today.year.toString().padLeft(4, '0')}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

      await Supabase.instance.client.from('invoices').insert({
        'org_id': orgId,
        'customer_name': customer,
        'issue_date': issueDate,
        'due_date': _dueDateController.text.trim().isEmpty ? null : _dueDateController.text.trim(),
        'total_amount': amount,
        'vat_amount': vat,
        'status': 'draft',
      });

      ref.read(invoiceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invoice created successfully.')),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not create invoice: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New E-Invoice')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _customerController,
              decoration: const InputDecoration(labelText: 'Customer Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _amountController,
              decoration: const InputDecoration(labelText: 'Gross Amount (₦)'),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _vatController,
              decoration: const InputDecoration(labelText: 'VAT Amount (₦)'),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _dueDateController,
              decoration: const InputDecoration(
                labelText: 'Due Date (YYYY-MM-DD)',
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _submitting ? null : _submitInvoice,
              child: Text(_submitting ? 'Creating...' : 'Generate Compliant Invoice'),
            ),
          ],
        ),
      ),
    );
  }
}
