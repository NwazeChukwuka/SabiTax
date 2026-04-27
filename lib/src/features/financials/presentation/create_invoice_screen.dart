import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sabi_tax/src/features/auth/application/auth_providers.dart';
import 'package:sabi_tax/src/features/financials/application/financial_providers.dart';

class CreateInvoiceScreen extends ConsumerStatefulWidget {
  const CreateInvoiceScreen({super.key});

  @override
  ConsumerState<CreateInvoiceScreen> createState() => _CreateInvoiceScreenState();
}

class _CreateInvoiceScreenState extends ConsumerState<CreateInvoiceScreen> {
  final _customerController = TextEditingController();
  final _dueDateController = TextEditingController();
  final List<_EditableLineItem> _lineItems = [_EditableLineItem()];
  bool _submitting = false;

  @override
  void dispose() {
    _customerController.dispose();
    _dueDateController.dispose();
    for (final item in _lineItems) {
      item.dispose();
    }
    super.dispose();
  }

  Future<void> _submitInvoice() async {
    final customer = _customerController.text.trim();
    final parsedItems = _lineItems
        .map((item) => item.toInvoiceLineItem())
        .whereType<InvoiceLineItem>()
        .toList();
    if (customer.isEmpty || parsedItems.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Enter customer details and at least one line item.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      if (orgId == null) throw Exception('No organization linked to this account.');

      final today = DateTime.now();
      final issueDate =
          '${today.year.toString().padLeft(4, '0')}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

      await ref.read(financialsServiceProvider).createInvoice(
            orgId: orgId,
            customerName: customer,
            issueDate: issueDate,
            dueDate:
                _dueDateController.text.trim().isEmpty ? null : _dueDateController.text.trim(),
            lineItems: parsedItems,
          );

      ref.read(invoiceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invoice created successfully.')),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not create invoice. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final validItems = _lineItems
        .map((item) => item.toInvoiceLineItem())
        .whereType<InvoiceLineItem>()
        .toList();
    final subTotal = validItems.fold<double>(0, (sum, item) => sum + item.lineTotal);
    final vatTotal = validItems.fold<double>(0, (sum, item) => sum + item.vatAmount);
    final grandTotal = subTotal + vatTotal;

    return Scaffold(
      appBar: AppBar(title: const Text('Create Invoice')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _customerController,
            decoration: const InputDecoration(labelText: 'Customer Name'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _dueDateController,
            decoration: const InputDecoration(
              labelText: 'Due Date (YYYY-MM-DD, optional)',
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Line Items',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          ..._lineItems.asMap().entries.map((entry) {
            final idx = entry.key;
            final lineItem = entry.value;
            return _LineItemCard(
              key: ValueKey('line-item-$idx'),
              index: idx + 1,
              item: lineItem,
              onRemove: _lineItems.length == 1
                  ? null
                  : () {
                      setState(() {
                        lineItem.dispose();
                        _lineItems.removeAt(idx);
                      });
                    },
              onChanged: () => setState(() {}),
            );
          }),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => setState(() => _lineItems.add(_EditableLineItem())),
            icon: const Icon(Icons.add),
            label: const Text('Add Item'),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Subtotal: ₦${subTotal.toStringAsFixed(2)}'),
                  Text('VAT: ₦${vatTotal.toStringAsFixed(2)}'),
                  const Divider(),
                  Text(
                    'Grand Total: ₦${grandTotal.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _submitting ? null : _submitInvoice,
            child: Text(_submitting ? 'Creating...' : 'Create Invoice'),
          ),
        ],
      ),
    );
  }
}

class _LineItemCard extends StatelessWidget {
  final int index;
  final _EditableLineItem item;
  final VoidCallback? onRemove;
  final VoidCallback onChanged;

  const _LineItemCard({
    super.key,
    required this.index,
    required this.item,
    required this.onChanged,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Text('Item $index'),
                const Spacer(),
                IconButton(
                  onPressed: onRemove,
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Remove item',
                ),
              ],
            ),
            TextField(
              controller: item.descriptionController,
              onChanged: (_) => onChanged(),
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: item.quantityController,
                    onChanged: (_) => onChanged(),
                    decoration: const InputDecoration(labelText: 'Quantity'),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: item.unitPriceController,
                    onChanged: (_) => onChanged(),
                    decoration: const InputDecoration(labelText: 'Unit Price (₦)'),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<double>(
                    initialValue: item.vatRate,
                    decoration: const InputDecoration(labelText: 'VAT Rate'),
                    items: const [
                      DropdownMenuItem(value: 0.0, child: Text('0%')),
                      DropdownMenuItem(value: 0.075, child: Text('7.5%')),
                    ],
                    onChanged: (value) {
                      item.vatRate = value ?? 0.0;
                      onChanged();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Apply WHT'),
                    value: item.applyWht,
                    onChanged: (value) {
                      item.applyWht = value == true;
                      onChanged();
                    },
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EditableLineItem {
  final descriptionController = TextEditingController();
  final quantityController = TextEditingController(text: '1');
  final unitPriceController = TextEditingController();
  double vatRate = 0.075;
  bool applyWht = false;

  InvoiceLineItem? toInvoiceLineItem() {
    final description = descriptionController.text.trim();
    final quantity = double.tryParse(quantityController.text.trim()) ?? 0;
    final unitPrice = double.tryParse(unitPriceController.text.trim()) ?? 0;
    if (description.isEmpty || quantity <= 0 || unitPrice <= 0) return null;
    return InvoiceLineItem(
      description: description,
      quantity: quantity,
      unitPrice: unitPrice,
      vatRate: vatRate,
      applyWht: applyWht,
    );
  }

  void dispose() {
    descriptionController.dispose();
    quantityController.dispose();
    unitPriceController.dispose();
  }
}
