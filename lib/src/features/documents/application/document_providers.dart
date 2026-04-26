import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sabi_tax/src/features/auth/application/auth_providers.dart';

class DocumentRecord {
  final String id;
  final String path;
  final String name;
  final List<String> tags;
  final String accessLevel;
  final String? uploadedBy;
  final int? size;
  final String? createdAt;

  const DocumentRecord({
    required this.id,
    required this.path,
    required this.name,
    required this.tags,
    required this.accessLevel,
    this.uploadedBy,
    this.size,
    this.createdAt,
  });

  factory DocumentRecord.fromMap(Map<String, dynamic> map) {
    final tagsRaw = map['tags'];
    final tags = <String>[];
    if (tagsRaw is List) {
      for (final entry in tagsRaw) {
        final value = entry?.toString().trim();
        if (value != null && value.isNotEmpty) {
          tags.add(value);
        }
      }
    }
    return DocumentRecord(
      id: map['id']?.toString() ?? '',
      path: map['storage_path']?.toString() ?? '',
      name: map['display_name']?.toString() ?? '',
      tags: tags,
      accessLevel: map['access_level']?.toString() ?? 'org',
      uploadedBy: map['uploaded_by']?.toString(),
      size: (map['file_size'] as num?)?.toInt(),
      createdAt: map['created_at']?.toString(),
    );
  }
}

final documentsRefreshProvider = StateProvider<int>((ref) => 0);

final documentsProvider = FutureProvider<List<DocumentRecord>>((ref) async {
  ref.watch(documentsRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];

  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('document_records')
      .select('id, storage_path, display_name, tags, access_level, uploaded_by, file_size, created_at')
      .eq('org_id', orgId)
      .order('created_at', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) => DocumentRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});
