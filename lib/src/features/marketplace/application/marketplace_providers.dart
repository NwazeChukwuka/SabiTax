import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sabi_tax/src/features/auth/application/auth_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Provider;
import 'dart:typed_data';

class MarketplaceAgentProfileRecord {
  const MarketplaceAgentProfileRecord({
    required this.id,
    required this.agentUserId,
    required this.displayName,
    required this.headline,
    required this.hourlyRateKobo,
    required this.currency,
    required this.verificationStatus,
    required this.ratingAverage,
    required this.ratingCount,
    required this.isPublic,
    required this.isActive,
    required this.isSabiTaxTeam,
    this.lastActiveAt,
  });

  final String id;
  final String agentUserId;
  final String displayName;
  final String headline;
  final int hourlyRateKobo;
  final String currency;
  final String verificationStatus;
  final double ratingAverage;
  final int ratingCount;
  final bool isPublic;
  final bool isActive;
  final bool isSabiTaxTeam;
  final String? lastActiveAt;

  factory MarketplaceAgentProfileRecord.fromMap(Map<String, dynamic> map) {
    return MarketplaceAgentProfileRecord(
      id: map['id']?.toString() ?? '',
      agentUserId: map['agent_user_id']?.toString() ?? '',
      displayName: map['display_name']?.toString() ?? '',
      headline: map['headline']?.toString() ?? '',
      hourlyRateKobo: (map['hourly_rate_kobo'] as num?)?.toInt() ?? 0,
      currency: map['currency']?.toString() ?? 'NGN',
      verificationStatus: map['verification_status']?.toString() ?? 'pending',
      ratingAverage: (map['rating_average'] as num?)?.toDouble() ?? 0,
      ratingCount: (map['rating_count'] as num?)?.toInt() ?? 0,
      isPublic: map['is_public'] == true,
      isActive: map['is_active'] == true,
      isSabiTaxTeam: map['is_sabitax_team'] == true,
      lastActiveAt: map['last_active_at']?.toString(),
    );
  }
}

class MarketplaceAgentContactRequestRecord {
  const MarketplaceAgentContactRequestRecord({
    required this.id,
    required this.requesterUserId,
    required this.targetAgentUserId,
    required this.status,
    required this.introMessage,
    required this.createdAt,
  });

  final String id;
  final String requesterUserId;
  final String targetAgentUserId;
  final String status;
  final String introMessage;
  final String createdAt;

