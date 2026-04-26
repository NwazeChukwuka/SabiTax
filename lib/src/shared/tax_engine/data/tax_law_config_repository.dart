import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Provider;

class TaxLawConfigRecord {
  final int? id;
  final String regimeKey;
  final String taxType;
  final int assessmentYearStart;
  final int? assessmentYearEnd;
  final Map<String, dynamic> configJson;
  final List<String> legalCitations;
  final String status;
  final bool isActive;
  final DateTime? publishedAt;
  final String? changeReason;
  final String? reviewedBy;
  final DateTime? reviewedAt;

  const TaxLawConfigRecord({
    this.id,
    required this.regimeKey,
    required this.taxType,
    required this.assessmentYearStart,
    this.assessmentYearEnd,
    required this.configJson,
    this.legalCitations = const [],
    this.status = 'draft',
    this.isActive = true,
    this.publishedAt,
    this.changeReason,
    this.reviewedBy,
    this.reviewedAt,
  });

  factory TaxLawConfigRecord.fromMap(Map<String, dynamic> map) {
    return TaxLawConfigRecord(
      id: map['id'] as int?,
      regimeKey: map['regime_key'] as String,
      taxType: map['tax_type'] as String,
      assessmentYearStart: map['assessment_year_start'] as int,
      assessmentYearEnd: map['assessment_year_end'] as int?,
      configJson: Map<String, dynamic>.from(map['config_json'] as Map),
      legalCitations: (map['legal_citations'] as List<dynamic>? ?? const [])
          .map((item) => item.toString())
          .toList(),
      status: (map['status'] as String?) ?? 'draft',
      isActive: (map['is_active'] as bool?) ?? true,
      publishedAt: map['published_at'] == null
          ? null
          : DateTime.tryParse(map['published_at'].toString()),
      changeReason: map['change_reason']?.toString(),
      reviewedBy: map['reviewed_by']?.toString(),
      reviewedAt: map['reviewed_at'] == null
          ? null
          : DateTime.tryParse(map['reviewed_at'].toString()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'regime_key': regimeKey,
      'tax_type': taxType,
      'assessment_year_start': assessmentYearStart,
      'assessment_year_end': assessmentYearEnd,
      'config_json': configJson,
      'legal_citations': legalCitations,
      'status': status,
      'is_active': isActive,
      'published_at': publishedAt?.toIso8601String(),
      'change_reason': changeReason,
      'reviewed_by': reviewedBy,
      'reviewed_at': reviewedAt?.toIso8601String(),
    };
  }
}

class TaxLawConfigAuditRecord {
  final int id;
  final int? taxLawConfigId;
  final String action;
  final String? changedBy;
  final String? changedByDisplay;
  final Map<String, dynamic>? previousData;
  final Map<String, dynamic>? newData;
  final String? reason;
  final DateTime changedAt;

  const TaxLawConfigAuditRecord({
    required this.id,
    required this.taxLawConfigId,
    required this.action,
    required this.changedBy,
    required this.changedByDisplay,
    required this.previousData,
    required this.newData,
    required this.reason,
    required this.changedAt,
  });

  factory TaxLawConfigAuditRecord.fromMap(Map<String, dynamic> map) {
    return TaxLawConfigAuditRecord(
      id: map['id'] as int,
      taxLawConfigId: map['tax_law_config_id'] as int?,
      action: map['action']?.toString() ?? 'update',
      changedBy: map['changed_by']?.toString(),
      changedByDisplay: map['changed_by_display']?.toString(),
      previousData: map['previous_data'] == null
          ? null
          : Map<String, dynamic>.from(map['previous_data'] as Map),
      newData: map['new_data'] == null
          ? null
          : Map<String, dynamic>.from(map['new_data'] as Map),
      reason: map['reason']?.toString(),
      changedAt: DateTime.parse(map['changed_at'].toString()),
    );
  }
}

class TaxLawConfigRepository {
  TaxLawConfigRepository(this._supabase);

  final SupabaseClient _supabase;

  Future<List<TaxLawConfigRecord>> fetchAll() async {
    final rows = await _supabase
        .from('tax_law_configs')
        .select()
        .order('regime_key')
        .order('tax_type')
        .order('assessment_year_start');
    return rows
        .map<TaxLawConfigRecord>(
          (row) => TaxLawConfigRecord.fromMap(Map<String, dynamic>.from(row)),
        )
        .toList();
  }

  Future<List<TaxLawConfigRecord>> fetchPublishedActive() async {
    final rows = await _supabase
        .from('tax_law_configs')
        .select()
        .eq('is_active', true)
        .eq('status', 'published')
        .order('regime_key')
        .order('tax_type')
        .order('assessment_year_start');
    return rows
        .map<TaxLawConfigRecord>(
          (row) => TaxLawConfigRecord.fromMap(Map<String, dynamic>.from(row)),
        )
        .toList();
  }

  Future<void> upsert(TaxLawConfigRecord record) async {
    await _supabase.from('tax_law_configs').upsert(record.toMap());
  }

  Future<void> delete(int id) async {
    await _supabase.from('tax_law_configs').delete().eq('id', id);
  }

