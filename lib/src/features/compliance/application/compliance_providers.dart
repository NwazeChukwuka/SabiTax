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
  final String? ownerUserId;
  final String escalationLevel;

  const DpiaRecord({
    required this.id,
    required this.processingActivity,
    required this.riskLevel,
    required this.status,
    this.ownerUserId,
    this.escalationLevel = 'normal',
    this.dueDate,
  });

  factory DpiaRecord.fromMap(Map<String, dynamic> map) {
    return DpiaRecord(
      id: map['id']?.toString() ?? '',
      processingActivity: map['processing_activity']?.toString() ?? '',
      riskLevel: map['risk_level']?.toString() ?? 'medium',
      status: map['status']?.toString() ?? 'draft',
      ownerUserId: map['owner_user_id']?.toString(),
      escalationLevel: map['escalation_level']?.toString() ?? 'normal',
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
  final String? createdBy;
  final Map<String, dynamic> metadata;

  const ComplianceAuditRecord({
    required this.id,
    required this.actionType,
    required this.targetResource,
    required this.severity,
    required this.createdAt,
    this.createdBy,
    this.metadata = const {},
  });

  factory ComplianceAuditRecord.fromMap(Map<String, dynamic> map) {
    return ComplianceAuditRecord(
      id: map['id']?.toString() ?? '',
      actionType: map['action_type']?.toString() ?? '',
      targetResource: map['target_resource']?.toString() ?? '',
      severity: map['severity']?.toString() ?? 'medium',
      createdAt: map['created_at']?.toString() ?? '',
      createdBy: map['created_by']?.toString(),
      metadata: Map<String, dynamic>.from((map['metadata'] as Map?) ?? const {}),
    );
  }
}

class ComplianceExceptionRecord {
  final String id;
  final String resourceType;
  final String? resourceId;
  final String reason;
  final String status;
  final String? requestedBy;
  final String? approvedBy;
  final String? approvedAt;
  final String? expiresAt;
  final String createdAt;

  const ComplianceExceptionRecord({
    required this.id,
    required this.resourceType,
    required this.reason,
    required this.status,
    required this.createdAt,
    this.resourceId,
    this.requestedBy,
    this.approvedBy,
    this.approvedAt,
    this.expiresAt,
  });

  factory ComplianceExceptionRecord.fromMap(Map<String, dynamic> map) {
    return ComplianceExceptionRecord(
      id: map['id']?.toString() ?? '',
      resourceType: map['resource_type']?.toString() ?? '',
      resourceId: map['resource_id']?.toString(),
      reason: map['reason']?.toString() ?? '',
      status: map['status']?.toString() ?? 'pending',
      requestedBy: map['requested_by']?.toString(),
      approvedBy: map['approved_by']?.toString(),
      approvedAt: map['approved_at']?.toString(),
      expiresAt: map['expires_at']?.toString(),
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
  final String? ownerUserId;
  final String escalationLevel;

  const IncidentAlertRecord({
    required this.id,
    required this.title,
    required this.severity,
    required this.status,
    required this.createdAt,
    this.ownerUserId,
    this.escalationLevel = 'normal',
  });

  factory IncidentAlertRecord.fromMap(Map<String, dynamic> map) {
    return IncidentAlertRecord(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      severity: map['severity']?.toString() ?? 'medium',
      status: map['status']?.toString() ?? 'open',
      createdAt: map['created_at']?.toString() ?? '',
      ownerUserId: map['owner_user_id']?.toString(),
      escalationLevel: map['escalation_level']?.toString() ?? 'normal',
    );
  }
}

class ComplianceSummary {
  final int consents;
  final int openDpia;
  final int retentionPolicies;
  final int openIncidents;
  final int healthScore;
  final int healthDelta;

  const ComplianceSummary({
    required this.consents,
    required this.openDpia,
    required this.retentionPolicies,
    required this.openIncidents,
    required this.healthScore,
    required this.healthDelta,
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
      .select('id, processing_activity, risk_level, status, due_date, owner_user_id, escalation_level')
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
      .select('id, action_type, target_resource, severity, created_at, created_by, metadata')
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
      .select('id, title, severity, status, created_at, owner_user_id, escalation_level')
      .eq('org_id', orgId)
      .order('created_at', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) => IncidentAlertRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final complianceExceptionsProvider =
    FutureProvider<List<ComplianceExceptionRecord>>((ref) async {
  ref.watch(complianceRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('compliance_exceptions')
      .select(
          'id, resource_type, resource_id, reason, status, requested_by, approved_by, approved_at, expires_at, created_at')
      .eq('org_id', orgId)
      .order('created_at', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) => ComplianceExceptionRecord.fromMap(
          Map<String, dynamic>.from(row as Map)))
      .toList();
});

final complianceSummaryProvider = FutureProvider<ComplianceSummary>((ref) async {
  final consents = await ref.watch(ndpaConsentsProvider.future);
  final dpia = await ref.watch(dpiaAssessmentsProvider.future);
  final retention = await ref.watch(retentionPoliciesProvider.future);
  final incidents = await ref.watch(incidentAlertsProvider.future);
  final now = DateTime.now();
  final openDpiaCount = dpia.where((d) => d.status != 'approved').length;
  final openIncidentCount = incidents.where((i) => i.status != 'resolved').length;
  final overdueDpia = dpia.where((d) {
    if (d.dueDate == null || d.dueDate!.isEmpty || d.status == 'approved') return false;
    final due = DateTime.tryParse(d.dueDate!);
    return due != null && DateTime(due.year, due.month, due.day).isBefore(DateTime(now.year, now.month, now.day));
  }).length;
  final criticalIncidents = incidents.where(
      (i) => i.status != 'resolved' && (i.severity == 'high' || i.severity == 'critical')).length;
  final disabledPolicies = retention.where((r) => !r.enabled).length;
  final missingConsentPenalty = consents.isEmpty ? 10 : 0;
  final scoreRaw = 100 -
      (openDpiaCount * 4) -
      (openIncidentCount * 5) -
      (overdueDpia * 8) -
      (criticalIncidents * 10) -
      (disabledPolicies * 2) -
      missingConsentPenalty;
  final healthScore = scoreRaw.clamp(0, 100).toInt();
  final healthDelta = -(overdueDpia * 2 + criticalIncidents * 3);
  return ComplianceSummary(
    consents: consents.length,
    openDpia: openDpiaCount,
    retentionPolicies: retention.where((r) => r.enabled).length,
    openIncidents: openIncidentCount,
    healthScore: healthScore,
    healthDelta: healthDelta,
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
    String? ownerUserId,
    String? dueDate,
  }) async {
    await _client.from('dpia_assessments').insert({
      'org_id': orgId,
      'processing_activity': processingActivity,
      'risk_level': riskLevel,
      'status': status,
      'owner_user_id': ownerUserId,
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
    String? ownerUserId,
  }) async {
    await _client.from('incident_alerts').insert({
      'org_id': orgId,
      'title': title,
      'severity': severity,
      'description': description,
      'owner_user_id': ownerUserId,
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

  Future<int> runComplianceEscalation({
    required String orgId,
  }) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var changes = 0;

    final dpiaRows = await _client
        .from('dpia_assessments')
        .select('id, status, due_date, escalation_level')
        .eq('org_id', orgId);
    if (dpiaRows is List) {
      for (final raw in dpiaRows) {
        final row = Map<String, dynamic>.from(raw as Map);
        final id = row['id']?.toString();
        final status = row['status']?.toString() ?? '';
        final dueRaw = row['due_date']?.toString();
        final current = row['escalation_level']?.toString() ?? 'normal';
        if (id == null || status == 'approved' || dueRaw == null || dueRaw.isEmpty) continue;
        final due = DateTime.tryParse(dueRaw);
        if (due == null) continue;
        final dueDate = DateTime(due.year, due.month, due.day);
        final days = dueDate.difference(today).inDays;
        String next = 'normal';
        if (days <= 3) {
          next = 'critical';
        } else if (days <= 7) {
          next = 'high';
        }
        if (next == current) continue;
        await _client
            .from('dpia_assessments')
            .update({'escalation_level': next}).eq('id', id);
        await logCriticalAction(
          orgId: orgId,
          actionType: 'dpia_escalation_auto',
          targetResource: 'dpia_assessments',
          severity: next == 'critical' ? 'critical' : 'high',
          metadata: {'dpia_id': id, 'previous': current, 'next': next},
        );
        changes++;
      }
    }

    final incidentRows = await _client
        .from('incident_alerts')
        .select('id, status, created_at, escalation_level, severity')
        .eq('org_id', orgId);
    if (incidentRows is List) {
      for (final raw in incidentRows) {
        final row = Map<String, dynamic>.from(raw as Map);
        final id = row['id']?.toString();
        final status = row['status']?.toString() ?? '';
        final createdRaw = row['created_at']?.toString();
        final current = row['escalation_level']?.toString() ?? 'normal';
        if (id == null || status == 'resolved' || createdRaw == null || createdRaw.isEmpty) continue;
        final createdAt = DateTime.tryParse(createdRaw);
        if (createdAt == null) continue;
        final ageDays = DateTime(now.year, now.month, now.day)
            .difference(DateTime(createdAt.year, createdAt.month, createdAt.day))
            .inDays;
        String next = row['severity']?.toString() == 'critical' ? 'critical' : 'normal';
        if (ageDays >= 3 && next != 'critical') next = 'high';
        if (ageDays >= 7) next = 'critical';
        if (next == current) continue;
        await _client
            .from('incident_alerts')
            .update({'escalation_level': next}).eq('id', id);
        await logCriticalAction(
          orgId: orgId,
          actionType: 'incident_escalation_auto',
          targetResource: 'incident_alerts',
          severity: next == 'critical' ? 'critical' : 'high',
          metadata: {'incident_id': id, 'previous': current, 'next': next},
        );
        changes++;
      }
    }
    return changes;
  }

  Future<void> createComplianceException({
    required String orgId,
    required String resourceType,
    required String reason,
    String? resourceId,
    DateTime? expiresAt,
  }) async {
    await _client.from('compliance_exceptions').insert({
      'org_id': orgId,
      'resource_type': resourceType,
      'resource_id': resourceId,
      'reason': reason,
      'requested_by': _client.auth.currentUser?.id,
      'status': 'pending',
      'expires_at': expiresAt?.toUtc().toIso8601String(),
    });
  }

  Future<void> updateComplianceExceptionStatus({
    required String exceptionId,
    required String status,
  }) async {
    final payload = <String, dynamic>{'status': status};
    if (status == 'approved' || status == 'rejected') {
      payload['approved_by'] = _client.auth.currentUser?.id;
      payload['approved_at'] = DateTime.now().toUtc().toIso8601String();
    }
    await _client.from('compliance_exceptions').update(payload).eq('id', exceptionId);
  }
}
