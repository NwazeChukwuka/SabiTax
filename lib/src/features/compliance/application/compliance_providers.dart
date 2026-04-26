import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sabi_tax/src/features/auth/application/auth_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Provider;

class NdpaConsentRecord {
  final String id;
  final String subjectType;
  final String legalBasis;
  final String purpose;
  final bool consentGiven;
  final String consentedAt;

  const NdpaConsentRecord({
    required this.id,
    required this.subjectType,
    required this.legalBasis,
    required this.purpose,
    required this.consentGiven,
    required this.consentedAt,
  });

  factory NdpaConsentRecord.fromMap(Map<String, dynamic> map) {
    return NdpaConsentRecord(
      id: map['id']?.toString() ?? '',
      subjectType: map['subject_type']?.toString() ?? '',
      legalBasis: map['legal_basis']?.toString() ?? '',
      purpose: map['purpose']?.toString() ?? '',
      consentGiven: map['consent_given'] == true,
      consentedAt: map['consented_at']?.toString() ?? '',
    );
  }
}

class DpiaRecord {
  final String id;
  final String processingActivity;
  final String riskLevel;
  final String status;
  final String? dueDate;

  const DpiaRecord({
    required this.id,
    required this.processingActivity,
    required this.riskLevel,
    required this.status,
    this.dueDate,
  });

  factory DpiaRecord.fromMap(Map<String, dynamic> map) {
    return DpiaRecord(
      id: map['id']?.toString() ?? '',
      processingActivity: map['processing_activity']?.toString() ?? '',
      riskLevel: map['risk_level']?.toString() ?? 'medium',
      status: map['status']?.toString() ?? 'draft',
      dueDate: map['due_date']?.toString(),
    );
  }
}

class RetentionPolicyRecord {
  final String id;
  final String dataClass;
  final int retentionDays;
  final String actionOnExpiry;
  final bool enabled;

  const RetentionPolicyRecord({
    required this.id,
    required this.dataClass,
    required this.retentionDays,
    required this.actionOnExpiry,
    required this.enabled,
  });

  factory RetentionPolicyRecord.fromMap(Map<String, dynamic> map) {
    return RetentionPolicyRecord(
      id: map['id']?.toString() ?? '',
      dataClass: map['data_class']?.toString() ?? '',
      retentionDays: (map['retention_days'] as num?)?.toInt() ?? 0,
      actionOnExpiry: map['action_on_expiry']?.toString() ?? 'archive',
      enabled: map['enabled'] == true,
    );
  }
}

class ComplianceAuditRecord {
  final String id;
  final String actionType;
  final String targetResource;
  final String severity;
  final String createdAt;

  const ComplianceAuditRecord({
    required this.id,
    required this.actionType,
    required this.targetResource,
    required this.severity,
    required this.createdAt,
  });

