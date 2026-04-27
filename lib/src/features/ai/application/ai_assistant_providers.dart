import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sabi_tax/src/features/auth/application/auth_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Provider;

class AiConversationRecord {
  final String id;
  final String title;
  final String? lastMessageAt;
  final bool pinned;
  final bool archived;
  final String createdAt;

  const AiConversationRecord({
    required this.id,
    required this.title,
    this.lastMessageAt,
    required this.pinned,
    required this.archived,
    required this.createdAt,
  });

  factory AiConversationRecord.fromMap(Map<String, dynamic> map) {
    return AiConversationRecord(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? 'New chat',
      lastMessageAt: map['last_message_at']?.toString(),
      pinned: map['pinned'] == true,
      archived: map['archived'] == true,
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}

class AiMessageRecord {
  final String id;
  final String conversationId;
  final String role;
  final String content;
  final String? modelName;
  final double? confidenceScore;
  final List<String> citations;
  final String createdAt;

  const AiMessageRecord({
    required this.id,
    required this.conversationId,
    required this.role,
    required this.content,
    this.modelName,
    this.confidenceScore,
    required this.citations,
    required this.createdAt,
  });

  factory AiMessageRecord.fromMap(Map<String, dynamic> map) {
    final rawCitations = map['citations'];
    final citations = <String>[];
    if (rawCitations is List) {
      for (final item in rawCitations) {
        final value = item?.toString();
        if (value != null && value.isNotEmpty) {
          citations.add(value);
        }
      }
    }
    return AiMessageRecord(
      id: map['id']?.toString() ?? '',
      conversationId: map['conversation_id']?.toString() ?? '',
      role: map['role']?.toString() ?? 'assistant',
      content: map['content']?.toString() ?? '',
      modelName: map['model_name']?.toString(),
      confidenceScore: (map['confidence_score'] as num?)?.toDouble(),
      citations: citations,
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}

class AiUsageMetricRecord {
  final String id;
  final String modelName;
  final int promptChars;
  final int responseChars;
  final int estimatedTokens;
  final int latencyMs;
  final String createdAt;

  const AiUsageMetricRecord({
    required this.id,
    required this.modelName,
    required this.promptChars,
    required this.responseChars,
    required this.estimatedTokens,
    required this.latencyMs,
    required this.createdAt,
  });

  factory AiUsageMetricRecord.fromMap(Map<String, dynamic> map) {
    return AiUsageMetricRecord(
      id: map['id']?.toString() ?? '',
      modelName: map['model_name']?.toString() ?? 'unknown',
      promptChars: (map['prompt_chars'] as num?)?.toInt() ?? 0,
      responseChars: (map['response_chars'] as num?)?.toInt() ?? 0,
      estimatedTokens: (map['estimated_tokens'] as num?)?.toInt() ?? 0,
      latencyMs: (map['latency_ms'] as num?)?.toInt() ?? 0,
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}

class AiGovernanceSettingsRecord {
  final String id;
  final int retentionDaysDefault;
  final int costCapNgnMonthly;
  final int alertThresholdPercent;
  final bool aiEnabled;
  final String createdAt;

  const AiGovernanceSettingsRecord({
    required this.id,
    required this.retentionDaysDefault,
    required this.costCapNgnMonthly,
    required this.alertThresholdPercent,
    required this.aiEnabled,
    required this.createdAt,
  });

  factory AiGovernanceSettingsRecord.fromMap(Map<String, dynamic> map) {
    return AiGovernanceSettingsRecord(
      id: map['id']?.toString() ?? '',
      retentionDaysDefault: (map['retention_days_default'] as num?)?.toInt() ?? 30,
      costCapNgnMonthly: (map['cost_cap_ngn_monthly'] as num?)?.toInt() ?? 10000,
      alertThresholdPercent:
          (map['alert_threshold_percent'] as num?)?.toInt() ?? 80,
      aiEnabled: map['ai_enabled'] != false,
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}

final aiRefreshProvider = StateProvider<int>((ref) => 0);

final aiConversationsProvider = FutureProvider<List<AiConversationRecord>>((ref) async {
  ref.watch(aiRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  final user = ref.watch(currentUserProvider);
  if (orgId == null || user == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('ai_conversations')
      .select('id, title, last_message_at, pinned, archived, created_at')
      .eq('org_id', orgId)
      .eq('user_id', user.id)
      .eq('archived', false)
      .order('pinned', ascending: false)
      .order('last_message_at', ascending: false)
      .order('created_at', ascending: false)
      .limit(30);
  if (rows is! List) return const [];
  return rows
      .map((row) => AiConversationRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final aiArchivedConversationsProvider =
    FutureProvider<List<AiConversationRecord>>((ref) async {
  ref.watch(aiRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  final user = ref.watch(currentUserProvider);
  if (orgId == null || user == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('ai_conversations')
      .select('id, title, last_message_at, pinned, archived, created_at')
      .eq('org_id', orgId)
      .eq('user_id', user.id)
      .eq('archived', true)
      .order('created_at', ascending: false)
      .limit(50);
  if (rows is! List) return const [];
  return rows
      .map((row) => AiConversationRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final aiMessagesByConversationProvider =
    FutureProvider.family<List<AiMessageRecord>, String>((ref, conversationId) async {
  ref.watch(aiRefreshProvider);
  if (conversationId.isEmpty) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('ai_messages')
      .select(
          'id, conversation_id, role, content, model_name, confidence_score, citations, created_at')
      .eq('conversation_id', conversationId)
      .order('created_at', ascending: true)
      .limit(200);
  if (rows is! List) return const [];
  return rows
      .map((row) => AiMessageRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final aiUsageMetricsProvider = FutureProvider<List<AiUsageMetricRecord>>((ref) async {
  ref.watch(aiRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  final user = ref.watch(currentUserProvider);
  if (orgId == null || user == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('ai_usage_metrics')
      .select(
          'id, model_name, prompt_chars, response_chars, estimated_tokens, latency_ms, created_at')
      .eq('org_id', orgId)
      .eq('user_id', user.id)
      .order('created_at', ascending: false)
      .limit(200);
  if (rows is! List) return const [];
  return rows
      .map((row) =>
          AiUsageMetricRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final aiGovernanceSettingsProvider =
    FutureProvider<AiGovernanceSettingsRecord?>((ref) async {
  ref.watch(aiRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return null;
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('ai_governance_settings')
      .select(
          'id, retention_days_default, cost_cap_ngn_monthly, alert_threshold_percent, ai_enabled, created_at')
      .eq('org_id', orgId)
      .limit(1);
  if (rows is! List || rows.isEmpty) return null;
  return AiGovernanceSettingsRecord.fromMap(
      Map<String, dynamic>.from(rows.first as Map));
});

final aiAssistantServiceProvider = Provider<AiAssistantService>((ref) {
  return AiAssistantService(ref.read(supabaseClientProvider));
});

class AiAssistantService {
  AiAssistantService(this._client);
  final SupabaseClient _client;

  Future<String> createConversation({
    required String orgId,
    required String userId,
    required String title,
  }) async {
    final rows = await _client
        .from('ai_conversations')
        .insert({
          'org_id': orgId,
          'user_id': userId,
          'title': title.trim().isEmpty ? 'New chat' : title.trim(),
        })
        .select('id')
        .limit(1);
    if (rows is List && rows.isNotEmpty) {
      return rows.first['id']?.toString() ?? '';
    }
    throw Exception('Could not create conversation.');
  }

  Future<void> archiveConversation({
    required String conversationId,
  }) async {
    await _client
        .from('ai_conversations')
        .update({'archived': true}).eq('id', conversationId);
  }

  Future<void> restoreConversation({
    required String conversationId,
  }) async {
    await _client
        .from('ai_conversations')
        .update({'archived': false}).eq('id', conversationId);
  }

  Future<void> togglePinnedConversation({
    required String conversationId,
    required bool pinned,
  }) async {
    await _client
        .from('ai_conversations')
        .update({'pinned': pinned}).eq('id', conversationId);
  }

  Future<void> sendMessage({
    required String orgId,
    required String userId,
    required String conversationId,
    required String content,
  }) async {
    final prompt = content.trim();
    if (prompt.isEmpty) throw Exception('Message cannot be empty.');
    final role = await _resolveUserRole(userId: userId);
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await _client.from('ai_messages').insert({
      'org_id': orgId,
      'conversation_id': conversationId,
      'role': 'user',
      'content': prompt,
      'model_name': null,
      'citations': const <String>[],
    });

    final (summary, liabilitiesCount, invoiceCount, transactionCount) =
        await _buildGroundedSummary(orgId: orgId, role: role);
    final citations = <String>[
      'tax_liabilities',
      'invoices',
      'transactions',
      'generated_at:$nowIso',
      'grounding:org_records',
    ];
    final confidenceScore = _calculateConfidenceScore(
      prompt: prompt,
      liabilitiesCount: liabilitiesCount,
      invoiceCount: invoiceCount,
      transactionCount: transactionCount,
    );
    final reply =
        'Here is a grounded summary from your SabiTax data:\n\n$summary\n\n'
        'Confidence: ${(confidenceScore * 100).toStringAsFixed(0)}%\n\n'
        'This guidance is informational and should be reviewed before filing.';
    await _client.from('ai_messages').insert({
      'org_id': orgId,
      'conversation_id': conversationId,
      'role': 'assistant',
      'content': reply,
      'model_name': 'sabitax-grounded-v1',
      'confidence_score': confidenceScore,
      'citations': citations,
    });

    await _client.from('ai_usage_metrics').insert({
      'org_id': orgId,
      'user_id': userId,
      'conversation_id': conversationId,
      'model_name': 'sabitax-grounded-v1',
      'prompt_chars': prompt.length,
      'response_chars': reply.length,
      'estimated_tokens': ((prompt.length + reply.length) / 4).round(),
      'latency_ms': 200,
    });

    await _client.from('compliance_audit_logs').insert({
      'org_id': orgId,
      'action_type': 'ai_assistant_message_sent',
      'target_resource': 'ai_messages',
      'severity': 'low',
      'metadata': {
        'conversation_id': conversationId,
        'prompt_preview': prompt.substring(0, prompt.length > 120 ? 120 : prompt.length),
        'citations': citations,
        'confidence_score': confidenceScore,
        'role_scope': role,
      },
      'created_by': userId,
    });

    await _client.from('ai_conversations').update({
      'last_message_at': nowIso,
    }).eq('id', conversationId);
  }

  Future<(String, int, int, int)> _buildGroundedSummary({
    required String orgId,
    required String role,
  }) async {
    final liabilitiesRows = await _client
        .from('tax_liabilities')
        .select('status, amount_due, due_date, tax_type')
        .eq('org_id', orgId)
        .limit(300);
    final invoicesRows = await _client
        .from('invoices')
        .select('status, issue_date, due_date, total_amount, balance_due')
        .eq('org_id', orgId)
        .limit(300);
    final txRows = (role == 'owner' || role == 'admin' || role == 'accountant')
        ? await _client
            .from('transactions')
            .select('type, amount, date')
            .eq('org_id', orgId)
            .limit(500)
        : const [];

    final liabilities = liabilitiesRows is List ? liabilitiesRows : const [];
    final invoices = invoicesRows is List ? invoicesRows : const [];
    final txs = txRows is List ? txRows : const [];

    double totalLiability = 0;
    int openLiabilities = 0;
    for (final row in liabilities) {
      final map = Map<String, dynamic>.from(row as Map);
      totalLiability += (map['amount_due'] as num?)?.toDouble() ?? 0;
      final status = map['status']?.toString() ?? '';
      if (!(status == 'paid' || status == 'acknowledged')) openLiabilities++;
    }

    double outstandingInvoices = 0;
    int overdueInvoices = 0;
    final now = DateTime.now();
    for (final row in invoices) {
      final map = Map<String, dynamic>.from(row as Map);
      final due = DateTime.tryParse(map['due_date']?.toString() ?? '');
      final balance = (map['balance_due'] as num?)?.toDouble() ?? 0;
      outstandingInvoices += balance;
      if (due != null && due.isBefore(now) && balance > 0) overdueInvoices++;
    }

    double credits = 0;
    double debits = 0;
    for (final row in txs) {
      final map = Map<String, dynamic>.from(row as Map);
      final amount = (map['amount'] as num?)?.toDouble() ?? 0;
      if ((map['type']?.toString() ?? '') == 'credit') {
        credits += amount;
      } else {
        debits += amount;
      }
    }

    final summary =
        '- Open tax liabilities: $openLiabilities items, total NGN ${totalLiability.toStringAsFixed(2)}\n'
        '- Outstanding invoice balances: NGN ${outstandingInvoices.toStringAsFixed(2)} (overdue invoices: $overdueInvoices)\n'
        '- Ledger flow: credits NGN ${credits.toStringAsFixed(2)}, debits NGN ${debits.toStringAsFixed(2)}';
    return (summary, liabilities.length, invoices.length, txs.length);
  }

  Future<String> _resolveUserRole({
    required String userId,
  }) async {
    final rows = await _client
        .from('profiles')
        .select('role')
        .eq('id', userId)
        .limit(1);
    if (rows is List && rows.isNotEmpty) {
      return rows.first['role']?.toString() ?? 'employee';
    }
    return 'employee';
  }

  double _calculateConfidenceScore({
    required String prompt,
    required int liabilitiesCount,
    required int invoiceCount,
    required int transactionCount,
  }) {
    double score = 0.55;
    if (prompt.length >= 12) score += 0.08;
    if (liabilitiesCount > 0) score += 0.12;
    if (invoiceCount > 0) score += 0.12;
    if (transactionCount > 0) score += 0.10;
    if (transactionCount > 30) score += 0.05;
    if (score > 0.95) return 0.95;
    return score;
  }

  Future<void> escalateToHumanExpert({
    required String orgId,
    required String conversationId,
    required String summary,
  }) async {
    final userId = _client.auth.currentUser?.id;
    final workflowRows = await _client
        .from('workflow_requests')
        .insert({
          'org_id': orgId,
          'workflow_type': 'settings',
          'title': 'AI escalation: human expert review required',
          'payload': {
            'source': 'ai_assistant',
            'conversation_id': conversationId,
            'summary': summary,
          },
          'owner_role': 'admin',
          'status': 'pending',
          'created_by': userId,
          'due_at': DateTime.now().toUtc().add(const Duration(days: 1)).toIso8601String(),
        })
        .select('id')
        .limit(1);
    final workflowId = workflowRows is List && workflowRows.isNotEmpty
        ? workflowRows.first['id']?.toString()
        : null;
    if (workflowId != null && workflowId.isNotEmpty) {
      await _client.from('task_inbox').insert({
        'org_id': orgId,
        'workflow_request_id': workflowId,
        'title': 'Review AI escalation and advise taxpayer',
        'description': summary,
        'owner_role': 'admin',
        'priority': 'high',
        'status': 'open',
        'sla_due_at':
            DateTime.now().toUtc().add(const Duration(hours: 24)).toIso8601String(),
      });
    }
    await _client.from('compliance_audit_logs').insert({
      'org_id': orgId,
      'action_type': 'ai_escalation_created',
      'target_resource': 'workflow_requests',
      'severity': 'high',
      'metadata': {
        'conversation_id': conversationId,
        'workflow_request_id': workflowId,
      },
      'created_by': userId,
    });
  }

  Future<int> pruneOldConversations({
    required String orgId,
    required String userId,
    required int retentionDays,
  }) async {
    final cutoff = DateTime.now()
        .toUtc()
        .subtract(Duration(days: retentionDays))
        .toIso8601String();
    final rows = await _client
        .from('ai_conversations')
        .select('id, created_at')
        .eq('org_id', orgId)
        .eq('user_id', userId)
        .eq('archived', true);
    if (rows is! List || rows.isEmpty) return 0;
    int deleted = 0;
    for (final row in rows) {
      final map = Map<String, dynamic>.from(row as Map);
      final createdAt = map['created_at']?.toString() ?? '';
      if (createdAt.isEmpty || createdAt.compareTo(cutoff) >= 0) continue;
      final id = map['id']?.toString();
      if (id == null || id.isEmpty) continue;
      await _client.from('ai_conversations').delete().eq('id', id);
      deleted++;
    }
    await _client.from('compliance_audit_logs').insert({
      'org_id': orgId,
      'action_type': 'ai_conversations_pruned',
      'target_resource': 'ai_conversations',
      'severity': 'medium',
      'metadata': {
        'retention_days': retentionDays,
        'deleted_count': deleted,
      },
      'created_by': userId,
    });
    return deleted;
  }

  Future<void> upsertGovernanceSettings({
    required String orgId,
    required int retentionDaysDefault,
    required int costCapNgnMonthly,
    required int alertThresholdPercent,
    required bool aiEnabled,
  }) async {
    await _client.from('ai_governance_settings').upsert({
      'org_id': orgId,
      'retention_days_default': retentionDaysDefault,
      'cost_cap_ngn_monthly': costCapNgnMonthly,
      'alert_threshold_percent': alertThresholdPercent,
      'ai_enabled': aiEnabled,
      'updated_by': _client.auth.currentUser?.id,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }
}
