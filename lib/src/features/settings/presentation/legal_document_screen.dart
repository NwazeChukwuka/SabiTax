import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
// import 'package:flutter_markdown/flutter_markdown.dart';

enum LegalDocType { terms, privacy }

class LegalDocumentScreen extends StatelessWidget {
  const LegalDocumentScreen({super.key, required this.docType});
  final LegalDocType docType;

  Future<String> _loadAsset() async {
    final path = (docType == LegalDocType.terms)
        ? 'assets/legal/terms_of_service.md'
        : 'assets/legal/privacy_policy.md';
    return await rootBundle.loadString(path);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          (docType == LegalDocType.terms) ? 'Terms of Service' : 'Privacy Policy',
        ),
      ),
      body: FutureBuilder<String>(
        future: _loadAsset(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError) {
            return const Center(
              child: Text('Could not load this document right now.'),
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Text(snapshot.data ?? 'Document is empty.'),
          );
        },
      ),
    );
  }
}
