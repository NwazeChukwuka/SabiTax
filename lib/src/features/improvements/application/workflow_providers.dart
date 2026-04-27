import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sabi_tax/src/features/auth/application/auth_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Provider;

class WorkflowRequestRecord {
  final String id;
  final String workflowType;
  final String title;
  final String ownerRole;
  final String status;
  final String? dueAt;
  final String createdAt;

  const WorkflowRequestRecord({
    required this.id,
    required this.workflowType,
    required this.title,
    required this.ownerRole,
    required this.status,
    required this.createdAt,
    this.dueAt,
  });

  factory WorkflowRequestRecord.fromMap(Map<String, dynamic> map) {
    return WorkflowRequestRecord(
      id: map['id']?.toString() ?? '',
      workflowType: map['workflow_type']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      ownerRole: map['owner_role']?.toString() ?? 'accountant',
      status: map['status']?.toString() ?? 'pending',
      dueAt: map['due_at']?.toString(),
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}

class TaskInboxRecord {
  final String id;
  final String title;
  final String? description;
  final String ownerRole;
  final String priority;
  final String status;
  final String slaDueAt;
  final String createdAt;

  const TaskInboxRecord({
    required this.id,
    required this.title,
    required this.ownerRole,
    required this.priority,
    required this.status,
    required this.slaDueAt,
    required this.createdAt,
    this.description,
  });

  factory TaskInboxRecord.fromMap(Map<String, dynamic> map) {
    return TaskInboxRecord(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      description: map['description']?.toString(),
      ownerRole: map['owner_role']?.toString() ?? 'accountant',
      priority: map['priority']?.toString() ?? 'medium',
      status: map['status']?.toString() ?? 'open',
      slaDueAt: map['sla_due_at']?.toString() ?? '',
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}

final workflowRefreshProvider = StateProvider<int>((ref) => 0);

final workflowRequestsProvider = FutureProvider<List<WorkflowRequestRecord>>((ref) async {
  ref.watch(workflowRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('workflow_requests')
      .select('id, workflow_type, title, owner_role, status, due_at, created_at')
      .eq('org_id', orgId)
      .order('created_at', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) => WorkflowRequestRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final taskInboxProvider = FutureProvider<List<TaskInboxRecord>>((ref) async {
  ref.watch(workflowRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('task_inbox')
      .select('id, title, description, owner_role, priority, status, sla_due_at, created_at')
      .eq('org_id', orgId)
      .order('sla_due_at', ascending: true);
  if (rows is! List) return const [];
  return rows
      .map((row) => TaskInboxRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final workflowServiceProvider = Provider<WorkflowService>((ref) {
  return WorkflowService(ref.read(supabaseClientProvider));
});

class WorkflowService {
  WorkflowService(this._client);
  final SupabaseClient _client;

  Future<String> _requireRoleForOrg({
    required String orgId,
    required Set<String> allowedRoles,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw Exception('No authenticated user.');
    final rows = await _client
        .from('profiles')
        .select('org_id, role')
        .eq('id', userId)
        .limit(1);
    if (rows is! List || rows.isEmpty) {
      throw Exception('Profile not found.');
    }
    final row = Map<String, dynamic>.from(rows.first as Map);
    final role = row['role']?.toString() ?? '';
    final profileOrgId = row['org_id']?.toString() ?? '';
    if (profileOrgId != orgId || !allowedRoles.contains(role)) {
      throw Exception('You do not have permission to perform this action.');
    }
    return userId;
  }

  Future<void> _logAudit({
    required String orgId,
    required String actionType,
    required String targetResource,
    required String severity,
    required Map<String, dynamic> metadata,
    required String createdBy,
  }) async {
    await _client.from('compliance_audit_logs').insert({
      'org_id': orgId,
      'action_type': actionType,
      'target_resource': targetResource,
      'severity': severity,
      'metadata': metadata,
      'created_by': createdBy,
    });
  }

  Future<void> createWorkflowRequest({
    required String orgId,
    required String workflowType,
    required String title,
    required String ownerRole,
    required String createdBy,
    String? dueAt,
  }) async {
    final actorId = await _requireRoleForOrg(
      orgId: orgId,
      allowedRoles: const {'owner', 'admin', 'accountant'},
    );
    final rows = await _client
        .from('workflow_requests')
        .insert({
          'org_id': orgId,
          'workflow_type': workflowType,
          'title': title,
          'owner_role': ownerRole,
          'created_by': createdBy,
          'status': 'pending',
          'due_at': dueAt,
        })
        .select('id')
        .limit(1);
    final workflowId = (rows as List).first['id']?.toString();
    if (workflowId == null) return;
    final sla = DateTime.now().add(const Duration(hours: 24));
    await _client.from('task_inbox').insert({
      'org_id': orgId,
      'workflow_request_id': workflowId,
      'title': 'Approval: $title',
      'description': 'Review and action required for $workflowType workflow.',
      'owner_role': ownerRole,
      'priority': 'high',
      'status': 'open',
      'sla_due_at': sla.toIso8601String(),
    });
    await _logAudit(
      orgId: orgId,
      actionType: 'workflow_request_created',
      targetResource: 'workflow_requests',
      severity: 'medium',
      metadata: {
        'workflow_type': workflowType,
        'title': title,
        'owner_role': ownerRole,
        'workflow_id': workflowId,
      },
      createdBy: actorId,
    );
  }

  Future<void> setWorkflowStatus({
    required String workflowId,
    required String status,
    required String reviewerId,
  }) async {
    final rows = await _client
        .from('workflow_requests')
        .select('org_id, status')
        .eq('id', workflowId)
        .limit(1);
    if (rows is! List || rows.isEmpty) {
      throw Exception('Workflow request not found.');
    }
    final row = Map<String, dynamic>.from(rows.first as Map);
    final orgId = row['org_id']?.toString() ?? '';
    final previousStatus = row['status']?.toString() ?? '';
    await _requireRoleForOrg(
      orgId: orgId,
      allowedRoles: const {'owner', 'admin'},
    );
    await _client.from('workflow_requests').update({
      'status': status,
      'reviewed_at': DateTime.now().toIso8601String(),
      'reviewed_by': reviewerId,
    }).eq('id', workflowId);
    await _logAudit(
      orgId: orgId,
      actionType: 'workflow_status_changed',
      targetResource: 'workflow_requests',
      severity: status == 'rejected' ? 'high' : 'medium',
      metadata: {
        'workflow_id': workflowId,
        'from_status': previousStatus,
        'to_status': status,
      },
      createdBy: reviewerId,
    );
  }

  Future<void> setTaskStatus({
    required String taskId,
    required String status,
  }) async {
    final rows = await _client
        .from('task_inbox')
        .select('org_id, status')
        .eq('id', taskId)
        .limit(1);
    if (rows is! List || rows.isEmpty) {
      throw Exception('Task not found.');
    }
    final row = Map<String, dynamic>.from(rows.first as Map);
    final orgId = row['org_id']?.toString() ?? '';
    final previousStatus = row['status']?.toString() ?? '';
    final actorId = await _requireRoleForOrg(
      orgId: orgId,
      allowedRoles: const {'owner', 'admin', 'accountant', 'employee', 'agent'},
    );
    await _client.from('task_inbox').update({
      'status': status,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', taskId);
    await _logAudit(
      orgId: orgId,
      actionType: 'task_status_changed',
      targetResource: 'task_inbox',
      severity: 'low',
      metadata: {
        'task_id': taskId,
        'from_status': previousStatus,
        'to_status': status,
      },
      createdBy: actorId,
    );
  }
}