  factory ComplianceAuditRecord.fromMap(Map<String, dynamic> map) {
    return ComplianceAuditRecord(
      id: map['id']?.toString() ?? '',
      actionType: map['action_type']?.toString() ?? '',
      targetResource: map['target_resource']?.toString() ?? '',
      severity: map['severity']?.toString() ?? 'medium',
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}

class IncidentAlertRecord {
  final String id;
  final String title;
  final String severity;
  final String status;
  final String createdAt;

  const IncidentAlertRecord({
    required this.id,
    required this.title,
    required this.severity,
    required this.status,
    required this.createdAt,
  });

  factory IncidentAlertRecord.fromMap(Map<String, dynamic> map) {
    return IncidentAlertRecord(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      severity: map['severity']?.toString() ?? 'medium',
      status: map['status']?.toString() ?? 'open',
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}

class ComplianceSummary {
  final int consents;
  final int openDpia;
  final int retentionPolicies;
  final int openIncidents;

  const ComplianceSummary({
    required this.consents,
    required this.openDpia,
    required this.retentionPolicies,
    required this.openIncidents,
  });
}

final complianceRefreshProvider = StateProvider<int>((ref) => 0);

final ndpaConsentsProvider = FutureProvider<List<NdpaConsentRecord>>((ref) async {
  ref.watch(complianceRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('ndpa_consents')
      .select('id, subject_type, legal_basis, purpose, consent_given, consented_at')
      .eq('org_id', orgId)
      .order('consented_at', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) => NdpaConsentRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final dpiaAssessmentsProvider = FutureProvider<List<DpiaRecord>>((ref) async {
  ref.watch(complianceRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('dpia_assessments')
      .select('id, processing_activity, risk_level, status, due_date')
      .eq('org_id', orgId)
      .order('created_at', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) => DpiaRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final retentionPoliciesProvider = FutureProvider<List<RetentionPolicyRecord>>((ref) async {
  ref.watch(complianceRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('retention_policies')
      .select('id, data_class, retention_days, action_on_expiry, enabled')
      .eq('org_id', orgId)
      .order('data_class', ascending: true);
  if (rows is! List) return const [];
  return rows
      .map((row) =>
          RetentionPolicyRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final complianceAuditLogsProvider = FutureProvider<List<ComplianceAuditRecord>>((ref) async {
  ref.watch(complianceRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('compliance_audit_logs')
      .select('id, action_type, target_resource, severity, created_at')
      .eq('org_id', orgId)
      .order('created_at', ascending: false)
      .limit(50);
  if (rows is! List) return const [];
  return rows
      .map((row) => ComplianceAuditRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final incidentAlertsProvider = FutureProvider<List<IncidentAlertRecord>>((ref) async {
  ref.watch(complianceRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('incident_alerts')
      .select('id, title, severity, status, created_at')
      .eq('org_id', orgId)
      .order('created_at', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) => IncidentAlertRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final complianceSummaryProvider = FutureProvider<ComplianceSummary>((ref) async {
  final consents = await ref.watch(ndpaConsentsProvider.future);
  final dpia = await ref.watch(dpiaAssessmentsProvider.future);
  final retention = await ref.watch(retentionPoliciesProvider.future);
  final incidents = await ref.watch(incidentAlertsProvider.future);
  return ComplianceSummary(
    consents: consents.length,
    openDpia: dpia.where((d) => d.status != 'approved').length,
    retentionPolicies: retention.where((r) => r.enabled).length,
    openIncidents: incidents.where((i) => i.status != 'resolved').length,
  );
});

final complianceServiceProvider = Provider<ComplianceService>((ref) {
  return ComplianceService(ref.read(supabaseClientProvider));
});

class ComplianceService {
  ComplianceService(this._client);
  final SupabaseClient _client;

  Future<void> addConsent({
    required String orgId,
    required String subjectType,
    required String legalBasis,
    required String purpose,
    required bool consentGiven,
  }) async {
    await _client.from('ndpa_consents').insert({
      'org_id': orgId,
      'subject_type': subjectType,
      'legal_basis': legalBasis,
      'purpose': purpose,
      'consent_given': consentGiven,
    });
  }

  Future<void> createDpia({
    required String orgId,
    required String processingActivity,
    required String riskLevel,
    required String status,
    String? dueDate,
  }) async {
    await _client.from('dpia_assessments').insert({
      'org_id': orgId,
      'processing_activity': processingActivity,
      'risk_level': riskLevel,
      'status': status,
      'due_date': dueDate,
    });
  }

  Future<void> upsertRetentionPolicy({
    required String orgId,
    required String dataClass,
    required int retentionDays,
    required String actionOnExpiry,
    required bool enabled,
  }) async {
    final rows = await _client
        .from('retention_policies')
        .select('id')
        .eq('org_id', orgId)
        .eq('data_class', dataClass)
        .limit(1);
    if (rows is List && rows.isNotEmpty) {
      await _client.from('retention_policies').update({
        'retention_days': retentionDays,
        'action_on_expiry': actionOnExpiry,
        'enabled': enabled,
      }).eq('id', rows.first['id']);
      return;
    }
    await _client.from('retention_policies').insert({
      'org_id': orgId,
      'data_class': dataClass,
      'retention_days': retentionDays,
      'action_on_expiry': actionOnExpiry,
      'enabled': enabled,
    });
  }

  Future<void> logCriticalAction({
    required String orgId,
    required String actionType,
    required String targetResource,
    required String severity,
    Map<String, dynamic>? metadata,
  }) async {
    await _client.rpc('log_compliance_audit', params: {
      'p_org_id': orgId,
      'p_action_type': actionType,
      'p_target_resource': targetResource,
      'p_severity': severity,
      'p_metadata': metadata ?? <String, dynamic>{},
    });
  }

  Future<void> createIncident({
    required String orgId,
    required String title,
    required String severity,
    required String description,
  }) async {
    await _client.from('incident_alerts').insert({
      'org_id': orgId,
      'title': title,
      'severity': severity,
      'description': description,
      'status': 'open',
    });
  }

  Future<void> resolveIncident({
    required String incidentId,
  }) async {
    await _client.from('incident_alerts').update({
      'status': 'resolved',
      'resolved_at': DateTime.now().toIso8601String(),
    }).eq('id', incidentId);
  }
}
