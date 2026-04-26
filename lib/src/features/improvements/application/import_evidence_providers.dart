import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sabi_tax/src/features/auth/application/auth_providers.dart';
import 'package:sabi_tax/src/features/documents/application/document_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Provider;

class ImportTemplateRecord {
  final String id;
  final String name;
  final String targetEntity;
  final Map<String, dynamic> mapping;
  final List<String> requiredFields;

  const ImportTemplateRecord({
    required this.id,
    required this.name,
    required this.targetEntity,
    required this.mapping,
    required this.requiredFields,
  });

  factory ImportTemplateRecord.fromMap(Map<String, dynamic> map) {
    final req = map['required_fields'];
    return ImportTemplateRecord(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      targetEntity: map['target_entity']?.toString() ?? '',
      mapping: Map<String, dynamic>.from((map['mapping'] as Map?) ?? const {}),
      requiredFields: req is List ? req.map((e) => e.toString()).toList() : const [],
    );
  }
}

class ImportRunRecord {
  final String id;
  final String targetEntity;
  final String status;
  final int rowsTotal;
  final int rowsValid;
  final Map<String, dynamic> validationReport;
  final String createdAt;

  const ImportRunRecord({
    required this.id,
    required this.targetEntity,
    required this.status,
    required this.rowsTotal,
    required this.rowsValid,
    required this.validationReport,
    required this.createdAt,
  });