  Future<void> updateWorkflowStatus({
    required int id,
    required String status,
    required String reason,
    required String reviewerId,
  }) async {
    final payload = <String, dynamic>{
      'status': status,
      'change_reason': reason,
      'reviewed_by': reviewerId,
      'reviewed_at': DateTime.now().toIso8601String(),
      'published_at': status == 'published' ? DateTime.now().toIso8601String() : null,
    };
    await _supabase.from('tax_law_configs').update(payload).eq('id', id);
  }

  Future<List<TaxLawConfigAuditRecord>> fetchAuditTrail({
    int limit = 50,
    int offset = 0,
    String? action,
    String? regimeKey,
    String? taxType,
    DateTime? fromDate,
    DateTime? toDate,
    String? search,
  }) async {
    dynamic query = _supabase
        .from('tax_law_config_audit')
        .select()
        .order('changed_at', ascending: false)
        .range(offset, offset + limit - 1);

    if (action != null && action != 'all') {
      query = query.eq('action', action);
    }
    if (fromDate != null) {
      query = query.gte('changed_at', fromDate.toIso8601String());
    }
    if (toDate != null) {
      final endOfDay = DateTime(toDate.year, toDate.month, toDate.day, 23, 59, 59);
      query = query.lte('changed_at', endOfDay.toIso8601String());
    }
    if (regimeKey != null && regimeKey != 'all') {
      query = query.or(
        'new_data->>regime_key.eq.$regimeKey,previous_data->>regime_key.eq.$regimeKey',
      );
    }
    if (taxType != null && taxType != 'all') {
      query = query.or(
        'new_data->>tax_type.eq.$taxType,previous_data->>tax_type.eq.$taxType',
      );
    }
    if (search != null && search.trim().isNotEmpty) {
      final term = search.trim().replaceAll(',', '');
      query = query.or(
        'reason.ilike.%$term%,new_data::text.ilike.%$term%,previous_data::text.ilike.%$term%',
      );
    }

    final rows = await query;
    final parsed = rows
        .map<TaxLawConfigAuditRecord>(
          (row) => TaxLawConfigAuditRecord.fromMap(Map<String, dynamic>.from(row)),
        )
        .toList();
    if (parsed.isEmpty) return parsed;

    final userIds = parsed
        .map((item) => item.changedBy)
        .whereType<String>()
        .toSet()
        .toList();
    if (userIds.isEmpty) return parsed;

    final profiles = await _supabase.from('profiles').select('id, full_name, email');
    final filteredProfiles = (profiles as List)
        .where((row) => userIds.contains(row['id']?.toString()))
        .toList();
    final profileMap = {
      for (final row in filteredProfiles)
        row['id'].toString(): ((row['full_name'] ?? row['email'] ?? row['id']).toString())
    };

    return parsed
        .map(
          (item) => TaxLawConfigAuditRecord(
            id: item.id,
            taxLawConfigId: item.taxLawConfigId,
            action: item.action,
            changedBy: item.changedBy,
            changedByDisplay:
                item.changedBy == null ? null : profileMap[item.changedBy!] ?? item.changedBy,
            previousData: item.previousData,
            newData: item.newData,
            reason: item.reason,
            changedAt: item.changedAt,
          ),
        )
        .toList();
  }
}

final taxLawConfigRepositoryProvider = Provider<TaxLawConfigRepository>((ref) {
  return TaxLawConfigRepository(Supabase.instance.client);
});

final taxLawConfigsProvider = FutureProvider<List<TaxLawConfigRecord>>((ref) async {
  return ref.read(taxLawConfigRepositoryProvider).fetchAll();
});

final publishedTaxLawConfigsProvider =
    FutureProvider<List<TaxLawConfigRecord>>((ref) async {
  return ref.read(taxLawConfigRepositoryProvider).fetchPublishedActive();
});

class AuditTrailQuery {
  final int limit;
  final int offset;
  final String action;
  final String regimeKey;
  final String taxType;
  final DateTime? fromDate;
  final DateTime? toDate;
  final String search;

  const AuditTrailQuery({
    this.limit = 50,
    this.offset = 0,
    this.action = 'all',
    this.regimeKey = 'all',
    this.taxType = 'all',
    this.fromDate,
    this.toDate,
    this.search = '',
  });

  AuditTrailQuery copyWith({
    int? limit,
    int? offset,
    String? action,
    String? regimeKey,
    String? taxType,
    DateTime? fromDate,
    DateTime? toDate,
    String? search,
  }) {
    return AuditTrailQuery(
      limit: limit ?? this.limit,
      offset: offset ?? this.offset,
      action: action ?? this.action,
      regimeKey: regimeKey ?? this.regimeKey,
      taxType: taxType ?? this.taxType,
      fromDate: fromDate ?? this.fromDate,
      toDate: toDate ?? this.toDate,
      search: search ?? this.search,
    );
  }
}

final auditTrailQueryProvider = StateProvider<AuditTrailQuery>((ref) {
  return const AuditTrailQuery();
});

final taxLawConfigAuditProvider =
    FutureProvider<List<TaxLawConfigAuditRecord>>((ref) async {
  final query = ref.watch(auditTrailQueryProvider);
  return ref.read(taxLawConfigRepositoryProvider).fetchAuditTrail(
        limit: query.limit,
        offset: query.offset,
        action: query.action,
        regimeKey: query.regimeKey,
        taxType: query.taxType,
        fromDate: query.fromDate,
        toDate: query.toDate,
        search: query.search,
      );
});
