import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sabi_tax/src/features/auth/application/auth_providers.dart';
import 'package:sabi_tax/src/features/financials/application/financial_providers.dart';
import 'package:sabi_tax/src/shared/tax_engine/providers/tax_regime_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RequestInvoiceScreen extends ConsumerStatefulWidget {
  const RequestInvoiceScreen({super.key});

  @override
  ConsumerState<RequestInvoiceScreen> createState() => _RequestInvoiceScreenState();
}

class _RequestInvoiceScreenState extends ConsumerState<RequestInvoiceScreen> {
  final _vendorController = TextEditingController();
  String? _generatedLink;
  bool _loading = false;

  @override
  void dispose() {
    _vendorController.dispose();
    super.dispose();
  }

  Future<void> _generateLink() async {
    final vendorName = _vendorController.text.trim();
    if (vendorName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a vendor name.')),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final regimeState = ref.read(taxRegimeProvider);
      final orgId = await ref.read(currentOrgIdProvider.future);
      if (orgId == null) throw Exception('No organization linked to this account.');

      final supabase = Supabase.instance.client;
      final response = await supabase.functions.invoke(
        'create-vendor-link',
        body: {
          'org_id': orgId,
          'vendor_name': vendorName,
          'assessment_year': regimeState.assessmentYear,
          'regime_key': regimeState.regimeKey,
        },
      );

      final url = (response.data is Map)
          ? response.data['url']?.toString()
          : null;
      if (url == null || url.isEmpty) {
        throw Exception('No upload link was returned.');
      }

      setState(() => _generatedLink = url);
      ref.read(invoiceRefreshProvider.notifier).state++;
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not create upload link. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Request Invoice')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(controller: _vendorController, decoration: const InputDecoration(labelText: 'Vendor Name')),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loading ? null : _generateLink,
              child: Text(_loading ? 'Creating...' : 'Create Upload Link'),
            ),
            if (_generatedLink != null) ...[
              const SizedBox(height: 32),
              Text('Upload Link: $_generatedLink'),
              ElevatedButton(
                onPressed: () => Share.share("Please upload invoice here: $_generatedLink"),
                child: const Text('Share Upload Link'),
              ),
            ]
          ],
        ),
      ),
    );
  }
}