  factory ImportRunRecord.fromMap(Map<String, dynamic> map) {
    return ImportRunRecord(
      id: map['id']?.toString() ?? '',
      targetEntity: map['target_entity']?.toString() ?? '',
      status: map['status']?.toString() ?? 'pending',
      rowsTotal: (map['rows_total'] as num?)?.toInt() ?? 0,
      rowsValid: (map['rows_valid'] as num?)?.toInt() ?? 0,
      validationReport:
          Map<String, dynamic>.from((map['validation_report'] as Map?) ?? const {}),
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}

class EvidenceVaultRuleRecord {
  final String id;
  final String filingType;
  final List<String> requiredTags;
  final int expiryDays;
  final int complianceWeight;
  final bool enabled;

  const EvidenceVaultRuleRecord({
    required this.id,
    required this.filingType,
    required this.requiredTags,
    required this.expiryDays,
    required this.complianceWeight,
    required this.enabled,
  });

  factory EvidenceVaultRuleRecord.fromMap(Map<String, dynamic> map) {
    final tags = map['required_tags'];
    return EvidenceVaultRuleRecord(
      id: map['id']?.toString() ?? '',
      filingType: map['filing_type']?.toString() ?? '',
      requiredTags:
          tags is List ? tags.map((e) => e.toString()).toList() : const [],
      expiryDays: (map['expiry_days'] as num?)?.toInt() ?? 365,
      complianceWeight: (map['compliance_weight'] as num?)?.toInt() ?? 10,
      enabled: map['enabled'] == true,
    );
  }
}

class EvidenceVaultEventRecord {
  final String id;
  final String eventType;
  final int impactScore;
  final String? details;
  final String createdAt;

  const EvidenceVaultEventRecord({
    required this.id,
    required this.eventType,
    required this.impactScore,
    required this.createdAt,
    this.details,
  });

  factory EvidenceVaultEventRecord.fromMap(Map<String, dynamic> map) {
    return EvidenceVaultEventRecord(
      id: map['id']?.toString() ?? '',
      eventType: map['event_type']?.toString() ?? '',
      impactScore: (map['impact_score'] as num?)?.toInt() ?? 0,
      details: map['details']?.toString(),
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}

final importEvidenceRefreshProvider = StateProvider<int>((ref) => 0);

final importTemplatesProvider =
    FutureProvider<List<ImportTemplateRecord>>((ref) async {
  ref.watch(importEvidenceRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('import_templates')
      .select('id, name, target_entity, mapping, required_fields')
      .eq('org_id', orgId)
      .order('created_at', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) => ImportTemplateRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final importRunsProvider = FutureProvider<List<ImportRunRecord>>((ref) async {
  ref.watch(importEvidenceRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('import_runs')
      .select('id, target_entity, status, rows_total, rows_valid, validation_report, created_at')
      .eq('org_id', orgId)
      .order('created_at', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) => ImportRunRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final evidenceVaultRulesProvider =
    FutureProvider<List<EvidenceVaultRuleRecord>>((ref) async {
  ref.watch(importEvidenceRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('evidence_vault_rules')
      .select('id, filing_type, required_tags, expiry_days, compliance_weight, enabled')
      .eq('org_id', orgId)
      .order('created_at', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) =>
          EvidenceVaultRuleRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final evidenceVaultEventsProvider =
    FutureProvider<List<EvidenceVaultEventRecord>>((ref) async {
  ref.watch(importEvidenceRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('evidence_vault_events')
      .select('id, event_type, impact_score, details, created_at')
      .eq('org_id', orgId)
      .order('created_at', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) =>
          EvidenceVaultEventRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final importEvidenceServiceProvider = Provider<ImportEvidenceService>((ref) {
  return ImportEvidenceService(ref.read(supabaseClientProvider));
});

class ImportEvidenceService {
  ImportEvidenceService(this._client);
  final SupabaseClient _client;

  Future<void> createImportTemplate({
    required String orgId,
    required String name,
    required String targetEntity,
    required Map<String, dynamic> mapping,
    required List<String> requiredFields,
    required String createdBy,
  }) async {
    await _client.from('import_templates').insert({
      'org_id': orgId,
      'name': name,
      'target_entity': targetEntity,
      'mapping': mapping,
      'required_fields': requiredFields,
      'created_by': createdBy,
    });
  }

  Future<void> runValidation({
    required String orgId,
    required String targetEntity,
    required int rowsTotal,
    required List<String> requiredFields,
    required Map<String, dynamic> sampleRow,
    String? templateId,
    String? createdBy,
  }) async {
    final missing = <String>[];
    for (final key in requiredFields) {
      final value = sampleRow[key];
      if (value == null || value.toString().trim().isEmpty) {
        missing.add(key);
      }
    }
    final valid = missing.isEmpty;
    await _client.from('import_runs').insert({
      'org_id': orgId,
      'template_id': templateId,
      'target_entity': targetEntity,
      'status': valid ? 'validated' : 'failed',
      'rows_total': rowsTotal,
      'rows_valid': valid ? rowsTotal : 0,
      'validation_report': {
        'missing_fields': missing,
        'sample_row': sampleRow,
      },
      'created_by': createdBy,
    });
  }

  Future<void> createEvidenceVaultRule({
    required String orgId,
    required String filingType,
    required List<String> requiredTags,
    required int expiryDays,
    required int complianceWeight,
    required String createdBy,
  }) async {
    await _client.from('evidence_vault_rules').insert({
      'org_id': orgId,
      'filing_type': filingType,
      'required_tags': requiredTags,
      'expiry_days': expiryDays,
      'compliance_weight': complianceWeight,
      'enabled': true,
      'created_by': createdBy,
    });
  }

  Future<void> evaluateEvidenceVault({
    required String orgId,
    required List<EvidenceVaultRuleRecord> rules,
    required List<DocumentRecord> documents,
  }) async {
    for (final rule in rules.where((r) => r.enabled)) {
      final matchingDocs = documents.where((doc) {
        final docTags = doc.tags.map((t) => t.toLowerCase()).toSet();
        return rule.requiredTags.every((tag) => docTags.contains(tag.toLowerCase()));
      }).toList();

      if (matchingDocs.isEmpty) {
        await _client.from('evidence_vault_events').insert({
          'org_id': orgId,
          'rule_id': rule.id,
          'event_type': 'required_missing',
          'impact_score': rule.complianceWeight,
          'details': 'Missing required evidence for ${rule.filingType}.',
        });
        continue;
      }

      final threshold = DateTime.now().subtract(Duration(days: rule.expiryDays));
      for (final doc in matchingDocs) {
        final createdAt = DateTime.tryParse(doc.createdAt ?? '');
        if (createdAt == null) continue;
        if (createdAt.isBefore(threshold)) {
          await _client.from('evidence_vault_events').insert({
            'org_id': orgId,
            'rule_id': rule.id,
            'document_record_id': doc.id,
            'event_type': 'expired',
            'impact_score': rule.complianceWeight,
            'details': '${doc.name} exceeded expiry window.',
          });
        } else if (createdAt.isBefore(
          threshold.add(const Duration(days: 14)),
        )) {
          await _client.from('evidence_vault_events').insert({
            'org_id': orgId,
            'rule_id': rule.id,
            'document_record_id': doc.id,
            'event_type': 'expiry_due',
            'impact_score': (rule.complianceWeight / 2).round(),
            'details': '${doc.name} nearing expiry.',
          });
        } else {
          await _client.from('evidence_vault_events').insert({
            'org_id': orgId,
            'rule_id': rule.id,
            'document_record_id': doc.id,
            'event_type': 'fulfilled',
            'impact_score': 0,
            'details': '${doc.name} satisfies rule for ${rule.filingType}.',
          });
        }
      }
    }
  }
}