  factory MarketplaceAgentContactRequestRecord.fromMap(
      Map<String, dynamic> map) {
    return MarketplaceAgentContactRequestRecord(
      id: map['id']?.toString() ?? '',
      requesterUserId: map['requester_user_id']?.toString() ?? '',
      targetAgentUserId: map['target_agent_user_id']?.toString() ?? '',
      status: map['status']?.toString() ?? 'pending',
      introMessage: map['intro_message']?.toString() ?? '',
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}

class MarketplaceClientRequestRecord {
  const MarketplaceClientRequestRecord({
    required this.id,
    required this.requesterUserId,
    required this.title,
    required this.description,
    required this.taxType,
    required this.status,
    required this.budgetMinKobo,
    required this.budgetMaxKobo,
    required this.currency,
    required this.visibility,
    required this.createdAt,
  });

  final String id;
  final String requesterUserId;
  final String title;
  final String description;
  final String taxType;
  final String status;
  final int budgetMinKobo;
  final int budgetMaxKobo;
  final String currency;
  final String visibility;
  final String createdAt;

  factory MarketplaceClientRequestRecord.fromMap(Map<String, dynamic> map) {
    return MarketplaceClientRequestRecord(
      id: map['id']?.toString() ?? '',
      requesterUserId: map['requester_user_id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      taxType: map['tax_type']?.toString() ?? 'general',
      status: map['status']?.toString() ?? 'open',
      budgetMinKobo: (map['budget_min_kobo'] as num?)?.toInt() ?? 0,
      budgetMaxKobo: (map['budget_max_kobo'] as num?)?.toInt() ?? 0,
      currency: map['currency']?.toString() ?? 'NGN',
      visibility: map['visibility']?.toString() ?? 'public',
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}

class MarketplaceEngagementRecord {
  const MarketplaceEngagementRecord({
    required this.id,
    required this.requestId,
    required this.clientUserId,
    required this.agentUserId,
    required this.status,
    required this.totalFeeKobo,
    required this.currency,
    required this.startedAt,
  });

  final String id;
  final String requestId;
  final String clientUserId;
  final String agentUserId;
  final String status;
  final int totalFeeKobo;
  final String currency;
  final String startedAt;

  factory MarketplaceEngagementRecord.fromMap(Map<String, dynamic> map) {
    return MarketplaceEngagementRecord(
      id: map['id']?.toString() ?? '',
      requestId: map['request_id']?.toString() ?? '',
      clientUserId: map['client_user_id']?.toString() ?? '',
      agentUserId: map['agent_user_id']?.toString() ?? '',
      status: map['status']?.toString() ?? 'active',
      totalFeeKobo: (map['total_fee_kobo'] as num?)?.toInt() ?? 0,
      currency: map['currency']?.toString() ?? 'NGN',
      startedAt: map['started_at']?.toString() ?? '',
    );
  }
}

class MarketplaceConversationRecord {
  const MarketplaceConversationRecord({
    required this.id,
    required this.engagementId,
    required this.channelType,
    required this.createdAt,
  });

  final String id;
  final String engagementId;
  final String channelType;
  final String createdAt;

  factory MarketplaceConversationRecord.fromMap(Map<String, dynamic> map) {
    return MarketplaceConversationRecord(
      id: map['id']?.toString() ?? '',
      engagementId: map['engagement_id']?.toString() ?? '',
      channelType: map['channel_type']?.toString() ?? 'in_app',
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}

class MarketplaceMessageRecord {
  const MarketplaceMessageRecord({
    required this.id,
    required this.conversationId,
    required this.senderUserId,
    required this.messageType,
    required this.body,
    required this.createdAt,
  });

  final String id;
  final String conversationId;
  final String senderUserId;
  final String messageType;
  final String body;
  final String createdAt;

  factory MarketplaceMessageRecord.fromMap(Map<String, dynamic> map) {
    return MarketplaceMessageRecord(
      id: map['id']?.toString() ?? '',
      conversationId: map['conversation_id']?.toString() ?? '',
      senderUserId: map['sender_user_id']?.toString() ?? '',
      messageType: map['message_type']?.toString() ?? 'text',
      body: map['body']?.toString() ?? '',
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}

class MarketplaceManagedAccountRecord {
  const MarketplaceManagedAccountRecord({
    required this.id,
    required this.engagementId,
    required this.agentUserId,
    required this.clientUserId,
    required this.accountName,
    required this.status,
    required this.nextDeadline,
  });

  final String id;
  final String engagementId;
  final String agentUserId;
  final String clientUserId;
  final String accountName;
  final String status;
  final String? nextDeadline;

  factory MarketplaceManagedAccountRecord.fromMap(Map<String, dynamic> map) {
    return MarketplaceManagedAccountRecord(
      id: map['id']?.toString() ?? '',
      engagementId: map['engagement_id']?.toString() ?? '',
      agentUserId: map['agent_user_id']?.toString() ?? '',
      clientUserId: map['client_user_id']?.toString() ?? '',
      accountName: map['account_name']?.toString() ?? '',
      status: map['status']?.toString() ?? 'active',
      nextDeadline: map['next_deadline']?.toString(),
    );
  }
}

class MarketplaceAbuseReportRecord {
  const MarketplaceAbuseReportRecord({
    required this.id,
    required this.reporterUserId,
    required this.targetUserId,
    required this.targetRequestId,
    required this.targetMessageId,
    required this.reason,
    required this.status,
    required this.resolutionNote,
    required this.createdAt,
  });

  final String id;
  final String reporterUserId;
  final String? targetUserId;
  final String? targetRequestId;
  final String? targetMessageId;
  final String reason;
  final String status;
  final String? resolutionNote;
  final String createdAt;

  factory MarketplaceAbuseReportRecord.fromMap(Map<String, dynamic> map) {
    return MarketplaceAbuseReportRecord(
      id: map['id']?.toString() ?? '',
      reporterUserId: map['reporter_user_id']?.toString() ?? '',
      targetUserId: map['target_user_id']?.toString(),
      targetRequestId: map['target_request_id']?.toString(),
      targetMessageId: map['target_message_id']?.toString(),
      reason: map['reason']?.toString() ?? '',
      status: map['status']?.toString() ?? 'open',
      resolutionNote: map['resolution_note']?.toString(),
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}

class MarketplaceUserTrustFlagRecord {
  const MarketplaceUserTrustFlagRecord({
    required this.id,
    required this.userId,
    required this.trustStatus,
    required this.kycLevel,
    required this.isBlocked,
    required this.notes,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String trustStatus;
  final String kycLevel;
  final bool isBlocked;
  final String? notes;
  final String updatedAt;

  factory MarketplaceUserTrustFlagRecord.fromMap(Map<String, dynamic> map) {
    return MarketplaceUserTrustFlagRecord(
      id: map['id']?.toString() ?? '',
      userId: map['user_id']?.toString() ?? '',
      trustStatus: map['trust_status']?.toString() ?? 'standard',
      kycLevel: map['kyc_level']?.toString() ?? 'none',
      isBlocked: map['is_blocked'] == true,
      notes: map['notes']?.toString(),
      updatedAt: map['updated_at']?.toString() ?? '',
    );
  }
}

class MarketplaceModerationAuditRecord {
  const MarketplaceModerationAuditRecord({
    required this.id,
    required this.actionType,
    required this.actorUserId,
    required this.targetUserId,
    required this.targetReportId,
    required this.metadata,
    required this.createdAt,
  });

  final String id;
  final String actionType;
  final String actorUserId;
  final String? targetUserId;
  final String? targetReportId;
  final Map<String, dynamic> metadata;
  final String createdAt;

  factory MarketplaceModerationAuditRecord.fromMap(Map<String, dynamic> map) {
    return MarketplaceModerationAuditRecord(
      id: map['id']?.toString() ?? '',
      actionType: map['action_type']?.toString() ?? '',
      actorUserId: map['actor_user_id']?.toString() ?? '',
      targetUserId: map['target_user_id']?.toString(),
      targetReportId: map['target_report_id']?.toString(),
      metadata: map['metadata'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(map['metadata'] as Map<String, dynamic>)
          : const {},
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}

final marketplaceRefreshProvider = StateProvider<int>((ref) => 0);
final marketplaceModerationStatusFilterProvider =
    StateProvider<String>((ref) => 'open');
final marketplaceModerationPageProvider = StateProvider<int>((ref) => 0);
final marketplaceModerationPageSizeProvider = StateProvider<int>((ref) => 20);
final marketplaceModerationSelectedUserProvider =
    StateProvider<String?>((ref) => null);

final marketplaceAgentProfilesProvider =
    FutureProvider<List<MarketplaceAgentProfileRecord>>((ref) async {
  ref.watch(marketplaceRefreshProvider);
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('marketplace_agent_profiles')
      .select(
          'id, agent_user_id, display_name, headline, hourly_rate_kobo, currency, verification_status, rating_average, rating_count, is_public, is_active, is_sabitax_team, last_active_at')
      .eq('is_public', true)
      .order('is_sabitax_team', ascending: false)
      .order('is_active', ascending: false)
      .order('rating_average', ascending: false);
  if (rows is! List) return const [];
  final list = rows
      .map((row) => MarketplaceAgentProfileRecord.fromMap(
          Map<String, dynamic>.from(row as Map)))
      .toList();
  final hasSabiTaxTeam = list.any((agent) => agent.isSabiTaxTeam);
  if (!hasSabiTaxTeam) {
    return [
      const MarketplaceAgentProfileRecord(
        id: 'sabitax-team',
        agentUserId: '',
        displayName: 'SabiTax Team',
        headline: 'Official SabiTax specialists for end-to-end filing support.',
        hourlyRateKobo: 0,
        currency: 'NGN',
        verificationStatus: 'verified',
        ratingAverage: 5,
        ratingCount: 0,
        isPublic: true,
        isActive: true,
        isSabiTaxTeam: true,
      ),
      ...list,
    ];
  }
  return list;
});

final marketplaceOpenRequestsProvider =
    FutureProvider<List<MarketplaceClientRequestRecord>>((ref) async {
  ref.watch(marketplaceRefreshProvider);
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('marketplace_client_requests')
      .select(
          'id, requester_user_id, title, description, tax_type, status, budget_min_kobo, budget_max_kobo, currency, visibility, created_at')
      .eq('status', 'open')
      .order('created_at', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) => MarketplaceClientRequestRecord.fromMap(
          Map<String, dynamic>.from(row as Map)))
      .toList();
});

final marketplaceMyRequestsProvider =
    FutureProvider<List<MarketplaceClientRequestRecord>>((ref) async {
  ref.watch(marketplaceRefreshProvider);
  final user = ref.watch(currentUserProvider);
  if (user == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('marketplace_client_requests')
      .select(
          'id, requester_user_id, title, description, tax_type, status, budget_min_kobo, budget_max_kobo, currency, visibility, created_at')
      .eq('requester_user_id', user.id)
      .order('created_at', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) => MarketplaceClientRequestRecord.fromMap(
          Map<String, dynamic>.from(row as Map)))
      .toList();
});

final marketplaceEngagementsProvider =
    FutureProvider<List<MarketplaceEngagementRecord>>((ref) async {
  ref.watch(marketplaceRefreshProvider);
  final user = ref.watch(currentUserProvider);
  if (user == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('marketplace_engagements')
      .select(
          'id, request_id, client_user_id, agent_user_id, status, total_fee_kobo, currency, started_at')
      .or('client_user_id.eq.${user.id},agent_user_id.eq.${user.id}')
      .order('started_at', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) => MarketplaceEngagementRecord.fromMap(
          Map<String, dynamic>.from(row as Map)))
      .toList();
});

final marketplaceManagedAccountsProvider =
    FutureProvider<List<MarketplaceManagedAccountRecord>>((ref) async {
  ref.watch(marketplaceRefreshProvider);
  final user = ref.watch(currentUserProvider);
  if (user == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('marketplace_managed_accounts')
      .select(
          'id, engagement_id, agent_user_id, client_user_id, account_name, status, next_deadline')
      .or('agent_user_id.eq.${user.id},client_user_id.eq.${user.id}')
      .order('created_at', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) => MarketplaceManagedAccountRecord.fromMap(
          Map<String, dynamic>.from(row as Map)))
      .toList();
});

final marketplaceConversationsProvider =
    FutureProvider<List<MarketplaceConversationRecord>>((ref) async {
  ref.watch(marketplaceRefreshProvider);
  final user = ref.watch(currentUserProvider);
  if (user == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('marketplace_conversation_participants')
      .select(
          'marketplace_conversations!inner(id, engagement_id, channel_type, created_at)')
      .eq('user_id', user.id)
      .order('created_at', ascending: false);
  if (rows is! List) return const [];
  return rows.map((row) {
    final map = Map<String, dynamic>.from(row as Map);
    final conversation =
        Map<String, dynamic>.from(map['marketplace_conversations'] as Map);
    return MarketplaceConversationRecord.fromMap(conversation);
  }).toList();
});

final marketplaceMessagesByConversationProvider =
    FutureProvider.family<List<MarketplaceMessageRecord>, String>(
        (ref, conversationId) async {
  ref.watch(marketplaceRefreshProvider);
  if (conversationId.isEmpty) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('marketplace_messages')
      .select(
          'id, conversation_id, sender_user_id, message_type, body, created_at')
      .eq('conversation_id', conversationId)
      .order('created_at', ascending: false)
      .limit(50);
  if (rows is! List) return const [];
  return rows
      .map((row) => MarketplaceMessageRecord.fromMap(
          Map<String, dynamic>.from(row as Map)))
      .toList();
});

final marketplaceLiveMessagesByConversationProvider =
    StreamProvider.family<List<MarketplaceMessageRecord>, String>(
        (ref, conversationId) {
  if (conversationId.isEmpty) {
    return Stream.value(const []);
  }
  final client = ref.watch(supabaseClientProvider);
  return client
      .from('marketplace_messages')
      .stream(primaryKey: ['id'])
      .eq('conversation_id', conversationId)
      .order('created_at')
      .map((rows) => rows
          .map((row) =>
              MarketplaceMessageRecord.fromMap(Map<String, dynamic>.from(row)))
          .toList());
});

final marketplaceIncomingAgentLeadsProvider =
    FutureProvider<List<MarketplaceAgentContactRequestRecord>>((ref) async {
  ref.watch(marketplaceRefreshProvider);
  final user = ref.watch(currentUserProvider);
  if (user == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('marketplace_agent_contact_requests')
      .select(
          'id, requester_user_id, target_agent_user_id, status, intro_message, created_at')
      .eq('target_agent_user_id', user.id)
      .order('created_at', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) => MarketplaceAgentContactRequestRecord.fromMap(
          Map<String, dynamic>.from(row as Map)))
      .toList();
});

final marketplaceIsSabiTaxTeamMemberProvider =
    FutureProvider<bool>((ref) async {
  ref.watch(marketplaceRefreshProvider);
  final user = ref.watch(currentUserProvider);
  if (user == null) return false;
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('marketplace_agent_profiles')
      .select('id')
      .eq('agent_user_id', user.id)
      .eq('is_sabitax_team', true)
      .limit(1);
  return rows is List && rows.isNotEmpty;
});

final marketplaceAbuseReportsProvider =
    FutureProvider<List<MarketplaceAbuseReportRecord>>((ref) async {
  ref.watch(marketplaceRefreshProvider);
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('marketplace_abuse_reports')
      .select(
          'id, reporter_user_id, target_user_id, target_request_id, target_message_id, reason, status, resolution_note, created_at')
      .order('created_at', ascending: false)
      .limit(50);
  if (rows is! List) return const [];
  return rows
      .map((row) => MarketplaceAbuseReportRecord.fromMap(
          Map<String, dynamic>.from(row as Map)))
      .toList();
});

final marketplaceModerationReportsProvider =
    FutureProvider<List<MarketplaceAbuseReportRecord>>((ref) async {
  ref.watch(marketplaceRefreshProvider);
  final filter = ref.watch(marketplaceModerationStatusFilterProvider);
  final page = ref.watch(marketplaceModerationPageProvider);
  final pageSize = ref.watch(marketplaceModerationPageSizeProvider);
  final from = page * pageSize;
  final to = from + pageSize - 1;
  final client = ref.watch(supabaseClientProvider);
  final query = client.from('marketplace_abuse_reports').select(
      'id, reporter_user_id, target_user_id, target_request_id, target_message_id, reason, status, resolution_note, created_at');
  if (filter != 'all') {
    query.eq('status', filter);
  }
  final rows =
      await query.order('created_at', ascending: false).range(from, to);
  if (rows is! List) return const [];
  return rows
      .map((row) => MarketplaceAbuseReportRecord.fromMap(
          Map<String, dynamic>.from(row as Map)))
      .toList();
});

final marketplaceTrustFlagsProvider =
    FutureProvider<List<MarketplaceUserTrustFlagRecord>>((ref) async {
  ref.watch(marketplaceRefreshProvider);
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('marketplace_user_trust_flags')
      .select(
          'id, user_id, trust_status, kyc_level, is_blocked, notes, updated_at')
      .order('updated_at', ascending: false)
      .limit(50);
  if (rows is! List) return const [];
  return rows
      .map((row) => MarketplaceUserTrustFlagRecord.fromMap(
          Map<String, dynamic>.from(row as Map)))
      .toList();
});

final marketplaceModerationAuditProvider =
    FutureProvider<List<MarketplaceModerationAuditRecord>>((ref) async {
  ref.watch(marketplaceRefreshProvider);
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('marketplace_moderation_audit_logs')
      .select(
          'id, action_type, actor_user_id, target_user_id, target_report_id, metadata, created_at')
      .order('created_at', ascending: false)
      .limit(60);
  if (rows is! List) return const [];
  return rows
      .map((row) => MarketplaceModerationAuditRecord.fromMap(
          Map<String, dynamic>.from(row as Map)))
      .toList();
});

final marketplaceReportsByUserProvider =
    FutureProvider.family<List<MarketplaceAbuseReportRecord>, String>(
        (ref, userId) async {
  if (userId.isEmpty) return const [];
  ref.watch(marketplaceRefreshProvider);
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('marketplace_abuse_reports')
      .select(
          'id, reporter_user_id, target_user_id, target_request_id, target_message_id, reason, status, resolution_note, created_at')
      .or('reporter_user_id.eq.$userId,target_user_id.eq.$userId')
      .order('created_at', ascending: false)
      .limit(40);
  if (rows is! List) return const [];
  return rows
      .map((row) => MarketplaceAbuseReportRecord.fromMap(
          Map<String, dynamic>.from(row as Map)))
      .toList();
});

final marketplaceTrustFlagByUserProvider =
    FutureProvider.family<MarketplaceUserTrustFlagRecord?, String>(
        (ref, userId) async {
  if (userId.isEmpty) return null;
  ref.watch(marketplaceRefreshProvider);
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('marketplace_user_trust_flags')
      .select(
          'id, user_id, trust_status, kyc_level, is_blocked, notes, updated_at')
      .eq('user_id', userId)
      .limit(1);
  if (rows is! List || rows.isEmpty) return null;
  return MarketplaceUserTrustFlagRecord.fromMap(
      Map<String, dynamic>.from(rows.first as Map));
});

final marketplaceModerationAuditByUserProvider =
    FutureProvider.family<List<MarketplaceModerationAuditRecord>, String>(
        (ref, userId) async {
  if (userId.isEmpty) return const [];
  ref.watch(marketplaceRefreshProvider);
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('marketplace_moderation_audit_logs')
      .select(
          'id, action_type, actor_user_id, target_user_id, target_report_id, metadata, created_at')
      .or('target_user_id.eq.$userId,actor_user_id.eq.$userId')
      .order('created_at', ascending: false)
      .limit(40);
  if (rows is! List) return const [];
  return rows
      .map((row) => MarketplaceModerationAuditRecord.fromMap(
          Map<String, dynamic>.from(row as Map)))
      .toList();
});

final marketplaceServiceProvider = Provider<MarketplaceService>((ref) {
  return MarketplaceService(ref.read(supabaseClientProvider));
});

class MarketplaceService {
  MarketplaceService(this._client);
  final SupabaseClient _client;

  String _idempotencyKey(String action, String scope) =>
      '$action-$scope-${DateTime.now().millisecondsSinceEpoch}';

  Future<void> _enforceUserRateLimit({
    required String table,
    required String userColumn,
    required String userId,
    required int maxCount,
    required Duration window,
    String? statusColumn,
    String? statusValue,
  }) async {
    final since = DateTime.now().subtract(window).toIso8601String();
    var query = _client
        .from(table)
        .select('id')
        .eq(userColumn, userId)
        .gte('created_at', since);
    if (statusColumn != null && statusValue != null) {
      query = query.eq(statusColumn, statusValue);
    }
    final rows = await query.limit(maxCount + 1);
    if (rows is List && rows.length >= maxCount) {
      throw Exception(
          'Too many actions in a short period. Please wait and try again.');
    }
  }

  Future<void> upsertAgentProfile({
    required String userId,
    required String displayName,
    required String headline,
    required int hourlyRateKobo,
    required bool isPublic,
  }) async {
    final rows = await _client
        .from('marketplace_agent_profiles')
        .select('id')
        .eq('agent_user_id', userId)
        .limit(1);
    if (rows is List && rows.isNotEmpty) {
      await _client.from('marketplace_agent_profiles').update({
        'display_name': displayName,
        'headline': headline,
        'hourly_rate_kobo': hourlyRateKobo,
        'is_public': isPublic,
      }).eq('agent_user_id', userId);
      return;
    }
    await _client.from('marketplace_agent_profiles').insert({
      'agent_user_id': userId,
      'display_name': displayName,
      'headline': headline,
      'hourly_rate_kobo': hourlyRateKobo,
      'is_public': isPublic,
      'is_active': true,
      'verification_status': 'pending',
    });
  }

  Future<void> createClientRequest({
    required String requesterUserId,
    String? requesterOrgId,
    required String title,
    required String description,
    required String taxType,
    required int budgetMinKobo,
    required int budgetMaxKobo,
  }) async {
    await _enforceUserRateLimit(
      table: 'marketplace_client_requests',
      userColumn: 'requester_user_id',
      userId: requesterUserId,
      maxCount: 20,
      window: const Duration(hours: 24),
    );
    await _client.from('marketplace_client_requests').insert({
      'requester_user_id': requesterUserId,
      'requester_org_id': requesterOrgId,
      'title': title,
      'description': description,
      'tax_type': taxType,
      'status': 'open',
      'budget_min_kobo': budgetMinKobo,
      'budget_max_kobo': budgetMaxKobo,
      'visibility': 'public',
    });
  }

  Future<void> createProposal({
    required String requestId,
    required String proposerUserId,
    required String pitch,
    required int feeQuoteKobo,
    required int deliveryDays,
  }) async {
    await _enforceUserRateLimit(
      table: 'marketplace_request_proposals',
      userColumn: 'proposer_user_id',
      userId: proposerUserId,
      maxCount: 30,
      window: const Duration(hours: 24),
    );
    await _client.from('marketplace_request_proposals').insert({
      'request_id': requestId,
      'proposer_user_id': proposerUserId,
      'pitch': pitch,
      'fee_quote_kobo': feeQuoteKobo,
      'delivery_days': deliveryDays,
      'status': 'submitted',
    });
  }

  Future<String> startEngagement({
    required String requestId,
    required String clientUserId,
    required String agentUserId,
    required int totalFeeKobo,
  }) async {
    final response = await _client.functions.invoke(
      'marketplace-start-engagement',
      body: {
        'request_id': requestId,
        'client_user_id': clientUserId,
        'agent_user_id': agentUserId,
        'total_fee_kobo': totalFeeKobo,
      },
      headers: {
        'x-idempotency-key': _idempotencyKey(
            'start-engagement', '$requestId-$clientUserId-$agentUserId'),
      },
    );
    final data = response.data;
    final engagementId = data is Map<String, dynamic>
        ? data['engagement_id']?.toString() ?? ''
        : '';
    if (engagementId.isEmpty) {
      throw Exception('Could not start engagement.');
    }
    return engagementId;
  }

  Future<void> sendMessage({
    required String conversationId,
    required String senderUserId,
    required String body,
    String messageType = 'text',
  }) async {
    await _enforceUserRateLimit(
      table: 'marketplace_messages',
      userColumn: 'sender_user_id',
      userId: senderUserId,
      maxCount: 120,
      window: const Duration(hours: 1),
    );
    await _client.from('marketplace_messages').insert({
      'conversation_id': conversationId,
      'sender_user_id': senderUserId,
      'message_type': messageType,
      'body': body,
    });
  }

  Future<void> addManagedAccount({
    required String engagementId,
    required String agentUserId,
    required String clientUserId,
    required String accountName,
    String? nextDeadline,
  }) async {
    await _client.from('marketplace_managed_accounts').insert({
      'engagement_id': engagementId,
      'agent_user_id': agentUserId,
      'client_user_id': clientUserId,
      'account_name': accountName,
      'status': 'active',
      'next_deadline': nextDeadline,
    });
  }

  Future<void> recordPayment({
    required String engagementId,
    required int amountKobo,
    required String payerUserId,
    required String payeeUserId,
    String paymentType = 'milestone',
  }) async {
    await _client.functions.invoke(
      'marketplace-payment-transition',
      body: {
        'action': 'create',
        'engagement_id': engagementId,
        'amount_kobo': amountKobo,
        'currency': 'NGN',
        'payment_type': paymentType,
        'payer_user_id': payerUserId,
        'payee_user_id': payeeUserId,
      },
      headers: {
        'x-idempotency-key': _idempotencyKey(
            'payment-create', '$engagementId-$payerUserId-$amountKobo'),
      },
    );
  }

  Future<void> requestContactExchange({
    required String engagementId,
    required String requestedByUserId,
  }) async {
    await _client.from('marketplace_contact_exchanges').insert({
      'engagement_id': engagementId,
      'requested_by_user_id': requestedByUserId,
      'status': 'pending',
    });
  }

  Future<void> createAgentContactRequest({
    required String requesterUserId,
    required String targetAgentUserId,
    required String introMessage,
  }) async {
    await _enforceUserRateLimit(
      table: 'marketplace_agent_contact_requests',
      userColumn: 'requester_user_id',
      userId: requesterUserId,
      maxCount: 25,
      window: const Duration(hours: 24),
    );
    await _client.from('marketplace_agent_contact_requests').insert({
      'requester_user_id': requesterUserId,
      'target_agent_user_id': targetAgentUserId,
      'intro_message': introMessage,
      'status': 'pending',
    });
  }

  Future<void> uploadConversationAttachment({
    required String orgId,
    required String conversationId,
    required String senderUserId,
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
  }) async {
    final convoRows = await _client
        .from('marketplace_conversations')
        .select('engagement_id')
        .eq('id', conversationId)
        .limit(1);
    final convoList = (convoRows as List?) ?? const [];
    final engagementId =
        convoList.isEmpty ? null : convoList.first['engagement_id']?.toString();
    if (engagementId == null || engagementId.isEmpty) {
      throw Exception('Conversation not found.');
    }

    final safeName = fileName.replaceAll(' ', '_');
    final path =
        '$orgId/marketplace/$engagementId/${DateTime.now().millisecondsSinceEpoch}_$safeName';
    await _client.storage.from('documents').uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(upsert: true, contentType: mimeType),
        );

    final msgRows = await _client
        .from('marketplace_messages')
        .insert({
          'conversation_id': conversationId,
          'sender_user_id': senderUserId,
          'message_type': 'file',
          'body': 'Shared a file: $fileName',
          'metadata': {'storage_path': path, 'file_name': fileName},
        })
        .select('id')
        .limit(1);
    final msgList = (msgRows as List?) ?? const [];
    final messageId = msgList.isEmpty ? null : msgList.first['id']?.toString();
    if (messageId == null || messageId.isEmpty) return;

    await _client.from('marketplace_message_attachments').insert({
      'message_id': messageId,
      'storage_path': path,
      'file_name': fileName,
      'mime_type': mimeType,
      'size_bytes': bytes.length,
    });

    await _client.from('marketplace_files').insert({
      'engagement_id': engagementId,
      'uploaded_by_user_id': senderUserId,
      'storage_path': path,
      'file_category': 'tax_document',
      'visibility': 'engagement',
    });
  }

  Future<void> openDispute({
    required String engagementId,
    required String raisedByUserId,
    required String reason,
    String disputeType = 'other',
  }) async {
    await _client.functions.invoke(
      'marketplace-dispute-transition',
      body: {
        'action': 'open',
        'engagement_id': engagementId,
        'raised_by_user_id': raisedByUserId,
        'dispute_type': disputeType,
        'reason': reason,
      },
      headers: {
        'x-idempotency-key':
            _idempotencyKey('dispute-open', '$engagementId-$raisedByUserId'),
      },
    );
  }

  Future<void> createAbuseReport({
    required String reporterUserId,
    String? targetUserId,
    String? targetRequestId,
    String? targetMessageId,
    required String reason,
  }) async {
    await _client.from('marketplace_abuse_reports').insert({
      'reporter_user_id': reporterUserId,
      'target_user_id': targetUserId,
      'target_request_id': targetRequestId,
      'target_message_id': targetMessageId,
      'reason': reason,
      'status': 'open',
    });
  }

  Future<void> resolveAbuseReport({
    required String reportId,
    required String status,
    String? resolutionNote,
  }) async {
    await _client.functions.invoke(
      'marketplace-trust-moderation',
      body: {
        'action': 'resolve_report',
        'report_id': reportId,
        'status': status,
        'resolution_note': resolutionNote,
      },
    );
  }

  Future<void> setUserTrustFlag({
    required String userId,
    required String trustStatus,
    required String kycLevel,
    required bool isBlocked,
    String? notes,
  }) async {
    await _client.functions.invoke(
      'marketplace-trust-moderation',
      body: {
        'action': 'set_trust_flag',
        'user_id': userId,
        'trust_status': trustStatus,
        'kyc_level': kycLevel,
        'is_blocked': isBlocked,
        'notes': notes,
      },
    );
  }
}
