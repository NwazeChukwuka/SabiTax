import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Provider;

class LandingContentRecord {
  final String id;
  final String sectionKey;
  final int itemOrder;
  final Map<String, dynamic> payload;
  final bool enabled;

  const LandingContentRecord({
    required this.id,
    required this.sectionKey,
    required this.itemOrder,
    required this.payload,
    required this.enabled,
  });

  factory LandingContentRecord.fromMap(Map<String, dynamic> map) {
    return LandingContentRecord(
      id: map['id']?.toString() ?? '',
      sectionKey: map['section_key']?.toString() ?? '',
      itemOrder: (map['item_order'] as num?)?.toInt() ?? 0,
      payload: Map<String, dynamic>.from((map['payload'] as Map?) ?? const {}),
      enabled: map['enabled'] != false,
    );
  }
}

final landingContentRefreshProvider = StateProvider<int>((ref) => 0);

final landingContentProvider = FutureProvider<List<LandingContentRecord>>((ref) async {
  ref.watch(landingContentRefreshProvider);
  try {
    final rows = await Supabase.instance.client
        .from('landing_content_blocks')
        .select('id, section_key, item_order, payload, enabled')
        .eq('enabled', true)
        .order('section_key', ascending: true)
        .order('item_order', ascending: true);
    if (rows is! List) return const [];
    return rows
        .map((row) => LandingContentRecord.fromMap(
            Map<String, dynamic>.from(row as Map)))
        .toList();
  } catch (_) {
    return const [];
  }
});

final landingContentAdminProvider = FutureProvider<List<LandingContentRecord>>((ref) async {
  ref.watch(landingContentRefreshProvider);
  try {
    final rows = await Supabase.instance.client
        .from('landing_content_blocks')
        .select('id, section_key, item_order, payload, enabled')
        .order('section_key', ascending: true)
        .order('item_order', ascending: true);
    if (rows is! List) return const [];
    return rows
        .map((row) => LandingContentRecord.fromMap(
            Map<String, dynamic>.from(row as Map)))
        .toList();
  } catch (_) {
    return const [];
  }
});

final landingContentServiceProvider = Provider<LandingContentService>((ref) {
  return LandingContentService(Supabase.instance.client);
});

class LandingContentService {
  LandingContentService(this._client);
  final SupabaseClient _client;

  Future<void> upsertBlock({
    String? id,
    required String sectionKey,
    required int itemOrder,
    required Map<String, dynamic> payload,
    required bool enabled,
  }) async {
    final body = {
      if (id != null && id.isNotEmpty) 'id': id,
      'section_key': sectionKey,
      'item_order': itemOrder,
      'payload': payload,
      'enabled': enabled,
      'updated_at': DateTime.now().toIso8601String(),
    };
    await _client.from('landing_content_blocks').upsert(body);
  }

  Future<void> deleteBlock(String id) async {
    if (id.isEmpty) return;
    await _client.from('landing_content_blocks').delete().eq('id', id);
  }
}
